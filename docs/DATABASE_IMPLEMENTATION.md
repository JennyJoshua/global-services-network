# Database implementation — first migration

**Status:** Draft implementation; no hosted database is configured or changed.

## Generated migration

- File: `supabase/migrations/20261209105831_core_marketplace_schema.sql`
- Generated using Supabase CLI 3.5.0 after `supabase init` and `supabase migration new core_marketplace_schema`.
- Local project configuration: `supabase/config.jsonc` (PostgreSQL 17).
- The private schema is deliberately absent from the Data API exposed-schema list.

## Included entities

Public/API-facing: countries, service_categories, profiles, provider_accounts, provider_services, enquiries, quotes, jobs, conversations, messages and reviews.

Private/server-only: profile_contacts, user_roles, verification_submissions, enquiry_invites, reports, moderation_actions and audit_events.

## Enforcement implemented

- RLS enabled on every public and private application table.
- Private schema usage and table privileges are denied to anonymous/authenticated client roles; trusted `service_role` receives the server-side grants it needs.
- Provider registration is draft-only; owners cannot change their provider type, approval status or verification status.
- Only approved providers can activate services or submit quotes, and quote submission requires a server-managed enquiry invitation.
- Quote acceptance is a transaction-safe database function that locks the enquiry, accepts one quote, declines competing quotes, closes the enquiry and creates immutable job snapshots.
- Job transitions are restricted by actor and current state.
- Messages require the authenticated sender to be a conversation participant.
- Reviews require the customer on a completed job; a unique job constraint prevents duplicate reviews.
- Verification evidence is stored in a private bucket with a 10 MiB object limit, PDF/JPEG/PNG allowlist, owner/submission-scoped paths and a database upload policy that serializes uploads and caps each submission at five objects.
- Private contact, role, verification, report, moderation and audit data are not exposed through the public Data API.

## RLS performance follow-up

The follow-up migration `20261209112610_rls_policy_optimization.sql` preserves the same authorization boundaries while:
- Wrapping stable identity/helper calls in scalar subqueries so they are not re-evaluated per row.
- Combining customer/invited-provider and public/owner SELECT rules into one policy per role/action, avoiding overlapping permissive policies.
- Keeping anonymous public reads separate from authenticated owner reads so private helper functions are never required by the anonymous role.

CI applies every migration in timestamp order. The full Supabase local-stack job runs security and performance advisors with `--fail-on warn`, making any remaining warning a blocking check.

## Local reference data

`supabase/seed.sql` provides the initial 20-location Pacific country/currency baseline and a 9-parent/44-child service taxonomy for local development. It is loaded after migrations by local Supabase reset and by the PostgreSQL stub CI job. It is intentionally not a hosted migration. See `docs/REFERENCE_DATA.md` for the category tree, country codes and promotion rules.

## Test coverage

`supabase/tests/database/001_marketplace_security.sql` exercises:

- Provider self-approval and self-assigned privileged-role rejection.
- Private-schema access denial.
- Enquiry and quote isolation between unrelated customers.
- Evidence upload ownership and five-object limit; anonymous evidence read denial.
- Quote acceptance idempotency and job lifecycle.
- Message sender spoofing rejection.
- Completed-job review and duplicate-review rejection.
- RLS enabled on all public/private base tables.

`000_supabase_test_stubs.sql` supplies only the minimum Auth and Storage schema/function contracts needed by the SQL harness.

## Validation status and limits

The migration and test suite passed on a disposable PostgreSQL 15 instance in an isolated build sandbox. The stub-based CI job also passed against PostgreSQL 17. In addition, the full Supabase local-stack CI job started Supabase CLI 3.5.0, reset the local database, applied this migration, ran the same authorization suite against the real local Auth and Storage schemas, and stopped the disposable stack successfully.

This is strong local integration evidence, but it does **not** validate a hosted Supabase project. The full-stack CI job now also runs local Supabase security/performance advisors and fails on error-level findings. Actual uploaded-file content inspection and a final hosted-environment configuration review remain pre-hosted gates.

## Not included

- No hosted Supabase project creation, linking or migration.
- No production deployment.
- No public signup, provider onboarding, admin UI or application data access code yet.
- No automatic verification decisions or background checks.
- No payment, escrow or wallet tables.

The server application must validate actual file content (not just MIME headers), generate opaque evidence object names, create verification submission metadata through trusted server code, and never expose the service-role key to the browser.
