# If this file already exists, make sure it uses BaseHTTPMiddleware and simply returns the response
# without creating a new StreamingResponse around it.

from starlette.middleware.base import BaseHTTPMiddleware
import time
import json
from datetime import datetime, timezone
from uuid import uuid4


class RequestIdAndLogMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request, call_next):
        # Use existing request ID or generate new one
        rid = request.headers.get("X-Request-ID") or str(uuid4())
        start = time.perf_counter()
        try:
            response = await call_next(request)
            dur_ms = (time.perf_counter() - start) * 1000.0
            log = {
                "ts": datetime.now(timezone.utc).timestamp(),
                "rid": rid,
                "level": "info",
                "msg": "access",
                "path": request.url.path,
                "method": request.method,
                "status": getattr(response, "status_code", 0),
                "dur_ms": round(dur_ms, 2),
            }
            print(json.dumps(log))
            # Add request ID to response headers
            response.headers["X-Request-ID"] = rid
            return response
        except Exception as e:
            log = {
                "ts": datetime.now(timezone.utc).timestamp(),
                "rid": rid,
                "level": "error",
                "msg": "unhandled_exception",
                "path": request.url.path,
                "method": request.method,
                "error": repr(e),
            }
            print(json.dumps(log))
            raise
