# Security baseline

This baseline is mandatory for implementation and review.

## Identity and roles
- Roles are assigned by trusted server-side code; never trust a role submitted by a browser.
- Public signup creates only a normal customer identity.
- Provider privileges are granted through explicit onboarding and approval.
- Admin and moderator roles cannot be self-assigned or edited through profile update APIs.
- Prefer a protected role table or server-managed claims over user-editable profile columns.

## Row Level Security
- Enable RLS on every table exposed through Supabase APIs.
- Start with deny-by-default policies.
- Use explicit column-safe public views for discovery.
- Ensure profile updates cannot alter role, verification state, moderation status or other protected fields.
- Ensure job updates are limited to allowed fields and valid transitions.
- Ensure message sender identity equals the authenticated user and the user belongs to the conversation.
- Ensure review insertion requires an eligible completed job, correct participant identity and a uniqueness constraint.

## Files and privacy
- Store verification documents in a private bucket.
- Validate file size, MIME type and content; use generated storage names, not user-supplied paths.
- Do not expose signed URLs in logs or analytics.
- Public profile images, if enabled, must be separate from private evidence.
- Avoid collecting exact home addresses or precise coordinates for public display.

## Server-side validation
- Validate all request payloads with a shared schema.
- Check authentication, role, ownership and state transition for every mutation.
- Apply rate limits to signup, enquiry, messaging, uploads and reporting.
- Use CSRF-safe patterns and secure cookie/session handling.
- Return generic authentication errors where detailed errors could disclose account existence.

## Operational safeguards
- Never commit secrets, service-role keys, database passwords or access tokens.
- Keep environment files ignored; commit only placeholder examples.
- Redact personal data and tokens from logs.
- Record security-sensitive administrative actions in an append-only audit trail.
- Add dependency, static analysis, typecheck and build checks to CI.
- No production deployment or hosted migration without explicit approval.