-- Global Services Network: initial secure marketplace schema.
-- Generated with Supabase CLI 3.5.0. Local/disposable validation only; never apply directly to hosted production.

begin;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;
create extension if not exists pgcrypto with schema extensions;

create table public.countries (
  code text primary key check (code ~ '^[A-Z]{2}$'),
  name text not null,
  default_currency text not null check (default_currency ~ '^[A-Z]{3}$'),
  default_locale text not null default 'en',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.service_categories (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.service_categories(id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name text not null, description text, display_order integer not null default 0,
  is_active boolean not null default true, created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(), check (parent_id is null or parent_id <> id)
);
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (length(trim(display_name)) between 1 and 100),
  avatar_path text, country_code text references public.countries(code) on delete restrict,
  province text, district text, locality text,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table private.profile_contacts (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text, phone text, preferred_contact text not null default 'IN_APP'
    check (preferred_contact in ('IN_APP','EMAIL','PHONE')),
  updated_at timestamptz not null default now(),
  check (email is null or length(email) <= 254), check (phone is null or length(phone) <= 32)
);
create table private.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('CUSTOMER','PROVIDER','MODERATOR','ADMIN')),
  assigned_at timestamptz not null default now(),
  assigned_by uuid references auth.users(id) on delete set null, primary key (user_id, role)
);
create table public.provider_accounts (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null unique references auth.users(id) on delete restrict,
  provider_type text not null check (provider_type in ('INDIVIDUAL','BUSINESS')),
  public_business_name text, status text not null default 'DRAFT'
    check (status in ('DRAFT','PENDING_REVIEW','APPROVED','SUSPENDED')),
  verification_status text not null default 'UNVERIFIED'
    check (verification_status in ('UNVERIFIED','CONTACT_CONFIRMED','DOCUMENTS_VERIFIED')),
  country_code text not null references public.countries(code) on delete restrict,
  province text, district text, locality text, public_description text,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check (provider_type <> 'BUSINESS' or nullif(trim(public_business_name), '') is not null),
  check (public_description is null or length(public_description) <= 2000)
);
create table public.provider_services (
  id uuid primary key default gen_random_uuid(),
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  category_id uuid not null references public.service_categories(id) on delete restrict,
  title text not null check (length(trim(title)) between 3 and 120),
  description text not null check (length(trim(description)) between 10 and 3000),
  indicative_price numeric(12,2) check (indicative_price is null or indicative_price >= 0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  service_area text not null check (length(trim(service_area)) between 2 and 160),
  status text not null default 'DRAFT' check (status in ('DRAFT','ACTIVE','SUSPENDED')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table private.verification_submissions (
  id uuid primary key default gen_random_uuid(),
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  submitted_by uuid not null references auth.users(id) on delete restrict,
  status text not null default 'PENDING'
    check (status in ('PENDING','UNDER_REVIEW','APPROVED','REJECTED','WITHDRAWN')),
  evidence_object_keys text[] not null default '{}',
  reviewer_id uuid references auth.users(id) on delete set null, reviewer_note text,
  submitted_at timestamptz not null default now(), reviewed_at timestamptz,
  check (cardinality(evidence_object_keys) <= 5),
  check (reviewer_note is null or length(reviewer_note) <= 2000)
);
create table public.enquiries (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete restrict,
  category_id uuid not null references public.service_categories(id) on delete restrict,
  country_code text not null references public.countries(code) on delete restrict,
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  province text, district text, locality text,
  service_area text not null check (length(trim(service_area)) between 2 and 160),
  title text not null check (length(trim(title)) between 5 and 140),
  description text not null check (length(trim(description)) between 20 and 4000),
  status text not null default 'OPEN' check (status in ('OPEN','CLOSED','CANCELLED')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  closed_at timestamptz
);
create table private.enquiry_invites (
  enquiry_id uuid not null references public.enquiries(id) on delete cascade,
  provider_account_id uuid not null references public.provider_accounts(id) on delete cascade,
  invited_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(), primary key (enquiry_id, provider_account_id)
);
create table public.quotes (
  id uuid primary key default gen_random_uuid(),
  enquiry_id uuid not null references public.enquiries(id) on delete restrict,
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  submitted_by uuid not null references auth.users(id) on delete restrict,
  scope_snapshot text not null check (length(trim(scope_snapshot)) between 10 and 3000),
  amount numeric(12,2) not null check (amount >= 0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  valid_until timestamptz not null,
  status text not null default 'SUBMITTED'
    check (status in ('SUBMITTED','ACCEPTED','DECLINED','WITHDRAWN','EXPIRED')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  unique (enquiry_id, provider_account_id), check (valid_until > created_at)
);
create table public.jobs (
  id uuid primary key default gen_random_uuid(),
  enquiry_id uuid not null unique references public.enquiries(id) on delete restrict,
  quote_id uuid not null unique references public.quotes(id) on delete restrict,
  customer_id uuid not null references auth.users(id) on delete restrict,
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  scope_snapshot text not null, agreed_amount numeric(12,2) not null check (agreed_amount >= 0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  status text not null default 'AGREED' check (status in ('AGREED','IN_PROGRESS','COMPLETED','CANCELLED')),
  agreed_at timestamptz not null default now(), started_at timestamptz,
  completed_at timestamptz, cancelled_at timestamptz, created_at timestamptz not null default now()
);
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  enquiry_id uuid references public.enquiries(id) on delete restrict,
  job_id uuid references public.jobs(id) on delete restrict,
  customer_id uuid not null references auth.users(id) on delete restrict,
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  created_at timestamptz not null default now(),
  check ((enquiry_id is not null)::integer + (job_id is not null)::integer = 1),
  unique (enquiry_id), unique (job_id)
);
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete restrict,
  sender_id uuid not null references auth.users(id) on delete restrict,
  body text not null check (length(trim(body)) between 1 and 4000),
  created_at timestamptz not null default now()
);
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null unique references public.jobs(id) on delete restrict,
  customer_id uuid not null references auth.users(id) on delete restrict,
  provider_account_id uuid not null references public.provider_accounts(id) on delete restrict,
  rating smallint not null check (rating between 1 and 5),
  body text check (body is null or length(body) <= 2000),
  status text not null default 'PENDING' check (status in ('PENDING','PUBLISHED','HIDDEN')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table private.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete restrict,
  target_type text not null check (target_type in ('PROFILE','SERVICE','ENQUIRY','MESSAGE','REVIEW')),
  target_id uuid not null, reason text not null check (length(trim(reason)) between 5 and 1000),
  status text not null default 'OPEN' check (status in ('OPEN','UNDER_REVIEW','RESOLVED','DISMISSED')),
  created_at timestamptz not null default now()
);
create table private.moderation_actions (
  id uuid primary key default gen_random_uuid(),
  moderator_id uuid not null references auth.users(id) on delete restrict,
  target_type text not null, target_id uuid not null, action text not null,
  reason text not null check (length(trim(reason)) between 5 and 2000),
  created_at timestamptz not null default now()
);
create table private.audit_events (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  event_type text not null, target_type text not null, target_id text not null,
  metadata jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);

create index provider_services_discovery_idx on public.provider_services(category_id, status);
create index enquiries_open_discovery_idx on public.enquiries(country_code, category_id, status, created_at desc);
create index quotes_enquiry_idx on public.quotes(enquiry_id, status);
create index jobs_customer_idx on public.jobs(customer_id, status);
create index jobs_provider_idx on public.jobs(provider_account_id, status);
create index messages_conversation_created_idx on public.messages(conversation_id, created_at);
create index reviews_provider_idx on public.reviews(provider_account_id, status);
create index verification_provider_idx on private.verification_submissions(provider_account_id, submitted_at desc);
insert into public.countries(code,name,default_currency,default_locale)
values ('PG','Papua New Guinea','PGK','en-PG') on conflict (code) do nothing;

create function private.has_role(p_user_id uuid,p_role text) returns boolean
language sql stable security definer set search_path=''
as $$ select exists(select 1 from private.user_roles where user_id=p_user_id and role=p_role); $$;
create function private.is_staff() returns boolean language sql stable security definer set search_path=''
as $$ select private.has_role(auth.uid(),'ADMIN') or private.has_role(auth.uid(),'MODERATOR'); $$;
create function private.owns_provider(p_id uuid) returns boolean language sql stable security definer set search_path=''
as $$ select exists(select 1 from public.provider_accounts where id=p_id and owner_user_id=auth.uid()); $$;
create function private.is_enquiry_invited(p_id uuid) returns boolean language sql stable security definer set search_path=''
as $$ select exists(select 1 from private.enquiry_invites i join public.provider_accounts p on p.id=i.provider_account_id
where i.enquiry_id=p_id and p.owner_user_id=auth.uid()); $$;
create function private.is_conversation_participant(p_id uuid) returns boolean language sql stable security definer set search_path=''
as $$ select exists(select 1 from public.conversations c where c.id=p_id
and (c.customer_id=auth.uid() or private.owns_provider(c.provider_account_id))); $$;
create function private.can_read_verification_object(p_name text) returns boolean language sql stable security definer set search_path=''
as $$ select private.is_staff() or exists(select 1 from private.verification_submissions s
join public.provider_accounts p on p.id=s.provider_account_id where p.owner_user_id=auth.uid()
and p.owner_user_id::text=split_part(p_name,'/',1) and p_name=any(s.evidence_object_keys)); $$;

create function private.can_upload_verification_object(p_name text) returns boolean
language plpgsql volatile security definer set search_path=''
as $fn$
declare v_submission text; v_user text;
begin
  if auth.uid() is null then return false; end if;
  v_user:=auth.uid()::text;
  if split_part(p_name,'/',1)<>v_user then return false; end if;
  v_submission:=split_part(p_name,'/',2);
  if v_submission='' or split_part(p_name,'/',3)='' or split_part(p_name,'/',4)<>'' then return false; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_user||':'||v_submission,0));
  return exists(
    select 1 from private.verification_submissions s
    join public.provider_accounts p on p.id=s.provider_account_id
    where s.id::text=v_submission and s.submitted_by=auth.uid()
      and p.owner_user_id=auth.uid() and s.status='PENDING'
  ) and (
    select count(*) from storage.objects o
    where o.bucket_id='verification-evidence'
      and split_part(o.name,'/',1)=v_user
      and split_part(o.name,'/',2)=v_submission
  )<5;
end;
$fn$;

create function public.set_updated_at() returns trigger language plpgsql set search_path=''
as $$ begin new.updated_at:=now(); return new; end; $$;
create trigger countries_updated_at before update on public.countries for each row execute function public.set_updated_at();
create trigger categories_updated_at before update on public.service_categories for each row execute function public.set_updated_at();
create trigger profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();
create trigger providers_updated_at before update on public.provider_accounts for each row execute function public.set_updated_at();
create trigger services_updated_at before update on public.provider_services for each row execute function public.set_updated_at();
create trigger enquiries_updated_at before update on public.enquiries for each row execute function public.set_updated_at();
create trigger quotes_updated_at before update on public.quotes for each row execute function public.set_updated_at();
create trigger reviews_updated_at before update on public.reviews for each row execute function public.set_updated_at();

create function private.guard_provider_insert() returns trigger language plpgsql security definer set search_path=''
as $fn$ begin
if new.owner_user_id is distinct from auth.uid() or new.status<>'DRAFT' or new.verification_status<>'UNVERIFIED'
then raise exception 'Provider accounts must start as owner-controlled drafts'; end if;
return new; end; $fn$;
create trigger provider_insert_guard before insert on public.provider_accounts for each row execute function private.guard_provider_insert();

create function private.guard_provider_update() returns trigger language plpgsql security definer set search_path=''
as $$ begin
if auth.uid()=old.owner_user_id and not private.is_staff() and
(new.owner_user_id is distinct from old.owner_user_id or new.provider_type is distinct from old.provider_type
or new.status is distinct from old.status or new.verification_status is distinct from old.verification_status)
then raise exception 'Protected provider fields require staff approval'; end if; return new; end; $$;
create trigger provider_guard before update on public.provider_accounts for each row execute function private.guard_provider_update();

create function private.guard_service_write() returns trigger language plpgsql security definer set search_path=''
as $$ declare v_owner uuid; v_status text; begin
select owner_user_id,status into v_owner,v_status from public.provider_accounts where id=new.provider_account_id;
if v_owner is null then raise exception 'Provider account not found'; end if;
if auth.uid()=v_owner and not private.is_staff() then
if tg_op='UPDATE' and new.provider_account_id is distinct from old.provider_account_id then raise exception 'Provider cannot be reassigned'; end if;
if new.status='ACTIVE' and v_status<>'APPROVED' then raise exception 'Provider approval required before publication'; end if;
end if; return new; end; $$;
create trigger service_guard before insert or update on public.provider_services for each row execute function private.guard_service_write();

create function private.guard_enquiry_write() returns trigger language plpgsql security definer set search_path=''
as $$ begin
if tg_op='INSERT' then
if new.customer_id is distinct from auth.uid() or new.status<>'OPEN' or new.closed_at is not null then raise exception 'Enquiry must start open and belong to the authenticated user'; end if;
elsif not private.is_staff() then
if new.customer_id is distinct from old.customer_id or new.country_code is distinct from old.country_code
or new.currency_code is distinct from old.currency_code or new.status not in ('CLOSED','CANCELLED')
or old.status<>'OPEN' then raise exception 'Protected enquiry fields or invalid transition'; end if;
end if; return new; end; $$;
create trigger enquiry_guard before insert or update on public.enquiries for each row execute function private.guard_enquiry_write();

create function private.guard_quote_write() returns trigger language plpgsql security definer set search_path=''
as $$ begin
if tg_op='INSERT' then
if new.status<>'SUBMITTED' or new.submitted_by is distinct from auth.uid() or not private.owns_provider(new.provider_account_id)
or not private.is_enquiry_invited(new.enquiry_id) then raise exception 'Quote requires an invited provider owner'; end if;
if not exists(select 1 from public.provider_accounts where id=new.provider_account_id and status='APPROVED') then
raise exception 'Provider approval required'; end if;
if not exists(select 1 from public.enquiries where id=new.enquiry_id and currency_code=new.currency_code and status='OPEN') then
raise exception 'Quote currency or enquiry state mismatch'; end if;
elsif not private.is_staff() and current_setting('app.accepting_quote',true) is distinct from 'true' then
if new.enquiry_id is distinct from old.enquiry_id or new.provider_account_id is distinct from old.provider_account_id
or new.submitted_by is distinct from old.submitted_by or new.status is distinct from old.status
then raise exception 'Quote identity and status are protected'; end if;
end if; return new; end; $$;
create trigger quote_guard before insert or update on public.quotes for each row execute function private.guard_quote_write();

create function private.guard_review_insert() returns trigger language plpgsql security definer set search_path=''
as $fn$ begin
if new.status<>'PENDING' or new.customer_id is distinct from auth.uid() or not exists(select 1 from public.jobs
where id=new.job_id and customer_id=auth.uid() and provider_account_id=new.provider_account_id and status='COMPLETED')
then raise exception 'Only the customer on a completed job may create a pending review'; end if;
return new; end; $fn$;
create trigger review_guard before insert on public.reviews for each row execute function private.guard_review_insert();

create function private.guard_message_insert() returns trigger language plpgsql security definer set search_path=''
as $$ begin
if new.sender_id is distinct from auth.uid() or not private.is_conversation_participant(new.conversation_id)
then raise exception 'Message sender must be a conversation participant'; end if; return new; end; $$;
create trigger message_guard before insert on public.messages for each row execute function private.guard_message_insert();

create function private.is_admin() returns boolean language sql stable security definer set search_path=''
as $fn$ select private.has_role(auth.uid(),'ADMIN'); $fn$;

create function public.accept_quote(p_quote_id uuid) returns uuid language plpgsql security definer set search_path=''
as $$ declare q public.quotes%rowtype; e public.enquiries%rowtype; j_id uuid; begin
if auth.uid() is null then raise exception 'Authentication required'; end if;
select * into q from public.quotes where id=p_quote_id for update;
if not found then raise exception 'Quote not found'; end if;
select * into e from public.enquiries where id=q.enquiry_id for update;
if e.customer_id<>auth.uid() then raise exception 'Only enquiry owner can accept'; end if;
if e.status<>'OPEN' or q.status<>'SUBMITTED' or q.valid_until<=now() then raise exception 'Quote is no longer eligible'; end if;
if not exists(select 1 from public.provider_accounts where id=q.provider_account_id and status='APPROVED') then raise exception 'Provider is no longer approved'; end if;
if exists(select 1 from public.jobs where enquiry_id=e.id) then raise exception 'Quote already accepted for enquiry'; end if;
perform set_config('app.accepting_quote','true',true);
update public.quotes set status='ACCEPTED',updated_at=now() where id=q.id;
update public.quotes set status='DECLINED',updated_at=now() where enquiry_id=e.id and id<>q.id and status='SUBMITTED';
update public.enquiries set status='CLOSED',closed_at=now(),updated_at=now() where id=e.id;
insert into public.jobs(enquiry_id,quote_id,customer_id,provider_account_id,scope_snapshot,agreed_amount,currency_code)
values(e.id,q.id,e.customer_id,q.provider_account_id,q.scope_snapshot,q.amount,q.currency_code) returning id into j_id;
insert into public.conversations(enquiry_id,customer_id,provider_account_id) values(e.id,e.customer_id,q.provider_account_id)
on conflict(enquiry_id) do nothing;
insert into public.conversations(job_id,customer_id,provider_account_id) values(j_id,e.customer_id,q.provider_account_id);
return j_id; end; $$;

create function public.transition_job(p_job_id uuid,p_new_status text) returns void language plpgsql security definer set search_path=''
as $$ declare j public.jobs%rowtype; provider_owner boolean; customer_owner boolean; begin
if auth.uid() is null then raise exception 'Authentication required'; end if;
select * into j from public.jobs where id=p_job_id for update; if not found then raise exception 'Job not found'; end if;
provider_owner:=private.owns_provider(j.provider_account_id); customer_owner:=j.customer_id=auth.uid();
if not(customer_owner or provider_owner or private.is_staff()) then raise exception 'Not a job participant'; end if;
if p_new_status='IN_PROGRESS' and j.status='AGREED' and (provider_owner or private.is_staff()) then
update public.jobs set status='IN_PROGRESS',started_at=now() where id=p_job_id;
elsif p_new_status='COMPLETED' and j.status='IN_PROGRESS' and (provider_owner or private.is_staff()) then
update public.jobs set status='COMPLETED',completed_at=now() where id=p_job_id;
elsif p_new_status='CANCELLED' and j.status in ('AGREED','IN_PROGRESS') then
update public.jobs set status='CANCELLED',cancelled_at=now() where id=p_job_id;
else raise exception 'Invalid job transition or actor'; end if; end; $$;

alter table public.countries enable row level security;
alter table public.service_categories enable row level security;
alter table public.profiles enable row level security;
alter table private.profile_contacts enable row level security;
alter table private.user_roles enable row level security;
alter table public.provider_accounts enable row level security;
alter table public.provider_services enable row level security;
alter table private.verification_submissions enable row level security;
alter table public.enquiries enable row level security;
alter table private.enquiry_invites enable row level security;
alter table public.quotes enable row level security;
alter table public.jobs enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.reviews enable row level security;
alter table private.reports enable row level security;
alter table private.moderation_actions enable row level security;
alter table private.audit_events enable row level security;

create policy countries_public_read on public.countries for select to anon,authenticated using(is_active);
create policy categories_public_read on public.service_categories for select to anon,authenticated using(is_active);
create policy profiles_public_read on public.profiles for select to anon,authenticated using(
id=auth.uid() or exists(select 1 from public.provider_accounts p where p.owner_user_id=profiles.id and p.status='APPROVED'));
create policy profiles_owner_insert on public.profiles for insert to authenticated with check(id=auth.uid());
create policy profiles_owner_update on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy provider_public_read on public.provider_accounts for select to anon,authenticated using(status='APPROVED');
create policy provider_owner_read on public.provider_accounts for select to authenticated using(owner_user_id=auth.uid());
create policy provider_owner_insert on public.provider_accounts for insert to authenticated with check(owner_user_id=auth.uid());
create policy provider_owner_update on public.provider_accounts for update to authenticated using(owner_user_id=auth.uid()) with check(owner_user_id=auth.uid());
create policy services_public_read on public.provider_services for select to anon,authenticated using(status='ACTIVE' and exists(
select 1 from public.provider_accounts p where p.id=provider_account_id and p.status='APPROVED'));
create policy services_owner_read on public.provider_services for select to authenticated using(private.owns_provider(provider_account_id));
create policy services_owner_insert on public.provider_services for insert to authenticated with check(private.owns_provider(provider_account_id));
create policy services_owner_update on public.provider_services for update to authenticated using(private.owns_provider(provider_account_id)) with check(private.owns_provider(provider_account_id));
create policy enquiries_customer_read on public.enquiries for select to authenticated using(customer_id=auth.uid());
create policy enquiries_invited_read on public.enquiries for select to authenticated using(private.is_enquiry_invited(id));
create policy enquiries_customer_insert on public.enquiries for insert to authenticated with check(customer_id=auth.uid());
create policy enquiries_customer_update on public.enquiries for update to authenticated using(customer_id=auth.uid()) with check(customer_id=auth.uid());
create policy quotes_participant_read on public.quotes for select to authenticated using(submitted_by=auth.uid() or exists(
select 1 from public.enquiries e where e.id=enquiry_id and e.customer_id=auth.uid()));
create policy quotes_provider_insert on public.quotes for insert to authenticated with check(submitted_by=auth.uid() and private.owns_provider(provider_account_id));
create policy quotes_provider_update on public.quotes for update to authenticated using(private.owns_provider(provider_account_id)) with check(private.owns_provider(provider_account_id));
create policy jobs_participant_read on public.jobs for select to authenticated using(customer_id=auth.uid() or private.owns_provider(provider_account_id));
create policy conversations_participant_read on public.conversations for select to authenticated using(customer_id=auth.uid() or private.owns_provider(provider_account_id));
create policy messages_participant_read on public.messages for select to authenticated using(private.is_conversation_participant(conversation_id));
create policy messages_participant_insert on public.messages for insert to authenticated with check(sender_id=auth.uid() and private.is_conversation_participant(conversation_id));
create policy reviews_public_read on public.reviews for select to anon,authenticated using(status='PUBLISHED');
create policy reviews_customer_read on public.reviews for select to authenticated using(customer_id=auth.uid());
create policy reviews_customer_insert on public.reviews for insert to authenticated with check(customer_id=auth.uid());
create policy contacts_owner_read on private.profile_contacts for select to authenticated using(user_id=auth.uid() or private.is_staff());
create policy contacts_owner_insert on private.profile_contacts for insert to authenticated with check(user_id=auth.uid());
create policy contacts_owner_update on private.profile_contacts for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy roles_staff_read on private.user_roles for select to authenticated using(private.is_staff());
create policy verification_owner_read on private.verification_submissions for select to authenticated using(submitted_by=auth.uid() or private.is_staff());
create policy reports_owner_read on private.reports for select to authenticated using(reporter_id=auth.uid() or private.is_staff());
create policy reports_owner_insert on private.reports for insert to authenticated with check(reporter_id=auth.uid());
create policy moderation_staff_read on private.moderation_actions for select to authenticated using(private.is_staff());
create policy audit_admin_read on private.audit_events for select to authenticated using(private.is_admin());

grant select on public.countries,public.service_categories,public.provider_accounts,public.provider_services,public.profiles,public.reviews to anon,authenticated;
grant select,insert,update on public.profiles,public.provider_accounts,public.provider_services,public.enquiries,public.quotes,public.messages,public.reviews to authenticated;
grant select on public.jobs,public.conversations to authenticated;
grant execute on function private.owns_provider(uuid),private.is_enquiry_invited(uuid),private.is_conversation_participant(uuid),private.can_read_verification_object(text),private.can_upload_verification_object(text),private.is_staff(),private.is_admin() to authenticated;
grant execute on function public.accept_quote(uuid),public.transition_job(uuid,text) to authenticated;
revoke all on function private.has_role(uuid,text) from public,anon,authenticated;
revoke all on all tables in schema private from anon,authenticated;
revoke all on all sequences in schema private from anon,authenticated;
revoke all on all functions in schema private from public,anon;
grant usage on schema private to service_role;
grant all on all tables in schema private to service_role;
grant all on all sequences in schema private to service_role;
grant execute on all functions in schema private to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
revoke all on function public.accept_quote(uuid),public.transition_job(uuid,text) from public,anon;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('verification-evidence','verification-evidence',false,10485760,array['application/pdf','image/jpeg','image/png'])
on conflict(id) do update set public=false,file_size_limit=10485760,allowed_mime_types=excluded.allowed_mime_types;
create policy verification_evidence_owner_upload on storage.objects for insert to authenticated
with check(bucket_id='verification-evidence' and private.can_upload_verification_object(name));
create policy verification_evidence_scoped_read on storage.objects for select to authenticated
using(bucket_id='verification-evidence' and private.can_read_verification_object(name));
commit;
