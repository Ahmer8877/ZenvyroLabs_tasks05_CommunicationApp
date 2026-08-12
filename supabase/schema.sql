-- ============================================================
-- Chronicle App - Supabase Database Schema
-- MANUAL STEP: Run this whole file in Supabase Dashboard ->
-- SQL Editor -> New Query -> paste -> Run.
-- ============================================================

-- 1. PROFILES (extends built-in auth.users)
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  email text not null,
  photo_url text default '',
  bio text default 'Hey there! I am using Chronicle.',
  status text default 'offline',
  last_seen timestamptz default now()
);

-- 2. CHATS
create table if not exists chats (
  id uuid primary key,
  is_group boolean default false,
  group_name text default '',
  group_photo_url text default '',
  last_message text default '',
  last_message_type text default 'text',
  last_message_time timestamptz default now(),
  last_message_sender_id uuid,
  created_at timestamptz default now()
);

-- 3. CHAT PARTICIPANTS (many-to-many between users and chats)
create table if not exists chat_participants (
  chat_id uuid references chats(id) on delete cascade,
  user_id uuid references profiles(id) on delete cascade,
  primary key (chat_id, user_id)
);

-- 4. MESSAGES (includes Time Capsule fields)
create table if not exists messages (
  id uuid primary key,
  chat_id uuid references chats(id) on delete cascade,
  sender_id uuid references profiles(id),
  sender_name text,
  text text default '',
  type text default 'text',            -- text, image, video, file, capsule
  media_url text default '',
  timestamp timestamptz default now(),
  read_by text[] default '{}',
  is_capsule boolean default false,
  unlock_time timestamptz,
  capsule_title text default ''
);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table profiles enable row level security;
alter table chats enable row level security;
alter table chat_participants enable row level security;
alter table messages enable row level security;

-- Profiles: everyone can read (for search), only owner can update
create policy "Profiles are viewable by everyone" on profiles
  for select using (true);
create policy "Users can update their own profile" on profiles
  for update using (auth.uid() = id);
create policy "Users can insert their own profile" on profiles
  for insert with check (auth.uid() = id);

-- Chats: only participants can view
create policy "Participants can view their chats" on chats
  for select using (
    exists (select 1 from chat_participants cp where cp.chat_id = id and cp.user_id = auth.uid())
  );
create policy "Authenticated users can create chats" on chats
  for insert with check (auth.uid() is not null);
create policy "Participants can update their chats" on chats
  for update using (
    exists (select 1 from chat_participants cp where cp.chat_id = id and cp.user_id = auth.uid())
  );

-- Chat participants
create policy "Participants can view participant rows" on chat_participants
  for select using (
    exists (select 1 from chat_participants cp where cp.chat_id = chat_id and cp.user_id = auth.uid())
  );
create policy "Authenticated users can add participants" on chat_participants
  for insert with check (auth.uid() is not null);

-- Messages: only participants of the chat can read/write
create policy "Participants can view messages" on messages
  for select using (
    exists (select 1 from chat_participants cp where cp.chat_id = messages.chat_id and cp.user_id = auth.uid())
  );
create policy "Participants can send messages" on messages
  for insert with check (
    exists (select 1 from chat_participants cp where cp.chat_id = messages.chat_id and cp.user_id = auth.uid())
  );
create policy "Participants can update messages (read receipts)" on messages
  for update using (
    exists (select 1 from chat_participants cp where cp.chat_id = messages.chat_id and cp.user_id = auth.uid())
  );

-- ============================================================
-- REALTIME: enable realtime replication for live updates
-- ============================================================
alter publication supabase_realtime add table chats;
alter publication supabase_realtime add table messages;

-- ============================================================
-- STORAGE BUCKETS
-- MANUAL STEP: Also create these two buckets from Dashboard ->
-- Storage -> New bucket (or this SQL does it too):
-- ============================================================
insert into storage.buckets (id, name, public) values ('avatars', 'avatars', true)
  on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('chat-media', 'chat-media', true)
  on conflict (id) do nothing;

create policy "Avatar images are publicly accessible" on storage.objects
  for select using (bucket_id = 'avatars');
create policy "Users can upload their own avatar" on storage.objects
  for insert with check (bucket_id = 'avatars' and auth.uid() is not null);

create policy "Chat media is publicly accessible" on storage.objects
  for select using (bucket_id = 'chat-media');
create policy "Authenticated users can upload chat media" on storage.objects
  for insert with check (bucket_id = 'chat-media' and auth.uid() is not null);
