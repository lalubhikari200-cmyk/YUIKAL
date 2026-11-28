-- LOCAL TESTING ONLY. NEVER run this on a real Supabase project.
-- Imitates just enough of Supabase (roles, auth.users, auth.uid, the older
-- permissive default grants) to test the migration on plain PostgreSQL.

create role anon nologin;
create role authenticated nologin;
create role supabase_auth_admin nologin;

create schema auth;
create table auth.users (id uuid primary key);

create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;

grant usage on schema auth to anon, authenticated, supabase_auth_admin;
grant usage on schema public to anon, authenticated;
grant insert, delete, select on auth.users to supabase_auth_admin;

-- Worst case: every new public object is open to the API roles by default.
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant all on functions to anon, authenticated;
