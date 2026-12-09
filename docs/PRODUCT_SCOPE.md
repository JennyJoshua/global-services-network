# Product scope

## Purpose
Global Services Network helps customers discover local service providers, request a service, receive and compare quotes, choose a provider, track the job and leave a review after completion.

This is a services marketplace, not a product catalogue. It remains separate from the PNG Materials Marketplace.

## Initial market
- Pilot: Papua New Guinea, then Pacific markets.
- Initial display currency: PGK.
- Country, currency, phone and location rules must be configurable.
- Public service discovery works without a customer account.
- The interface is designed for Android phones and slower connections.

## User groups
1. Customers browse providers, submit enquiries, compare quotes and manage jobs.
2. Individual providers create profiles, publish service offerings and respond to enquiries.
3. Business providers represent a business and its services.
4. Moderators review provider evidence, reports and disputed content.
5. Administrators manage configuration, roles and platform operations.

## MVP capabilities
- Service category and location-based discovery.
- Provider profiles with public-safe fields only.
- Individual and business provider onboarding.
- Admin-controlled verification states: UNVERIFIED, CONTACT_CONFIRMED, DOCUMENTS_VERIFIED.
- Structured service enquiries and quote responses.
- Customer quote selection and job lifecycle tracking.
- Messaging limited to authorized job participants.
- Completion-gated reviews with database-enforced integrity.
- Reporting, moderation and audit history.
- Country/currency configuration.
- Accessible, responsive, low-data PWA experience.

## Excluded from initial MVP
- Integrated payments, escrow or wallet balances.
- Background checks or claims of government endorsement.
- Live GPS tracking or mandatory precise location.
- Lead auctions, paid ranking and provider bidding wars.
- Public social feed.
- AI ranking or automated trust decisions.
- Native Android application.

## Trust and safety requirements
- A user cannot choose or edit their own privileged role.
- Verification evidence is private and visible only to authorized reviewers.
- Public provider profiles expose only approved fields.
- Reviews must reference a completed job and be unique per eligible reviewer/job.
- Only participants can access job messages.
- Every job state transition validates actor, ownership and allowed transition.
- Report and moderation actions are auditable.

## Pilot success measures
Targets to validate, not current results:
- 50 approved providers.
- 100 legitimate customer enquiries.
- At least 70% provider response rate.
- 30% enquiry-to-job conversion.

## Release gates
No production deployment, paid service, payment processing or hosted database migration occurs without explicit user approval.