-- Road to Fall 2027: database setup.
-- Run once in Supabase: SQL Editor > New query > paste all of this > Run.

-- 1. Who may use the site. Add emails in README step 4, not here.
create table if not exists public.members (email text primary key);

-- 2. Where progress is kept.
create table if not exists public.items  (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.custom (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.videos (id text primary key, data jsonb not null, updated_at timestamptz not null default now());

-- 3. True only for a signed-in person whose email is on the members list.
create or replace function public.is_member() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members where lower(email) = lower(auth.jwt() ->> 'email'));
$$;

-- 4. Lock every table to members only.
alter table public.members enable row level security;
alter table public.items   enable row level security;
alter table public.custom  enable row level security;
alter table public.videos  enable row level security;

drop policy if exists "see own membership" on public.members;
create policy "see own membership" on public.members for select to authenticated
  using (lower(email) = lower(auth.jwt() ->> 'email'));

drop policy if exists "members only" on public.items;
create policy "members only" on public.items  for all to authenticated using (public.is_member()) with check (public.is_member());
drop policy if exists "members only" on public.custom;
create policy "members only" on public.custom for all to authenticated using (public.is_member()) with check (public.is_member());
drop policy if exists "members only" on public.videos;
create policy "members only" on public.videos for all to authenticated using (public.is_member()) with check (public.is_member());

-- 5. Private storage for audition videos (50 MB a file).
insert into storage.buckets (id, name, public, file_size_limit)
values ('videos', 'videos', false, 52428800)
on conflict (id) do nothing;

drop policy if exists "members manage videos" on storage.objects;
create policy "members manage videos" on storage.objects for all to authenticated
  using (bucket_id = 'videos' and public.is_member())
  with check (bucket_id = 'videos' and public.is_member());

-- 6. Live updates, so each person sees the other's changes without reloading.
do $$ begin
  alter publication supabase_realtime add table public.items, public.custom, public.videos;
exception when duplicate_object then null;
end $$;
