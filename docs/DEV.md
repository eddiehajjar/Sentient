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
- `GET /v1/features/daily` - Daily feature computation
- `GET /v1/debug/day` - Debug data for a specific day
- `GET /v1/insights/{organ}` - Organ-specific insights with fallback support
- `GET /v1/insights/all` - All organ insights with fallback support
- `GET /v1/insights/batch` - Batch insights for date ranges
- `POST /v1/fuse` - Fuse readiness scoring

### Data Flow

1. **Ingest**: Raw data points posted to `/v1/ingest`
2. **Features**: Daily features computed from ingested data
3. **Scoring**: Organ-specific scores and insights generated
4. **Fallback**: Missing data returns amber fallback insights when `fallback=true`

### Environment Variables

Web app requires:
- `VITE_API_BASE` - API server URL (default: http://127.0.0.1:8000)

Create `.env.local` in `apps/web/` if needed:
```
VITE_API_BASE=http://127.0.0.1:8000
```
