from starlette.middleware.base import BaseHTTPMiddleware
import time

COUNTERS = {"requests_total": 0}
LAT_SUM = {"request_latency_seconds_sum": 0.0}


class MetricsMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request, call_next):
        start = time.perf_counter()
        response = await call_next(request)
        dur = time.perf_counter() - start
        COUNTERS["requests_total"] += 1
        LAT_SUM["request_latency_seconds_sum"] += dur
        return response  # do not wrap response


def render_metrics() -> str:
    """Render Prometheus-style metrics as text."""
    lines = []
    lines.append("# TYPE requests_total counter")
    lines.append(f"requests_total {COUNTERS.get('requests_total', 0)}")
    lines.append("# TYPE request_latency_seconds_sum gauge")
    lines.append(
        f"request_latency_seconds_sum {LAT_SUM.get('request_latency_seconds_sum', 0.0):.6f}"
    )
    return "\n".join(lines) + "\n"
