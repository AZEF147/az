-- Upgrade an existing v1 database to v2 (run once). Fresh installs use schema.sql only.
ALTER TABLE users ADD COLUMN avatar_key TEXT NOT NULL DEFAULT '';
ALTER TABLE users ADD COLUMN google_sub TEXT;
ALTER TABLE messages ADD COLUMN reply_to INTEGER;
ALTER TABLE messages ADD COLUMN file_key TEXT;
ALTER TABLE messages ADD COLUMN fwd_from TEXT;
ALTER TABLE lessons ADD COLUMN file_key TEXT NOT NULL DEFAULT '';
ALTER TABLE library ADD COLUMN file_key TEXT NOT NULL DEFAULT '';
