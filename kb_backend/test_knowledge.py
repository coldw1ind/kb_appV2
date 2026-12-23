"""Integration checks with a transaction-local schema. No changes survive the test."""
import base64
import os
import unittest
from unittest.mock import patch
from uuid import uuid4

from fastapi import HTTPException
from psycopg2 import sql

import knowledge as kb


class TestTransaction:
    """Let API calls share the rollback-only transaction."""
    __test__ = False

    def __init__(self, conn):
        self.cursor = conn.cursor

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def close(self):
        pass


@unittest.skipUnless(os.getenv("DATABASE_URL"), "Set DATABASE_URL for PostgreSQL")
class KnowledgeTest(unittest.TestCase):
    def setUp(self):
        conn = kb.get_connection()
        self.addCleanup(conn.close)
        self.addCleanup(conn.rollback)
        schema = sql.Identifier("test_kb_" + uuid4().hex)
        with conn.cursor() as cur:
            cur.execute(sql.SQL("CREATE SCHEMA {}").format(schema))
            cur.execute(sql.SQL("SET LOCAL search_path TO {}").format(schema))
            cur.execute("""CREATE TABLE users (
                         id integer PRIMARY KEY, username text, employee_role text, bar text);
                         INSERT INTO users VALUES
                         (-1, 'Нина', 'Управляющий', ''),
                         (-2, 'Пётр', 'Бармен', ''),
                         (-3, 'Ирина', 'Сотрудник', '')""")
        self.enterContext(patch.object(kb, "get_connection", return_value=TestTransaction(conn)))
        self.enterContext(patch.object(kb, "_ready", False))
        self.enterContext(patch.object(kb, "_sessions", {}))
        self.manager, self.member, self.other = [
            "Bearer " + kb.issue_session(uid) for uid in (-1, -2, -3)
        ]

    def denied(self, code, fn, *args):
        with self.assertRaises(HTTPException) as result:
            fn(*args)
        self.assertEqual(result.exception.status_code, code)

    def add(self, kind, owner=-1, **fields):
        record = kb.Record(kind=kind, owner_id=owner, title=kind, **fields)
        return kb.create(record, self.manager)["id"]

    def test_connections_access_and_notifications(self):
        self.denied(401, kb.workspace, "")
        project = self.add("project")
        article = self.add("article", project_id=project, body="Инструкция")
        contact = self.add("contact", email="test@example.org")
        deal = self.add("deal", contact_id=contact, amount="3000.80")
        work = self.add("activity", -2, deal_id=deal, contact_id=contact, material_id=article)
        self.add("task", -3)
        self.assertEqual(len(kb.workspace(self.manager)["entries"]), 6)
        for auth, ids in ((self.manager, {article, project}), (self.member, {article, project, work})):
            mobile = kb.workspace(auth, mobile=True)
            self.assertFalse(mobile["admin"])
            self.assertEqual({r["id"] for r in mobile["entries"]}, ids)
        member = kb.workspace(self.member)
        self.assertTrue(all(not r["contact_id"] and not r["deal_id"] for r in member["entries"]))
        self.denied(403, kb.create, kb.Record(kind="article", title="X", owner_id=-2), self.member)
        self.denied(404, kb.comment, deal, kb.Comment(body="test"), self.member)
        change = kb.Stage(status="active", revision=1)
        self.denied(404, kb.status, work, change, self.other)
        kb.status(work, change, self.member)
        self.denied(409, kb.status, work, change, self.manager)
        note = kb.Comment(body="Привет, @Ирина!", mentions=[-3])
        self.denied(400, kb.comment, work, note, self.member)
        kb.comment(article, note, self.member)
        peer = kb.workspace(self.other)
        self.assertEqual(peer["comments"][0]["body"], note.body)
        self.assertEqual(peer["alerts"][0]["kind"], "mention")
        kb.seen(article, self.other)
        self.assertTrue(any(r["seen"] for r in kb.workspace(self.other)["alerts"]))
        kb.seen(None, self.other)
        self.assertTrue(all(r["seen"] for r in kb.workspace(self.other)["alerts"]))

    def test_files_messages_and_archive(self):
        data = base64.b64encode(b"example").decode()
        doc = self.add("document", file_name="Тест.txt", file_data=data)
        self.assertEqual(kb.download(doc, self.member).body, b"example")
        kb.update(doc, kb.Record(kind="document", title="Заметка", owner_id=-1, revision=1), self.manager)
        self.assertEqual(kb.download(doc, self.member).body, b"example")
        self.denied(403, kb.archive, doc, 2, self.member)
        kb.archive(doc, 2, self.manager)
        self.denied(404, kb.download, doc, self.member)
        self.assertFalse(kb.workspace(self.member)["entries"])
        kb.archive(doc, 3, self.manager)
        kb.create(kb.Record(kind="message", title="Сообщение", owner_id=-3), self.member)
        self.assertEqual(len(kb.workspace(self.manager)["entries"]), 1)
        self.assertEqual(len(kb.workspace(self.other)["entries"]), 2)
        self.denied(400, kb.create, kb.Record(kind="site", title="Link", owner_id=-1,
                                            url="file:///example"), self.manager)


if __name__ == "__main__":
    unittest.main()
