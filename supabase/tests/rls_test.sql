-- LOCAL TESTING ONLY. Run after local_supabase_stub.sql and the migration:
--   psql -v ON_ERROR_STOP=1 -d <throwaway_db> -f supabase/tests/rls_test.sql
\set QUIET on
\pset tuples_only on
\pset format unaligned

create schema t;
grant usage on schema t to anon, authenticated;

-- Passes when the statement fails with the expected SQLSTATE.
create function t.fails(label text, stmt text, expected text) returns text
language plpgsql as $$
begin
  execute stmt;
  raise exception 'FAIL (statement succeeded): %', label using errcode = 'P0099';
exception
  when others then
    if sqlstate = expected then return 'PASS  ' || label; end if;
    raise exception 'FAIL: % (got % %)', label, sqlstate, sqlerrm;
end $$;

-- Passes when the statement affects exactly the expected number of rows.
create function t.affects(label text, stmt text, expected int) returns text
language plpgsql as $$
declare n int;
begin
  execute stmt;
  get diagnostics n = row_count;
  if n = expected then return 'PASS  ' || label; end if;
  raise exception 'FAIL: % (expected % rows, got %)', label, expected, n;
end $$;
grant execute on all functions in schema t to anon, authenticated;

\set A '''aaaaaaaa-0000-0000-0000-000000000001'''
\set B '''bbbbbbbb-0000-0000-0000-000000000002'''
\set CA '''c0000000-0000-0000-0000-00000000000a'''

-- Signup, performed by the role the Auth service uses
set role supabase_auth_admin;
insert into auth.users values (:A), (:B);
reset role;
select t.affects('signup creates 2 profiles', 'select 1 from public.profiles', 2);
select t.affects('signup creates 2 preference rows', 'select 1 from public.user_preferences', 2);

-- User A creates data
set role authenticated;
select set_config('request.jwt.claim.sub', :A, false) \g /dev/null
select t.affects('A updates own profile', $$update public.profiles set username='user_a'$$, 1);
select t.affects('A updates own preferences', $$update public.user_preferences set theme='dark'$$, 1);
select t.affects('A adds watchlist entry', $$insert into public.watchlist_entries(provider,provider_anime_id) values('jikan',1)$$, 1);
select t.affects('A adds episode progress', $$insert into public.episode_progress(provider,provider_anime_id,episode_number) values('anilist',1,1)$$, 1);
select t.affects('A adds review', $$insert into public.anime_reviews(provider,provider_anime_id,rating) values('jikan',1,9)$$, 1);
select t.affects('A adds collection', $$insert into public.collections(id,name) values('c0000000-0000-0000-0000-00000000000a','Fav')$$, 1);
select t.affects('A adds collection item', $$insert into public.collection_items(collection_id,provider,provider_anime_id) values('c0000000-0000-0000-0000-00000000000a','jikan',1)$$, 1);

-- Upsert in the shape the Data API produces (conflict columns re-assigned)
select t.affects('upsert of own episode works', $$
  insert into public.episode_progress(user_id,provider,provider_anime_id,episode_number,is_completed)
  values('aaaaaaaa-0000-0000-0000-000000000001','anilist',1,1,true)
  on conflict (user_id,provider,provider_anime_id,episode_number) do update set
    user_id=excluded.user_id, provider=excluded.provider,
    provider_anime_id=excluded.provider_anime_id,
    episode_number=excluded.episode_number, is_completed=excluded.is_completed$$, 1);

-- created_at is controlled by the server
update public.watchlist_entries set created_at = '2000-01-01';
select t.affects('created_at cannot be rewritten',
  $$select 1 from public.watchlist_entries where created_at > '2020-01-01'$$, 1);

-- Immutable identity columns
select t.fails('cannot give a row to another user', $$update public.watchlist_entries set user_id='bbbbbbbb-0000-0000-0000-000000000002'$$, '42501');
select t.fails('cannot change anime id', $$update public.watchlist_entries set provider_anime_id=2$$, '42501');

-- Constraints
select t.fails('duplicate watchlist entry', $$insert into public.watchlist_entries(provider,provider_anime_id) values('jikan',1)$$, '23505');
select t.fails('unknown provider', $$insert into public.watchlist_entries(provider,provider_anime_id) values('other',1)$$, '23514');
select t.fails('anime id must be positive', $$insert into public.watchlist_entries(provider,provider_anime_id) values('jikan',0)$$, '23514');
select t.fails('bad status', $$update public.watchlist_entries set status='x'$$, '23514');
select t.fails('completed before started', $$update public.watchlist_entries set started_on='2026-02-01', completed_on='2026-01-01'$$, '23514');
select t.fails('rating above 10', $$update public.anime_reviews set rating=11$$, '23514');
select t.fails('empty review', $$update public.anime_reviews set rating=null$$, '23514');
select t.fails('position beyond duration', $$update public.episode_progress set duration_seconds=10, position_seconds=11$$, '23514');
select t.fails('duplicate collection name (case/space)', $$insert into public.collections(name) values(' fav ')$$, '23505');
select t.fails('uppercase username', $$update public.profiles set username='ABC'$$, '23514');
select t.fails('non-https avatar', $$update public.profiles set avatar_url='http://x.test/a.png'$$, '23514');

-- Privileges even on own rows
select t.fails('cannot self-award achievement', $$insert into public.user_achievements(user_id,achievement_key) values('aaaaaaaa-0000-0000-0000-000000000001','pro')$$, '42501');
select t.fails('cannot insert profile', $$insert into public.profiles(id) values('aaaaaaaa-0000-0000-0000-000000000001')$$, '42501');
select t.fails('cannot delete profile', 'delete from public.profiles', '42501');
select t.fails('cannot truncate', 'truncate public.watchlist_entries', '42501');
select t.fails('cannot read auth.users', 'select * from auth.users', '42501');

-- Seed an achievement as the database owner
reset role;
insert into public.user_achievements(user_id,achievement_key) values (:A,'first_anime');
set role authenticated;
select t.affects('A reads own achievement', 'select 1 from public.user_achievements', 1);
select t.fails('cannot edit achievement', 'update public.user_achievements set earned_at=now()', '42501');
select t.fails('cannot delete achievement', 'delete from public.user_achievements', '42501');

-- User B attacks user A
select set_config('request.jwt.claim.sub', :B, false) \g /dev/null
select t.affects('B sees only own profile', 'select 1 from public.profiles', 1);
select t.affects('B sees only own preferences', 'select 1 from public.user_preferences', 1);
select t.affects('B cannot read ' || x, 'select 1 from public.' || x, 0)
from unnest(array['watchlist_entries','episode_progress','anime_reviews',
                  'collections','collection_items','user_achievements']) x;
select t.affects('B cannot update A rows in ' || x,
  format('update public.%I set updated_at=now() where user_id=%L', x, :A), 0)
from unnest(array['user_preferences','watchlist_entries','episode_progress',
                  'anime_reviews','collections','collection_items']) x;
select t.affects('B cannot update A profile', $$update public.profiles set bio='x' where id='aaaaaaaa-0000-0000-0000-000000000001'$$, 0);
select t.affects('B cannot delete A rows in ' || x, 'delete from public.' || x, 0)
from unnest(array['watchlist_entries','episode_progress','anime_reviews',
                  'collections','collection_items']) x;

select t.fails('B cannot insert as A into watchlist', $$insert into public.watchlist_entries(user_id,provider,provider_anime_id) values('aaaaaaaa-0000-0000-0000-000000000001','jikan',5)$$, '42501');
select t.fails('B cannot insert as A into episodes', $$insert into public.episode_progress(user_id,provider,provider_anime_id,episode_number) values('aaaaaaaa-0000-0000-0000-000000000001','jikan',5,1)$$, '42501');
select t.fails('B cannot insert as A into reviews', $$insert into public.anime_reviews(user_id,provider,provider_anime_id,rating) values('aaaaaaaa-0000-0000-0000-000000000001','jikan',5,1)$$, '42501');
select t.fails('B cannot insert as A into collections', $$insert into public.collections(user_id,name) values('aaaaaaaa-0000-0000-0000-000000000001','x')$$, '42501');
select t.fails('B cannot add item to A collection as self', $$insert into public.collection_items(collection_id,provider,provider_anime_id) values('c0000000-0000-0000-0000-00000000000a','jikan',7)$$, '23503');
select t.fails('B cannot add item to A collection as A', $$insert into public.collection_items(collection_id,user_id,provider,provider_anime_id) values('c0000000-0000-0000-0000-00000000000a','aaaaaaaa-0000-0000-0000-000000000001','jikan',7)$$, '42501');
select t.fails('B cannot take A username', $$update public.profiles set username='user_a'$$, '23505');

-- Authenticated role with no user id
select set_config('request.jwt.claim.sub', '', false) \g /dev/null
select t.affects('no user id sees nothing', 'select 1 from public.profiles', 0);

-- Signed-out visitor
set role anon;
select t.fails('anon cannot read ' || x, 'select 1 from public.' || x, '42501')
from unnest(array['profiles','user_preferences','watchlist_entries','episode_progress',
                  'anime_reviews','collections','collection_items','user_achievements']) x;
select t.fails('anon cannot write', $$insert into public.watchlist_entries(user_id,provider,provider_anime_id) values('aaaaaaaa-0000-0000-0000-000000000001','jikan',9)$$, '42501');

-- A's data survived B's attempts
reset role;
select t.affects('A data intact', $$
  select 1 from public.watchlist_entries, public.episode_progress,
                public.anime_reviews, public.collections, public.collection_items$$, 1);

-- Catalogue checks
select t.affects('RLS enabled on all 8 tables',
  $$select 1 from pg_class where relnamespace='public'::regnamespace and relkind='r' and relrowsecurity$$, 8);
select t.affects('no public table without RLS',
  $$select 1 from pg_class where relnamespace='public'::regnamespace and relkind='r' and not relrowsecurity$$, 0);
select t.affects('25 policies', $$select 1 from pg_policies where schemaname='public'$$, 25);
select t.affects('API roles cannot execute app functions', $$
  select 1 from pg_proc p, unnest(array['anon','authenticated']) r
  where p.pronamespace='public'::regnamespace and has_function_privilege(r,p.oid,'execute')$$, 0);

-- Account deletion removes everything belonging to that user
set role supabase_auth_admin;
delete from auth.users where id = :A;
reset role;
select t.affects('cascade delete leaves nothing for A', format($$
  select 1 from public.profiles where id=%1$L
  union all select 1 from public.user_preferences where user_id=%1$L
  union all select 1 from public.watchlist_entries where user_id=%1$L
  union all select 1 from public.episode_progress where user_id=%1$L
  union all select 1 from public.anime_reviews where user_id=%1$L
  union all select 1 from public.collections where user_id=%1$L
  union all select 1 from public.collection_items where user_id=%1$L
  union all select 1 from public.user_achievements where user_id=%1$L$$, :A), 0);
