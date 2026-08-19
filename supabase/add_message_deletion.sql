-- Run in Supabase Dashboard -> SQL Editor
-- Adds support for "Delete for me" (per-user, hidden only for that user)
-- and "Delete for everyone" (content cleared for all participants).

alter table messages add column if not exists is_deleted boolean default false;
alter table messages add column if not exists deleted_for text[] default '{}';
