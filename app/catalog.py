from base64 import b64decode
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from psycopg import Connection, sql
from pydantic import BaseModel, ConfigDict, Field

from .db import connection
from .errors import invalid_field, not_found

router = APIRouter(prefix="/api")
Database = Annotated[Connection, Depends(connection)]

TABLES = {
    "cpu": "processors",
    "motherboard": "motherboards",
    "gpu": "graphics_cards",
    "ram": "ram_modules",
    "psu": "power_supplies",
    "case": "pc_cases",
    "cooler": "coolers",
    "ssd": "ssds",
}
SLOT_FIELDS = tuple(f"{slot}_id" for slot in TABLES)


class Selection(BaseModel):
    model_config = ConfigDict(extra="forbid")

    cpu_id: UUID | None = None
    motherboard_id: UUID | None = None
    gpu_id: UUID | None = None
    ram_id: UUID | None = None
    psu_id: UUID | None = None
    case_id: UUID | None = None
    cooler_id: UUID | None = None
    ssd_id: UUID | None = None
    ram_count: Annotated[int, Field(strict=True, ge=0, le=16)] = 0


def get_component(db, slot, identifier):
    return db.execute(
        sql.SQL("SELECT c.*, p.price_rub, p.price_url, p.price_checked_at FROM {} c "
                "LEFT JOIN component_prices p ON p.component_id = c.id WHERE c.id = %s").format(sql.Identifier(TABLES[slot])),
        (identifier,),
    ).fetchone()


def selected_components(db, selection):
    if (selection["ram_id"] is None) != (selection["ram_count"] == 0):
        raise invalid_field("ram_count", "Без RAM количество модулей равно 0, с RAM — от 1 до 16.")
    components = {}
    for slot in TABLES:
        field = f"{slot}_id"
        identifier = selection[field]
        if identifier is None:
            continue
        item = get_component(db, slot, identifier)
        if item is None:
            raise invalid_field(field, "Комплектующее отсутствует или относится к другой категории.", "INVALID_COMPONENT")
        components[slot] = item
    return components


@router.get("/banners/")
def banners(db: Database):
    return {"items": db.execute(
        "SELECT id, title, subtitle, target_url, "
        "CASE WHEN image <> '' THEN '/api/banners/' || id || '/image/' ELSE '' END AS image "
        "FROM site_banners WHERE active AND target_url LIKE 'https://%' ORDER BY created_at DESC, id"
    ).fetchall()}


@router.get("/banners/{banner_id}/image/")
def banner_image(banner_id: UUID, db: Database):
    row = db.execute("SELECT image FROM site_banners WHERE active AND id=%s", (banner_id,)).fetchone()
    if not row or not row["image"]:
        raise not_found("Изображение не найдено.")
    header, _, data = row["image"].partition(",")
    media_type = header.removeprefix("data:").removesuffix(";base64")
    if media_type not in {"image/png", "image/jpeg", "image/webp"}:
        raise not_found("Изображение не найдено.")
    return Response(b64decode(data), media_type=media_type, headers={"X-Content-Type-Options": "nosniff"})


@router.get("/categories/")
def categories(db: Database):
    rows = db.execute(
        "SELECT id, name, code_slug, icon_name, display_order "
        "FROM component_categories ORDER BY display_order, id"
    ).fetchall()
    return {"items": rows}


@router.get("/components/")
def components(
    db: Database,
    category: str = "",
    q: Annotated[str, Query(max_length=255)] = "",
    page: Annotated[int, Query(ge=1, le=2_147_483_647)] = 1,
    page_size: Annotated[int, Query(ge=1, le=100)] = 20,
):
    if category and category not in TABLES:
        raise invalid_field("category", "Неизвестная категория комплектующих.", "INVALID_CATEGORY")
    items = []
    for slot in (category,) if category else TABLES:
        query = sql.SQL(
            "SELECT c.*, p.price_rub, p.price_url, p.price_checked_at, %s AS category FROM {} c "
            "LEFT JOIN component_prices p ON p.component_id = c.id "
            "WHERE strpos(lower(name), lower(%s)) > 0 ORDER BY name, id"
        ).format(sql.Identifier(TABLES[slot]))
        items.extend(db.execute(query, (slot, q.strip())).fetchall())
    start = (page - 1) * page_size
    return {"items": items[start:start + page_size], "total": len(items), "page": page, "page_size": page_size}


@router.get("/components/{component_id}/")
def component_detail(component_id: str, db: Database):
    try:
        identifier = UUID(component_id)
    except ValueError:
        raise not_found("Комплектующее не найдено.") from None
    for slot in TABLES:
        item = get_component(db, slot, identifier)
        if item is not None:
            return {**item, "category": slot}
    raise not_found("Комплектующее не найдено.")
