-- Baseline schema for the Wird / collective Quran reading app.
-- Apply to a Supabase project using its SQL editor. RLS is enabled on every app table.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text,
  avatar_url text,
  created_at timestamptz default now()
);

create table if not exists public.wird_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'وردي اليومي',
  daily_unit text not null default 'juz' check (daily_unit in ('juz','ayah','page','surah')),
  daily_amount numeric not null default 1,
  start_date date not null default current_date,
  end_date date,
  total_days integer,
  current_surah integer default 1,
  current_ayah integer default 1,
  current_juz integer default 1,
  is_active boolean default true,
  created_at timestamptz default now()
);

create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  invite_code text unique not null default substr(md5(random()::text), 1, 8),
  created_by uuid references auth.users(id) on delete set null,
  daily_unit text default 'juz',
  daily_amount numeric default 1,
  start_date date default current_date,
  created_at timestamptz default now()
);

create table if not exists public.group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text default 'member' check (role in ('admin','member')),
  joined_at timestamptz default now(),
  unique (group_id, user_id)
);

create table if not exists public.wird_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  plan_id uuid references public.wird_plans(id) on delete cascade,
  group_id uuid references public.groups(id) on delete set null,
  date date not null default current_date,
  surah_from integer,
  ayah_from integer,
  surah_to integer,
  ayah_to integer,
  juz integer,
  completed boolean default false,
  notes text,
  created_at timestamptz default now(),
  unique (user_id, date)
);

create table if not exists public.bookmarks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  surah integer not null,
  ayah integer not null,
  note text,
  created_at timestamptz default now()
);

create table if not exists public.last_read (
  user_id uuid primary key references auth.users(id) on delete cascade,
  surah integer not null default 1,
  ayah integer not null default 1,
  updated_at timestamptz default now()
);

alter table public.profiles enable row level security;
alter table public.wird_plans enable row level security;
alter table public.wird_progress enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.bookmarks enable row level security;
alter table public.last_read enable row level security;

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.profiles, public.wird_plans, public.wird_progress,
  public.groups, public.group_members, public.bookmarks, public.last_read to anon, authenticated;

create or replace function public.is_group_member(p_group_id uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists (
  select 1 from public.group_members gm
  where gm.group_id = p_group_id and gm.user_id = auth.uid()
); $$;
grant execute on function public.is_group_member(uuid) to anon, authenticated;

create or replace function public.join_group_by_code(p_code text)
returns uuid language plpgsql security definer set search_path = public
as $$
declare v_group_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select id into v_group_id from public.groups
  where lower(invite_code) = lower(trim(p_code));
  if v_group_id is null then raise exception 'Invitation code not found'; end if;
  insert into public.group_members (group_id, user_id, role)
  values (v_group_id, auth.uid(), 'member')
  on conflict (group_id, user_id) do nothing;
  return v_group_id;
end;
$$;
revoke all on function public.join_group_by_code(text) from public;
grant execute on function public.join_group_by_code(text) to authenticated;

-- Restrict every row to its owner, except group progress visible to group members.
drop policy if exists profiles_select_all on public.profiles;
drop policy if exists profiles_select_related on public.profiles;
create policy profiles_select_related on public.profiles for select using (
  auth.uid() = id or exists (
    select 1 from public.group_members gm
    where gm.user_id = profiles.id and public.is_group_member(gm.group_id)
  )
);
drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles for insert with check (auth.uid() = id);
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists plans_all_own on public.wird_plans;
create policy plans_all_own on public.wird_plans for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists progress_all_own on public.wird_progress;
drop policy if exists progress_manage_own on public.wird_progress;
create policy progress_manage_own on public.wird_progress for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id and (group_id is null or public.is_group_member(group_id)));
drop policy if exists progress_select_group on public.wird_progress;
create policy progress_select_group on public.wird_progress for select
  using (group_id is not null and public.is_group_member(group_id));

drop policy if exists groups_select_all on public.groups;
drop policy if exists groups_select_members on public.groups;
create policy groups_select_members on public.groups for select
  using (auth.uid() = created_by or public.is_group_member(id));
drop policy if exists groups_insert_auth on public.groups;
drop policy if exists groups_insert_creator on public.groups;
create policy groups_insert_creator on public.groups for insert with check (auth.uid() = created_by);
drop policy if exists groups_update_creator on public.groups;
create policy groups_update_creator on public.groups for update
  using (auth.uid() = created_by) with check (auth.uid() = created_by);
drop policy if exists groups_delete_creator on public.groups;
create policy groups_delete_creator on public.groups for delete using (auth.uid() = created_by);

drop policy if exists members_select_all on public.group_members;
drop policy if exists members_select_group on public.group_members;
create policy members_select_group on public.group_members for select
  using (user_id = auth.uid() or public.is_group_member(group_id));
drop policy if exists members_insert_own on public.group_members;
drop policy if exists members_insert_creator on public.group_members;
create policy members_insert_creator on public.group_members for insert with check (
  user_id = auth.uid() and exists (
    select 1 from public.groups g where g.id = group_id and g.created_by = auth.uid()
  )
);
drop policy if exists members_delete_own on public.group_members;
create policy members_delete_own on public.group_members for delete using (user_id = auth.uid());

drop policy if exists bookmarks_all_own on public.bookmarks;
create policy bookmarks_all_own on public.bookmarks for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists lastread_all_own on public.last_read;
create policy lastread_all_own on public.last_read for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, avatar_url)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
    new.raw_user_meta_data->>'avatar_url'
  ) on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

create index if not exists idx_plans_user on public.wird_plans(user_id);
create index if not exists idx_progress_user_date on public.wird_progress(user_id, date);
create index if not exists idx_members_user on public.group_members(user_id);
create index if not exists idx_members_group on public.group_members(group_id);
create index if not exists idx_bookmarks_user on public.bookmarks(user_id);
