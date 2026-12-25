import os
import re
import secrets
from base64 import b64encode
from datetime import UTC, datetime, timedelta
from hashlib import pbkdf2_hmac, sha256
from hmac import compare_digest, digest
from string import ascii_letters, digits
from uuid import UUID, uuid4

import jwt
from fastapi import APIRouter, Request, Response
from fastapi.responses import JSONResponse
from psycopg.errors import UniqueViolation
from pydantic import BaseModel, ConfigDict, Field

from .catalog import Database
from .errors import ApiError, invalid_field

router = APIRouter(prefix="/api/auth")
REFRESH_COOKIE = "pc_refresh"
REFRESH_PATH = "/api/auth/"
ACCESS_SECONDS = 900
LOGIN_WINDOW = timedelta(minutes=15)
PASSWORD_ITERATIONS = 1_000_000
JWT_ISSUER = "pc-architect"
JWT_AUDIENCE = "pc-architect-web"
EMAIL = re.compile(r"[^\s@]+@[^\s@]+\.[^\s@]+")


class Login(BaseModel):
    model_config = ConfigDict(extra="forbid")
    email: str = Field(max_length=254)
    password: str = Field(min_length=1, max_length=128)


class Registration(Login):
    username: str = Field(max_length=40)
    password_confirm: str = Field(max_length=128)


def secret_key():
    return os.environ["APP_SECRET_KEY"]


def secure_cookies(request):
    return request.url.scheme == "https" or os.getenv("SECURE_COOKIES") == "1"


def csrf_signature(nonce):
    return digest(secret_key().encode(), f"csrf:{nonce}".encode(), "sha256").hex()


def valid_csrf_token(token):
    nonce, _, signature = token.partition(".")
    return bool(re.fullmatch(r"[a-zA-Z0-9_-]{43}", nonce)
                and re.fullmatch(r"[a-f0-9]{64}", signature)
                and compare_digest(csrf_signature(nonce), signature))


def csrf_allowed(request):
    origin = request.headers.get("origin")
    expected = f"{request.url.scheme}://{request.headers.get('host')}"
    if origin is not None and origin != expected:
        return False
    cookie = request.cookies.get("csrftoken", "")
    header = request.headers.get("x-csrftoken", "")
    return valid_csrf_token(cookie) and header.isascii() and compare_digest(cookie, header)


@router.get("/csrf/", status_code=204)
def csrf(request: Request):
    response = Response(status_code=204)
    current = request.cookies.get("csrftoken", "")
    if not valid_csrf_token(current):
        nonce = secrets.token_urlsafe(32)
        current = f"{nonce}.{csrf_signature(nonce)}"
    response.set_cookie("csrftoken", current, secure=secure_cookies(request), samesite="strict")
    return response


def password_digest(password, salt, iterations):
    value = pbkdf2_hmac("sha256", password.encode(), salt.encode(), iterations)
    return b64encode(value).decode("ascii")


def password_hash(password):
    salt = "".join(secrets.choice(ascii_letters + digits) for _ in range(22))
    digest_value = password_digest(password, salt, PASSWORD_ITERATIONS)
    return f"pbkdf2_sha256${PASSWORD_ITERATIONS}${salt}${digest_value}"


def check_password(password, encoded):
    try:
        algorithm, iterations, salt, expected = encoded.split("$")
        rounds = int(iterations)
        if algorithm == "pbkdf2_sha256" and rounds > 0 and expected.isascii():
            return compare_digest(expected, password_digest(password, salt, rounds))
    except ValueError:
        pass
    password_digest(password, "pc-architect-dummy-salt", PASSWORD_ITERATIONS)
    return False


def user_data(user):
    return {"id": str(user["id"]), "username": user["username"],
            "email": user["email"], "is_staff": user["is_staff"]}


def jwt_key():
    # Django's salted_hmac used the salt + secret hash as its HMAC key.
    key = sha256(f"pc-architect-access-v1{secret_key()}".encode()).digest()
    return digest(key, b"access", "sha256").hex()


def unauthenticated():
    return ApiError(401, "UNAUTHENTICATED", "Войдите в учётную запись.")


def access_claims(request):
    scheme, _, encoded = request.headers.get("authorization", "").partition(" ")
    if scheme.lower() != "bearer" or not encoded:
        raise unauthenticated()
    try:
        claims = jwt.decode(encoded, jwt_key(), algorithms=["HS256"], issuer=JWT_ISSUER, audience=JWT_AUDIENCE,
                            options={"require": ["sub", "sid", "jti", "token_type", "iat", "nbf", "exp", "iss", "aud"]})
        if claims["token_type"] == "access":
            return UUID(claims["sub"]), UUID(claims["sid"])
    except (jwt.InvalidTokenError, ValueError, TypeError):
        pass
    raise unauthenticated()


def current_user(request, db):
    user_id, family = access_claims(request)
    user = db.execute(
        "SELECT id, username, email, is_staff FROM users u WHERE u.id = %s AND u.is_active "
        "AND EXISTS (SELECT 1 FROM refresh_tokens t WHERE t.user_id = u.id AND t.family_id = %s "
        "AND t.used_at IS NULL AND t.revoked_at IS NULL AND t.expires_at > now())",
        (user_id, family),
    ).fetchone()
    if user is None:
        raise unauthenticated()
    return user


def hash_token(token):
    return sha256(token.encode()).hexdigest()


def lookup_refresh(db, request):
    raw = request.cookies.get(REFRESH_COOKIE, "")
    if not re.fullmatch(r"[a-zA-Z0-9_-]{43}", raw):
        return None
    return db.execute("SELECT id, user_id FROM refresh_tokens WHERE token_hash = %s",
                      (hash_token(raw),)).fetchone()


def lock_users(db, ids):
    return db.execute("SELECT * FROM users WHERE id = ANY(%s) ORDER BY id FOR UPDATE", (ids,)).fetchall()


def refresh_row(db, reference):
    if reference is not None:
        return db.execute("SELECT * FROM refresh_tokens WHERE id = %s FOR UPDATE",
                          (reference["id"],)).fetchone()
    return None


def revoke_family(db, family):
    db.execute("UPDATE refresh_tokens SET revoked_at = now() WHERE family_id = %s AND revoked_at IS NULL", (family,))


def issue_tokens(db, request, user, family, expires_at, now):
    refresh = secrets.token_urlsafe(32)
    db.execute(
        "INSERT INTO refresh_tokens (id,user_id,family_id,token_hash,created_at,expires_at) VALUES (%s,%s,%s,%s,%s,%s)",
        (uuid4(), user["id"], family, hash_token(refresh), now, expires_at),
    )
    access = jwt.encode({
        "sub": str(user["id"]), "sid": str(family), "jti": str(uuid4()), "token_type": "access",
        "iat": now, "nbf": now, "exp": now + timedelta(seconds=ACCESS_SECONDS),
        "iss": JWT_ISSUER, "aud": JWT_AUDIENCE,
    }, jwt_key(), algorithm="HS256")
    response = JSONResponse({"access_token": access, "token_type": "Bearer", "expires_in": ACCESS_SECONDS,
                             "user": user_data(user)})
    response.set_cookie(REFRESH_COOKIE, refresh, max_age=int((expires_at - now).total_seconds()),
                        path=REFRESH_PATH, httponly=True, secure=secure_cookies(request), samesite="strict")
    return response


def clear_refresh(response, request):
    response.delete_cookie(REFRESH_COOKIE, path=REFRESH_PATH, httponly=True,
                           secure=secure_cookies(request), samesite="strict")
    return response


@router.post("/register/", status_code=201)
def register(body: Registration, db: Database):
    username = body.username.strip().lower()
    email = body.email.strip().lower()
    if not re.fullmatch(r"[a-z0-9_]{3,40}", username):
        raise invalid_field("username", "Допустимы 3–40 латинских букв, цифр и знаков подчёркивания.")
    if not EMAIL.fullmatch(email):
        raise invalid_field("email", "Введите корректный email.")
    if len(body.password) < 12:
        raise invalid_field("password", "Пароль должен содержать не менее 12 символов.")
    if body.password != body.password_confirm:
        raise invalid_field("password_confirm", "Пароли не совпадают.")
    existing = db.execute(
        "SELECT username, email FROM users WHERE lower(username) = %s OR lower(email) = %s",
        (username, email),
    ).fetchall()
    if existing:
        fields = {}
        if any(row["username"].lower() == username for row in existing):
            fields["username"] = ["Это имя уже занято."]
        if any(row["email"].lower() == email for row in existing):
            fields["email"] = ["Этот email уже зарегистрирован."]
        raise ApiError(409, "IDENTITY_EXISTS", "Имя пользователя или email уже заняты.", errors=fields)
    try:
        user = db.execute(
            "INSERT INTO users (id,username,email,password,first_name,last_name,is_staff,is_active,is_superuser,date_joined) "
            "VALUES (%s,%s,%s,%s,'','',false,true,false,now()) RETURNING id,username,email,is_staff",
            (uuid4(), username, email, password_hash(body.password)),
        ).fetchone()
    except UniqueViolation:
        raise ApiError(409, "IDENTITY_EXISTS", "Имя пользователя или email уже заняты.") from None
    return {"user": user_data(user)}


@router.post("/login/")
def login(request: Request, body: Login, db: Database):
    email = body.email.strip().lower()
    client_ip = request.client.host if request.client else "unknown"
    limits = {hash_token(f"account:{email}"): 5, hash_token(f"ip:{client_ip}"): 20}
    with db.transaction():
        now = datetime.now(UTC)
        for key in sorted(limits):
            bucket = db.execute(
                "INSERT INTO login_throttle (key,failures,window_started) VALUES (%s,0,%s) "
                "ON CONFLICT (key) DO UPDATE SET "
                "failures = CASE WHEN login_throttle.window_started <= %s THEN 0 ELSE login_throttle.failures END, "
                "window_started = CASE WHEN login_throttle.window_started <= %s THEN excluded.window_started "
                "ELSE login_throttle.window_started END RETURNING failures",
                (key, now, now - LOGIN_WINDOW, now - LOGIN_WINDOW),
            ).fetchone()
            if bucket["failures"] >= limits[key]:
                raise ApiError(429, "TOO_MANY_ATTEMPTS", "Слишком много попыток входа.", headers={"Retry-After": "900"})
        user = db.execute("SELECT id, password, is_active FROM users WHERE lower(email) = %s", (email,)).fetchone()
        valid = check_password(body.password, user["password"] if user else "")
        if user and valid and user["is_active"]:
            old_ref = lookup_refresh(db, request)
            ids = [user["id"], old_ref["user_id"]] if old_ref else [user["id"]]
            locked = next((row for row in lock_users(db, ids) if row["id"] == user["id"]), None)
            if locked and locked["is_active"] and locked["password"] == user["password"]:
                old = refresh_row(db, old_ref)
                if old:
                    revoke_family(db, old["family_id"])
                return issue_tokens(db, request, locked, uuid4(), now + timedelta(days=30), now)
        db.execute("UPDATE login_throttle SET failures = failures + 1 WHERE key = ANY(%s)", (list(limits),))
    raise ApiError(401, "INVALID_CREDENTIALS", "Неверный email или пароль.")


@router.post("/refresh/")
def refresh(request: Request, db: Database):
    with db.transaction():
        reference = lookup_refresh(db, request)
        if reference:
            users = lock_users(db, [reference["user_id"]])
            old = refresh_row(db, reference)
            now = datetime.now(UTC)
            if old and users:
                if users[0]["is_active"] and old["expires_at"] > now and not (old["revoked_at"] or old["used_at"]):
                    db.execute("UPDATE refresh_tokens SET used_at = %s WHERE id = %s", (now, old["id"]))
                    return issue_tokens(db, request, users[0], old["family_id"], old["expires_at"], now)
                revoke_family(db, old["family_id"])
    error = unauthenticated()
    return clear_refresh(JSONResponse(error.payload, status_code=error.status), request)


@router.post("/logout/", status_code=204)
def logout(request: Request, db: Database):
    with db.transaction():
        reference = lookup_refresh(db, request)
        if reference:
            lock_users(db, [reference["user_id"]])
            old = refresh_row(db, reference)
            if old:
                revoke_family(db, old["family_id"])
        elif request.headers.get("authorization"):
            try:
                user_id, family = access_claims(request)
            except ApiError:
                pass
            else:
                lock_users(db, [user_id])
                revoke_family(db, family)
    return clear_refresh(Response(status_code=204), request)


@router.get("/me/")
def me(request: Request, db: Database):
    return user_data(current_user(request, db))
