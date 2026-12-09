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

## Core domain model (planned)
- countries: supported country and default currency/locale.
- profiles: account identity and public-safe profile fields.
- provider_accounts: individual/business provider type and approval state.
- provider_services: service offerings and service areas.
- service_categories: hierarchical category taxonomy.
- verification_submissions: private evidence metadata and review state.
- enquiries: customer request, category, service area and status.
- quotes: provider response, price estimate, scope and validity.
- jobs: selected quote and job lifecycle.
- conversations/messages: participant-scoped communication.
- reviews: completed-job feedback.
- reports/moderation_actions: abuse reports and decisions.
- audit_events: security-sensitive administrative and workflow changes.

The schema will be designed before connecting a hosted database. No migration is applied in this repository foundation milestone.

## Data access principles
- Deny by default; enable RLS on every user-owned table.
- Public reads use explicit public views or narrowly scoped columns, never unrestricted profile rows.
- Private contact details, verification evidence and moderation notes are never returned by public discovery queries.
- Role and verification changes are performed only by trusted server-side admin workflows.
- Enforce ownership, participant membership, valid status transitions and uniqueness in the database.
- Use opaque identifiers and avoid exposing sequential private records.
- Do not store precise coordinates unless required; support text-based service areas and approximate location first.

## Low-data and mobile design
- Server-render public discovery pages.
- Keep the first page useful without maps, large images or client-side JavaScript.
- Lazy-load optional imagery and secondary interactions.
- Make location permission optional.
- Support keyboard navigation, visible focus and reduced-motion preferences.
- Design touch targets and layouts for narrow Android screens.

## Environments
Development and CI use non-production configuration. Production hosting and hosted Supabase configuration remain unconfigured until explicitly approved.