-- Run in Supabase Dashboard -> SQL Editor
-- WhatsApp-style Status feature: text/image posts that expire after 24
-- hours, with per-viewer tracking so the owner can see who viewed it.

-- 1. STATUSES
create table if not exists statuses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  type text not null default 'text', -- 'text' or 'image'
  media_url text default '',
  text_content text default '',
  background_color text default '#3B1E5E', -- hex, used for text statuses
  created_at timestamptz default now(),
  expires_at timestamptz default (now() + interval '24 hours')
);

create index if not exists idx_statuses_user on statuses(user_id);
create index if not exists idx_statuses_expires on statuses(expires_at);

-- 2. STATUS VIEWS (who has seen which status)
create table if not exists status_views (
  status_id uuid references statuses(id) on delete cascade,
  viewer_id uuid references profiles(id) on delete cascade,
  viewed_at timestamptz default now(),
  primary key (status_id, viewer_id)
);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table statuses enable row level security;
alter table status_views enable row level security;

-- Statuses: visible to everyone (like WhatsApp contacts), but only the
-- owner can create/delete their own.
create policy "Statuses are viewable by everyone" on statuses
  for select using (true);
create policy "Users can create their own statuses" on statuses
  for insert with check (auth.uid() = user_id);
create policy "Users can delete their own statuses" on statuses
  for delete using (auth.uid() = user_id);

-- Status views: a viewer can insert their own view record; the status
-- owner can see who viewed their status; a viewer can see their own
-- view record too.
create policy "Viewers can record a view" on status_views
  for insert with check (auth.uid() = viewer_id);
create policy "Owner and viewer can see view records" on status_views
  for select using (
    auth.uid() = viewer_id
    or exists (select 1 from statuses s where s.id = status_id and s.user_id = auth.uid())
  );

-- ============================================================
-- REALTIME
-- ============================================================
alter publication supabase_realtime add table statuses;
alter publication supabase_realtime add table status_views;

-- ============================================================
-- STORAGE BUCKET for status images
-- ============================================================
insert into storage.buckets (id, name, public) values ('status-media', 'status-media', true)
  on conflict (id) do nothing;

create policy "Status media is publicly accessible" on storage.objects
  for select using (bucket_id = 'status-media');
create policy "Authenticated users can upload status media" on storage.objects
  for insert with check (bucket_id = 'status-media' and auth.uid() is not null);
