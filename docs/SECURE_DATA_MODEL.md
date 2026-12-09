# Secure data model — design specification

**Status:** Design plus first migration draft. The migration has been exercised against a disposable PostgreSQL 15 database with minimal Supabase auth/storage test stubs; it has not been run with the full Supabase local stack or applied to any hosted project.

This document is the contract for the first database migration. It separates public discovery data from private identity, contact, verification and moderation data.

## Design constraints

- Public browsing must not require a customer account.
- Individual and business providers are distinct provider account types.
- A profile is not itself a provider listing; provider eligibility and service publication are separate states.
- Contact information and verification evidence are private by default.
- Roles and verification decisions are assigned only by trusted server-side administration.
- All user-facing tables receive explicit RLS policies before any API exposure.
- No integrated payments, escrow, wallet or payment-provider data in this MVP.
- Country and currency configuration must not assume all markets use PGK.

## Schemas and access boundaries

### public — API-facing application data

Contains only tables that may need access through the Supabase Data API. Every table must have RLS enabled and explicit grants/policies. The default policy posture is deny.

### private — restricted operational data

Contains authorization assignments, private contact details, verification evidence metadata, moderation notes and audit records. Do not add this schema to the Data API exposed-schema list. Revoke broad schema/table/function privileges from anon and authenticated; grant only narrowly required access to trusted server-side database roles.

Do not create public views over private tables unless the view is explicitly designed, reviewed and configured with security_invoker = true where appropriate.

## Proposed entities

| Entity | Schema | Purpose | Access boundary |
|---|---|---|---|
| countries | public | Supported countries, ISO code, display currency and locale | Public read; admin write |
| service_categories | public | Hierarchical service taxonomy and display order | Public read of active rows; admin write |
| profiles | public | Public-safe account display name, avatar and broad service area | Owner update; public read only for approved/active provider-facing fields |
| profile_contacts | private | Email/phone and contact preferences | Owner and authorized service workflow only |
| user_roles | private | Customer/provider/moderator/admin authorization assignments | Trusted server-side writes only |
| provider_accounts | public | Individual/business provider type, public business name, approval and verification state | Owner read; public read only for approved provider records; admin decision |
| provider_services | public | Provider service descriptions, category, indicative price and service area | Owner manage own drafts; public read active services from approved providers |
| verification_submissions | private | Evidence object keys, submission status, reviewer decision and timestamps | Submitter limited metadata; reviewer/admin access; evidence files private |
| enquiries | public | Customer service request, category, location description and lifecycle state | Customer and explicitly invited providers only |
| enquiry_invites | private | Server-managed provider invitations for a specific enquiry | Trusted server-side workflow only |
| quotes | public | Provider scoped quote, estimate, currency, validity and response state | Customer who owns enquiry and invited/eligible provider |
| jobs | public | Accepted quote and job progress | Customer and selected provider only |
| conversations | public | Conversation bound to an enquiry/job and participants | Participants only |
| messages | public | Participant messages and sent timestamp | Participants only; sender must equal authenticated user |
| reviews | public | Rating and review tied to a completed job | Public read when published; eligible customer creates one |
| reports | private | Abuse, safety and content reports | Reporter and authorized moderation staff only |
| moderation_actions | private | Decisions, reasons and moderator identity | Authorized moderators/admins only |
| audit_events | private | Append-only record of privileged actions and workflow decisions | Trusted server-side insert; authorized audit readers |

## Key fields and constraints

### Countries and categories

- Country primary key: ISO 3166-1 alpha-2 code.
- Store default currency as ISO 4217 code; do not use Postgres money.
- Categories use UUID identifiers, stable slugs, optional parent category, display order and active flag.
- Deactivation must not cascade-delete historic enquiries, jobs or reviews.

### Profiles and provider accounts

- profiles.id references auth.users.id with deletion behavior reviewed for retention needs.
- Public profile fields must not include email, phone, exact street address, verification documents or moderation notes.
- Store broad location as country, province/region, district and locality text. Coordinates are not required for MVP.
- Provider type is constrained to INDIVIDUAL or BUSINESS.
- Verification state is constrained to UNVERIFIED, CONTACT_CONFIRMED, or DOCUMENTS_VERIFIED; a separate moderation/eligibility state controls publication.
- Provider ownership is immutable through client updates.
- A provider may not self-approve or change its verification state.

### Verification evidence

- Private Storage bucket only; no public bucket or permanent public URL.
- Maximum five files per submission, each no larger than 10 MiB; the bucket policy serializes uploads per submission and enforces the count.
- Object path format is generated server-side as `user_id/submission_id/opaque_file_id`; original filenames are not used as paths.
- Allowlisted PDF/JPEG/PNG formats; validate actual content as well as declared MIME type.
- Generate object names server-side; never use the submitted filename as the storage path.
- Keep the object key and review metadata private.
- Evidence retention and deletion policy must be defined before production launch.

### Enquiries, quotes and jobs

- Enquiry creator is immutable and must equal the authenticated customer on insert.
- Enquiry status transitions are controlled: OPEN to CLOSED or CANCELLED; only authorized actions may transition it.
- Quotes reference both the enquiry and the provider account that owns the quoted service.
- Quote currency must match the enquiry's selected country/currency context unless an explicit supported cross-border rule is added.
- Only the enquiry owner can accept a quote; accepting one quote atomically creates/links one job and prevents competing accepted quotes.
- A job snapshots the agreed scope, estimate, currency and selected quote so later service edits do not rewrite history.
- Job lifecycle is constrained and every transition checks actor, ownership and current state.
- No payment state or payment collection fields are included in this release.

### Messaging and reviews

- Conversation participants are derived from the associated enquiry/job, not supplied freely by the client.
- Message sender must equal auth.uid(); sender must be a current conversation participant.
- Review creation requires a completed job and an eligible customer who participated in it.
- Unique constraint: at most one customer review per job.
- Review publication/moderation state is separate from review content; edits and moderation decisions are auditable.

## Authorization model

1. Public visitors can read active categories and explicitly public provider/service data only.
2. Signup creates a normal customer identity. User-editable auth metadata is never an authorization source.
3. Provider privileges are granted only by a trusted onboarding workflow after the account has been created.
4. Moderator/admin assignments are never accepted from browser form fields or profile updates.
5. Private schema tables are not exposed to the Data API.
6. RLS is enabled on every table in an exposed schema. Policies are table-specific and use ownership/participant predicates, not merely TO authenticated.
7. UPDATE policies include both USING and WITH CHECK; protected columns are not client-writable.
8. Privileged operations use narrow server-side functions or trusted server credentials. Never put a service-role/secret key in a NEXT_PUBLIC_* variable.
9. Public reads use explicit column selection or a carefully reviewed public projection; never use profiles.* as a public API.
10. Realtime publication is not enabled for private tables or messages until participant-scoped policies are independently tested.

## Required database-level integrity tests

- Anonymous visitor cannot read private contacts, roles, evidence metadata, reports or audit events.
- A normal user cannot assign themselves provider, moderator or admin privileges.
- A provider cannot alter their own approval or verification state.
- A provider cannot update another provider's service or quote.
- A user cannot read another customer's enquiry or job unless explicitly eligible as a responding provider or selected job participant.
- A participant cannot spoof another sender ID when inserting a message.
- A nonparticipant cannot read or insert messages for a conversation.
- A review cannot be inserted for an incomplete job, a job owned by another customer, or a job already reviewed by that customer.
- A quote cannot be accepted twice; concurrent acceptance attempts leave exactly one selected quote/job.
- Client updates cannot rewrite immutable ownership, currency, verification or moderation fields.
- Private evidence objects cannot be downloaded by anonymous users or unrelated authenticated users.

## Migration and verification plan

1. The first migration was generated with Supabase CLI 3.5.0 and is stored at `supabase/migrations/20261209105831_core_marketplace_schema.sql`.
2. The migration currently applies to a disposable PostgreSQL 15 test database using minimal stubs for Supabase Auth and Storage. This validates SQL structure and tested RLS behavior, but is not a substitute for `supabase start` against the full Supabase stack.
3. The committed test harness and GitHub Actions job repeat the migration and negative authorization tests against PostgreSQL 17.
4. Before hosted use, run the full Supabase local stack, inspect Supabase advisors, validate Storage behavior and MIME-content inspection, and review all grants/policies.
5. Commit reviewed migration and CI evidence.
6. Only after explicit approval, select/create a hosted Supabase project and apply the migration there.

**No hosted database has been selected, created, connected or changed as part of this design.**
