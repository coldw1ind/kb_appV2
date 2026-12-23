"""Run the demo with this checkout's own environment file."""
import argparse
import os
import socket
from pathlib import Path

import psycopg2
import uvicorn
from dotenv import dotenv_values

ROOT = Path(__file__).resolve().parent


def configure(path, local_admin=False):
    if not path.is_file():
        raise SystemExit("Missing kb_backend/.env. See README_KB.md.")
    config = dotenv_values(path)
    if not config.get("DATABASE_URL"):
        raise SystemExit("Set DATABASE_URL in kb_backend/.env.")
    os.environ["DATABASE_URL"] = config["DATABASE_URL"]
    os.environ["KB_LOCAL_ADMIN"] = "1" if local_admin else (config.get("KB_LOCAL_ADMIN") or "0")


def check():
    try:
        conn = psycopg2.connect(os.environ["DATABASE_URL"], connect_timeout=5)
        try:
            conn.set_session(readonly=True)
            with conn.cursor() as cur:
                cur.execute("""SELECT id, username, bar, employee_role, password_hash
                               FROM users WHERE email = 'admin'""")
                admin = cur.fetchone()
        finally:
            conn.close()
    except (psycopg2.Error, UnicodeError) as exc:
        raise SystemExit(f"Check DATABASE_URL, PostgreSQL and users table ({type(exc).__name__}).") from None
    print("PostgreSQL and users table OK.")
    if os.environ["KB_LOCAL_ADMIN"] != "1":
        print("Local admin login disabled. Use -LocalAdmin to enable it.")
    elif not admin:
        print("Warning: no admin account in this database.")
    elif admin[3] != "Суперпользователь" or not (admin[4] or "").startswith("pbkdf2_sha256$"):
        print("Warning: incompatible admin role or password format.")
    else:
        print("Local admin enabled. Use this database's existing password.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--local-admin", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    os.chdir(ROOT)
    configure(ROOT / ".env", args.local_admin)
    if args.check:
        check()
    else:
        with socket.socket() as probe:
            probe.bind(("127.0.0.1", 8000))
        uvicorn.run("main:app", host="127.0.0.1", port=8000)
