from base64 import b64decode
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Request, Response
from psycopg import sql
from psycopg.errors import ForeignKeyViolation
from pydantic import BaseModel, ConfigDict, Field, HttpUrl, field_validator

from .auth import current_user
from .builds import remove_build, serialize
from .catalog import Database, TABLES, get_component
from .errors import ApiError, invalid_field, not_found


def require_admin(request: Request, db: Database):
    if not current_user(request, db)["is_staff"]:
        raise ApiError(403, "STAFF_ONLY", "Требуются права администратора.")


router = APIRouter(prefix="/api/admin", dependencies=[Depends(require_admin)])


class Form(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True, strict=True)


class Banner(Form):
    title: str = Field(min_length=1, max_length=70)
    subtitle: str = Field(default="", max_length=120)
    image: str = Field(default="", max_length=2_800_000)
    target_url: str = Field(min_length=1, max_length=1000)
    active: bool

    @field_validator("image")
    @classmethod
    def check_image(cls, value):
        if not value:
            return ""
        header, _, encoded = value.partition(",")
        try:
            data = b64decode(encoded, validate=True)
        except ValueError:
            raise invalid_field("image", "Не удалось прочитать файл.") from None
        if len(data) > 2 * 1024 * 1024:
            raise invalid_field("image", "Размер баннера не должен превышать 2 МБ.")
        valid = (
            header == "data:image/png;base64" and data.startswith(b"\x89PNG\r\n\x1a\n") and b"IEND" in data
            or header == "data:image/jpeg;base64" and data.startswith(b"\xff\xd8\xff") and b"\xff\xd9" in data
            or header == "data:image/webp;base64" and data.startswith(b"RIFF") and data[8:15] == b"WEBPVP8"
        )
        if not valid:
            raise invalid_field("image", "Загрузите баннер в формате PNG, JPEG или WebP.")
        return value

    @field_validator("target_url")
    @classmethod
    def check_target(cls, value):
        try:
            return https_url(value)
        except ValueError:
            raise invalid_field("target_url", "Укажите HTTPS-ссылку на сайт рекламодателя.") from None


def https_url(value):
    if not value.startswith("https://") or HttpUrl(value).username is not None:
        raise ValueError("Укажите ссылку HTTPS.")
    return value


@router.get("/banners/")
def all_banners(db: Database):
    return {"items": db.execute(
        "SELECT id, title, subtitle, image, target_url, active FROM site_banners ORDER BY created_at DESC, id"
    ).fetchall()}


@router.post("/banners/", status_code=201)
def create_banner(body: Banner, db: Database):
    return db.execute(
        "INSERT INTO site_banners (title,subtitle,image,target_url,active) "
        "VALUES (%(title)s,%(subtitle)s,%(image)s,%(target_url)s,%(active)s) RETURNING id",
        body.model_dump()
    ).fetchone()


@router.patch("/banners/{banner_id}/")
def edit_banner(banner_id: UUID, body: Banner, db: Database):
    row = db.execute(
        "UPDATE site_banners SET title=%(title)s, subtitle=%(subtitle)s, image=%(image)s, "
        "target_url=%(target_url)s, active=%(active)s WHERE id=%(id)s RETURNING id",
        {**body.model_dump(), "id": banner_id},
    ).fetchone()
    if not row:
        raise not_found("Баннер не найден.")
    return row


@router.delete("/banners/{banner_id}/", status_code=204)
def delete_banner(banner_id: UUID, db: Database):
    if not db.execute("DELETE FROM site_banners WHERE id=%s", (banner_id,)).rowcount:
        raise not_found("Баннер не найден.")
    return Response(status_code=204)


@router.get("/users/")
def users(db: Database):
    return {"items": db.execute(
        "SELECT id, username, email, is_active, is_staff OR is_superuser AS is_staff, date_joined "
        "FROM users ORDER BY date_joined DESC, id"
    ).fetchall()}


class UserStatus(Form):
    is_active: bool


@router.patch("/users/{user_id}/")
def set_status(user_id: UUID, body: UserStatus, db: Database):
    with db.transaction():
        user = db.execute("SELECT is_staff, is_superuser FROM users WHERE id=%s FOR UPDATE", (user_id,)).fetchone()
        if not user:
            raise not_found("Пользователь не найден.")
        if user["is_staff"] or user["is_superuser"]:
            raise ApiError(403, "STAFF_PROTECTED", "Статус администратора нельзя изменить через панель.")
        db.execute("UPDATE users SET is_active=%s WHERE id=%s", (body.is_active, user_id))
        if not body.is_active:
            db.execute("UPDATE refresh_tokens SET revoked_at=now() WHERE user_id=%s AND revoked_at IS NULL",
                       (user_id,))
    return body


@router.post("/users/{user_id}/make-admin/", status_code=204)
def make_admin(user_id: UUID, db: Database):
    with db.transaction():
        user = db.execute("SELECT is_active FROM users WHERE id=%s FOR UPDATE", (user_id,)).fetchone()
        if not user:
            raise not_found("Пользователь не найден.")
        if not user["is_active"]:
            raise ApiError(409, "USER_INACTIVE", "Сначала разблокируйте пользователя.")
        db.execute("UPDATE users SET is_staff=true WHERE id=%s AND NOT is_staff", (user_id,))
    return Response(status_code=204)


@router.get("/builds/")
def builds(db: Database):
    rows = db.execute("SELECT b.*, u.username FROM pc_builds b JOIN users u ON u.id=b.user_id "
                      "ORDER BY b.updated_at DESC, b.id").fetchall()
    return {"items": [dict(serialize(row), username=row["username"]) for row in rows]}


@router.delete("/builds/{build_id}/", status_code=204)
def delete_build(build_id: UUID, db: Database):
    with db.transaction():
        remove_build(db, build_id)
    return Response(status_code=204)


class Category(Form):
    name: str = Field(min_length=1, max_length=120)
    display_order: int = Field(ge=0, le=32767)


@router.patch("/categories/{slug}/")
def edit_category(slug: str, body: Category, db: Database):
    if slug not in TABLES or not db.execute(
        "UPDATE component_categories SET name=%s, display_order=%s WHERE code_slug=%s",
        (body.name, body.display_order, slug)
    ).rowcount:
        raise not_found("Категория не найдена.")
    return body


# Форма редактора и допустимые столбцы SQL используют один список характеристик.
SPECS = {
    "cpu": {"socket": "text", "base_tdp": "number", "supported_memory_type": "text", "power_budget_w": "number"},
    "motherboard": {"socket": "text", "form_factor": "text", "ram_type": "text", "ram_slots_count": "number"},
    "gpu": {"length_mm": "number", "tdp": "number", "recommended_psu_wattage": "number"},
    "ram": {"memory_type": "text", "capacity_gb": "number", "height_mm": "number"},
    "psu": {"wattage": "number", "form_factor": "text", "efficiency_certificate": "text"},
    "case": {"supported_motherboard_formats": "list", "max_gpu_length_mm": "number", "max_cooler_height_mm": "number"},
    "cooler": {"max_tdp_dissipation": "number", "height_mm": "number", "supported_sockets": "list"},
    "ssd": {"storage_gb": "number", "interface": "text", "read_mbps": "number"},
}


@router.get("/summary/")
def summary(db: Database):
    counts = db.execute(
        "SELECT (SELECT count(*) FROM users) AS users, (SELECT count(*) FROM pc_builds) AS builds, "
        "(SELECT count(*) FROM site_banners WHERE active) AS banners"
    ).fetchone()
    counts["components"] = db.execute(sql.SQL("SELECT ") + sql.SQL(" + ").join(
        sql.SQL("(SELECT count(*) FROM {})").format(sql.Identifier(table)) for table in TABLES.values()
    ) + sql.SQL(" AS total")).fetchone()["total"]
    return {"counts": counts, "specs": SPECS}


class Component(Form):
    name: str = Field(min_length=1, max_length=255)
    source_url: str = Field(default="", max_length=1000)
    spec_note: str = Field(default="", max_length=2000)
    price_rub: int | None = Field(default=None, gt=0, le=9999999)
    price_url: str = Field(default="", max_length=1000)
    specs: dict[str, int | str | list[str] | None]

    @field_validator("source_url", "price_url")
    @classmethod
    def check_url(cls, value):
        return https_url(value) if value else ""

    def fields(self, slug):
        if self.specs.keys() != SPECS[slug].keys():
            raise invalid_field("specs", "Проверьте набор характеристик.")
        values = self.model_dump(include={"name", "source_url", "spec_note"})
        for key, kind in SPECS[slug].items():
            value = self.specs[key]
            if kind == "number":
                valid = type(value) is int and 1 <= value <= 32767
                if key == "power_budget_w" and value is None:
                    valid = True
            elif kind == "list":
                valid = isinstance(value, list) and value and all(0 < len(s) <= 80 for s in value)
            else:
                valid = isinstance(value, str) and 0 < len(value) <= 80
            if not valid:
                raise invalid_field(key, "Проверьте значение характеристики.")
            values[key] = value
        return values


def save_component(db, slug, body, identifier=None):
    if slug not in TABLES:
        raise not_found("Категория не найдена.")
    table = sql.Identifier(TABLES[slug])
    values = body.fields(slug)
    with db.transaction():
        if identifier is None:
            identifier = uuid4()
            category = db.execute("SELECT id FROM component_categories WHERE code_slug=%s", (slug,)).fetchone()
            if not category:
                raise not_found("Категория не найдена.")
            values.update(id=identifier, category_id=category["id"])
            query = sql.SQL("INSERT INTO {} ({}) VALUES ({})").format(
                table, sql.SQL(",").join(map(sql.Identifier, values)),
                sql.SQL(",").join(sql.Placeholder() for _ in values))
            db.execute(query, tuple(values.values()))
        else:
            fields = sql.SQL(",").join(sql.SQL("{}=%s").format(sql.Identifier(key)) for key in values)
            query = sql.SQL("UPDATE {} SET {} WHERE id=%s").format(table, fields)
            if not db.execute(query, (*values.values(), identifier)).rowcount:
                raise not_found("Комплектующее не найдено.")
        if body.price_rub is None:
            db.execute("DELETE FROM component_prices WHERE component_id=%s", (identifier,))
        else:
            db.execute(
                "INSERT INTO component_prices (component_id,price_rub,price_url,price_checked_at) "
                "VALUES (%s,%s,%s,current_date) ON CONFLICT (component_id) DO UPDATE SET "
                "price_rub=excluded.price_rub, price_url=excluded.price_url, price_checked_at=current_date "
                "WHERE (component_prices.price_rub,component_prices.price_url) "
                "IS DISTINCT FROM (excluded.price_rub,excluded.price_url)",
                (identifier, body.price_rub, body.price_url))
        return {**get_component(db, slug, identifier), "category": slug}


@router.post("/components/{slug}/", status_code=201)
def create_component(slug: str, body: Component, db: Database):
    return save_component(db, slug, body)


@router.patch("/components/{slug}/{identifier}/")
def edit_component(slug: str, identifier: UUID, body: Component, db: Database):
    return save_component(db, slug, body, identifier)


@router.delete("/components/{slug}/{identifier}/", status_code=204)
def delete_component(slug: str, identifier: UUID, db: Database):
    if slug not in TABLES:
        raise not_found("Категория не найдена.")
    query = sql.SQL("DELETE FROM {} WHERE id=%s").format(sql.Identifier(TABLES[slug]))
    try:
        with db.transaction():
            if not db.execute(query, (identifier,)).rowcount:
                raise not_found("Комплектующее не найдено.")
            db.execute("DELETE FROM component_prices WHERE component_id=%s", (identifier,))
    except ForeignKeyViolation:
        raise ApiError(409, "IN_USE", "Комплектующее используется в сохранённых сборках.") from None
    return Response(status_code=204)
