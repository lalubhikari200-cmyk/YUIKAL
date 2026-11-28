-- YUIKAL: initial backend schema
-- Target: a NEW Supabase project (PostgreSQL 15+). Run exactly once.
-- The file is one transaction: if any statement fails, nothing is applied.
--
-- Anime are identified by (provider, provider_anime_id). The external anime
-- catalogue is not copied into this database.
--   provider = 'jikan'   -> provider_anime_id is the MyAnimeList id (mal_id)
--   provider = 'anilist' -> provider_anime_id is the AniList media id

begin;

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

-- To support another provider later, replace this domain's check constraint.
create domain public.anime_provider as text
  constraint anime_provider_allowed check (value in ('jikan', 'anilist'));

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- 1. User profiles (private: only the owner can read them)
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  username     text unique
                 constraint profiles_username_format
                 check (username ~ '^[a-z0-9_]{3,30}$'),
  display_name text
                 constraint profiles_display_name_length
                 check (char_length(btrim(display_name)) between 1 and 50),
  avatar_url   text
                 constraint profiles_avatar_url_https
                 check (avatar_url ~ '^https://' and char_length(avatar_url) <= 2048),
  bio          text
                 constraint profiles_bio_length
                 check (char_length(bio) <= 500),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- 6. User preferences and language settings (one row per user)
create table public.user_preferences (
  user_id               uuid primary key references auth.users (id) on delete cascade,
  app_language          text not null default 'en'
                          constraint preferences_app_language_format
                          check (app_language ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'),
  subtitle_language     text
                          constraint preferences_subtitle_language_format
                          check (subtitle_language ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'),
  audio_language        text
                          constraint preferences_audio_language_format
                          check (audio_language ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'),
  title_language        text not null default 'romaji'
                          constraint preferences_title_language_allowed
                          check (title_language in ('romaji', 'english', 'native')),
  theme                 text not null default 'system'
                          constraint preferences_theme_allowed
                          check (theme in ('system', 'light', 'dark')),
  notifications_enabled boolean not null default true,
  show_adult_content    boolean not null default false,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- 2. Watchlist
create table public.watchlist_entries (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null default auth.uid()
                      references auth.users (id) on delete cascade,
  provider          public.anime_provider not null,
  provider_anime_id bigint not null check (provider_anime_id > 0),
  status            text not null default 'planning'
                      constraint watchlist_status_allowed
                      check (status in ('planning', 'watching', 'completed', 'on_hold', 'dropped')),
  is_favorite       boolean not null default false,
  rewatch_count     integer not null default 0 check (rewatch_count between 0 and 1000),
  started_on        date,
  completed_on      date,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint watchlist_unique_anime unique (user_id, provider, provider_anime_id),
  constraint watchlist_date_order check (completed_on >= started_on)
);

-- 3. Episode watching progress (one row per user per episode)
create table public.episode_progress (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null default auth.uid()
                      references auth.users (id) on delete cascade,
  provider          public.anime_provider not null,
  provider_anime_id bigint not null check (provider_anime_id > 0),
  episode_number    integer not null check (episode_number between 1 and 100000),
  is_completed      boolean not null default false,
  position_seconds  integer not null default 0 check (position_seconds between 0 and 86400),
  duration_seconds  integer check (duration_seconds between 1 and 86400),
  last_watched_at   timestamptz not null default now(),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint episode_progress_unique_episode
    unique (user_id, provider, provider_anime_id, episode_number),
  constraint episode_progress_position_within_duration
    check (position_seconds <= duration_seconds)
);

-- 4. Personal ratings and reviews (private to the author)
create table public.anime_reviews (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null default auth.uid()
                      references auth.users (id) on delete cascade,
  provider          public.anime_provider not null,
  provider_anime_id bigint not null check (provider_anime_id > 0),
  rating            smallint check (rating between 1 and 10),
  review_text       text check (char_length(btrim(review_text)) between 1 and 5000),
  contains_spoilers boolean not null default false,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint anime_reviews_unique_anime unique (user_id, provider, provider_anime_id),
  constraint anime_reviews_not_empty check (rating is not null or review_text is not null)
);

-- 5. Custom collections
create table public.collections (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid()
                references auth.users (id) on delete cascade,
  name        text not null check (char_length(btrim(name)) between 1 and 80),
  description text check (char_length(description) <= 500),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  -- Target of the composite foreign key in collection_items.
  constraint collections_id_owner_unique unique (id, user_id)
);

create table public.collection_items (
  collection_id     uuid not null,
  user_id           uuid not null default auth.uid()
                      references auth.users (id) on delete cascade,
  provider          public.anime_provider not null,
  provider_anime_id bigint not null check (provider_anime_id > 0),
  position          integer not null default 0 check (position >= 0),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  primary key (collection_id, provider, provider_anime_id),
  -- An item's owner must be the owner of its collection. This stops a user
  -- from adding rows to someone else's collection, independently of RLS.
  constraint collection_items_same_owner
    foreign key (collection_id, user_id)
    references public.collections (id, user_id) on delete cascade
);

-- 7. Achievement records. Clients can only READ these; see the grants below.
create table public.user_achievements (
  user_id         uuid not null references auth.users (id) on delete cascade,
  achievement_key text not null check (achievement_key ~ '^[a-z0-9_]{2,64}$'),
  earned_at       timestamptz not null default now(),
  primary key (user_id, achievement_key)
);

-- ---------------------------------------------------------------------------
-- Indexes
-- Primary keys and unique constraints already index the rest; those starting
-- with user_id also serve RLS filters and account-deletion cascades.
-- ---------------------------------------------------------------------------

create index watchlist_user_status_idx
  on public.watchlist_entries (user_id, status, updated_at desc);

create index episode_progress_user_recent_idx
  on public.episode_progress (user_id, last_watched_at desc);

create index anime_reviews_user_recent_idx
  on public.anime_reviews (user_id, updated_at desc);

create unique index collections_user_name_unique_idx
  on public.collections (user_id, lower(btrim(name)));

create index collection_items_user_idx
  on public.collection_items (user_id);

create index collection_items_order_idx
  on public.collection_items (collection_id, position);

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

-- Server-controlled timestamps, and identity columns that may never change.
-- The columns to freeze are passed as trigger arguments. Re-sending the same
-- value is allowed, so upserts from the client keep working.
create function public.yk_protect_row()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  col text;
begin
  if tg_op = 'INSERT' then
    new.created_at := now();
  else
    foreach col in array tg_argv loop
      if (to_jsonb(new) -> col) is distinct from (to_jsonb(old) -> col) then
        raise exception 'column "%" of "%" cannot be changed', col, tg_table_name
          using errcode = '42501';
      end if;
    end loop;
    new.created_at := old.created_at;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger protect_row before insert or update on public.profiles
  for each row execute function public.yk_protect_row('id');

create trigger protect_row before insert or update on public.user_preferences
  for each row execute function public.yk_protect_row('user_id');

create trigger protect_row before insert or update on public.watchlist_entries
  for each row execute function public.yk_protect_row(
    'id', 'user_id', 'provider', 'provider_anime_id');

create trigger protect_row before insert or update on public.episode_progress
  for each row execute function public.yk_protect_row(
    'id', 'user_id', 'provider', 'provider_anime_id', 'episode_number');

create trigger protect_row before insert or update on public.anime_reviews
  for each row execute function public.yk_protect_row(
    'id', 'user_id', 'provider', 'provider_anime_id');

create trigger protect_row before insert or update on public.collections
  for each row execute function public.yk_protect_row('id', 'user_id');

create trigger protect_row before insert or update on public.collection_items
  for each row execute function public.yk_protect_row(
    'collection_id', 'user_id', 'provider', 'provider_anime_id');

-- Create the profile and preferences rows when Supabase Auth creates a user.
-- SECURITY DEFINER is needed because the Auth service role cannot write to
-- these tables. It reads only new.id, never user-supplied metadata.
create function public.yk_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id)
    on conflict (id) do nothing;
  insert into public.user_preferences (user_id) values (new.id)
    on conflict (user_id) do nothing;
  return new;
end;
$$;

create trigger yk_on_auth_user_created
  after insert on auth.users
  for each row execute function public.yk_handle_new_user();

-- Users that already existed before this migration.
insert into public.profiles (id)
  select id from auth.users on conflict (id) do nothing;
insert into public.user_preferences (user_id)
  select id from auth.users on conflict (user_id) do nothing;

-- Trigger functions are not meant to be called directly by anyone.
revoke all on function public.yk_protect_row() from public, anon, authenticated;
revoke all on function public.yk_handle_new_user() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Privileges
-- Start from nothing, then grant the minimum. Explicit grants are also what
-- makes a table reachable through the Supabase Data API.
-- Signed-out visitors (anon) get no access at all.
-- ---------------------------------------------------------------------------

revoke all on table
  public.profiles,
  public.user_preferences,
  public.watchlist_entries,
  public.episode_progress,
  public.anime_reviews,
  public.collections,
  public.collection_items,
  public.user_achievements
from public, anon, authenticated;

-- Rows are created by the signup trigger and removed with the auth user.
grant select, update on table
  public.profiles,
  public.user_preferences
to authenticated;

grant select, insert, update, delete on table
  public.watchlist_entries,
  public.episode_progress,
  public.anime_reviews,
  public.collections,
  public.collection_items
to authenticated;

-- Read only: otherwise any user could award themselves any achievement.
grant select on table public.user_achievements to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- (select auth.uid()) is evaluated once per statement instead of once per row.
-- ---------------------------------------------------------------------------

alter table public.profiles          enable row level security;
alter table public.user_preferences  enable row level security;
alter table public.watchlist_entries enable row level security;
alter table public.episode_progress  enable row level security;
alter table public.anime_reviews     enable row level security;
alter table public.collections       enable row level security;
alter table public.collection_items  enable row level security;
alter table public.user_achievements enable row level security;

-- profiles
create policy profiles_select_own on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);
create policy profiles_update_own on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- user_preferences
create policy preferences_select_own on public.user_preferences
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy preferences_update_own on public.user_preferences
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- watchlist_entries
create policy watchlist_select_own on public.watchlist_entries
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy watchlist_insert_own on public.watchlist_entries
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy watchlist_update_own on public.watchlist_entries
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy watchlist_delete_own on public.watchlist_entries
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- episode_progress
create policy episode_progress_select_own on public.episode_progress
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy episode_progress_insert_own on public.episode_progress
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy episode_progress_update_own on public.episode_progress
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy episode_progress_delete_own on public.episode_progress
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- anime_reviews
create policy anime_reviews_select_own on public.anime_reviews
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy anime_reviews_insert_own on public.anime_reviews
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy anime_reviews_update_own on public.anime_reviews
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy anime_reviews_delete_own on public.anime_reviews
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- collections
create policy collections_select_own on public.collections
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy collections_insert_own on public.collections
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy collections_update_own on public.collections
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy collections_delete_own on public.collections
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- collection_items
create policy collection_items_select_own on public.collection_items
  for select to authenticated
  using ((select auth.uid()) = user_id);
create policy collection_items_insert_own on public.collection_items
  for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy collection_items_update_own on public.collection_items
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy collection_items_delete_own on public.collection_items
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- user_achievements (no insert/update/delete policy on purpose)
create policy achievements_select_own on public.user_achievements
  for select to authenticated
  using ((select auth.uid()) = user_id);

commit;
