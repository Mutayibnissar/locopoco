# LOCOPOCO

**Everything Around You.**

LOCOPOCO is a Kashmir-born hyperlocal platform concept connecting people, local businesses and communities through seven connected verticals: Marketplace, Services, Deals, Rentals, Give & Share, Community and Work.

## Project status

This repository currently contains a responsive front-end prototype and the first version of the Supabase database foundation. It is not yet a live multi-user marketplace: authentication, shared listings, messaging, moderation operations and payments still need configuration and testing.

## Repository map

- `index.html` — current static prototype.
- `supabase/schema.sql` — readable reference copy of the initial database schema.
- `supabase/migrations/` — version-controlled database migrations.
- `docs/SUPABASE_SETUP.md` — manual backend setup and security notes.
- `docs/GITHUB_SUPABASE_DEPLOYMENT.md` — GitHub Actions deployment setup.

## Seven verticals

1. Marketplace
2. Services
3. Deals
4. Rentals
5. Give & Share
6. Community
7. Work

## Development

The database migration workflow requires the repository Actions secrets described in `docs/GITHUB_SUPABASE_DEPLOYMENT.md`. Until those secrets are configured and a successful workflow run is visible, do not assume the schema has been deployed to Supabase.

## Pilot direction

Initial pilot geography: Srinagar, Jammu & Kashmir. The sample listings in the current prototype are demonstration content, not verified live offers.
