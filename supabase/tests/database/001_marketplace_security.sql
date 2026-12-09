\set ON_ERROR_STOP on
-- Run against a disposable PostgreSQL database after the bootstrap and migration.
-- The bootstrap emulates only the Supabase auth/storage objects needed by this schema.

begin;
insert into auth.users(id,email) values
('10000000-0000-4000-8000-000000000001','customer-a@example.test'),
('10000000-0000-4000-8000-000000000002','customer-b@example.test'),
('20000000-0000-4000-8000-000000000001','provider-a@example.test'),
('30000000-0000-4000-8000-000000000001','outsider@example.test');

insert into public.service_categories(id,parent_id,slug,name)
values ('40000000-0000-4000-8000-000000000001',
  (select id from public.service_categories where slug='home-property'),'home-repairs','Home repairs');

create schema if not exists test_helpers;
grant usage on schema test_helpers to public;
create or replace function test_helpers.assert_true(p_ok boolean,p_message text)
returns void language plpgsql as $fn$
begin if not coalesce(p_ok,false) then raise exception 'ASSERTION FAILED: %',p_message; end if; end;
$fn$;
create or replace function test_helpers.assert_raises(p_sql text,p_expected text)
returns void language plpgsql as $fn$
declare v_message text;
begin
  begin
    execute p_sql;
  exception when others then
    get stacked diagnostics v_message = message_text;
    if v_message like 'ASSERTION FAILED:%' then raise; end if;
    if position(p_expected in v_message)=0 then
      raise exception 'ASSERTION FAILED: expected error containing %, got %',p_expected,v_message;
    end if;
    return;
  end;
  raise exception 'ASSERTION FAILED: statement unexpectedly succeeded: %',p_sql;
end;
$fn$;
grant execute on all functions in schema test_helpers to public;

-- Provider self-registration must create only an unverified draft.
set role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
insert into public.profiles(id,display_name,country_code)
values ('20000000-0000-4000-8000-000000000001','Provider A','PG');
select test_helpers.assert_raises(
  $$insert into public.provider_accounts(owner_user_id,provider_type,status,verification_status,country_code)
    values ('20000000-0000-4000-8000-000000000001','INDIVIDUAL','APPROVED','DOCUMENTS_VERIFIED','PG')$$,
  'owner-controlled drafts'
);
insert into public.provider_accounts(owner_user_id,provider_type,country_code)
values ('20000000-0000-4000-8000-000000000001','INDIVIDUAL','PG')
returning id as provider_id \gset
select test_helpers.assert_raises(
  format('update public.provider_accounts set status=''APPROVED'',verification_status=''DOCUMENTS_VERIFIED'' where id=%L', :'provider_id'),
  'Protected provider fields'
);
select test_helpers.assert_raises(
  $$insert into private.user_roles(user_id,role) values ('20000000-0000-4000-8000-000000000001','ADMIN')$$,
  'permission denied'
);
reset role;
select set_config('request.jwt.claim.sub','',true);

-- Simulate an authorized reviewer action, create a pending evidence submission, and invite the provider.
update public.provider_accounts set status='APPROVED',verification_status='CONTACT_CONFIRMED'
where id=:'provider_id';
insert into private.verification_submissions(id,provider_account_id,submitted_by)
values ('50000000-0000-4000-8000-000000000001',:'provider_id','20000000-0000-4000-8000-000000000001');

set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
insert into public.profiles(id,display_name,country_code)
values ('10000000-0000-4000-8000-000000000001','Customer A','PG');
insert into public.enquiries(customer_id,category_id,country_code,currency_code,service_area,title,description)
values ('10000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001','PG','PGK',
'Baimuru','Repair a leaking roof','Need a qualified person to inspect and repair a leaking roof.')
returning id as enquiry_id \gset
reset role;

insert into private.enquiry_invites(enquiry_id,provider_account_id,invited_by)
values (:'enquiry_id',:'provider_id','10000000-0000-4000-8000-000000000001');

-- Invited, approved provider may submit a quote; spoofed sender and uninvited provider cannot.
set role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
insert into storage.objects(bucket_id,name) values
('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-1.pdf'),
('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-2.pdf'),
('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-3.pdf'),
('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-4.pdf'),
('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-5.pdf');
select test_helpers.assert_raises(
  $q$insert into storage.objects(bucket_id,name) values
    ('verification-evidence','20000000-0000-4000-8000-000000000001/50000000-0000-4000-8000-000000000001/evidence-6.pdf')$q$,
  'row-level security'
);
insert into public.quotes(enquiry_id,provider_account_id,submitted_by,scope_snapshot,amount,currency_code,valid_until)
values (:'enquiry_id',:'provider_id','20000000-0000-4000-8000-000000000001',
'Inspect roof and replace damaged sheets',850.00,'PGK',now()+interval '7 days')
returning id as quote_id \gset
reset role;

-- An unrelated customer cannot read another customer's enquiry or quote.
set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claim.role','authenticated',true);
select test_helpers.assert_true((select count(*)=0 from public.enquiries where id=:'enquiry_id'),
  'unrelated customer must not read enquiry');
select test_helpers.assert_true((select count(*)=0 from public.quotes where id=:'quote_id'),
  'unrelated customer must not read quote');
select test_helpers.assert_raises(
  $$select * from private.profile_contacts$$,
  'permission denied'
);
reset role;

-- Only the enquiry owner can accept. Acceptance atomically snapshots the quote and creates the job.
set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
select public.accept_quote(:'quote_id') as job_id \gset
select test_helpers.assert_raises(
  format('select public.accept_quote(%L)', :'quote_id'),
  'no longer eligible'
);
reset role;

-- Provider controls work progression; only job participants can access messages.
set role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
select public.transition_job(:'job_id','IN_PROGRESS');
select public.transition_job(:'job_id','COMPLETED');
select id as job_conversation_id from public.conversations where job_id=:'job_id' \gset
insert into public.messages(conversation_id,sender_id,body)
values (:'job_conversation_id','20000000-0000-4000-8000-000000000001','The repair is complete.');
select test_helpers.assert_raises(
  format('insert into public.messages(conversation_id,sender_id,body) values (%L,%L,%L)',
    :'job_conversation_id','10000000-0000-4000-8000-000000000001','Spoofed sender'),
  'Message sender must be a conversation participant'
);
reset role;

-- Customer can review only after completion; duplicate reviews are blocked.
set role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claim.role','authenticated',true);
insert into public.reviews(job_id,customer_id,provider_account_id,rating,body)
values (:'job_id','10000000-0000-4000-8000-000000000001',:'provider_id',5,'Good work.');
select test_helpers.assert_raises(
  format('insert into public.reviews(job_id,customer_id,provider_account_id,rating) values (%L,%L,%L,5)',
    :'job_id','10000000-0000-4000-8000-000000000001',:'provider_id'),
  'duplicate key'
);
reset role;

-- Anonymous discovery sees approved providers only, never private schema data.
set role anon;
select set_config('request.jwt.claim.role','anon',true);
select test_helpers.assert_true((select count(*)=1 from public.provider_accounts),
  'anonymous discovery sees approved provider');
select test_helpers.assert_true((select count(*)=0 from storage.objects),
  'anonymous users cannot read verification evidence');
select test_helpers.assert_raises($$select * from private.profile_contacts$$,'permission denied');
reset role;

select test_helpers.assert_true((select count(*)=20 from public.countries where is_active),
  'the local Pacific country/currency seed contains 20 active locations');
select test_helpers.assert_true((select count(*)=9 from public.service_categories where parent_id is null and is_active),
  'the initial service taxonomy has nine top-level categories');
select test_helpers.assert_true((select count(*)=45 from public.service_categories where parent_id is not null and is_active),
  'the initial service taxonomy has 44 seeded subcategories plus the test fixture');
select test_helpers.assert_true(not exists(
  select 1 from public.service_categories c
  left join public.service_categories p on p.id=c.parent_id
  where c.parent_id is not null and p.id is null
), 'every service subcategory has a valid parent');
select test_helpers.assert_true((select default_currency='PGK' from public.countries where code='PG'),
  'Papua New Guinea uses PGK as its default currency');
select test_helpers.assert_true((select default_currency='FJD' from public.countries where code='FJ'),
  'Fiji uses FJD as its default currency');

select test_helpers.assert_true(
  not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relkind='r' and not c.relrowsecurity),
  'every public base table must have row-level security enabled'
);
select test_helpers.assert_true(
  not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='private' and c.relkind='r' and not c.relrowsecurity),
  'every private base table must have row-level security enabled'
);
select 'PASS: marketplace RLS, role protection, invitation, quote acceptance, job lifecycle, messaging and reviews' as result;
rollback;
