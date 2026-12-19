# LOCOPOCO backend setup (Supabase)

The current GitHub Pages build is a front-end prototype. This guide prepares the shared-data backend; it does not mean authentication or live data are active yet.

## 1. Create a Supabase project

Create a project in Supabase and keep the database password private. Choose a region appropriate for your expected users and data-residency needs.

## 2. Create the database schema

Open **SQL Editor → New query**, paste the contents of `supabase/schema.sql`, and run it on the new project.

This creates:
- user profiles linked to Supabase Auth
- listings across the seven LOCOPOCO verticals
- business profiles with approval status
- private user-to-user enquiries
- saved listings and user reports
- row-level security (RLS) policies and a basic moderation boundary

New listings are created as `pending_review`; they are not publicly visible until an administrator approves them. Business pages also require approval before public visibility.

## 3. Configure authentication

In **Authentication → URL Configuration**, add your eventual GitHub Pages site URL to the Site URL and allowed redirect URLs. Enable email authentication first. Add other sign-in providers only after configuring their OAuth credentials.

## 4. Browser configuration

The browser app may use only the Supabase **project URL** and **publishable/anon key**. These are public client values; access must be protected by RLS. Never put a Supabase **service_role** key, database password, or other secret in `index.html`, a public repository, or browser JavaScript.

Before wiring the frontend, the project URL and publishable key need to be supplied and tested. The current listing UI intentionally remains in local prototype mode until that configuration exists.

## 5. Assign the first administrator

After signing up with your own account, obtain that account's UUID from **Authentication → Users**. Run the following in SQL Editor, replacing the placeholder with your own UUID:

```sql
insert into public.admin_users (user_id)
values ('YOUR_AUTH_USER_UUID')
on conflict do nothing;
```

Do not expose admin or moderation credentials in the browser. For production moderation actions, use a trusted server-side function or the Supabase dashboard.

## 6. Before public launch

- Add a privacy policy, terms, community rules and prohibited-listing policy.
- Add report handling, moderation workflows and abuse monitoring.
- Test RLS using separate normal-user accounts; verify users cannot edit other users' records or publish their own pending posts.
- Add rate limits and server-side validation for sensitive actions.
- Decide how users can request account and data deletion.
- Do not collect payments until a secure payment provider and server-side order flow are implemented.
