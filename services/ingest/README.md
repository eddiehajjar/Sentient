curl -s http://127.0.0.1:8000/v1/health | jq .
curl -s "http://127.0.0.1:8000/v1/insights/range?person_id=U&start_ts=2025-08-16T00:00:00Z&end_ts=2025-08-16T03:00:00Z&step=hour" | jq .
curl -sN "http://127.0.0.1:8000/v1/vitals/stream?person_id=U001&limit=2&interval_ms=50"
curl -s http://127.0.0.1:8000/v1/metrics | head -n 5
curl -s http://127.0.0.1:8000/v1/version | jq .