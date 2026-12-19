# GitHub ↔ Supabase deployment

This repository is prepared for version-controlled Supabase database migrations. Connecting GitHub in the Supabase dashboard alone does not guarantee that migrations have been applied.

## Repository layout

- `supabase/config.toml`: Supabase CLI project configuration.
- `supabase/migrations/`: ordered SQL migrations deployed by the CLI.
- `.github/workflows/supabase-migrations.yml`: GitHub Actions workflow that applies new migrations to the linked Supabase project.

## One-time setup

1. In Supabase, open **Project Settings → General** and copy the project reference ID.
2. Create a Supabase personal access token in your Supabase account settings.
3. In GitHub, open **Mutayibnissar/locopoco → Settings → Secrets and variables → Actions**.
4. Add these repository Actions secrets:
   - `SUPABASE_ACCESS_TOKEN`: your Supabase personal access token.
   - `SUPABASE_DB_PASSWORD`: the database password chosen when creating the Supabase project.
   - `SUPABASE_PROJECT_ID`: the project reference ID (not the project URL or database password).
5. Save the secrets. Do not commit these values to files, issues, or chat.

## First migration

The initial schema is in `supabase/migrations/`. After the three secrets are added, open **Actions** in GitHub and run **Supabase database migrations** using **Run workflow**, or push a new commit that changes a migration file.

The workflow links the CLI to the project and runs `supabase db push`. Check the workflow run before assuming the database has been updated.

## Important

- Never put a database password, Supabase personal access token, or `service_role` key in frontend JavaScript.
- The browser should eventually use only the Supabase project URL and publishable/anon key, with Row Level Security enabled.
- This workflow deploys database migrations only. It does not deploy the frontend or configure authentication providers.
- Test migrations on a development project before production. Back up important data before schema changes.
