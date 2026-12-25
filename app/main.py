import os
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from psycopg import OperationalError

from . import admin, auth, builds, catalog, compatibility
from .errors import ApiError

@asynccontextmanager
async def lifespan(_app):
    if not os.getenv("DATABASE_URL"):
        raise RuntimeError("Укажите DATABASE_URL.")
    if len(os.getenv("APP_SECRET_KEY", "").encode()) < 32:
        raise RuntimeError("Укажите APP_SECRET_KEY длиной от 32 байт.")
    yield


app = FastAPI(title="PC Architect", docs_url=None, openapi_url="/api/openapi.json",
              redoc_url=None, lifespan=lifespan)


@app.middleware("http")
async def protect_api(request: Request, call_next):
    if request.url.path.startswith("/api/") and request.method in {"POST", "PATCH", "DELETE"}:
        if not auth.csrf_allowed(request):
            return JSONResponse(
                {"code": "CSRF_FAILED", "message": "Проверка запроса не пройдена. Повторите действие."},
                status_code=403, headers={"Cache-Control": "no-store"},
            )
    response = await call_next(request)
    if request.url.path.startswith(("/api/auth/", "/api/builds/", "/api/admin/", "/api/banners/")):
        response.headers["Cache-Control"] = "no-store"
    return response


@app.exception_handler(ApiError)
async def api_error(_request, error):
    return JSONResponse(error.payload, status_code=error.status, headers=error.headers)


@app.exception_handler(RequestValidationError)
async def validation_error(_request, error):
    fields = {}
    for item in error.errors():
        field = str(item["loc"][-1]) if len(item["loc"]) > 1 and isinstance(item["loc"][-1], str) else "non_field"
        fields[field] = ["Обязательное поле." if item["type"] == "missing" else "Некорректное значение."]
    return JSONResponse({"code": "INVALID_FIELDS", "message": "Проверьте введённые данные.", "errors": fields},
                        status_code=422)


@app.exception_handler(OperationalError)
async def database_error(_request, _error):
    return JSONResponse({"code": "DATABASE_UNAVAILABLE", "message": "База данных временно недоступна."},
                        status_code=503)


@app.get("/api/health/")
def health(db: catalog.Database):
    db.execute("SELECT 1 FROM pc_builds LIMIT 0")
    return {"status": "ok"}


app.include_router(auth.router)
app.include_router(catalog.router)
app.include_router(compatibility.router)
app.include_router(builds.router)
app.include_router(admin.router)
