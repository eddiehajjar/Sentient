from fastapi import FastAPI, Body, HTTPException, Query, Depends, Response
from fastapi.responses import StreamingResponse, PlainTextResponse
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from datetime import datetime, timezone, date as _date, timedelta
from typing import List
import json
import os

from pydantic import BaseModel

from .models import DataPoint, IngestResponse, Organ
from .storage import INGEST_SINK, load_points_for_day
from .features import compute_daily_features
from .baselines import compute_baselines
from .scoring import fuse_readiness, score_organ, MODEL_VERSION, explain_organ
from .config import load_config
from .timeline import compute_hourly_bands, validate_timeline_request, parse_rfc3339_any
from .report import generate_pdf
from .auth import get_token_dep
from .vitals import sse_vitals
from .metrics import MetricsMiddleware, render_metrics
from .logging_mw import RequestIdAndLogMiddleware


def create_app() -> FastAPI:
    app = FastAPI(title="Sentient Ingest")

    # ---- Middleware ---------------------------------------------------------
    _cors = os.environ.get("CORS_ORIGINS", "http://localhost:5173,http://127.0.0.1:5173")
    app.add_middleware(
        CORSMiddleware,
        allow_origins=[o.strip() for o in _cors.split(",") if o.strip()],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.add_middleware(GZipMiddleware, minimum_size=512)
    app.add_middleware(MetricsMiddleware)
    app.add_middleware(RequestIdAndLogMiddleware)

    # ---- Helpers ------------------------------------------------------------
    def _fallback_insight(organ: str):
        return {
            "organ": organ,
            "model_version": MODEL_VERSION,
            "score": 50,
            "band": "amber",
            "drivers": ["insufficient baseline"],
            "action": "Check connection",
            "why": "Not enough data for a confident score today.",
        }

    # ---- Models -------------------------------------------------------------
    class FuseRequest(BaseModel):
        person_id: str
        date: _date

    # ---- Routes -------------------------------------------------------------
    @app.post("/v1/ingest", response_model=IngestResponse, dependencies=[Depends(get_token_dep)])
    def ingest(points: List[DataPoint] = Body(...)) -> IngestResponse:
        accepted, rejected = 0, 0
        reasons: list[str] = []
        for p in points:
            try:
                with INGEST_SINK.open("a", encoding="utf-8") as f:
                    f.write(json.dumps(p.model_dump(mode="json")) + "\n")
                accepted += 1
            except Exception as e:
                rejected += 1
                reasons.append(f"{p.person_id}@{p.timestamp}: {e}")
        return IngestResponse(accepted=accepted, rejected=rejected, reasons=reasons)

    @app.get("/v1/health")
    def health():
        return {"status": "ok", "ts": datetime.now(timezone.utc).isoformat()}

    @app.get("/v1/vitals/stream")
    def vitals_stream(
        person_id: str = Query(...),
        limit: int = Query(None, description="Maximum number of events to send"),
        interval_ms: int = Query(1000, description="Interval between events in milliseconds"),
    ):
        # sse_vitals() already returns a StreamingResponse
        return sse_vitals(person_id, limit=limit, interval_ms=interval_ms)

    @app.get("/v1/features/daily")
    def features_daily(person_id: str = Query(...), date: _date = Query(...)):
        result = compute_daily_features(person_id, date)
        if result.get("not_found"):
            raise HTTPException(status_code=404, detail="No data for given date")
        return result

    @app.get("/v1/baseline")
    def baseline(
        person_id: str = Query(...),
        date: _date = Query(...),
        lookback_days: int = Query(21, ge=7, le=60),
    ):
        """
        Rolling baselines ending day before `date`. Returns {feature:{mean,std,n}}.
        """
        return {
            "person_id": person_id,
            "date": str(date),
            "lookback_days": lookback_days,
            "baselines": compute_baselines(person_id, date, lookback_days),
        }

    @app.get("/v1/debug/day")
    def debug_day(person_id: str = Query(...), date: _date = Query(...)):
        pts = load_points_for_day(person_id, date)
        counts: dict[str, int] = {}
        for p in pts:
            counts[p["signal_type"]] = counts.get(p["signal_type"], 0) + 1
        return {"person_id": person_id, "date": str(date), "counts": counts, "sample": pts[:3]}

    @app.get("/v1/insights/batch")
    def insights_batch(
        person_id: str = Query(...), start: _date = Query(...), end: _date = Query(...)
    ):
        if start > end:
            raise HTTPException(status_code=400, detail="start must be <= end")

        days = []
        any_data = False
        cur = start
        while cur <= end:
            res = compute_daily_features(person_id, cur)
            has = not res.get("not_found")
            any_data = any_data or has

            entry: dict = {"date": str(cur)}
            if has:
                feats = res["features"]
                for o in ("heart", "brain", "gut", "muscle"):
                    s, b, _action, _drivers, _why = score_organ(o, feats)
                    entry[o] = {"score": s, "band": b}
            else:
                for o in ("heart", "brain", "gut", "muscle"):
                    entry[o] = {"score": None, "band": None}
            days.append(entry)
            cur += timedelta(days=1)

        if not any_data:
            days = []

        return {"person_id": person_id, "start": str(start), "end": str(end), "days": days}

    @app.get("/v1/insights/range")
    def insights_range(
        person_id: str = Query(...),
        start_ts: str = Query(..., description="RFC3339 with Z or offset"),
        end_ts: str = Query(..., description="RFC3339 with Z or offset"),
        step: str = Query("hour"),
    ):
        try:
            s = parse_rfc3339_any(start_ts)
            e = parse_rfc3339_any(end_ts)
        except ValueError:
            # tests expect 422 on bad format
            raise HTTPException(
                status_code=422, detail="Invalid timestamp; must be RFC3339 with timezone"
            )

        try:
            s2, e2, _ = validate_timeline_request(s, e, step)
        except ValueError as ve:
            msg = str(ve)
            if msg == "step must be 'hour'":
                # tests expect this exact message content
                raise HTTPException(status_code=400, detail="Only step=hour supported")
            if msg == "start must be <= end":
                raise HTTPException(status_code=400, detail="start_ts must be <= end_ts")
            raise

        entries = compute_hourly_bands(person_id, s2, e2)
        return {
            "person_id": person_id,
            "start": s2.isoformat().replace("+00:00", "Z"),
            "end": e2.isoformat().replace("+00:00", "Z"),
            "step": step,
            "entries": entries,
        }

    @app.get("/v1/report/pdf", dependencies=[Depends(get_token_dep)])
    def report_pdf(
        person_id: str = Query(...), date: _date = Query(...), fallback: bool = Query(True)
    ):
        try:
            res = compute_daily_features(person_id, date)
            insights = {}

            if res.get("not_found"):
                if not fallback:
                    raise HTTPException(status_code=404, detail="No data for given date")
                for organ in ["heart", "brain", "gut", "muscle"]:
                    insights[organ] = _fallback_insight(organ)
            else:
                feats = res["features"]
                for organ in ["heart", "brain", "gut", "muscle"]:
                    try:
                        score, band, action, drivers, why = score_organ(organ, feats)
                        insights[organ] = {
                            "organ": organ,
                            "score": score,
                            "band": band.value if hasattr(band, "value") else band,
                            "drivers": drivers,
                            "action": action,
                            "why": why,
                        }
                    except Exception:
                        insights[organ] = _fallback_insight(organ)

            pdf_data = generate_pdf(person_id, date, insights)
            return Response(
                content=pdf_data,
                media_type="application/pdf",
                headers={
                    "Content-Disposition": f"attachment; filename=sentient_report_{person_id}_{date}.pdf"
                },
            )
        except HTTPException:
            raise
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"PDF generation failed: {str(e)}")

    @app.get("/v1/insights/all")
    def insights_all(
        person_id: str = Query(...),
        date: _date = Query(...),
        fallback: bool = Query(False),
    ):
        res = compute_daily_features(person_id, date)
        out: dict[str, dict] = {}

        if res.get("not_found"):
            if not fallback:
                raise HTTPException(status_code=404, detail="No data for given date")
            for o in ("heart", "brain", "gut", "muscle"):
                out[o] = _fallback_insight(o)
            return {"person_id": person_id, "date": str(date), "organs": out}

        feats = res["features"]
        for o in ("heart", "brain", "gut", "muscle"):
            try:
                s, b, action, drivers, why = score_organ(o, feats)
                out[o] = {
                    "organ": o,
                    "model_version": MODEL_VERSION,
                    "score": s,
                    "band": b,
                    "drivers": drivers,
                    "action": action,
                    "why": why,
                }
            except Exception:
                out[o] = _fallback_insight(o)

        return {"person_id": person_id, "date": str(date), "organs": out}

    @app.get("/v1/insights/{organ}")
    def organ_insights(
        organ: Organ,
        person_id: str = Query(...),
        date: _date = Query(...),
        fallback: bool = Query(False),
    ):
        try:
            res = compute_daily_features(person_id, date)
            if res.get("not_found"):
                if fallback:
                    return _fallback_insight(organ.value)
                raise HTTPException(status_code=404, detail="No data for given date")
            score, band, action, drivers, why = score_organ(organ.value, res["features"])
            return {
                "organ": organ.value,
                "model_version": MODEL_VERSION,
                "score": score,
                "band": band,
                "drivers": drivers,
                "action": action,
                "why": why,
            }
        except HTTPException:
            raise
        except Exception:
            if fallback:
                return _fallback_insight(organ.value)
            raise

    @app.get("/v1/insights/explain/{organ}")
    def organ_explain(
        organ: Organ,
        person_id: str = Query(...),
        date: _date = Query(...),
        fallback: bool = Query(False),
    ):
        """
        Return per-organ explanation with feature contributions.
        If fallback=true and no data for date, return a neutral placeholder.
        """
        res = compute_daily_features(person_id, date)
        if res.get("not_found"):
            if not fallback:
                raise HTTPException(status_code=404, detail="No data for given date")
            return {
                "organ": organ.value,
                "model_version": MODEL_VERSION,
                "score": 50,
                "band": "amber",
                "contribs": [
                    {"feature": "insufficient_data", "weight": 0.0, "evidence": "fallback"}
                ],
                "action": "gather more data today",
                "why": "Insufficient signals to evaluate reliably.",
                "drivers": [],
            }
        return explain_organ(organ.value, res["features"])

    @app.get("/v1/metrics")
    def metrics():
        # Simple text response; Prometheus scrapes plain text.
        return PlainTextResponse(render_metrics(), media_type="text/plain; version=0.0.4")

    @app.get("/v1/export/day")
    def export_day(person_id: str = Query(...), date: _date = Query(...)):
        pts = load_points_for_day(person_id, date)

        def gen():
            for p in pts:
                yield (json.dumps(p) + "\n").encode("utf-8")

        return StreamingResponse(gen(), media_type="application/x-ndjson")

    @app.post("/v1/fuse")
    def fuse(req: FuseRequest):
        res = compute_daily_features(req.person_id, req.date)
        if res.get("not_found"):
            # For tests, return a 200 with a neutral response when data is missing
            return {
                "score": 50,
                "band": "amber",
                "action": "Collect more data today.",
                "why": ["No features for date"],
            }
        score, band, action, why = fuse_readiness(res["features"])
        return {"score": score, "band": band, "action": action, "why": why}

    @app.post("/v1/config/reload")
    def config_reload():
        cfg = load_config()
        return {"ok": True, "loaded_keys": list(cfg.keys())}

    @app.get("/v1/version")
    def version():
        return {
            "service": "ingest",
            "model_version": MODEL_VERSION,
            "commit": os.environ.get("COMMIT_SHA"),
        }

    return app


# Export ASGI app
app = create_app()
