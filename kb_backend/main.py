import hashlib
from typing import Literal
from psycopg2.extras import RealDictCursor
import io
import secrets
import time
from pathlib import Path
from fastapi import Header
from PIL import Image, ImageOps

# pyright: reportMissingImports=false
from fastapi import FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
import os, base64, uuid
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
from database import get_connection
import knowledge
from datetime import date, timedelta

app = FastAPI(title="App API")
app.include_router(knowledge.router)

os.makedirs("uploads", exist_ok=True)
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

BARS = [
    "Дачный пр., 17к2",
    "Клочков пер., 6",
    "Коломяжский пр., 15к2",
    "пл. Стачек, 7",
    "ул. Марата, 7",
    "Владимирский пр., 17",
    "ул. Садовая, 35",
    "ул. Садовая, 41",
    "пр. Просвещения, 25",
    "Средний пр. В.О., 28",
    "пр. Чернышевского, 11",
    "ул. Бухарестская, 74",
    "2-я Красноармейская, 9/3",
    "Невский пр., 8",
    "пр. Науки, 23к2",
    "Гаккелевская ул., 34",
]


class UsersData(BaseModel):
    username: str
    email: EmailStr
    password: str
    employee_role: str
    bar: str


class LoginData(BaseModel):
    email: EmailStr | Literal["admin"]
    password: str


class AchievementData(BaseModel):
    user_id: int
    type: str
    value: float


@app.get("/")
def root():
    return {"message": "API is working"}


@app.get("/bars")
def get_bars():
    return BARS


REGISTRARS = {"Менеджер", "Управляющий", "Суперпользователь"}
_registration_grants = {}


def _registration_token(uid):
    now = time.monotonic()
    for key, (_, deadline) in list(_registration_grants.items()):
        if deadline <= now:
            _registration_grants.pop(key, None)
    token = secrets.token_urlsafe(32)
    _registration_grants[token] = (uid, now + 28800)
    return token


@app.post("/register")
def register_user(data: UsersData, authorization: str = Header(default="")):
    token = authorization.removeprefix("Bearer ") if authorization.startswith("Bearer ") else ""
    uid, deadline = _registration_grants.get(token, (None, 0))
    if uid is None or deadline <= time.monotonic():
        raise HTTPException(401, "Войдите в панель заново")
    if data.employee_role not in {"Бармен", "Официант", "Менеджер", "Управляющий"}:
        raise HTTPException(400, "Недоступная роль")
    if data.bar not in BARS:
        raise HTTPException(status_code=400, detail="Неизвестный бар")

    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("SELECT employee_role FROM users WHERE id = %s FOR SHARE", (uid,))
        actor = cur.fetchone()
        role = actor.get("employee_role") if isinstance(actor, dict) else actor[0] if actor else None
        if role not in REGISTRARS:
            _registration_grants.pop(token, None)
            raise HTTPException(403, "Недостаточно прав")
        cur.execute(
            """
            INSERT INTO users (username, email, password_hash, employee_role, bar)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (data.username, data.email, data.password, data.employee_role, data.bar),
        )
        conn.commit()
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(500, "Не удалось создать сотрудника") from exc
    finally:
        cur.close()
        conn.close()

    return {"message": "User registered successfully"}


@app.post("/login")
def login_user(data: LoginData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT id, username, email, password_hash, employee_role, bar
            FROM users
            WHERE email = %s
            """,
            (str(data.email).lower(),),
        )
        user = cur.fetchone()
        if user is None:
            raise HTTPException(status_code=401, detail="Invalid Credentials")

        if isinstance(user, dict):
            stored = user["password_hash"]
            payload = {
                "id": user["id"],
                "username": user["username"],
                "email": user["email"],
                "employee_role": user["employee_role"],
                "bar": user.get("bar"),
            }
        else:
            stored = user[3]
            payload = {
                "id": user[0],
                "username": user[1],
                "email": user[2],
                "employee_role": user[4],
                "bar": user[5] if len(user) > 5 else None,
            }

        if payload["employee_role"] == "Суперпользователь" or data.email == "admin":
            if (os.getenv("KB_LOCAL_ADMIN") != "1" or data.email != "admin"
                    or payload["employee_role"] != "Суперпользователь"
                    or not stored.startswith("pbkdf2_sha256$")):
                raise HTTPException(401, "Invalid Credentials")
            _, salt, digest = stored.split("$")
            actual = hashlib.pbkdf2_hmac("sha256", data.password.encode(), bytes.fromhex(salt), 600000)
            if not secrets.compare_digest(actual.hex(), digest):
                raise HTTPException(401, "Invalid Credentials")
        elif stored != data.password:
            raise HTTPException(status_code=401, detail="Invalid Credentials")

        return {
            "message": "Вход выполнен",
            "registration_token": _registration_token(payload["id"]) if payload["employee_role"] in REGISTRARS else None,
            "user": {**payload, "kb_token": knowledge.issue_session(payload["id"]), "photo_token": _photo_token(payload["id"])},
        }
    finally:
        cur.close()
        conn.close()


@app.get("/employees")
def get_employees():
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT id, username, email, employee_role, bar
            FROM users
            ORDER BY id
            """
        )
        rows = cur.fetchall()
        employees = []
        for row in rows:
            if isinstance(row, dict):
                employees.append(row)
            else:
                employees.append({
                    "id": row[0],
                    "username": row[1],
                    "email": row[2],
                    "employee_role": row[3],
                    "bar": row[4] if len(row) > 4 else None,
                })
        for employee in employees:
            image = Path("uploads") / f"avatar-{employee['id']}.jpg"
            if image.is_file():
                employee["avatar"] = f"/uploads/{image.name}?v={image.stat().st_mtime_ns}"
        return {"employees": employees}
    finally:
        cur.close()
        conn.close()


@app.get("/shifts")
def get_shifts():
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT s.id, s.shift_date, s.start_time, s.end_time, s.role, u.username, s.user_id
            FROM shifts s
            JOIN users u ON u.id = s.user_id
            ORDER BY s.shift_date, s.start_time
            """
        )
        rows = cur.fetchall()
        shifts = []
        for row in rows:
            if isinstance(row, dict):
                d = row["shift_date"]
                shifts.append({
                    "id": row["id"],
                    "user_id": row["user_id"],
                    "date": d.isoformat() if hasattr(d, "isoformat") else str(d),
                    "time": f"{row['start_time']} – {row['end_time']}",
                    "role": row["role"],
                    "name": row["username"],
                })
            else:
                d = row[1]
                shifts.append({
                    "id": row[0],
                    "user_id": row[6],
                    "date": d.isoformat() if hasattr(d, "isoformat") else str(d),
                    "time": f"{row[2]} – {row[3]}",
                    "role": row[4],
                    "name": row[5],
                })
        # Drop exact duplicates that can appear after re-publish
        seen = set()
        unique = []
        for s in shifts:
            sig = (s.get("user_id"), s.get("date"), s.get("time"), s.get("role"))
            if sig in seen:
                continue
            seen.add(sig)
            unique.append(s)
        return {"shifts": unique}
    finally:
        cur.close()
        conn.close()


@app.get("/achievements")
def get_achievements(user_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT id, user_id, type, value, created_at
            FROM achievements
            WHERE user_id = %s
            ORDER BY created_at DESC
            """,
            (user_id,),
        )
        rows = cur.fetchall()
        items = []
        for row in rows:
            if isinstance(row, dict):
                created = row["created_at"]
                items.append({
                    "id": row["id"],
                    "user_id": row["user_id"],
                    "type": row["type"],
                    "value": row["value"],
                    "created_at": created.isoformat() if hasattr(created, "isoformat") else str(created),
                })
            else:
                created = row[4]
                items.append({
                    "id": row[0],
                    "user_id": row[1],
                    "type": row[2],
                    "value": row[3],
                    "created_at": created.isoformat() if hasattr(created, "isoformat") else str(created),
                })
        return {"achievements": items}
    finally:
        cur.close()
        conn.close()


@app.post("/achievements")
def add_achievement(data: AchievementData):
    if data.type not in ("sales_percent", "revenue", "tips"):
        raise HTTPException(status_code=400, detail="Unknown type")
    if data.value <= 0:
        raise HTTPException(status_code=400, detail="Value must be > 0")
    if data.type == "sales_percent" and data.value > 100:
        raise HTTPException(status_code=400, detail="Percent too high")

    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            INSERT INTO achievements (user_id, type, value)
            VALUES (%s, %s, %s)
            RETURNING id, created_at
            """,
            (data.user_id, data.type, data.value),
        )
        row = cur.fetchone()
        conn.commit()
        new_id = row["id"] if isinstance(row, dict) else row[0]
        created = row["created_at"] if isinstance(row, dict) else row[1]
        return {
            "id": new_id,
            "created_at": created.isoformat() if hasattr(created, "isoformat") else str(created),
        }
    finally:
        cur.close()
        conn.close()


@app.delete("/achievements/{achievement_id}")
def delete_achievement(achievement_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM achievements WHERE id = %s", (achievement_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.get("/courses")
def get_courses(user_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT
              c.id,
              c.title,
              c.category,
              c.lessons_total,
              COALESCE(p.lessons_done, 0) AS lessons_done
            FROM courses c
            LEFT JOIN course_progress p
              ON p.course_id = c.id AND p.user_id = %s
            ORDER BY c.sort_order, c.id
            """,
            (user_id,),
        )
        rows = cur.fetchall()
        courses = []
        for row in rows:
            if isinstance(row, dict):
                courses.append({
                    "id": row["id"],
                    "title": row["title"],
                    "category": row["category"],
                    "lessons_total": row["lessons_total"],
                    "lessons_done": row["lessons_done"],
                })
            else:
                courses.append({
                    "id": row[0],
                    "title": row[1],
                    "category": row[2],
                    "lessons_total": row[3],
                    "lessons_done": row[4],
                })
        return {"courses": courses}
    finally:
        cur.close()
        conn.close()


class PeriodData(BaseModel):
    title: str
    start_date: date
    end_date: date
    created_by: int


@app.post("/periods")
def create_period(data: PeriodData):
    if data.end_date < data.start_date:
        raise HTTPException(status_code=400, detail="Конец раньше начала")
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            INSERT INTO schedule_periods (title, start_date, end_date, status)
            VALUES (%s, %s, %s, 'collecting')
            RETURNING id
            """,
            (data.title, data.start_date, data.end_date),
        )
        row = cur.fetchone()
        conn.commit()
        period_id = row["id"] if isinstance(row, dict) else row[0]
        return {"id": period_id}
    finally:
        cur.close()
        conn.close()


def _period_status(cur, period_id: int) -> str | None:
    cur.execute("SELECT status FROM schedule_periods WHERE id = %s", (period_id,))
    row = cur.fetchone()
    if row is None:
        return None
    return row["status"] if isinstance(row, dict) else row[0]


class WishData(BaseModel):
    period_id: int
    user_id: int
    wish_date: date
    wish_type: str
    comment: str | None = None
    start_time: str | None = None
    end_time: str | None = None


@app.get("/periods/current")
def get_current_period():
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT id, title, start_date, end_date, status
            FROM schedule_periods
            ORDER BY id DESC
            LIMIT 1
            """
        )
        row = cur.fetchone()
        if row is None:
            return {"period": None}
        if isinstance(row, dict):
            return {"period": {
                "id": row["id"],
                "title": row["title"],
                "start_date": str(row["start_date"]),
                "end_date": str(row["end_date"]),
                "status": row["status"],
            }}
        return {"period": {
            "id": row[0],
            "title": row[1],
            "start_date": str(row[2]),
            "end_date": str(row[3]),
            "status": row[4],
        }}
    finally:
        cur.close()
        conn.close()


def _ensure_open_period(cur):
    cur.execute(
        """
        SELECT id, start_date, end_date, status
        FROM schedule_periods
        WHERE status = 'collecting'
        ORDER BY id DESC
        LIMIT 1
        """
    )
    row = cur.fetchone()
    if row is not None:
        return row["id"] if isinstance(row, dict) else row[0]

    start = date.today()
    end = start + timedelta(days=60)
    cur.execute(
        """
        INSERT INTO schedule_periods (title, start_date, end_date, status)
        VALUES (%s, %s, %s, 'collecting')
        RETURNING id
        """,
        ("Пожелания", start, end),
    )
    created = cur.fetchone()
    return created["id"] if isinstance(created, dict) else created[0]


@app.post("/wishes")
def save_wish(data: WishData):
    if data.wish_type not in ("want", "can", "off"):
        raise HTTPException(status_code=400, detail="Unknown wish_type")

    conn = get_connection()
    cur = conn.cursor()
    try:
        period_id = _ensure_open_period(cur)

        cur.execute(
            """
            INSERT INTO shift_wishes (period_id, user_id, wish_date, wish_type, comment, start_time, end_time)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            ON CONFLICT (period_id, user_id, wish_date)
            DO UPDATE SET
              wish_type = EXCLUDED.wish_type,
              comment = EXCLUDED.comment,
              start_time = EXCLUDED.start_time,
              end_time = EXCLUDED.end_time
            """,
            (period_id, data.user_id, data.wish_date, data.wish_type, data.comment, data.start_time, data.end_time),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.get("/wishes")
def get_wishes(period_id: int, user_id: int | None = None):
    conn = get_connection()
    cur = conn.cursor()
    try:
        if user_id is None:
            cur.execute(
                """
                SELECT w.id, w.user_id, u.username, w.wish_date, w.wish_type, w.comment, w.start_time, w.end_time
                FROM shift_wishes w
                JOIN users u ON u.id = w.user_id
                WHERE w.period_id = %s
                ORDER BY w.wish_date, u.username
                """,
                (period_id,),
            )
        else:
            cur.execute(
                """
                SELECT w.id, w.user_id, u.username, w.wish_date, w.wish_type, w.comment, w.start_time, w.end_time
                FROM shift_wishes w
                JOIN users u ON u.id = w.user_id
                WHERE w.period_id = %s AND w.user_id = %s
                ORDER BY w.wish_date
                """,
                (period_id, user_id),
            )
        rows = cur.fetchall()
        wishes = []
        for row in rows:
            if isinstance(row, dict):
                wishes.append({
                    "id": row["id"],
                    "user_id": row["user_id"],
                    "username": row["username"],
                    "wish_date": str(row["wish_date"]),
                    "wish_type": row["wish_type"],
                    "comment": row["comment"],
                    "start_time": row.get("start_time"),
                    "end_time": row.get("end_time"),
                })
            else:
                wishes.append({
                    "id": row[0],
                    "user_id": row[1],
                    "username": row[2],
                    "wish_date": str(row[3]),
                    "wish_type": row[4],
                    "comment": row[5],
                    "start_time": row[6] if len(row) > 6 else None,
                    "end_time": row[7] if len(row) > 7 else None,
                })
        return {"wishes": wishes}
    finally:
        cur.close()
        conn.close()


class DraftShiftData(BaseModel):
    period_id: int
    user_id: int
    shift_date: date
    start_time: str
    end_time: str
    role: str


@app.post("/draft-shifts")
def add_draft_shift(data: DraftShiftData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        # Drafts can be edited at any time; publish copies them to real shifts.
        cur.execute(
            """
            INSERT INTO draft_shifts
              (period_id, user_id, shift_date, start_time, end_time, role)
            VALUES (%s, %s, %s, %s, %s, %s)
            """,
            (
                data.period_id,
                data.user_id,
                data.shift_date,
                data.start_time,
                data.end_time,
                data.role,
            ),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.get("/draft-shifts")
def get_draft_shifts(period_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT d.id, d.user_id, u.username, d.shift_date,
                   d.start_time, d.end_time, d.role
            FROM draft_shifts d
            JOIN users u ON u.id = d.user_id
            WHERE d.period_id = %s
            ORDER BY d.shift_date, d.start_time
            """,
            (period_id,),
        )
        rows = cur.fetchall()
        items = []
        for row in rows:
            if isinstance(row, dict):
                items.append({
                    "id": row["id"],
                    "user_id": row["user_id"],
                    "username": row["username"],
                    "shift_date": str(row["shift_date"]),
                    "time": f"{row['start_time']} – {row['end_time']}",
                    "role": row["role"],
                })
            else:
                items.append({
                    "id": row[0],
                    "user_id": row[1],
                    "username": row[2],
                    "shift_date": str(row[3]),
                    "time": f"{row[4]} – {row[5]}",
                    "role": row[6],
                })
        return {"draft_shifts": items}
    finally:
        cur.close()
        conn.close()


@app.post("/periods/{period_id}/send-to-director")
def send_to_director(period_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        status = _period_status(cur, period_id)
        if status is None:
            raise HTTPException(status_code=404, detail="Период не найден")
        if status == "published":
            raise HTTPException(status_code=400, detail="График уже утверждён")
        if status == "director_review":
            raise HTTPException(status_code=400, detail="Уже у управляющего")

        cur.execute(
            "SELECT COUNT(*) FROM draft_shifts WHERE period_id = %s",
            (period_id,),
        )
        count_row = cur.fetchone()
        count = count_row["count"] if isinstance(count_row, dict) else count_row[0]

        if count == 0:
            cur.execute(
                """
                INSERT INTO draft_shifts (period_id, user_id, shift_date, start_time, end_time, role)
                SELECT w.period_id, w.user_id, w.wish_date, '10:00', '18:00', u.employee_role
                FROM shift_wishes w
                JOIN users u ON u.id = w.user_id
                WHERE w.period_id = %s AND w.wish_type != 'off'
                """,
                (period_id,),
            )

        cur.execute(
            """
            UPDATE schedule_periods
            SET status = 'director_review'
            WHERE id = %s
            """,
            (period_id,),
        )
        conn.commit()
        return {"ok": True, "status": "director_review"}
    finally:
        cur.close()
        conn.close()


@app.post("/periods/{period_id}/close-wishes")
def close_wishes(period_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        status = _period_status(cur, period_id)
        if status is None:
            raise HTTPException(status_code=404, detail="Период не найден")
        if status != "collecting":
            raise HTTPException(status_code=400, detail="Набор уже закрыт или период в другом статусе")

        cur.execute(
            """
            UPDATE schedule_periods
            SET status = 'manager_review'
            WHERE id = %s
            """,
            (period_id,),
        )
        conn.commit()
        return {"message": "Набор пожеланий закрыт"}
    finally:
        cur.close()
        conn.close()


@app.post("/periods/{period_id}/publish")
def publish_period(period_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "SELECT id, start_date, end_date, status FROM schedule_periods WHERE id = %s",
            (period_id,),
        )
        period = cur.fetchone()
        if period is None:
            raise HTTPException(status_code=404, detail="Период не найден")

        if isinstance(period, dict):
            start_date = period["start_date"]
            end_date = period["end_date"]
            status = period["status"]
        else:
            start_date = period[1]
            end_date = period[2]
            status = period[3]

        # Allow publish / re-publish from any status.
        # Drafts are always the source of truth for the published shifts.
        cur.execute(
            """
            DELETE FROM shifts
            WHERE shift_date BETWEEN %s AND %s
            """,
            (start_date, end_date),
        )

        # Drafts override wishes. Wishes without a draft are published as-is
        # (so the manager does not have to click every accepted wish).
        cur.execute(
            """
            INSERT INTO shifts (user_id, shift_date, start_time, end_time, role)
            SELECT user_id, shift_date, start_time, end_time, role FROM (
                SELECT d.user_id, d.shift_date, d.start_time, d.end_time, d.role
                FROM draft_shifts d
                WHERE d.period_id = %s
                UNION ALL
                SELECT w.user_id, w.wish_date, w.start_time, w.end_time,
                       COALESCE(NULLIF(u.employee_role, ''), 'Официант')
                FROM shift_wishes w
                JOIN users u ON u.id = w.user_id
                WHERE w.period_id = %s
                  AND w.wish_type != 'off'
                  AND w.start_time IS NOT NULL
                  AND w.end_time IS NOT NULL
                  AND NOT EXISTS (
                    SELECT 1 FROM draft_shifts d
                    WHERE d.period_id = w.period_id
                      AND d.user_id = w.user_id
                      AND d.shift_date = w.wish_date
                  )
            ) AS src
            """,
            (period_id, period_id),
        )

        cur.execute(
            """
            UPDATE schedule_periods
            SET status = 'published', published_at = NOW()
            WHERE id = %s
            """,
            (period_id,),
        )
        _ensure_notifications(cur)
        cur.execute(
            "INSERT INTO notifications (user_id, kind, title, body) "
            "SELECT id, %s, %s, %s FROM users",
            ("schedule", "График обновлён", "Смены опубликованы. Открой календарь, чтобы увидеть свои смены."),
        )
        conn.commit()
        return {"message": "График опубликован"}
    finally:
        cur.close()
        conn.close()


class ProgressData(BaseModel):
    user_id: int
    lessons_done: int


@app.post("/courses/{course_id}/progress")
def save_progress(course_id: int, data: ProgressData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            INSERT INTO course_progress (user_id, course_id, lessons_done)
            VALUES (%s, %s, %s)
            ON CONFLICT (user_id, course_id)
            DO UPDATE SET lessons_done = EXCLUDED.lessons_done
            """,
            (data.user_id, course_id, data.lessons_done),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


class SectionData(BaseModel):
    title: str
    role: str


@app.get("/sections")
def get_sections(role: str | None = None):
    conn = get_connection()
    cur = conn.cursor()
    try:
        if role:
            cur.execute(
                "SELECT id, title, role FROM learning_sections WHERE role = %s ORDER BY id",
                (role,),
            )
        else:
            cur.execute(
                "SELECT id, title, role FROM learning_sections ORDER BY role, id"
            )
        rows = cur.fetchall()
        return {
            "sections": [
                row if isinstance(row, dict) else {"id": row[0], "title": row[1], "role": row[2]}
                for row in rows
            ]
        }
    finally:
        cur.close()
        conn.close()


@app.post("/sections")
def create_section(data: SectionData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "INSERT INTO learning_sections (title, role) VALUES (%s, %s) RETURNING id",
            (data.title, data.role),
        )
        row = cur.fetchone()
        conn.commit()
        return {"id": row["id"] if isinstance(row, dict) else row[0]}
    finally:
        cur.close()
        conn.close()


@app.get("/tests")
def get_tests(section_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "SELECT id, title FROM tests WHERE section_id = %s ORDER BY id",
            (section_id,),
        )
        rows = cur.fetchall()
        return {
            "tests": [
                row if isinstance(row, dict) else {"id": row[0], "title": row[1]}
                for row in rows
            ]
        }
    finally:
        cur.close()
        conn.close()


@app.get("/tests/{test_id}")
def get_test(test_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("SELECT id, title FROM tests WHERE id = %s", (test_id,))
        test = cur.fetchone()
        if test is None:
            raise HTTPException(status_code=404, detail="Тест не найден")

        cur.execute(
            "SELECT id, question, options, correct_index FROM test_questions WHERE test_id = %s ORDER BY id",
            (test_id,),
        )
        questions = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                opts = row["options"]
                if isinstance(opts, str):
                    opts = opts.split("|")
                questions.append({
                    "id": row["id"],
                    "question": row["question"],
                    "options": opts,
                    "correct_index": row.get("correct_index", 0),
                })
            else:
                opts = row[2]
                if isinstance(opts, str):
                    opts = opts.split("|")
                questions.append({
                    "id": row[0],
                    "question": row[1],
                    "options": opts,
                    "correct_index": row[3] if len(row) > 3 else 0,
                })

        test_id_val = test["id"] if isinstance(test, dict) else test[0]
        test_title = test["title"] if isinstance(test, dict) else test[1]

        return {
            "id": test_id_val,
            "title": test_title,
            "questions": questions,
        }
    finally:
        cur.close()
        conn.close()


@app.post("/tests")
def create_test(data: dict):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("ALTER TABLE tests ADD COLUMN IF NOT EXISTS is_attestation BOOLEAN DEFAULT FALSE")
        cur.execute(
            "INSERT INTO tests (section_id, title, role, is_attestation) VALUES (%s, %s, %s, %s) RETURNING id",
            (data["section_id"], data["title"], data["role"], bool(data.get("is_attestation"))),
        )
        created = cur.fetchone()
        test_id = created["id"] if isinstance(created, dict) else created[0]

        for q in data["questions"]:
            cur.execute(
                "INSERT INTO test_questions (test_id, question, options, correct_index) VALUES (%s, %s, %s, %s)",
                (test_id, q["question"], "|".join(q["options"]), q["correct_index"]),
            )
        conn.commit()
        return {"ok": True, "id": test_id}
    finally:
        cur.close()
        conn.close()


@app.delete("/draft-shifts/{draft_id}")
def delete_draft(draft_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM draft_shifts WHERE id = %s", (draft_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.delete("/wishes/{wish_id}")
def delete_wish(wish_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM shift_wishes WHERE id = %s", (wish_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()

@app.put("/sections/{section_id}")
def update_section(section_id: int, data: SectionData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "UPDATE learning_sections SET title = %s, role = %s WHERE id = %s",
            (data.title, data.role, section_id),
        )
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Раздел не найден")
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.delete("/sections/{section_id}")
def delete_section(section_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("SELECT id FROM tests WHERE section_id = %s", (section_id,))
        test_ids = [r["id"] if isinstance(r, dict) else r[0] for r in cur.fetchall()]
        for tid in test_ids:
            cur.execute("DELETE FROM test_questions WHERE test_id = %s", (tid,))
        cur.execute("DELETE FROM tests WHERE section_id = %s", (section_id,))
        cur.execute("DELETE FROM learning_sections WHERE id = %s", (section_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.put("/tests/{test_id}")
def update_test(test_id: int, data: dict):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "UPDATE tests SET title = %s WHERE id = %s",
            (data.get("title"), test_id),
        )
        if "questions" in data:
            cur.execute("DELETE FROM test_questions WHERE test_id = %s", (test_id,))
            for q in data["questions"]:
                cur.execute(
                    "INSERT INTO test_questions (test_id, question, options, correct_index) VALUES (%s, %s, %s, %s)",
                    (test_id, q["question"], "|".join(q["options"]), q.get("correct_index", 0)),
                )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.delete("/tests/{test_id}")
def delete_test(test_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM test_questions WHERE test_id = %s", (test_id,))
        cur.execute("DELETE FROM tests WHERE id = %s", (test_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


def _ensure_news(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS news_posts (
            id SERIAL PRIMARY KEY,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            author TEXT,
            image_url TEXT,
            poll_question TEXT,
            poll_options TEXT,
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)
    cur.execute("ALTER TABLE news_posts ADD COLUMN IF NOT EXISTS image_url TEXT")
    cur.execute("ALTER TABLE news_posts ADD COLUMN IF NOT EXISTS poll_question TEXT")
    cur.execute("ALTER TABLE news_posts ADD COLUMN IF NOT EXISTS poll_options TEXT")
    cur.execute("""
        CREATE TABLE IF NOT EXISTS news_votes (
            id SERIAL PRIMARY KEY,
            post_id INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            option_index INTEGER NOT NULL,
            UNIQUE (post_id, user_id)
        )
    """)


@app.get("/news")
def get_news(user_id: int | None = None):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_news(cur)
        conn.commit()
        cur.execute("SELECT id, title, body, author, created_at, image_url, poll_question, poll_options FROM news_posts ORDER BY created_at DESC LIMIT 50")
        rows = cur.fetchall()
        items = []
        for row in rows:
            if isinstance(row, dict):
                items.append({
                    "id": row["id"],
                    "title": row["title"],
                    "body": row["body"],
                    "author": row.get("author") or "",
                    "created_at": str(row["created_at"]),
                    "image_url": row.get("image_url") or "",
                    "poll_question": row.get("poll_question") or "",
                    "poll_options": row.get("poll_options") or "",
                })
            else:
                items.append({
                    "id": row[0],
                    "title": row[1],
                    "body": row[2],
                    "author": row[3] or "",
                    "created_at": str(row[4]),
                    "image_url": row[5] if len(row) > 5 else "",
                    "poll_question": row[6] if len(row) > 6 else "",
                    "poll_options": row[7] if len(row) > 7 else "",
                })
        if user_id is not None:
            cur.execute("SELECT post_id, option_index FROM news_votes WHERE user_id = %s", (user_id,))
            votes = {r["post_id"] if isinstance(r,dict) else r[0]:r["option_index"] if isinstance(r,dict) else r[1] for r in cur.fetchall()}
            for post in items:
                post["choice"] = votes.get(post["id"])
        return {"posts": items}
    finally:
        cur.close()
        conn.close()


class NewsData(BaseModel):
    title: str
    body: str
    author: str | None = None
    image_url: str | None = None
    poll_question: str | None = None
    poll_options: str | None = None


@app.post("/news")
def create_news(data: NewsData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_news(cur)
        cur.execute(
            "INSERT INTO news_posts (title, body, author, image_url, poll_question, poll_options) VALUES (%s, %s, %s, %s, %s, %s) RETURNING id",
            (data.title.strip(), data.body.strip(), data.author, data.image_url, data.poll_question, data.poll_options),
        )
        row = cur.fetchone()
        post_id = row["id"] if isinstance(row, dict) else row[0]
        _ensure_notifications(cur)
        cur.execute("SELECT id FROM users")
        for urow in cur.fetchall():
            uid = urow["id"] if isinstance(urow, dict) else urow[0]
            cur.execute(
                "INSERT INTO notifications (user_id, kind, title, body) VALUES (%s, %s, %s, %s)",
                (uid, "news", data.title.strip(), data.body.strip()[:180]),
            )
        conn.commit()
        return {"ok": True, "id": post_id}
    finally:
        cur.close()
        conn.close()




@app.post("/news/{post_id}/vote")
def vote_news(post_id: int, data: dict):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_news(cur)
        cur.execute(
            """
            INSERT INTO news_votes (post_id, user_id, option_index)
            VALUES (%s, %s, %s)
            ON CONFLICT (post_id, user_id) DO UPDATE SET option_index = EXCLUDED.option_index
            """,
            (post_id, data["user_id"], data["option_index"]),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()

@app.delete("/news/{post_id}")
def delete_news(post_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM news_posts WHERE id = %s", (post_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


def _ensure_attempts(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS test_attempts (
            id SERIAL PRIMARY KEY,
            user_id INTEGER NOT NULL,
            test_id INTEGER NOT NULL,
            score INTEGER NOT NULL,
            total INTEGER NOT NULL,
            passed BOOLEAN NOT NULL,
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)


def _ensure_notifications(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS notifications (
            id SERIAL PRIMARY KEY,
            user_id INTEGER NOT NULL,
            kind TEXT NOT NULL,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            read_at TIMESTAMP,
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)


@app.get("/tests/{test_id}/play")
def play_test(test_id: int):
    """Questions without correct answers — for the employee."""
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("SELECT id, title FROM tests WHERE id = %s", (test_id,))
        test = cur.fetchone()
        if test is None:
            raise HTTPException(status_code=404, detail="Тест не найден")
        cur.execute(
            "SELECT id, question, options FROM test_questions WHERE test_id = %s ORDER BY id",
            (test_id,),
        )
        questions = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                opts = row["options"]
                if isinstance(opts, str):
                    opts = opts.split("|")
                questions.append({"id": row["id"], "question": row["question"], "options": opts})
            else:
                opts = row[2]
                if isinstance(opts, str):
                    opts = opts.split("|")
                questions.append({"id": row[0], "question": row[1], "options": opts})
        return {
            "id": test["id"] if isinstance(test, dict) else test[0],
            "title": test["title"] if isinstance(test, dict) else test[1],
            "questions": questions,
        }
    finally:
        cur.close()
        conn.close()


@app.post("/tests/{test_id}/submit")
def submit_test(test_id: int, data: dict):
    user_id = data.get("user_id")
    answers = data.get("answers") or []  # list of selected indexes, same order as questions
    if user_id is None:
        raise HTTPException(status_code=400, detail="Нет пользователя")
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "SELECT correct_index FROM test_questions WHERE test_id = %s ORDER BY id",
            (test_id,),
        )
        rows = cur.fetchall()
        correct = []
        for row in rows:
            correct.append(row["correct_index"] if isinstance(row, dict) else row[0])
        total = len(correct)
        score = 0
        for i, right in enumerate(correct):
            picked = answers[i] if i < len(answers) else None
            if picked == right:
                score += 1
        passed = total > 0 and score >= max(1, int(total * 0.7))
        _ensure_attempts(cur)
        cur.execute(
            "INSERT INTO test_attempts (user_id, test_id, score, total, passed) VALUES (%s, %s, %s, %s, %s)",
            (user_id, test_id, score, total, passed),
        )
        conn.commit()
        return {"score": score, "total": total, "passed": passed}
    finally:
        cur.close()
        conn.close()


@app.get("/me/attempts")
def my_attempts(user_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_attempts(cur)
        conn.commit()
        cur.execute(
            """
            SELECT test_id, MAX(score) AS best, MAX(total) AS total,
                   BOOL_OR(passed) AS passed, COUNT(*) AS tries
            FROM test_attempts
            WHERE user_id = %s
            GROUP BY test_id
            """,
            (user_id,),
        )
        items = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                items.append({
                    "test_id": row["test_id"],
                    "best": row["best"],
                    "total": row["total"],
                    "passed": bool(row["passed"]),
                    "tries": row["tries"],
                })
            else:
                items.append({
                    "test_id": row[0],
                    "best": row[1],
                    "total": row[2],
                    "passed": bool(row[3]),
                    "tries": row[4],
                })
        return {"attempts": items}
    finally:
        cur.close()
        conn.close()


@app.get("/tests/{test_id}/results")
def test_results(test_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_attempts(cur)
        conn.commit()
        cur.execute(
            """
            SELECT a.user_id, u.username, a.score, a.total, a.passed, a.created_at
            FROM test_attempts a
            JOIN users u ON u.id = a.user_id
            WHERE a.test_id = %s
            ORDER BY a.created_at DESC
            """,
            (test_id,),
        )
        items = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                items.append({
                    "user_id": row["user_id"],
                    "username": row["username"],
                    "score": row["score"],
                    "total": row["total"],
                    "passed": bool(row["passed"]),
                    "created_at": str(row["created_at"]),
                })
            else:
                items.append({
                    "user_id": row[0],
                    "username": row[1],
                    "score": row[2],
                    "total": row[3],
                    "passed": bool(row[4]),
                    "created_at": str(row[5]),
                })
        return {"results": items}
    finally:
        cur.close()
        conn.close()


@app.get("/notifications")
def get_notifications(user_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_notifications(cur)
        conn.commit()
        cur.execute(
            """
            SELECT id, kind, title, body, read_at, created_at
            FROM notifications
            WHERE user_id = %s
            ORDER BY created_at DESC
            LIMIT 40
            """,
            (user_id,),
        )
        items = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                items.append({
                    "id": row["id"],
                    "kind": row["kind"],
                    "title": row["title"],
                    "body": row["body"],
                    "read": row["read_at"] is not None,
                    "created_at": str(row["created_at"]),
                })
            else:
                items.append({
                    "id": row[0],
                    "kind": row[1],
                    "title": row[2],
                    "body": row[3],
                    "read": row[4] is not None,
                    "created_at": str(row[5]),
                })
        return {"notifications": items}
    finally:
        cur.close()
        conn.close()


@app.post("/notifications/read")
def mark_notifications_read(data: dict):
    user_id = data.get("user_id")
    if user_id is None:
        raise HTTPException(status_code=400, detail="Нет пользователя")
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "UPDATE notifications SET read_at = NOW() WHERE user_id = %s AND read_at IS NULL",
            (user_id,),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


def _ensure_menu(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS menu_items (
            id SERIAL PRIMARY KEY,
            kind TEXT NOT NULL,
            category TEXT NOT NULL,
            name TEXT NOT NULL,
            description TEXT,
            composition TEXT,
            price TEXT,
            tags TEXT,
            image_url TEXT,
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)
    cur.execute("ALTER TABLE menu_items ADD COLUMN IF NOT EXISTS image_url TEXT")


class MenuData(BaseModel):
    kind: str
    category: str
    name: str
    description: str | None = None
    composition: str | None = None
    price: str | None = None
    tags: str | None = None
    image_url: str | None = None


@app.get("/menu")
def get_menu(kind: str | None = None, q: str | None = None):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_menu(cur)
        conn.commit()
        sql = "SELECT id, kind, category, name, description, composition, price, tags, image_url FROM menu_items"
        params = []
        where = []
        if kind and kind != "all":
            where.append("kind = %s")
            params.append(kind)
        if q:
            where.append("(name ILIKE %s OR category ILIKE %s OR COALESCE(tags,'') ILIKE %s)")
            like = f"%{q}%"
            params.extend([like, like, like])
        if where:
            sql += " WHERE " + " AND ".join(where)
        sql += " ORDER BY kind, category, name"
        cur.execute(sql, params)
        items = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                items.append(row)
            else:
                items.append({
                    "id": row[0], "kind": row[1], "category": row[2], "name": row[3],
                    "description": row[4], "composition": row[5], "price": row[6], "tags": row[7], "image_url": row[8] if len(row) > 8 else None,
                })
        return {"items": items}
    finally:
        cur.close()
        conn.close()




@app.post("/menu/upload")
def upload_menu_image(data: dict):
    raw = data.get("data") or ""
    if "," in raw:
        raw = raw.split(",", 1)[1]
    if not raw:
        raise HTTPException(status_code=400, detail="Нет файла")
    try:
        blob = base64.b64decode(raw)
    except Exception:
        raise HTTPException(status_code=400, detail="Битый файл")
    name = f"{uuid.uuid4().hex}.jpg"
    path = os.path.join("uploads", name)
    with open(path, "wb") as f:
        f.write(blob)
    return {"url": f"/uploads/{name}"}

@app.post("/menu")
def create_menu(data: MenuData):
    if data.kind not in ("dish", "drink"):
        raise HTTPException(status_code=400, detail="kind must be dish or drink")
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_menu(cur)
        cur.execute(
            """
            INSERT INTO menu_items (kind, category, name, description, composition, price, tags, image_url)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s) RETURNING id
            """,
            (data.kind, data.category.strip(), data.name.strip(), data.description, data.composition, data.price, data.tags, data.image_url),
        )
        row = cur.fetchone()
        conn.commit()
        return {"ok": True, "id": row["id"] if isinstance(row, dict) else row[0]}
    finally:
        cur.close()
        conn.close()


@app.put("/menu/{item_id}")
def update_menu(item_id: int, data: MenuData):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            UPDATE menu_items
            SET kind=%s, category=%s, name=%s, description=%s, composition=%s, price=%s, tags=%s, image_url=%s
            WHERE id=%s
            """,
            (data.kind, data.category.strip(), data.name.strip(), data.description, data.composition, data.price, data.tags, data.image_url, item_id),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.delete("/menu/{item_id}")
def delete_menu(item_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM menu_items WHERE id = %s", (item_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


def _ensure_swaps(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS shift_swaps (
            id SERIAL PRIMARY KEY,
            from_user INTEGER NOT NULL,
            to_user INTEGER NOT NULL,
            shift_date DATE NOT NULL,
            status TEXT NOT NULL DEFAULT 'requested',
            created_at TIMESTAMP DEFAULT NOW()
        )
    """)


def _ensure_limits(cur):
    cur.execute("""
        CREATE TABLE IF NOT EXISTS availability (
            user_id INTEGER PRIMARY KEY,
            off_weekdays TEXT DEFAULT '',
            max_per_week INTEGER DEFAULT 5
        )
    """)


@app.get("/availability")
def get_availability(user_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_limits(cur)
        conn.commit()
        cur.execute("SELECT off_weekdays, max_per_week FROM availability WHERE user_id = %s", (user_id,))
        row = cur.fetchone()
        if row is None:
            return {"off_weekdays": "", "max_per_week": 5}
        if isinstance(row, dict):
            return {"off_weekdays": row["off_weekdays"] or "", "max_per_week": row["max_per_week"] or 5}
        return {"off_weekdays": row[0] or "", "max_per_week": row[1] or 5}
    finally:
        cur.close()
        conn.close()


@app.post("/availability")
def save_availability(data: dict):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_limits(cur)
        cur.execute(
            """
            INSERT INTO availability (user_id, off_weekdays, max_per_week)
            VALUES (%s, %s, %s)
            ON CONFLICT (user_id) DO UPDATE SET off_weekdays = EXCLUDED.off_weekdays, max_per_week = EXCLUDED.max_per_week
            """,
            (data["user_id"], data.get("off_weekdays") or "", data.get("max_per_week") or 5),
        )
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.get("/swaps")
def get_swaps(user_id: int | None = None):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_swaps(cur)
        conn.commit()
        if user_id:
            cur.execute(
                """
                SELECT s.id, s.from_user, s.to_user, s.shift_date, s.status,
                       uf.username AS from_name, ut.username AS to_name
                FROM shift_swaps s
                JOIN users uf ON uf.id = s.from_user
                JOIN users ut ON ut.id = s.to_user
                WHERE s.from_user = %s OR s.to_user = %s
                ORDER BY s.id DESC
                """,
                (user_id, user_id),
            )
        else:
            cur.execute(
                """
                SELECT s.id, s.from_user, s.to_user, s.shift_date, s.status,
                       uf.username AS from_name, ut.username AS to_name
                FROM shift_swaps s
                JOIN users uf ON uf.id = s.from_user
                JOIN users ut ON ut.id = s.to_user
                ORDER BY s.id DESC
                """
            )
        items = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                items.append({
                    "id": row["id"], "from_user": row["from_user"], "to_user": row["to_user"],
                    "date": str(row["shift_date"]), "status": row["status"],
                    "from_name": row["from_name"], "to_name": row["to_name"],
                })
            else:
                items.append({
                    "id": row[0], "from_user": row[1], "to_user": row[2],
                    "date": str(row[3]), "status": row[4],
                    "from_name": row[5], "to_name": row[6],
                })
        return {"swaps": items}
    finally:
        cur.close()
        conn.close()


@app.post("/swaps")
def create_swap(data: dict):
    conn = get_connection()
    cur = conn.cursor()
    try:
        _ensure_swaps(cur)
        cur.execute(
            "INSERT INTO shift_swaps (from_user, to_user, shift_date, status) VALUES (%s, %s, %s, 'requested') RETURNING id",
            (data["from_user"], data["to_user"], data["date"]),
        )
        row = cur.fetchone()
        conn.commit()
        return {"ok": True, "id": row["id"] if isinstance(row, dict) else row[0]}
    finally:
        cur.close()
        conn.close()


@app.post("/swaps/{swap_id}/accept")
def accept_swap(swap_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("UPDATE shift_swaps SET status = 'accepted' WHERE id = %s AND status = 'requested'", (swap_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.post("/swaps/{swap_id}/confirm")
def confirm_swap(swap_id: int):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("SELECT from_user, to_user, shift_date, status FROM shift_swaps WHERE id = %s", (swap_id,))
        row = cur.fetchone()
        if row is None:
            raise HTTPException(status_code=404, detail="Не найден")
        if isinstance(row, dict):
            from_user, to_user, day, status = row["from_user"], row["to_user"], row["shift_date"], row["status"]
        else:
            from_user, to_user, day, status = row
        if status != "accepted":
            raise HTTPException(status_code=400, detail="Сначала должен согласиться коллега")
        cur.execute(
            "UPDATE shifts SET user_id = %s WHERE user_id = %s AND shift_date = %s",
            (to_user, from_user, day),
        )
        cur.execute("UPDATE shift_swaps SET status = 'confirmed' WHERE id = %s", (swap_id,))
        conn.commit()
        return {"ok": True}
    finally:
        cur.close()
        conn.close()


@app.get("/summary")
def schedule_summary():
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            """
            SELECT u.username, u.bar, u.employee_role,
                   COUNT(s.id) AS shifts,
                   COALESCE(SUM(EXTRACT(EPOCH FROM (s.end_time - s.start_time)) / 3600), 0) AS hours
            FROM users u
            LEFT JOIN shifts s ON s.user_id = u.id
              AND s.shift_date >= CURRENT_DATE - INTERVAL '30 days'
            GROUP BY u.id, u.username, u.bar, u.employee_role
            ORDER BY u.bar, u.username
            """
        )
        people = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                people.append({
                    "name": row["username"], "bar": row["bar"], "role": row["employee_role"],
                    "shifts": row["shifts"], "hours": round(float(row["hours"] or 0), 1),
                })
            else:
                people.append({
                    "name": row[0], "bar": row[1], "role": row[2],
                    "shifts": row[3], "hours": round(float(row[4] or 0), 1),
                })
        cur.execute(
            """
            SELECT u.username, COUNT(*) AS offs
            FROM shift_wishes w
            JOIN users u ON u.id = w.user_id
            WHERE w.wish_type = 'off'
            GROUP BY u.username
            ORDER BY offs DESC
            LIMIT 10
            """
        )
        offs = []
        for row in cur.fetchall():
            if isinstance(row, dict):
                offs.append({"name": row["username"], "offs": row["offs"]})
            else:
                offs.append({"name": row[0], "offs": row[1]})
        return {"people": people, "offs": offs}
    finally:
        cur.close()
        conn.close()

# Short-lived upload grants are scoped to the signed-in employee.
_photo_grants = {}

def _photo_token(uid):
    now = time.monotonic()
    for key, (_, deadline) in list(_photo_grants.items()):
        if deadline <= now:
            _photo_grants.pop(key, None)
    token = secrets.token_urlsafe(32)
    _photo_grants[token] = (uid, now + 86400)
    return token

@app.post("/me/avatar")
def update_avatar(data: dict, x_photo_token: str = Header(default="")):
    uid, deadline = _photo_grants.get(x_photo_token, (None, 0))
    if uid is None or deadline <= time.monotonic():
        raise HTTPException(401, "Войдите заново")
    raw = data.get("data")
    if not isinstance(raw, str) or len(raw)>8000000:
        raise HTTPException(413, "Слишком большой файл")
    try:
        with Image.open(io.BytesIO(base64.b64decode(raw,validate=True))) as im:
            if im.width*im.height > 24000000:
                raise ValueError()
            photo=ImageOps.fit(ImageOps.exif_transpose(im).convert("RGB"),(384,384))
    except (ValueError,OSError,Image.DecompressionBombError):
        raise HTTPException(400,"Не удалось прочитать фото")
    target=Path("uploads") / f"avatar-{uid}.jpg"
    temp=target.with_name(uuid.uuid4().hex+".tmp")
    try:
        photo.save(temp,format="JPEG",quality=88)
        temp.replace(target)
    finally:
        temp.unlink(missing_ok=True)
    return {"avatar":f"/uploads/{target.name}?v={target.stat().st_mtime_ns}"}

@app.get("/me/tests")
def assigned_tests(user_id:int):
    conn=get_connection()
    cur=conn.cursor(cursor_factory=RealDictCursor)
    try:
        _ensure_attempts(cur)
        conn.commit()
        cur.execute("""
            SELECT t.id,t.title,s.title AS section,s.id AS section_id,
                   COALESCE(bool_or(a.passed),false) AS passed
            FROM users u JOIN learning_sections s ON lower(trim(s.role)) IN (lower(trim(u.employee_role)), 'все')
            JOIN tests t ON t.section_id=s.id
            LEFT JOIN test_attempts a ON a.test_id=t.id AND a.user_id=u.id
            WHERE u.id=%s AND EXISTS (SELECT 1 FROM test_questions q WHERE q.test_id=t.id)
            GROUP BY t.id,t.title,s.title,s.id
            ORDER BY passed,t.id DESC
        """,(user_id,))
        return {"tests":cur.fetchall()}
    finally:
        cur.close()
        conn.close()
