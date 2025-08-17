# Development Guide

## Quick Start

Follow these 5 steps to get the Sentient Health Monitor running locally:

### 1. Kill any existing processes on port 8000
```bash
make kill PORT=8000
```

### 2. Start the API server
```bash
make api PORT=8000
```
Then open http://127.0.0.1:8000/docs and confirm these endpoints exist:
- `/v1/debug/day`
- `/v1/insights/all` 
- `/v1/insights/batch`

### 3. Seed test data
```bash
make seed PERSON=U001 DATE=2025-08-16 PORT=8000
```

### 4. Verify data was ingested
```bash
curl "http://127.0.0.1:8000/v1/debug/day?person_id=U001&date=2025-08-16"
```

### 5. Start the web interface
```bash
make web
```
Then set Person=U001, Date=2025-08-16, and click Refresh.

## Troubleshooting

### Common Issues

**"Not Found" errors:**
- Restart the API server with `make kill PORT=8000 && make api PORT=8000`
- Check that the seed script completed successfully
- Verify the person_id and date match what was seeded

**UI shows "—" instead of scores:**
- Check API health: `curl http://127.0.0.1:8000/v1/health`
- Verify `.env.local` has `VITE_API_BASE=http://127.0.0.1:8000`
- Check browser console for network errors

**Port already in use:**
- Use `make kill PORT=8000` to free the port
- Or use a different port: `make api PORT=8001`

**Zsh quoting issues:**
- Quote URLs in zsh: `curl "http://127.0.0.1:8000/v1/health"`

### API Endpoints

The API provides these key endpoints:

- `GET /v1/health` - API health check
- `POST /v1/ingest` - Ingest data points
- `GET /v1/features/daily` - Daily feature computation (now includes z-scores and baselines)
- `GET /v1/baseline` - Rolling baselines (mean/std) for features
- `GET /v1/debug/day` - Debug data for a specific day
- `GET /v1/insights/{organ}` - Organ-specific insights with fallback support
- `GET /v1/insights/all` - All organ insights with fallback support
- `GET /v1/insights/batch` - Batch insights for date ranges
- `POST /v1/fuse` - Fuse readiness scoring

### Data Flow

1. **Ingest**: Raw data points posted to `/v1/ingest`
2. **Features**: Daily features computed from ingested data
3. **Baselines**: Rolling mean/std computed over prior 21 days (configurable)
4. **Z-Scores**: Features normalized against personal baselines when available
5. **Scoring**: Organ-specific scores and insights generated (prefers z-scores)
6. **Fallback**: Missing data returns amber fallback insights when `fallback=true`

### Baselines & Z-Scores

The system now computes personal rolling baselines for key features:

- **Baseline Features**: HRV_RMSSD, SLEEP_EFFICIENCY, SKIN_TEMP, ACTIVITY_LOAD
- **Lookback Period**: 21 days by default (configurable 7-60 days)
- **Z-Score Computation**: `(value - mean) / std` when sufficient baseline data exists
- **Scoring Preference**: Z-scores used when available, falls back to raw values
- **Backward Compatibility**: Existing API responses unchanged, new fields added

Example baseline response:
```json
{
  "person_id": "U001",
  "date": "2025-08-16",
  "lookback_days": 21,
  "baselines": {
    "HRV_RMSSD": {"mean": 58.2, "std": 4.1, "n": 18.0},
    "SLEEP_EFFICIENCY": {"mean": 0.89, "std": 0.05, "n": 15.0}
  }
}
```

### Environment Variables

Web app requires:
- `VITE_API_BASE` - API server URL (default: http://127.0.0.1:8000)

Create `.env.local` in `apps/web/` if needed:
```
VITE_API_BASE=http://127.0.0.1:8000
```

## New Backend Endpoints

### Timeline Endpoint

The `/v1/insights/range` endpoint provides hourly organ health data for iOS playback:

```bash
# Get 24 hours of data
curl "http://127.0.0.1:8000/v1/insights/range?person_id=U001&start_ts=2025-08-16T00:00:00Z&end_ts=2025-08-16T23:59:59Z&step=hour"
```

Response format:
```json
{
  "person_id": "U001",
  "start_ts": "2025-08-16T00:00:00Z",
  "end_ts": "2025-08-16T23:59:59Z",
  "step": "hour",
  "entries": [
    {
      "ts": "2025-08-16T00:00:00",
      "organs": {
        "heart": "green",
        "brain": "amber",
        "gut": null,
        "muscle": "green"
      }
    }
  ]
}
```

### PDF Report Endpoint

The `/v1/report/pdf` endpoint generates doctor-ready PDF reports:

```bash
# Generate PDF report
curl "http://127.0.0.1:8000/v1/report/pdf?person_id=U001&date=2025-08-16" \
  --output sentient_report.pdf
```

The PDF includes:
- Header with person ID and date
- 4 organ panels (score, band, drivers, action)
- Status legend (Green/Amber/Red)
- Footer with generation timestamp

### Dependencies

Added `reportlab>=4.0.7` for PDF generation. Install with:
```bash
cd services/ingest
pip install -r requirements.txt
```

## Authentication

The API uses bearer token authentication to protect sensitive endpoints:

- **Environment Variable**: Set `API_TOKEN` to your secret token
- **Protected Endpoints**: `/v1/ingest` and `/v1/report/pdf`
- **Header Format**: `Authorization: Bearer <your_token>`

### Example Usage

```bash
# Set your token
export API_TOKEN="your_secret_token_here"

# Ingest data with authentication
curl -X POST "http://127.0.0.1:8000/v1/ingest" \
  -H "Authorization: Bearer your_secret_token_here" \
  -H "Content-Type: application/json" \
  -d '[{"person_id": "U001", "timestamp": "2025-08-16T12:00:00Z", "signal_type": "RESTING_HR", "value": 70, "unit": "bpm", "source": "device", "provenance": "manual"}]'

# Generate PDF with authentication
curl "http://127.0.0.1:8000/v1/report/pdf?person_id=U001&date=2025-08-16" \
  -H "Authorization: Bearer your_secret_token_here" \
  --output report.pdf
```

### Error Responses

- `401 Missing Authorization header`: No Authorization header provided
- `401 Invalid Authorization format`: Header doesn't start with "Bearer "
- `401 Invalid token`: Token doesn't match API_TOKEN environment variable
- `500 API_TOKEN not configured`: Environment variable not set

## Insights API

- Get insights for a specific organ:
```bash
curl "http://127.0.0.1:8000/v1/insights/heart?person_id=U001&date=2025-08-16" | jq .
```

- Get all organ insights:
```bash
curl "http://127.0.0.1:8000/v1/insights/all?person_id=U001&date=2025-08-16&fallback=true" | jq .
```

- Explain an organ (with feature contributions):
```bash
curl "http://127.0.0.1:8000/v1/insights/explain/heart?person_id=U001&date=2025-08-16&fallback=true" | jq .
```
Response includes:
```json
{
  "organ":"heart",
  "model_version":"v0.1-rules",
  "score": 62,
  "band":"amber",
  "contribs":[{"feature":"HRV_RMSSD","weight":-0.4,"evidence":"HRV=36"}, ...],
  "action":"…",
  "why":"…"
}
```
