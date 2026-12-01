-- Majesty United partner directory and logo storage
create table if not exists public.club_partners (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  tier text not null default 'Community Supporter' check (tier in ('Principal Partner','Official Partner','Community Supporter')),
  description text,
  website_url text,
  logo_path text,
  display_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists club_partners_public_order_idx
  on public.club_partners (is_active, display_order, created_at desc);
alter table public.club_partners enable row level security;
drop policy if exists "Public can view active club partners" on public.club_partners;
create policy "Public can view active club partners"
  on public.club_partners for select to anon, authenticated
  using (is_active = true);

drop policy if exists "MUFA management can view all club partners" on public.club_partners;
create policy "MUFA management can view all club partners"
  on public.club_partners for select to authenticated
  using (exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ));
drop policy if exists "MUFA management can manage club partners" on public.club_partners;
create policy "MUFA management can manage club partners"
  on public.club_partners for all to authenticated
  using (exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ))
  with check (exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ));
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('partner-logos','partner-logos',true,5242880,array['image/png','image/jpeg','image/webp','image/svg+xml'])
on conflict (id) do update set public=true, file_size_limit=5242880,
  allowed_mime_types=array['image/png','image/jpeg','image/webp','image/svg+xml'];
drop policy if exists "Public can view partner logos" on storage.objects;
create policy "Public can view partner logos"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'partner-logos');
drop policy if exists "MUFA management can upload partner logos" on storage.objects;
create policy "MUFA management can upload partner logos"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'partner-logos' and exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ));
drop policy if exists "MUFA management can update partner logos" on storage.objects;
create policy "MUFA management can update partner logos"
  on storage.objects for update to authenticated
  using (bucket_id = 'partner-logos' and exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ))
  with check (bucket_id = 'partner-logos' and exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ));
drop policy if exists "MUFA management can delete partner logos" on storage.objects;
create policy "MUFA management can delete partner logos"
  on storage.objects for delete to authenticated
  using (bucket_id = 'partner-logos' and exists (
    select 1 from public.staff_roles sr
    where sr.user_id = auth.uid()
      and sr.role in ('management','administrator')
  ));
