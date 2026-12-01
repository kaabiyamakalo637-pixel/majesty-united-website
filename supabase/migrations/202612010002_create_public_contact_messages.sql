-- Public MUFA contact form submissions.
create table if not exists public.public_contact_messages (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 100),
  email text not null check (char_length(email) between 3 and 254),
  subject text not null check (char_length(subject) between 1 and 80),
  message text not null check (char_length(message) between 10 and 3000),
  status text not null default 'new' check (status in ('new','read','replied','archived')),
  created_at timestamptz not null default now()
);

alter table public.public_contact_messages enable row level security;

-- Visitors may submit messages. They cannot read, update, or delete submissions.
drop policy if exists "Anyone can submit MUFA contact messages" on public.public_contact_messages;
create policy "Anyone can submit MUFA contact messages"
on public.public_contact_messages
for insert
to anon, authenticated
with check (
  char_length(trim(name)) between 1 and 100
  and char_length(trim(email)) between 3 and 254
  and char_length(trim(subject)) between 1 and 80
  and char_length(trim(message)) between 10 and 3000
);

-- Only authorised MUFA management can read submitted messages.
drop policy if exists "MUFA management can view contact messages" on public.public_contact_messages;
create policy "MUFA management can view contact messages"
on public.public_contact_messages
for select
to authenticated
using (public.is_management());

-- Management may update message workflow status. Visitors cannot update messages.
drop policy if exists "MUFA management can update contact messages" on public.public_contact_messages;
create policy "MUFA management can update contact messages"
on public.public_contact_messages
for update
to authenticated
using (public.is_management())
with check (public.is_management());

-- No public read, update, or delete access is granted.
