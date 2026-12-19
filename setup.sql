-- Road to Fall 2027: database setup.
-- Run in Supabase: SQL Editor > New query > paste all of this > Run.
-- Safe to run again after an update: it keeps your saved progress.

-- 1. Who may use the site. Add emails in README step 4, not here.
--    role 'editor' can change progress; role 'viewer' can watch and send cheers.
create table if not exists public.members (email text primary key);
alter table public.members add column if not exists role text not null default 'editor';

-- 2. Where progress is kept.
create table if not exists public.items  (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.custom (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.videos (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
create table if not exists public.cheers (id text primary key, data jsonb not null, updated_at timestamptz not null default now());
-- Scholarship leads from the weekly search (written by the scheduled task).
create table if not exists public.leads  (id text primary key, data jsonb not null, updated_at timestamptz not null default now());

-- 3. Membership checks for the signed-in person (kept in a private schema, not callable from the web).
create schema if not exists private;
grant usage on schema private to authenticated;
create or replace function private.is_member() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members where lower(email) = lower(auth.jwt() ->> 'email'));
$$;
create or replace function private.is_editor() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members where lower(email) = lower(auth.jwt() ->> 'email') and role = 'editor');
$$;
revoke all on function private.is_member(), private.is_editor() from public, anon;
grant execute on function private.is_member(), private.is_editor() to authenticated;

-- 4. Members can read; only editors change progress; every member can cheer.
alter table public.members enable row level security;
alter table public.items   enable row level security;
alter table public.custom  enable row level security;
alter table public.leads   enable row level security;
alter table public.videos  enable row level security;
alter table public.cheers  enable row level security;

drop policy if exists "see own membership" on public.members;
create policy "see own membership" on public.members for select to authenticated
  using (lower(email) = lower(auth.jwt() ->> 'email'));

do $$
declare t text;
begin
  foreach t in array array['items','custom','videos','leads'] loop
    execute format('drop policy if exists "members read" on public.%I', t);
    execute format('drop policy if exists "editors write" on public.%I', t);
    execute format('create policy "members read" on public.%I for select to authenticated using (private.is_member())', t);
    execute format('create policy "editors write" on public.%I for all to authenticated using (private.is_editor()) with check (private.is_editor())', t);
  end loop;
end $$;

drop policy if exists "members read" on public.cheers;
drop policy if exists "members cheer" on public.cheers;
drop policy if exists "editors tidy" on public.cheers;
create policy "members read"  on public.cheers for select to authenticated using (private.is_member());
create policy "members cheer" on public.cheers for insert to authenticated with check (private.is_member());
create policy "editors tidy"  on public.cheers for delete to authenticated using (private.is_editor());

-- 5. Private storage for audition videos (50 MB a file): members watch, editors upload.
insert into storage.buckets (id, name, public, file_size_limit)
values ('videos', 'videos', false, 52428800)
on conflict (id) do nothing;

drop policy if exists "members manage videos" on storage.objects;
drop policy if exists "members watch videos" on storage.objects;
drop policy if exists "editors manage videos" on storage.objects;
create policy "members watch videos" on storage.objects for select to authenticated
  using (bucket_id = 'videos' and private.is_member());
create policy "editors manage videos" on storage.objects for all to authenticated
  using (bucket_id = 'videos' and private.is_editor())
  with check (bucket_id = 'videos' and private.is_editor());

-- 6. Live updates, so everyone sees changes without reloading.
do $$
declare t text;
begin
  foreach t in array array['items','custom','videos','cheers','leads'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;
