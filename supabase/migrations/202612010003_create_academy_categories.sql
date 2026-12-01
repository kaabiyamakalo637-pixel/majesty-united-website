-- Extend the existing MUFA academy_categories table safely.
-- Preserve all existing category UUIDs, names, active flags, and display order.
-- The table and its existing RLS policies already exist in the MUFA database.

alter table public.academy_categories
  add column if not exists slug text,
  add column if not exists stage text not null default 'Development',
  add column if not exists description text not null default '',
  add column if not exists focus text not null default '';

-- Generate slugs only for existing rows that do not already have one.
update public.academy_categories
set slug = trim(both '-' from regexp_replace(
  regexp_replace(lower(name), '[^a-z0-9]+', '-', 'g'),
  '-+', '-', 'g'
))
where slug is null or slug = '';

-- Enforce unique, non-null slugs without replacing existing category records.
create unique index if not exists academy_categories_slug_uidx
  on public.academy_categories (slug);

alter table public.academy_categories
  alter column slug set not null;

-- Existing RLS policies are intentionally left unchanged.
-- Confirm the current staff_roles role values before changing permissions.
