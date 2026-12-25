from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Query, Request, Response
from psycopg import sql
from pydantic import Field, field_validator

from .auth import current_user
from .catalog import Database, SLOT_FIELDS, Selection, selected_components
from .errors import not_found

router = APIRouter(prefix="/api/builds")
SELECTION_FIELDS = (*SLOT_FIELDS, "ram_count")


class BuildPatch(Selection):
    title: str = Field(default="Моя сборка ПК", min_length=1, max_length=120)
    description: str = Field(default="", max_length=2000)

    @field_validator("title", mode="before")
    @classmethod
    def strip_title(cls, value):
        return value.strip() if isinstance(value, str) else value


class BuildCreate(BuildPatch):
    title: str = Field(min_length=1, max_length=120)


def serialize(row):
    return {
        **{field: row[field] for field in ("id", "title", "description", "created_at", "updated_at")},
        "selection": {field: row[field] for field in SELECTION_FIELDS},
    }


def owned_build(db, build_id, user_id, *, lock=False):
    try:
        identifier = UUID(build_id)
    except ValueError:
        raise not_found("Сборка не найдена.") from None
    query = "SELECT * FROM pc_builds WHERE id = %s AND user_id = %s"
    if lock:
        query += " FOR UPDATE"
    row = db.execute(query, (identifier, user_id)).fetchone()
    if row is None:
        raise not_found("Сборка не найдена.")
    return row


@router.get("/")
def list_builds(
    request: Request,
    db: Database,
    page: Annotated[int, Query(ge=1, le=2_147_483_647)] = 1,
    page_size: Annotated[int, Query(ge=1, le=100)] = 20,
):
    user = current_user(request, db)
    rows = db.execute(
        "SELECT * FROM pc_builds WHERE user_id = %s ORDER BY updated_at DESC,id LIMIT %s OFFSET %s",
        (user["id"], page_size, (page - 1) * page_size),
    ).fetchall()
    total = db.execute("SELECT count(*) AS total FROM pc_builds WHERE user_id = %s",
                       (user["id"],)).fetchone()["total"]
    return {"items": [serialize(row) for row in rows], "total": total, "page": page, "page_size": page_size}


@router.post("/", status_code=201)
def create_build(request: Request, body: BuildCreate, db: Database):
    user = current_user(request, db)
    values = body.model_dump()
    with db.transaction():
        selected_components(db, values)
        values.update(id=uuid4(), user_id=user["id"], share_slug=str(uuid4()), is_public=False,
                      is_compatible=False)
        query = sql.SQL(
            "INSERT INTO pc_builds ({},created_at,updated_at) VALUES ({},now(),now()) RETURNING *"
        ).format(sql.SQL(",").join(map(sql.Identifier, values)),
                 sql.SQL(",").join(sql.Placeholder() for _ in values))
        return serialize(db.execute(query, tuple(values.values())).fetchone())


@router.get("/{build_id}/")
def read_build(request: Request, build_id: str, db: Database):
    return serialize(owned_build(db, build_id, current_user(request, db)["id"]))


@router.patch("/{build_id}/")
def update_build(request: Request, build_id: str, body: BuildPatch, db: Database):
    user = current_user(request, db)
    changes = body.model_dump(exclude_unset=True)
    with db.transaction():
        row = owned_build(db, build_id, user["id"], lock=True)
        if not changes:
            return serialize(row)
        if any(field in changes for field in SELECTION_FIELDS):
            selected_components(db, {field: changes.get(field, row[field]) for field in SELECTION_FIELDS})
            changes.update(is_compatible=False, total_tdp=None)
        assignments = sql.SQL(",").join(sql.SQL("{} = %s").format(sql.Identifier(field)) for field in changes)
        query = sql.SQL("UPDATE pc_builds SET {},updated_at = now() WHERE id = %s RETURNING *").format(assignments)
        return serialize(db.execute(query, (*changes.values(), row["id"])).fetchone())


@router.delete("/{build_id}/", status_code=204)
def delete_build(request: Request, build_id: str, db: Database):
    user = current_user(request, db)
    with db.transaction():
        row = owned_build(db, build_id, user["id"], lock=True)
        remove_build(db, row["id"])
    return Response(status_code=204)


def remove_build(db, build_id):
    if db.execute("SELECT to_regclass('build_comments') AS comments").fetchone()["comments"] is not None:
        db.execute("DELETE FROM build_comments WHERE build_id = %s", (build_id,))
    if not db.execute("DELETE FROM pc_builds WHERE id = %s", (build_id,)).rowcount:
        raise not_found("Сборка не найдена.")
