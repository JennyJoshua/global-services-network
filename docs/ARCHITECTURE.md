# Architecture

## High-level design
- Web/PWA: Next.js App Router and TypeScript.
- Data and identity: Supabase Postgres and Supabase Auth.
- Private files: Supabase Storage private buckets with short-lived signed access.
- Hosting: Render, subject to deployment approval.
- Automation: GitHub Actions.
- Source of truth: this GitHub repository.

## Application boundaries
The web application must not treat client-side checks as authorization. Server actions or route handlers validate input, session, role, ownership and state transitions. Postgres Row Level Security, constraints and carefully scoped database functions provide a second enforcement layer.

## Core domain model
- countries: supported country and default currency/locale.
- profiles and private profile_contacts: public-safe identity separated from contact data.
- private.user_roles: trusted server-managed authorization assignments.
- provider_accounts: individual/business provider type and approval state.
- provider_services: service offerings and service areas.
- service_categories: hierarchical category taxonomy.
- private.verification_submissions: private evidence metadata and review state.
- enquiries, private enquiry_invites, quotes and jobs: customer request, server-managed provider invitations, responses, accepted work and lifecycle.
- conversations and messages: participant-scoped communication.
- reviews: completed-job feedback.
- private.reports and moderation_actions: abuse reports and decisions.
- private.audit_events: security-sensitive administrative and workflow changes.

See [Secure data model](SECURE_DATA_MODEL.md) for the proposed entities, access boundaries, integrity constraints and negative authorization tests.

The first migration is present under `supabase/migrations/` and is tested against a disposable PostgreSQL harness. The full Supabase local stack and hosted database have not been connected or migrated.

## Data access principles
- Deny by default; enable RLS on every user-owned table in exposed schemas.
- Keep private operational data in a non-exposed schema with narrow grants.
- Public reads use explicit public-safe projections, never unrestricted profile rows.
- Private contact details, verification evidence and moderation notes are never returned by public discovery queries.
- Role and verification changes are performed only by trusted server-side admin workflows.
- Enforce ownership, participant membership, valid status transitions and uniqueness in the database.
- Use opaque identifiers and avoid exposing sequential private records.
- Do not store precise coordinates unless required; support text-based service areas first.

## Low-data and mobile design
- Server-render public discovery pages.
- Keep the first page useful without maps, large images or client-side JavaScript.
- Lazy-load optional imagery and secondary interactions.
- Make location permission optional.
- Support keyboard navigation, visible focus and reduced-motion preferences.
- Design touch targets and layouts for narrow Android screens.

## Environments
Development and CI use non-production configuration. Production hosting and hosted Supabase configuration remain unconfigured until explicitly approved.