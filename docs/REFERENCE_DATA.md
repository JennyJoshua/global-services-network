# Pacific reference data baseline

**Status:** Local development seed only. No hosted country/category records are being written.

## Countries and default currencies

The local seed starts with 20 Pacific countries and territories. The currency is a default display/quote currency, not a payment or exchange-rate integration.

| Country / location | ISO code | Default currency |
|---|---:|---:|
| Papua New Guinea | PG | PGK |
| Fiji | FJ | FJD |
| Solomon Islands | SB | SBD |
| Vanuatu | VU | VUV |
| Samoa | WS | WST |
| Tonga | TO | TOP |
| Kiribati | KI | AUD |
| Tuvalu | TV | AUD |
| Nauru | NR | AUD |
| Palau | PW | USD |
| Marshall Islands | MH | USD |
| Federated States of Micronesia | FM | USD |
| Cook Islands | CK | NZD |
| Niue | NU | NZD |
| American Samoa | AS | USD |
| Guam | GU | USD |
| Northern Mariana Islands | MP | USD |
| New Caledonia | NC | XPF |
| French Polynesia | PF | XPF |
| Wallis and Futuna | WF | XPF |

Papua New Guinea remains the first pilot market. These additional locations prepare the reference model for staged Pacific expansion; they do not imply that provider onboarding or service availability is open in every location.

## Initial service taxonomy

The hierarchy uses stable lowercase slugs for routing and filtering. Display names and descriptions are English MVP labels and can be localized later.

| Top-level category | Included subcategories |
|---|---|
| Home & Property | Plumbing; Electrical; Cleaning; Gardening & Landscaping; Pest Control; Appliance Repair |
| Construction & Trades | Building & Renovation; Carpentry & Joinery; Roofing; Painting & Decorating; Welding & Metalwork; Tiling & Flooring |
| Automotive & Transport | Vehicle Mechanics; Auto Electrical; Towing & Recovery; Transport & Delivery; Marine Repair |
| Business & Professional | Accounting & Bookkeeping; Legal Services; Business Consulting; Marketing & Sales; Translation & Interpretation |
| Technology & Digital | IT Support & Networking; Web & Software Development; Graphic Design; Photography & Video; Data & Administrative Support |
| Education & Training | Tutoring; Vocational Training; Language Training; Music & Arts Instruction |
| Events & Hospitality | Catering; Event Planning; Venue & Equipment Hire; Accommodation Services |
| Personal & Community | Beauty & Grooming; Fitness & Coaching; Childcare & Family Support; Elder Support |
| Agriculture & Environment | Farming & Livestock; Fisheries & Aquaculture; Agricultural Equipment Repair; Forestry & Land Management; Waste & Recycling |

## Seed and rollout rules

- `supabase/seed.sql` is loaded by local `supabase db reset`; it is not a migration and is not automatically applied to a hosted project.
- The seed is idempotent by country code and category slug.
- Category IDs are stable for local development, but application routes and API filters should use the slug rather than hard-coded UUIDs.
- Parent-child integrity is checked in the database regression suite.
- The PostgreSQL CI job explicitly loads this seed before running tests; the full Supabase local-stack job loads it through the CLI configuration.
- Before a hosted launch, reference data must be promoted through a separately reviewed migration or controlled import, after the country rollout and category labels are confirmed. No hosted database is currently selected or modified.
- Currency values are ISO 4217 defaults only. No conversion rates, settlement, payments, escrow or wallet behavior is included.
