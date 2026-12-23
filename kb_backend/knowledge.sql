-- Дополнение к базе kb_appV2. Используется существующая таблица users.
CREATE TABLE IF NOT EXISTS kb_entries (
    id serial PRIMARY KEY,
    kind text NOT NULL,
    title text NOT NULL,
    body text NOT NULL DEFAULT '',
    status text NOT NULL DEFAULT 'planned',
    owner_id integer NOT NULL REFERENCES users(id),
    created_by integer NOT NULL REFERENCES users(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    revision integer NOT NULL DEFAULT 1,
    due_on date,
    project_id integer REFERENCES kb_entries(id),
    material_id integer REFERENCES kb_entries(id),
    contact_id integer REFERENCES kb_entries(id),
    deal_id integer REFERENCES kb_entries(id),
    amount numeric(14,2),
    email text,
    phone text,
    url text,
    minutes integer,
    file_name text,
    file_data bytea,
    archived boolean NOT NULL DEFAULT false
);
CREATE INDEX IF NOT EXISTS kb_by_owner ON kb_entries(owner_id,kind);
CREATE TABLE IF NOT EXISTS kb_comments (
    id serial PRIMARY KEY,
    entry_id integer NOT NULL REFERENCES kb_entries(id),
    author_id integer NOT NULL REFERENCES users(id),
    body text NOT NULL,
    mentions integer[] NOT NULL DEFAULT '{}',
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS kb_by_entry ON kb_comments(entry_id,id);
CREATE TABLE IF NOT EXISTS kb_alerts (
    id serial PRIMARY KEY,
    entry_id integer NOT NULL REFERENCES kb_entries(id),
    recipient_id integer NOT NULL REFERENCES users(id),
    actor_id integer NOT NULL REFERENCES users(id),
    kind text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    seen boolean NOT NULL DEFAULT false
);
CREATE INDEX IF NOT EXISTS kb_by_recipient ON kb_alerts(recipient_id,seen);

