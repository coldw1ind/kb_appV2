"""Knowledge workspace. The authenticated identity comes exclusively from /login."""
import base64
import binascii
import re
import secrets
import time
from contextlib import contextmanager
from datetime import date
from decimal import Decimal
from pathlib import Path
from threading import Lock
from typing import Literal
from urllib.parse import quote, urlsplit

from fastapi import APIRouter, Header, HTTPException, Response
from psycopg2.extras import RealDictCursor
from pydantic import BaseModel, ConfigDict, Field

from database import get_connection

router = APIRouter(prefix="/kb", tags=["База знаний"])
ADMINS = {"Менеджер", "Управляющий", "Суперпользователь"}
MATERIALS = {"article", "policy", "guide", "document"}
SHARED = MATERIALS | {"project"}
STATUS = Literal["planned", "active", "done"]
_sessions = {}
_lock = Lock()
_ready = False


def issue_session(uid):
    now = time.monotonic()
    key = secrets.token_urlsafe(32)
    with _lock:
        for old, (_, deadline) in list(_sessions.items()):
            if deadline <= now:
                del _sessions[old]
        _sessions[key] = (uid, now + 86400)
    return key


def identity(authorization):
    token = authorization.removeprefix("Bearer ") if authorization.startswith("Bearer ") else ""
    uid, deadline = _sessions.get(token, (None, 0))
    if uid is None or deadline <= time.monotonic():
        raise HTTPException(401, "Сеанс завершён. Войдите заново.")
    return uid


@contextmanager
def session(authorization):
    global _ready
    uid = identity(authorization)
    conn = get_connection()
    try:
        if not _ready:
            with _lock:
                if not _ready:
                    with conn, conn.cursor() as cur:
                        cur.execute("SELECT pg_advisory_xact_lock(607441)")
                        cur.execute(Path(__file__).with_suffix(".sql").read_text(encoding="utf-8-sig"))
                    _ready = True
        with conn, conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT employee_role FROM users WHERE id=%s", (uid,))
            user = cur.fetchone()
            if not user:
                raise HTTPException(401, "Сотрудник не найден")
            yield cur, uid, user["employee_role"] in ADMINS
    finally:
        conn.close()


class Record(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    kind: Literal["activity", "task", "deal", "contact", "project", "article",
                  "policy", "guide", "document", "message", "site", "time"]
    title: str = Field(min_length=1, max_length=180)
    body: str = Field(default="", max_length=100000)
    owner_id: int
    status: STATUS = "planned"
    due_on: date | None = None
    project_id: int | None = None
    material_id: int | None = None
    contact_id: int | None = None
    deal_id: int | None = None
    amount: Decimal | None = Field(default=None, ge=0, lt=10**12, decimal_places=2)
    email: str | None = Field(default=None, max_length=200)
    phone: str | None = Field(default=None, max_length=60)
    url: str | None = Field(default=None, max_length=2000)
    minutes: int | None = Field(default=None, gt=0, le=1440)
    revision: int = 0
    file_name: str | None = Field(default=None, max_length=160)
    file_data: str | None = Field(default=None, max_length=11200000)


class Comment(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)
    body: str = Field(min_length=1, max_length=5000)
    mentions: list[int] = Field(default_factory=list, max_length=50)


class Stage(BaseModel):
    status: STATUS
    revision: int


def visible(row, uid, admin):
    if row["kind"] == "message":
        return uid in (row["created_by"], row["owner_id"])
    if row["kind"] == "time":
        return admin or uid == row["owner_id"]
    return admin or row["kind"] in SHARED or (
        row["kind"] in ("activity", "task") and row["owner_id"] == uid
    )


def current(cur, key, uid, admin, revision=None):
    cur.execute("""SELECT id,kind,owner_id,created_by,revision,archived, title
                   FROM kb_entries WHERE id=%s FOR UPDATE""", (key,))
    row = cur.fetchone()
    if not row or not visible(row, uid, admin) or (row["archived"] and not admin):
        raise HTTPException(404, "Запись не найдена")
    if revision is not None and row["revision"] != revision:
        raise HTTPException(409, "Запись уже изменена. Обновите список.")
    return row


def alert(cur, entry, recipient, uid, kind):
    if uid != recipient:
        cur.execute("""INSERT INTO kb_alerts(entry_id,recipient_id,actor_id,kind)
                       VALUES (%s,%s,%s,%s)""", (entry, recipient, uid, kind))


@router.get("/workspace")
def workspace(authorization: str = Header(default=""), mobile: bool = False):
    with session(authorization) as (cur, uid, admin):
        admin = admin and not mobile
        cur.execute("SELECT id,username,employee_role,bar FROM users ORDER BY username,id")
        people = cur.fetchall()
        for person in people:
            path = Path("uploads") / f"avatar-{person['id']}.jpg"
            if path.is_file():
                person["avatar"] = f"/uploads/{path.name}?v={path.stat().st_mtime_ns}"
        # Exclude private and inaccessible rows before reading their content.
        cur.execute("""SELECT id,kind,title,body,owner_id,created_by,status,revision,
                    created_at,updated_at,due_on,project_id,material_id,contact_id,deal_id,
                    amount,email,phone,url,minutes,file_name,archived
                    FROM kb_entries
                    WHERE (kind <> 'message' OR owner_id=%(uid)s OR created_by=%(uid)s)
                      AND (%(admin)s OR (NOT archived AND (
                          kind = ANY(%(shared)s)
                          OR (kind IN ('task','activity','time') AND owner_id=%(uid)s)
                          OR kind='message')))
                    ORDER BY created_at DESC,id DESC""",
                    {"uid": uid, "admin": admin, "shared": list(SHARED)})
        entries = cur.fetchall()
        ids = [r["id"] for r in entries]
        if not admin:
            for r in entries:
                r["deal_id"] = r["contact_id"] = r["amount"] = r["email"] = r["phone"] = None
        cur.execute("SELECT * FROM kb_comments WHERE entry_id=ANY(%s) ORDER BY id", (ids,))
        comments = cur.fetchall()
        cur.execute("""SELECT * FROM kb_alerts WHERE recipient_id=%s AND entry_id=ANY(%s)
                       ORDER BY seen,id DESC LIMIT 300""", (uid, ids))
        return dict(me=uid, admin=admin, people=people, entries=entries,
                    comments=comments, alerts=cur.fetchall())


def attachment(data):
    if not data.file_data:
        return None
    name = data.file_name or ""
    if (data.kind != "document" or not re.fullmatch(r"[\w .()\-]+\.(pdf|docx|xlsx|pptx|txt|png|jpe?g)", name, re.I)):
        raise HTTPException(400, "Проверьте имя и формат документа")
    try:
        raw = base64.b64decode(data.file_data, validate=True)
    except binascii.Error:
        raise HTTPException(400, "Не удалось прочитать файл")
    if len(raw) > 8 * 1024**2:
        raise HTTPException(413, "Файл больше 8 МБ")
    return raw


def write(data, authorization, key=None):
    with session(authorization) as (cur, uid, admin):
        if not admin and data.kind not in ("message", "time"):
            raise HTTPException(403, "Требуются права руководителя")
        if data.kind == "time" and (not data.minutes or (not admin and data.owner_id != uid)):
            raise HTTPException(400, "Проверьте время и сотрудника")
        if data.kind == "message" and (key or data.owner_id == uid):
            raise HTTPException(400, "Выберите получателя сообщения")
        if data.kind == "site" and not data.url:
            raise HTTPException(400, "Укажите адрес сайта")
        if data.url:
            try:
                url = urlsplit(data.url)
                if url.scheme not in ("http", "https") or not url.hostname:
                    raise ValueError()
            except ValueError:
                raise HTTPException(400, "Нужна ссылка с http:// или https://")
        cur.execute("SELECT id FROM users WHERE id=%s", (data.owner_id,))
        if not cur.fetchone():
            raise HTTPException(400, "Выберите сотрудника")
        old = current(cur, key, uid, admin, data.revision) if key else None
        if old and (old["kind"] != data.kind or old["archived"]):
            raise HTTPException(409, "Нельзя поменять тип или изменить архивную запись")
        for linked, kinds in [(data.project_id, {"project"}), (data.contact_id, {"contact"}),
                              (data.material_id, MATERIALS), (data.deal_id, {"deal"})]:
            if linked is None:
                continue
            cur.execute("SELECT kind,archived FROM kb_entries WHERE id=%s", (linked,))
            link = cur.fetchone()
            if (not link or link["kind"] not in kinds or linked == key
                    or (not admin and not kinds.issubset(SHARED))):
                raise HTTPException(400, "Проверьте связанные записи")
        fields = data.model_dump(exclude={"revision", "file_data", "file_name"})
        blob = attachment(data)
        if blob:
            fields.update(file_data=blob, file_name=data.file_name)
        # Column names only come from the closed Record schema. Values stay parameterized.
        if old:
            pairs = ",".join(f"{name}=%s" for name in fields)
            cur.execute(f"UPDATE kb_entries SET {pairs},revision=revision+1,updated_at=now() WHERE id=%s",
                        [*fields.values(), key])
        else:
            fields["created_by"] = uid
            names = ",".join(fields)
            params = ",".join(["%s"] * len(fields))
            cur.execute(f"INSERT INTO kb_entries ({names}) VALUES ({params}) RETURNING id",
                        list(fields.values()))
            key = cur.fetchone()["id"]
        if (not old or data.owner_id != old["owner_id"]) and data.kind not in {"contact", "deal", "site"}:
            alert(cur, key, data.owner_id, uid, "message" if data.kind == "message" else "assigned")
        return {"id": key}


@router.post("/entries")
def create(data: Record, authorization: str = Header(default="")):
    return write(data, authorization)


@router.put("/entries/{key}")
def update(key: int, data: Record, authorization: str = Header(default="")):
    return write(data, authorization, key)


@router.patch("/entries/{key}/status")
def status(key: int, data: Stage, authorization: str = Header(default="")):
    with session(authorization) as (cur, uid, admin):
        old = current(cur, key, uid, admin, data.revision)
        if old["archived"] or old["kind"] not in ("task", "activity", "deal", "project"):
            raise HTTPException(400, "Статус недоступен")
        if not admin and (old["kind"] not in ("activity", "task") or uid != old["owner_id"]):
            raise HTTPException(403, "Нет доступа")
        cur.execute("UPDATE kb_entries SET status=%s, revision=revision+1,updated_at=now() WHERE id=%s",
                    (data.status, key))
        alert(cur, key, old["created_by"], uid, "status")
        return {"id": key}


@router.post("/entries/{key}/archive")
def archive(key: int, revision: int, authorization: str = Header(default="")):
    with session(authorization) as (cur, uid, admin):
        old = current(cur, key, uid, admin, revision)
        if not admin or old["kind"] == "message":
            raise HTTPException(403, "Нет доступа")
        cur.execute("UPDATE kb_entries SET archived=NOT archived, revision=revision+1 WHERE id=%s", (key,))
        return {"id": key}


@router.post("/entries/{key}/comments")
def comment(key: int, data: Comment, authorization: str = Header(default="")):
    with session(authorization) as (cur, uid, admin):
        old = current(cur, key, uid, admin)
        if old["archived"] or old["kind"] == "message":
            raise HTTPException(400, "Комментарии недоступны")
        tagged = set(data.mentions)
        cur.execute("SELECT id,username,employee_role FROM users WHERE id=ANY(%s)", (list(tagged),))
        people = cur.fetchall()
        if len(people) != len(tagged) or any(
            not re.search(r"@" + re.escape(p["username"]) + r"(?!\w)", data.body) or
            not visible(old, p["id"], p["employee_role"] in ADMINS) for p in people
        ):
            raise HTTPException(400, "Упомянутый сотрудник не имеет доступа к записи")
        cur.execute("""INSERT INTO kb_comments(entry_id,author_id,body,mentions) VALUES (%s,%s,%s,%s)""",
                    (key, uid, data.body, list(tagged)))
        for recipient in tagged | {old["owner_id"], old["created_by"]}:
            alert(cur, key, recipient, uid, "mention" if recipient in tagged else "comment")
        return {"id": key}


@router.post("/seen")
def seen(entry_id: int | None = None, authorization: str = Header(default="")):
    with session(authorization) as (cur, uid, _):
        cur.execute("""UPDATE kb_alerts SET seen=true WHERE recipient_id=%s
                       AND (%s IS NULL OR entry_id=%s)""", (uid, entry_id, entry_id))
    return {"ok": True}


@router.get("/entries/{key}/file")
def download(key: int, authorization: str = Header(default="")):
    with session(authorization) as (cur, uid, admin):
        current(cur, key, uid, admin)
        cur.execute("SELECT file_name,file_data FROM kb_entries WHERE id=%s", (key,))
        row = cur.fetchone()
        if row["file_data"] is None:
            raise HTTPException(404, "Нет файла")
        return Response(bytes(row["file_data"]), media_type="application/octet-stream", headers={
            "Content-Disposition": "attachment; filename*=UTF-8''"+quote(row["file_name"]),
            "Cache-Control":"no-store", "X-Content-Type-Options":"nosniff"})

