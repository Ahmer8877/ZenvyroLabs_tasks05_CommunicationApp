-- Run in Supabase Dashboard -> SQL Editor
-- Connection Request system: two users must connect (like LinkedIn) before
-- they can chat. Also restricts Status visibility to connected users only.

-- 1. CONNECTION REQUESTS
create table if not exists connection_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references profiles(id) on delete cascade,
  receiver_id uuid references profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Only one active (pending or accepted) relationship allowed between any
-- two users at a time - regardless of who sent it. Declined/cancelled
-- requests don't count, so a fresh request can be sent again later.
create unique index if not exists uq_connection_pair
  on connection_requests (least(sender_id, receiver_id), greatest(sender_id, receiver_id))
  where status in ('pending', 'accepted');

create index if not exists idx_connection_sender on connection_requests(sender_id);
create index if not exists idx_connection_receiver on connection_requests(receiver_id);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table connection_requests enable row level security;

create policy "Participants can view their connection requests" on connection_requests
  for select using (auth.uid() = sender_id or auth.uid() = receiver_id);

create policy "Users can send connection requests" on connection_requests
  for insert with check (auth.uid() = sender_id);

create policy "Participants can update their connection requests" on connection_requests
  for update using (auth.uid() = sender_id or auth.uid() = receiver_id);

-- Realtime, so the requests screen and sent-request notifications update live
alter publication supabase_realtime add table connection_requests;

-- ============================================================
-- ONE-TIME MIGRATION: mark existing 1:1 chats as already "accepted"
-- connections, so people you already chat with aren't suddenly blocked.
-- ============================================================
insert into connection_requests (sender_id, receiver_id, status)
select cp1.user_id, cp2.user_id, 'accepted'
from chat_participants cp1
join chat_participants cp2 on cp1.chat_id = cp2.chat_id and cp1.user_id < cp2.user_id
join chats c on c.id = cp1.chat_id and c.is_group = false
where not exists (
  select 1 from connection_requests cr
  where (cr.sender_id = cp1.user_id and cr.receiver_id = cp2.user_id)
     or (cr.sender_id = cp2.user_id and cr.receiver_id = cp1.user_id)
);

-- ============================================================
-- STATUS VISIBILITY: only show statuses to connected users
-- (replaces the old "viewable by everyone" policy)
-- ============================================================
drop policy if exists "Statuses are viewable by everyone" on statuses;

create policy "Statuses are viewable by the owner and their connections" on statuses
  for select using (
    auth.uid() = user_id
    or exists (
      select 1 from connection_requests cr
      where cr.status = 'accepted'
        and (
          (cr.sender_id = auth.uid() and cr.receiver_id = statuses.user_id)
          or (cr.receiver_id = auth.uid() and cr.sender_id = statuses.user_id)
        )
    )
  );
