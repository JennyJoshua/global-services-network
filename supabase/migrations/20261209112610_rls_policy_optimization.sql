-- Optimize row-level security policies without changing access boundaries.
-- Keep historical migrations immutable; this follow-up replaces only policy definitions.

begin;

-- Profiles: one public-safe read policy; owner mutation remains self-only.
drop policy if exists profiles_public_read on public.profiles;
create policy profiles_public_read on public.profiles
for select to anon, authenticated
using (
  id = (select auth.uid())
  or exists (
    select 1 from public.provider_accounts p
    where p.owner_user_id = profiles.id and p.status = 'APPROVED'
  )
);
drop policy if exists profiles_owner_insert on public.profiles;
create policy profiles_owner_insert on public.profiles
for insert to authenticated with check (id = (select auth.uid()));
drop policy if exists profiles_owner_update on public.profiles;
create policy profiles_owner_update on public.profiles
for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

-- Provider accounts: separate anonymous discovery from the authenticated owner/public rule.
drop policy if exists provider_public_read on public.provider_accounts;
drop policy if exists provider_owner_read on public.provider_accounts;
create policy provider_public_read on public.provider_accounts
for select to anon using (status = 'APPROVED');
create policy provider_authenticated_read on public.provider_accounts
for select to authenticated
using (status = 'APPROVED' or owner_user_id = (select auth.uid()));
drop policy if exists provider_owner_insert on public.provider_accounts;
create policy provider_owner_insert on public.provider_accounts
for insert to authenticated with check (owner_user_id = (select auth.uid()));
drop policy if exists provider_owner_update on public.provider_accounts;
create policy provider_owner_update on public.provider_accounts
for update to authenticated
using (owner_user_id = (select auth.uid()))
with check (owner_user_id = (select auth.uid()));

-- Provider services: avoid overlapping SELECT policies for authenticated users.
drop policy if exists services_public_read on public.provider_services;
drop policy if exists services_owner_read on public.provider_services;
create policy services_public_read on public.provider_services
for select to anon
using (
  status = 'ACTIVE'
  and exists (
    select 1 from public.provider_accounts p
    where p.id = provider_account_id and p.status = 'APPROVED'
  )
);
create policy services_authenticated_read on public.provider_services
for select to authenticated
using (
  (
    status = 'ACTIVE'
    and exists (
      select 1 from public.provider_accounts p
      where p.id = provider_account_id and p.status = 'APPROVED'
    )
  )
  or (select private.owns_provider(provider_account_id))
);
drop policy if exists services_owner_insert on public.provider_services;
create policy services_owner_insert on public.provider_services
for insert to authenticated
with check ((select private.owns_provider(provider_account_id)));
drop policy if exists services_owner_update on public.provider_services;
create policy services_owner_update on public.provider_services
for update to authenticated
using ((select private.owns_provider(provider_account_id)))
with check ((select private.owns_provider(provider_account_id)));

-- Enquiries: a customer or an invited provider may read; invitation state remains server-managed.
drop policy if exists enquiries_customer_read on public.enquiries;
drop policy if exists enquiries_invited_read on public.enquiries;
create policy enquiries_participant_read on public.enquiries
for select to authenticated
using (
  customer_id = (select auth.uid())
  or (select private.is_enquiry_invited(id))
);
drop policy if exists enquiries_customer_insert on public.enquiries;
create policy enquiries_customer_insert on public.enquiries
for insert to authenticated with check (customer_id = (select auth.uid()));
drop policy if exists enquiries_customer_update on public.enquiries;
create policy enquiries_customer_update on public.enquiries
for update to authenticated
using (customer_id = (select auth.uid()))
with check (customer_id = (select auth.uid()));

-- Quotes: the provider submitter and the enquiry owner are the only readers.
drop policy if exists quotes_participant_read on public.quotes;
create policy quotes_participant_read on public.quotes
for select to authenticated
using (
  submitted_by = (select auth.uid())
  or exists (
    select 1 from public.enquiries e
    where e.id = enquiry_id and e.customer_id = (select auth.uid())
  )
);
drop policy if exists quotes_provider_insert on public.quotes;
create policy quotes_provider_insert on public.quotes
for insert to authenticated
with check (
  submitted_by = (select auth.uid())
  and (select private.owns_provider(provider_account_id))
);
drop policy if exists quotes_provider_update on public.quotes;
create policy quotes_provider_update on public.quotes
for update to authenticated
using ((select private.owns_provider(provider_account_id)))
with check ((select private.owns_provider(provider_account_id)));

-- Jobs, conversations and messages remain participant-scoped.
drop policy if exists jobs_participant_read on public.jobs;
create policy jobs_participant_read on public.jobs
for select to authenticated
using (
  customer_id = (select auth.uid())
  or (select private.owns_provider(provider_account_id))
);
drop policy if exists conversations_participant_read on public.conversations;
create policy conversations_participant_read on public.conversations
for select to authenticated
using (
  customer_id = (select auth.uid())
  or (select private.owns_provider(provider_account_id))
);
drop policy if exists messages_participant_read on public.messages;
create policy messages_participant_read on public.messages
for select to authenticated
using ((select private.is_conversation_participant(conversation_id)));
drop policy if exists messages_participant_insert on public.messages;
create policy messages_participant_insert on public.messages
for insert to authenticated
with check (
  sender_id = (select auth.uid())
  and (select private.is_conversation_participant(conversation_id))
);

-- Reviews: anonymous visitors see published reviews; authenticated customers also see their own.
drop policy if exists reviews_public_read on public.reviews;
drop policy if exists reviews_customer_read on public.reviews;
create policy reviews_public_read on public.reviews
for select to anon using (status = 'PUBLISHED');
create policy reviews_authenticated_read on public.reviews
for select to authenticated
using (status = 'PUBLISHED' or customer_id = (select auth.uid()));
drop policy if exists reviews_customer_insert on public.reviews;
create policy reviews_customer_insert on public.reviews
for insert to authenticated with check (customer_id = (select auth.uid()));

-- Private-schema policies remain defense in depth; no client table grants are added.
drop policy if exists contacts_owner_read on private.profile_contacts;
create policy contacts_owner_read on private.profile_contacts
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_staff()));
drop policy if exists contacts_owner_insert on private.profile_contacts;
create policy contacts_owner_insert on private.profile_contacts
for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists contacts_owner_update on private.profile_contacts;
create policy contacts_owner_update on private.profile_contacts
for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists roles_staff_read on private.user_roles;
create policy roles_staff_read on private.user_roles
for select to authenticated using ((select private.is_staff()));
drop policy if exists verification_owner_read on private.verification_submissions;
create policy verification_owner_read on private.verification_submissions
for select to authenticated
using (submitted_by = (select auth.uid()) or (select private.is_staff()));
drop policy if exists reports_owner_read on private.reports;
create policy reports_owner_read on private.reports
for select to authenticated
using (reporter_id = (select auth.uid()) or (select private.is_staff()));
drop policy if exists reports_owner_insert on private.reports;
create policy reports_owner_insert on private.reports
for insert to authenticated with check (reporter_id = (select auth.uid()));
drop policy if exists moderation_staff_read on private.moderation_actions;
create policy moderation_staff_read on private.moderation_actions
for select to authenticated using ((select private.is_staff()));
drop policy if exists audit_admin_read on private.audit_events;
create policy audit_admin_read on private.audit_events
for select to authenticated using ((select private.is_admin()));

-- Private verification evidence stays private and scoped to its submission owner/staff.
drop policy if exists verification_evidence_owner_upload on storage.objects;
create policy verification_evidence_owner_upload on storage.objects
for insert to authenticated
with check (
  bucket_id = 'verification-evidence'
  and (select private.can_upload_verification_object(name))
);
drop policy if exists verification_evidence_scoped_read on storage.objects;
create policy verification_evidence_scoped_read on storage.objects
for select to authenticated
using (
  bucket_id = 'verification-evidence'
  and (select private.can_read_verification_object(name))
);

commit;
