# Global Services Network

A mobile-first services marketplace connecting customers with trusted local service providers. The first pilot is planned for Papua New Guinea and the Pacific, with a country-configurable foundation for wider markets.

## Project status

**Stage:** Repository foundation  
**Production deployment:** Not configured  
**Database:** Not connected  
**Payments:** Out of scope for the initial release

This project is being built from a clean, security-first foundation. It does not reuse the SkillLink template that was reviewed earlier.

## Product direction

- Public service discovery without mandatory customer registration.
- Individual and business provider accounts.
- Provider profiles, service categories and service areas.
- Evidence-based provider verification and moderation.
- Structured enquiries, quotes, customer selection and job tracking.
- Reviews only after a job is marked complete.
- Mobile-first, low-data experience with optional approximate location.
- Country and currency configuration; PGK is the initial pilot currency.
- No integrated payments or escrow in the initial release.

## Planned technology

- Next.js / TypeScript progressive web application.
- Supabase for Postgres, authentication and private evidence storage.
- Render for hosting when deployment is approved.
- GitHub Actions for automated checks.

## Development principles

1. GitHub is the source of truth.
2. Enforce authorization in database policies as well as application code.
3. Never allow users to assign themselves privileged roles.
4. Keep private contact details and verification evidence out of public queries.
5. Validate ownership and state transitions on the server and in the database.
6. Do not collect precise location unless a feature genuinely requires it.
7. No production deployment, hosted database migration, paid service or payment integration without explicit approval.

## Getting started

The application scaffold and development instructions will be added in the first implementation milestone. See [Product scope](docs/PRODUCT_SCOPE.md), [Architecture](docs/ARCHITECTURE.md), and [Security baseline](docs/SECURITY_BASELINE.md).

## License

Apache-2.0. See [LICENSE](LICENSE).
