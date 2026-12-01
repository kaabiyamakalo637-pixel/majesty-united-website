-- Public player spotlight consent safeguards.
-- Existing albums remain unchanged. Existing spotlight albums default to unconfirmed
-- and require management confirmation before publication.
alter table public.majesty_media_albums
  add column if not exists public_consent_confirmed boolean not null default false,
  add column if not exists public_consent_confirmed_by uuid references auth.users(id) on delete set null,
  add column if not exists public_consent_confirmed_at timestamptz;

create index if not exists majesty_media_albums_public_spotlight_idx
  on public.majesty_media_albums (published_at desc)
  where category = 'player_spotlight' and status = 'published' and public_consent_confirmed = true;
