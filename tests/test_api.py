import os
import unittest
from hashlib import pbkdf2_hmac
from base64 import b64encode
from pathlib import Path
from uuid import uuid4

import psycopg
from fastapi.testclient import TestClient
from psycopg import sql
from psycopg.conninfo import make_conninfo

from app.main import app

ROOT = Path(__file__).resolve().parents[1]
PASSWORD = "Demo-PC-2026!"


@unittest.skipUnless(os.getenv("TEST_DATABASE_URL"), "Укажите TEST_DATABASE_URL для тестов PostgreSQL.")
class ApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        test_url = os.environ["TEST_DATABASE_URL"]
        schema = "pc_test_" + uuid4().hex
        admin = psycopg.connect(test_url, autocommit=True)
        cls.addClassCleanup(admin.close)
        admin.execute(sql.SQL("CREATE SCHEMA {}").format(sql.Identifier(schema)))
        cls.addClassCleanup(admin.execute, sql.SQL("DROP SCHEMA {} CASCADE").format(sql.Identifier(schema)))
        cls.dsn = make_conninfo(test_url, options=f"-c search_path={schema}")
        old_env = {key: os.environ.get(key) for key in ("DATABASE_URL", "APP_SECRET_KEY")}
        cls.addClassCleanup(cls.restore_env, old_env)
        os.environ.update(DATABASE_URL=cls.dsn, APP_SECRET_KEY="test-config-for-pc-architect-only")
        with psycopg.connect(cls.dsn, autocommit=True) as db:
            for file in sorted((ROOT / "sql").glob("*.sql")):
                db.execute(file.read_text(encoding="utf-8"))
            # Existing Django databases can have comments, which use an ORM cascade.
            db.execute("CREATE TABLE build_comments (build_id uuid REFERENCES pc_builds, content text)")

    @staticmethod
    def restore_env(values):
        for key, value in values.items():
            if value is None:
                os.environ.pop(key, None)
            else:
                os.environ[key] = value

    def setUp(self):
        self.client = TestClient(app)
        self.client.__enter__()
        self.addCleanup(self.client.__exit__, None, None, None)

    def send(self, method, path, body=None, *, client=None, token=None):
        client = client or self.client
        if not client.cookies.get("csrftoken"):
            self.assertEqual(client.get("/api/auth/csrf/").status_code, 204)
        headers = {"X-CSRFToken": client.cookies.get("csrftoken")}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        return client.request(method, path, json=body, headers=headers)

    def account(self, client=None):
        suffix = uuid4().hex[:8]
        email = f"test_{suffix}@example.test"
        register = {"username": f"test_{suffix}", "email": email, "password": PASSWORD,
                    "password_confirm": PASSWORD}
        self.assertEqual(self.send("POST", "/api/auth/register/", register, client=client).status_code, 201)
        duplicate = self.send("POST", "/api/auth/register/", register, client=client)
        self.assertEqual(duplicate.status_code, 409)
        self.assertIn("email", duplicate.json()["errors"])
        login = self.send("POST", "/api/auth/login/", {"email": email, "password": PASSWORD}, client=client)
        self.assertEqual(login.status_code, 200, login.text)
        return login

    def make_staff(self, user_id):
        with psycopg.connect(self.dsn) as db:
            db.execute("UPDATE users SET is_staff = true WHERE id = %s", (user_id,))

    def test_admin_banners(self):
        path = "/api/admin/banners/"
        self.assertEqual(self.client.get(path).status_code, 401)
        login = self.account().json()
        token = login["access_token"]
        png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
        draft = dict(title="Тест", subtitle="Текст", image="data:image/png;base64," + png,
                     target_url="https://example.test/", active=False)
        for endpoint in ("banners", "users", "builds", "summary"):
            self.assertEqual(self.send("GET", f"/api/admin/{endpoint}/", token=token).status_code, 403)
        self.assertEqual(self.send("POST", path, draft, token=token).status_code, 403)
        self.make_staff(login["user"]["id"])
        self.assertEqual(self.client.post(path, json=draft, headers={"Authorization": f"Bearer {token}"}).status_code, 403)
        for invalid in ({"target_url": "javascript:alert(1)"}, {"target_url": "#/catalog?category=cpu"},
                        {"image": "gpu"}, {"image": "data:image/svg+xml;base64," + png},
                        {"image": "data:image/png;base64,ZmFrZQ=="}, {"title": " "}):
            self.assertEqual(self.send("POST", path, draft | invalid, token=token).status_code, 422)
        new = self.send("POST", path, draft, token=token)
        self.assertEqual(new.status_code, 201, new.text)
        detail = path + new.json()["id"] + "/"
        public = "/api/banners/"
        image_path = public + new.json()["id"] + "/image/"
        self.assertEqual(self.client.get(image_path).status_code, 404)
        self.assertEqual(len(self.client.get(public).json()["items"]), 2)
        self.assertEqual(len(self.send("GET", path, token=token).json()["items"]), 3)
        self.assertEqual(self.send("PATCH", detail, draft | {"active": True}, token=token).status_code, 200)
        published = self.client.get(public).json()["items"][0]
        self.assertEqual(published["title"], "Тест")
        self.assertEqual(published["image"], image_path)
        photo = self.client.get(image_path)
        self.assertEqual(photo.headers["content-type"], "image/png")
        self.assertEqual(b64encode(photo.content).decode(), png)
        self.assertEqual(self.send("PATCH", detail, draft | {"image": "", "active": True}, token=token).status_code, 200)
        self.assertEqual(self.client.get(image_path).status_code, 404)
        self.assertEqual(self.send("DELETE", detail, token=token).status_code, 204)
        self.assertEqual(len(self.client.get(public).json()["items"]), 2)

    def test_admin_catalog_and_moderation(self):
        login = self.account().json()
        token = login["access_token"]
        self.make_staff(login["user"]["id"])
        summary = self.send("GET", "/api/admin/summary/", token=token).json()
        self.assertEqual(summary["counts"]["components"], 87)
        for slug, fields in summary["specs"].items():
            path = f"/api/admin/components/{slug}/"
            sample = self.client.get(f"/api/components/?category={slug}").json()["items"][0]
            body = dict(name="Test", price_rub=100, specs={key: sample[key] for key in fields})
            created = self.send("POST", path, body, token=token)
            self.assertEqual(created.status_code, 201, created.text)
            identifier = created.json()["id"]
            detail = path + identifier + "/"
            self.assertEqual(self.send("PATCH", detail, body | {"price_rub": 200}, token=token).json()["price_rub"], 200)
            if slug == "ssd":
                ssd_id, ssd_path = identifier, detail
            else:
                self.assertEqual(self.send("DELETE", detail, token=token).status_code, 204)
        users = "/api/admin/users/"
        own = users + login["user"]["id"] + "/"
        self.assertEqual(self.send("PATCH", own, {"is_active": False}, token=token).status_code, 403)
        with TestClient(app) as other:
            user = self.account(other).json()
            target = users + user["user"]["id"] + "/"
            build = self.send("POST", "/api/builds/", {"title": "SSD", "ssd_id": ssd_id},
                              client=other, token=user["access_token"]).json()
            self.assertEqual(self.send("DELETE", ssd_path, token=token).status_code, 409)
            for active in (False, True):
                self.assertEqual(self.send("PATCH", target, {"is_active": active}, token=token).status_code, 200)
                self.assertEqual(self.send("GET", "/api/auth/me/", client=other, token=user["access_token"]).status_code, 401)
            self.assertEqual(self.send("POST", "/api/auth/refresh/", {}, client=other).status_code, 401)
            self.assertEqual(self.send("DELETE", "/api/admin/builds/" + build["id"] + "/", token=token).status_code, 204)
        self.assertEqual(self.send("DELETE", ssd_path, token=token).status_code, 204)

    def test_admin_can_grant_staff_to_active_user(self):
        admin = self.account().json()
        admin_token = admin["access_token"]
        self.make_staff(admin["user"]["id"])
        with TestClient(app) as other:
            member = self.account(other).json()
            member_token = member["access_token"]
            user_path = f"/api/admin/users/{member['user']['id']}/"
            grant = user_path + "make-admin/"

            self.assertEqual(self.send("POST", grant).status_code, 401)
            self.assertEqual(self.send("POST", grant, client=other, token=member_token).json()["code"], "STAFF_ONLY")
            missing_csrf = self.client.post(grant, headers={"Authorization": f"Bearer {admin_token}"})
            self.assertEqual(missing_csrf.json()["code"], "CSRF_FAILED")
            absent = self.send("POST", f"/api/admin/users/{uuid4()}/make-admin/", token=admin_token)
            self.assertEqual(absent.status_code, 404)

            self.assertEqual(self.send("PATCH", user_path, {"is_active": False}, token=admin_token).status_code, 200)
            blocked = self.send("POST", grant, token=admin_token)
            self.assertEqual(blocked.status_code, 409)
            self.assertEqual(blocked.json()["code"], "USER_INACTIVE")
            self.assertEqual(self.send("PATCH", user_path, {"is_active": True}, token=admin_token).status_code, 200)

            self.assertEqual(self.send("POST", grant, token=admin_token).status_code, 204)
            self.assertEqual(self.send("POST", grant, token=admin_token).status_code, 204)
            self.assertEqual(self.send("PATCH", user_path, {"is_active": False}, token=admin_token).status_code, 403)
            login = self.send("POST", "/api/auth/login/", {
                "email": member["user"]["email"], "password": PASSWORD,
            }, client=other)
            self.assertEqual(login.status_code, 200)
            self.assertTrue(login.json()["user"]["is_staff"])
            access = login.json()["access_token"]
            self.assertEqual(self.send("GET", "/api/admin/users/", client=other, token=access).status_code, 200)

    def test_guest_catalog_and_compatibility(self):
        self.assertEqual(self.client.get("/api/health/").status_code, 200)
        categories = self.client.get("/api/categories/").json()["items"]
        self.assertEqual(len(categories), 8)
        search = self.client.get("/api/components/", params={"category": "cpu", "q": "7600"}).json()
        cpu_id = search["items"][0]["id"]
        self.assertEqual(search["total"], 1)
        self.assertEqual(self.client.get(f"/api/components/{cpu_id}/").json()["category"], "cpu")
        path = "/api/compatibility/check/"
        self.assertEqual(self.client.post(path, json={}).json()["code"], "CSRF_FAILED")
        partial = self.send("POST", path, {"cpu_id": cpu_id})
        self.assertEqual(partial.json()["status"], "incomplete")
        wrong_category = self.send("POST", path, {"gpu_id": cpu_id})
        self.assertEqual(wrong_category.status_code, 422)
        self.assertEqual(wrong_category.json()["code"], "INVALID_COMPONENT")
        self.assertEqual(self.send("POST", path, {"ram_count": True}).status_code, 422)
        different_origin = self.client.post(path, json={}, headers={
            "X-CSRFToken": self.client.cookies["csrftoken"], "Origin": "http://different.example",
        })
        self.assertEqual(different_origin.status_code, 403)
        items = self.client.get("/api/components/", params={"page_size": 100}).json()["items"]
        names = {
            "cpu": "7800X3D", "motherboard": "B650E", "gpu": "4070 Ti", "ram": "DDR5 16",
            "psu": "GX-750", "case": "Meshify", "cooler": "AK400", "ssd": "NV3 1TB",
        }
        selection = {f"{slot}_id": next(x["id"] for x in items if x["category"] == slot and name in x["name"])
                     for slot, name in names.items()}
        selection["ram_count"] = 2
        complete = self.send("POST", path, selection).json()
        self.assertEqual(complete["status"], "compatible", complete)
        self.assertEqual(complete["total_tdp"], 405)
        self.assertEqual(complete["estimated_wattage"], 518)
        self.assertEqual(complete["load_percent"], 69.1)
        self.assertEqual(complete["peak_allowance"], 130)
        self.assertEqual(complete["required_psu_wattage"], 700)
        self.assertTrue(all(x["price_rub"] > 0 and x["price_url"].startswith("https://") for x in items))
        self.assertTrue(any("RTX 3080" in x["name"] for x in items))
        high = dict(selection, gpu_id=next(x["id"] for x in items if "RTX 5090" in x["name"]))
        peak = self.send("POST", path, high).json()
        self.assertEqual(peak["estimated_wattage"], 808)
        self.assertEqual(peak["required_psu_wattage"], 1010)
        self.assertIn("PSU_POWER_INSUFFICIENT", [x["code"] for x in peak["issues"]])
        selection["cpu_id"] = next(x["id"] for x in items if "Ryzen 5 5600" in x["name"])
        conflict = self.send("POST", path, selection).json()
        self.assertEqual(conflict["status"], "incompatible")
        self.assertIn("CPU_SOCKET_MISMATCH", [issue["code"] for issue in conflict["issues"]])

    def test_refresh_rotation_and_logout(self):
        login = self.account()
        self.assertIn("HttpOnly", login.headers["set-cookie"])
        self.assertIn("Path=/api/auth/", login.headers["set-cookie"])
        self.assertEqual(login.headers["cache-control"], "no-store")
        before = self.client.cookies["pc_refresh"]
        refreshed = self.send("POST", "/api/auth/refresh/", {})
        self.assertEqual(refreshed.status_code, 200, refreshed.text)
        self.assertNotEqual(before, self.client.cookies["pc_refresh"])
        token = refreshed.json()["access_token"]
        self.assertEqual(self.send("GET", "/api/auth/me/", token=token).status_code, 200)
        logout = self.send("POST", "/api/auth/logout/", {}, token=token)
        self.assertEqual(logout.status_code, 204)
        self.assertIsNone(self.client.cookies.get("pc_refresh"))
        self.assertEqual(self.send("GET", "/api/builds/", token=token).status_code, 401)

    def test_existing_password_and_private_builds(self):
        identifier = uuid4()
        email = f"{identifier.hex}@example.test"
        # Standard Django pbkdf2_sha256 string with its original per-row salt and iterations.
        salt = "legacyDjangoSalt"
        value = b64encode(pbkdf2_hmac("sha256", PASSWORD.encode(), salt.encode(), 60_000)).decode()
        with psycopg.connect(self.dsn) as db:
            db.execute(
                "INSERT INTO users VALUES (%s,%s,%s,%s,'','',false,true,false,now(),NULL)",
                (identifier, identifier.hex, email, f"pbkdf2_sha256$60000${salt}${value}"),
            )
        login = self.send("POST", "/api/auth/login/", {"email": email, "password": PASSWORD})
        self.assertEqual(login.json()["user"]["id"], str(identifier))
        token = login.json()["access_token"]
        cpu_id = self.client.get("/api/components/?category=cpu").json()["items"][0]["id"]
        ssd_id = self.client.get("/api/components/?category=ssd").json()["items"][0]["id"]
        created = self.send("POST", "/api/builds/", {
            "title": "Сборка", "cpu_id": cpu_id, "ssd_id": ssd_id
        }, token=token)
        self.assertEqual(created.status_code, 201, created.text)
        build_id = created.json()["id"]
        path = f"/api/builds/{build_id}/"
        with psycopg.connect(self.dsn) as db:
            db.execute("INSERT INTO build_comments VALUES (%s,'Существующий комментарий')", (build_id,))
        patched = self.send("PATCH", path, {"title": "Новое название"}, token=token)
        self.assertEqual(patched.json()["selection"]["cpu_id"], cpu_id)
        self.assertEqual(patched.json()["selection"]["ssd_id"], ssd_id)
        with TestClient(app) as other:
            other_token = self.account(other).json()["access_token"]
            self.assertEqual(self.send("GET", path, client=other, token=other_token).status_code, 404)
            self.assertEqual(self.send("DELETE", path, client=other, token=other_token).status_code, 404)
        self.assertEqual(self.send("DELETE", path, token=token).status_code, 204)
        self.assertEqual(self.send("GET", "/api/builds/", token=token).json()["total"], 0)
