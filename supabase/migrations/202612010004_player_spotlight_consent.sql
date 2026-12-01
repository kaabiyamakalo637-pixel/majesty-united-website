-- Public player spotlight consent safeguards.
-- Existing albums remain unchanged except unconfirmed published player spotlights,
-- which are moved back to draft until management verifies consent.
alter table public.majesty_media_albums
  add column if not exists public_consent_confirmed boolean not null default false,
  add column if not exists public_consent_confirmed_by uuid references auth.users(id) on delete set null,
  add column if not exists public_consent_confirmed_at timestamptz;

update public.majesty_media_albums
set status = 'draft',
    published_at = null
where category = 'player_spotlight'
  and status = 'published'
  and public_consent_confirmed = false;

alter table public.majesty_media_albums
  drop constraint if exists majesty_media_albums_player_spotlight_consent_check;

alter table public.majesty_media_albums
  add constraint majesty_media_albums_player_spotlight_consent_check
  check (
    status <> 'published'
    or category <> 'player_spotlight'
    or public_consent_confirmed = true
  );

create index if not exists majesty_media_albums_public_spotlight_idx
  on public.majesty_media_albums (published_at desc)
  where category = 'player_spotlight' and status = 'published' and public_consent_confirmed = true;
