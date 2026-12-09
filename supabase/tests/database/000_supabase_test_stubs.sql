\set ON_ERROR_STOP on
do $$ begin create role anon nologin; exception when duplicate_object then null; end $$;
do $$ begin create role authenticated nologin; exception when duplicate_object then null; end $$;
do $$ begin create role service_role nologin bypassrls; exception when duplicate_object then null; end $$;
create schema auth;
create schema extensions;
create schema storage;
create extension if not exists pgcrypto with schema extensions;
create table auth.users(id uuid primary key, email text);
create function auth.uid() returns uuid language sql stable as $fn$
select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid
$fn$;
create function auth.role() returns text language sql stable as $fn$
select current_setting('request.jwt.claim.role', true)
$fn$;
create table storage.buckets(id text primary key, name text not null, public boolean not null default false,
file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets(id), name text not null);
alter table storage.objects enable row level security;
grant select,insert on storage.objects to anon,authenticated;
create function storage.foldername(name text) returns text[] language sql immutable as $fn$
select string_to_array(name,'/')
$fn$;
grant usage on schema auth,extensions,storage to public;
grant execute on function auth.uid(),auth.role(),storage.foldername(text) to public;
