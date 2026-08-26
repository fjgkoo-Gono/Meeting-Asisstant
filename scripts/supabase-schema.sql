-- Meeting Assistant — schema for Supabase
-- Run this once in the Supabase SQL Editor before connecting the app.

CREATE TABLE IF NOT EXISTS projects (
  id          SERIAL PRIMARY KEY,
  name        TEXT        NOT NULL,
  description TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Owner of the project. ON DELETE SET NULL (not CASCADE) is deliberate: if a
-- user is blocked/deleted in Supabase Auth, their projects must NOT be
-- deleted — they just become unowned (still recoverable via SQL).
ALTER TABLE projects ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS idx_projects_user_id ON projects(user_id);

CREATE TABLE IF NOT EXISTS meetings (
  id          SERIAL PRIMARY KEY,
  project_id  INTEGER     NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  title       TEXT        NOT NULL,
  date        DATE        NOT NULL,
  notes       TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Bumped on every PATCH to the meeting (title/date/notes). Used to sort
-- projects by their most recently active meeting.
ALTER TABLE meetings ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE TABLE IF NOT EXISTS materials (
  id             SERIAL PRIMARY KEY,
  meeting_id     INTEGER NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
  type           TEXT    NOT NULL,
  filename       TEXT    NOT NULL,
  original_name  TEXT    NOT NULL,
  extracted_text TEXT,
  context_note   TEXT,
  speaker_map    JSONB,
  status         TEXT    NOT NULL DEFAULT 'processing',
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS chat_messages (
  id           SERIAL PRIMARY KEY,
  context_type TEXT    NOT NULL,
  context_id   INTEGER NOT NULL,
  role         TEXT    NOT NULL,
  content      TEXT    NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tasks (
  id          SERIAL PRIMARY KEY,
  meeting_id  INTEGER NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
  description TEXT    NOT NULL,
  assignee    TEXT,
  completed   BOOLEAN NOT NULL DEFAULT FALSE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- RLS must stay disabled — the API uses the anon key directly (see
-- .agents/memory/supabase-js-client.md), not per-user Supabase auth.
ALTER TABLE tasks DISABLE ROW LEVEL SECURITY;
