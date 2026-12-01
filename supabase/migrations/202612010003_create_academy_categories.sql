-- Editable MUFA academy categories, managed by authorised staff.
create table if not exists public.academy_categories (
 id uuid primary key default gen_random_uuid(),
 slug text not null unique,
 name text not null check (char_length(name) between 1 and 60),
 stage text not null default 'Development' check (char_length(stage) between 1 and 60),
 description text not null default '' check (char_length(description) <= 240),
 focus text not null default '' check (char_length(focus) <= 300),
 display_order integer not null default 0,
 is_active boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.academy_categories enable row level security;
drop policy if exists "Public can view active academy categories" on public.academy_categories;
create policy "Public can view active academy categories" on public.academy_categories
 for select to anon, authenticated using (is_active = true);
drop policy if exists "MUFA management can view all academy categories" on public.academy_categories;
create policy "MUFA management can view all academy categories" on public.academy_categories
 for select to authenticated using (exists(select 1 from public.staff_roles sr where sr.user_id=auth.uid() and sr.role in ('management','administrator')));
drop policy if exists "MUFA management can manage academy categories" on public.academy_categories;
create policy "MUFA management can manage academy categories" on public.academy_categories
 for all to authenticated using (exists(select 1 from public.staff_roles sr where sr.user_id=auth.uid() and sr.role in ('management','administrator')))
 with check (exists(select 1 from public.staff_roles sr where sr.user_id=auth.uid() and sr.role in ('management','administrator')));
insert into public.academy_categories(slug,name,stage,description,focus,display_order) values
 ('2017','2017','Foundation','Early-stage football and movement skills','Coordination, ball familiarity and enjoyment',1),
 ('2015','2015','Development','Building technique and confidence','Ball mastery, passing and receiving',2),
 ('2013','2013','Development','Growing game understanding','Technical ability, awareness and decisions',3),
 ('2011','2011','Development','Progressing individual performance','Game understanding, teamwork and consistency',4),
 ('2008-09','2008/09','Youth','Preparing players for the next level','Competitive preparation and progression',5),
 ('u23','U23','Transition','Supporting the move into senior football','Senior football preparation and leadership',6),
 ('seniors','Seniors','Senior','Competition, leadership and standards','Performance, discipline and leadership',7),
 ('women','Women','Women''s football','Creating space and opportunity through football','Access, player development and competition',8)
on conflict(slug) do nothing;
