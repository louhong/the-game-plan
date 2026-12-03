-- The Game Plan: first database setup.
-- Run this whole file once in the Supabase SQL Editor.
--
-- Model: one adult account -> one household -> 1 to 4 players.
-- Kids do not log in. They are player rows under the parent's household.

-- ---------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  adult_confirmed boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.households (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users (id) on delete cascade,
  name text not null default 'My family' check (char_length(name) between 1 and 40),
  created_at timestamptz not null default now()
);

create table public.players (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  nickname text not null check (char_length(nickname) between 1 and 20),
  avatar text not null default 'star',
  -- Only the birth year, never a full birthday. NULL = adult player.
  birth_year smallint check (birth_year between 1900 and 2100),
  anchor_level smallint not null check (anchor_level between 1 and 5),
  level smallint not null check (level between 1 and 5),
  step smallint not null default 0 check (step between 0 and 2),
  streak_good smallint not null default 0 check (streak_good >= 0),
  streak_bad smallint not null default 0 check (streak_bad >= 0),
  sort_order smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index players_household_idx on public.players (household_id);

create table public.game_nights (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  player_ids uuid[] not null check (cardinality(player_ids) between 1 and 4),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  winner_player_id uuid references public.players (id) on delete set null
);
create index game_nights_household_idx on public.game_nights (household_id);

create table public.round_results (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  game_night_id uuid not null references public.game_nights (id) on delete cascade,
  player_id uuid not null references public.players (id) on delete cascade,
  game_id text not null,
  level smallint not null check (level between 1 and 5),
  step smallint not null check (step between 0 and 2),
  outcome text not null check (outcome in ('good', 'neutral', 'bad')),
  score integer not null default 0,
  gems_delta integer not null default 0,
  created_at timestamptz not null default now()
);
create index round_results_player_idx on public.round_results (player_id);
create index round_results_night_idx on public.round_results (game_night_id);

-- ---------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------

-- A new sign-up gets a profile and a household automatically.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, adult_confirmed)
  values (new.id, coalesce((new.raw_user_meta_data ->> 'adult_confirmed')::boolean, false));

  insert into public.households (owner_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Max 4 players per household.
-- Note: an upsert fires BEFORE INSERT triggers even when it updates a row,
-- so an existing player id is allowed through.
create function public.enforce_player_limit()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (select 1 from public.players where id = new.id) then
    return new;
  end if;
  if (select count(*) from public.players where household_id = new.household_id) >= 4 then
    raise exception 'A household can have at most 4 players';
  end if;
  return new;
end;
$$;

create trigger players_limit
  before insert on public.players
  for each row execute function public.enforce_player_limit();

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger players_updated_at
  before update on public.players
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------
-- Row level security: an account sees only its own household data.
-- ---------------------------------------------------------------

create function public.owns_household(hid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.households h
    where h.id = hid and h.owner_id = (select auth.uid())
  );
$$;

alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.players enable row level security;
alter table public.game_nights enable row level security;
alter table public.round_results enable row level security;

create policy "read own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "update own profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "read own household" on public.households
  for select to authenticated using (owner_id = (select auth.uid()));
create policy "rename own household" on public.households
  for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

create policy "players in own household" on public.players
  for all to authenticated
  using (public.owns_household(household_id))
  with check (public.owns_household(household_id));

create policy "game nights in own household" on public.game_nights
  for all to authenticated
  using (public.owns_household(household_id))
  with check (public.owns_household(household_id));

create policy "results in own household" on public.round_results
  for all to authenticated
  using (public.owns_household(household_id))
  with check (public.owns_household(household_id));

-- ---------------------------------------------------------------
-- Account deletion (Apple requires an in-app delete option).
-- Deleting the auth user cascades to every table above.
-- ---------------------------------------------------------------

create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from auth.users where id = (select auth.uid());
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
