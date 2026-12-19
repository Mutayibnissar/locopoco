-- LOCOPOCO database foundation
-- Run in Supabase SQL Editor on a new project.
-- All user-generated content starts pending review. Never expose service-role keys in a browser.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'LOCOPOCO member' check (char_length(display_name) between 1 and 60),
  avatar_url text,
  city text not null default 'Srinagar' check (char_length(city) <= 80),
  bio text not null default '' check (char_length(bio) <= 240),
  account_role text not null default 'member' check (account_role in ('member','business')),
  verification_status text not null default 'unverified' check (verification_status in ('unverified','pending','verified','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 90),
  category text not null check (category in ('Marketplace','Services','Deals','Rentals','Give & Share','Community','Work')),
  description text not null check (char_length(description) between 10 and 1500),
  price numeric(12,2) check (price is null or price >= 0),
  price_label text,
  area text not null default 'Srinagar' check (char_length(area) <= 100),
  contact_method text not null default 'in_app' check (contact_method in ('in_app','phone','email')),
  status text not null default 'pending_review' check (status in ('pending_review','published','paused','rejected','removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists listings_category_status_created_idx on public.listings(category, status, created_at desc);
create index if not exists listings_owner_created_idx on public.listings(owner_id, created_at desc);

create table if not exists public.business_profiles (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique default auth.uid() references public.profiles(id) on delete cascade,
  business_name text not null check (char_length(business_name) between 2 and 100),
  description text not null default '' check (char_length(description) <= 1000),
  category text not null default 'Local business',
  area text not null default 'Srinagar',
  contact_email text,
  contact_phone text,
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.enquiries (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id) on delete cascade,
  sender_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  message text not null check (char_length(message) between 5 and 1200),
  status text not null default 'new' check (status in ('new','read','replied','closed')),
  created_at timestamptz not null default now(),
  constraint enquiry_not_self check (sender_id <> recipient_id)
);
create index if not exists enquiries_recipient_created_idx on public.enquiries(recipient_id, created_at desc);

create table if not exists public.saved_listings (
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  listing_id uuid references public.listings(id) on delete cascade,
  reported_user_id uuid references public.profiles(id) on delete cascade,
  reason text not null check (reason in ('spam','fraud_or_scam','prohibited_item','harassment','misleading','other')),
  details text not null default '' check (char_length(details) <= 1000),
  status text not null default 'open' check (status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now(),
  constraint report_target_required check (listing_id is not null or reported_user_id is not null)
);

-- Create a profile automatically when a user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(nullif(left(new.raw_user_meta_data ->> 'display_name', 60), ''), 'LOCOPOCO member')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_locopoco on auth.users;
create trigger on_auth_user_created_locopoco
after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at before update on public.profiles
for each row execute procedure public.set_updated_at();
drop trigger if exists listings_updated_at on public.listings;
create trigger listings_updated_at before update on public.listings
for each row execute procedure public.set_updated_at();
drop trigger if exists business_profiles_updated_at on public.business_profiles;
create trigger business_profiles_updated_at before update on public.business_profiles
for each row execute procedure public.set_updated_at();

-- Admins are assigned manually by the project owner in the SQL editor.
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_locopoco_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.admin_users where user_id = (select auth.uid())
  );
$$;

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.business_profiles enable row level security;
alter table public.enquiries enable row level security;
alter table public.saved_listings enable row level security;
alter table public.reports enable row level security;
alter table public.admin_users enable row level security;

-- Public profile basics; users can only edit their own editable profile columns.
drop policy if exists "Profiles are visible to everyone" on public.profiles;
create policy "Profiles are visible to everyone" on public.profiles for select using (true);
drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile" on public.profiles for update to authenticated
using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
revoke update on public.profiles from authenticated;
grant update (display_name, avatar_url, city, bio) on public.profiles to authenticated;

-- Listings: the public sees published posts only. Owners can manage their own content,
-- but cannot set moderation status through ordinary client access.
drop policy if exists "Published listings are public" on public.listings;
create policy "Published listings are public" on public.listings for select using (status = 'published' or owner_id = (select auth.uid()) or public.is_locopoco_admin());
drop policy if exists "Authenticated users can submit listings" on public.listings;
create policy "Authenticated users can submit listings" on public.listings for insert to authenticated
with check (owner_id = (select auth.uid()) and status = 'pending_review');
drop policy if exists "Owners can edit own listings" on public.listings;
create policy "Owners can edit own listings" on public.listings for update to authenticated
using (owner_id = (select auth.uid()) or public.is_locopoco_admin())
with check (owner_id = (select auth.uid()) or public.is_locopoco_admin());
drop policy if exists "Owners can remove own listings" on public.listings;
create policy "Owners can remove own listings" on public.listings for delete to authenticated
using (owner_id = (select auth.uid()) or public.is_locopoco_admin());
revoke update on public.listings from authenticated;
grant update (title, category, description, price, price_label, area, contact_method) on public.listings to authenticated;

-- Business pages are visible only after approval; owners can see their own pending page.
drop policy if exists "Approved business pages are public" on public.business_profiles;
create policy "Approved business pages are public" on public.business_profiles for select
using (verification_status = 'verified' or owner_id = (select auth.uid()) or public.is_locopoco_admin());
drop policy if exists "Users can create own business page" on public.business_profiles;
create policy "Users can create own business page" on public.business_profiles for insert to authenticated
with check (owner_id = (select auth.uid()) and verification_status = 'pending');
drop policy if exists "Owners can edit own business page" on public.business_profiles;
create policy "Owners can edit own business page" on public.business_profiles for update to authenticated
using (owner_id = (select auth.uid()) or public.is_locopoco_admin())
with check (owner_id = (select auth.uid()) or public.is_locopoco_admin());
revoke update on public.business_profiles from authenticated;
grant update (business_name, description, category, area, contact_email, contact_phone) on public.business_profiles to authenticated;

-- Enquiries are private to the sender and recipient.
drop policy if exists "Enquiry participants can read" on public.enquiries;
create policy "Enquiry participants can read" on public.enquiries for select to authenticated
using ((select auth.uid()) in (sender_id, recipient_id) or public.is_locopoco_admin());
drop policy if exists "Users can send enquiries" on public.enquiries;
create policy "Users can send enquiries" on public.enquiries for insert to authenticated
with check (sender_id = (select auth.uid()) and exists (
  select 1 from public.listings l
  where l.id = listing_id and l.owner_id = recipient_id and l.status = 'published'
));
drop policy if exists "Recipient can update enquiry status" on public.enquiries;
create policy "Recipient can update enquiry status" on public.enquiries for update to authenticated
using (recipient_id = (select auth.uid()) or public.is_locopoco_admin())
with check (recipient_id = (select auth.uid()) or public.is_locopoco_admin());

-- Saved listings and reports are private to the signed-in user.
drop policy if exists "Users manage their saved listings" on public.saved_listings;
create policy "Users manage their saved listings" on public.saved_listings for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "Users can submit reports" on public.reports;
create policy "Users can submit reports" on public.reports for insert to authenticated
with check (reporter_id = (select auth.uid()));
drop policy if exists "Users can see own reports" on public.reports;
create policy "Users can see own reports" on public.reports for select to authenticated
using (reporter_id = (select auth.uid()) or public.is_locopoco_admin());

drop policy if exists "Admins can view admin roster" on public.admin_users;
create policy "Admins can view admin roster" on public.admin_users for select to authenticated
using (public.is_locopoco_admin());

grant usage on schema public to anon, authenticated;
grant select on public.profiles to anon, authenticated;
grant select on public.listings to anon, authenticated;
grant select on public.business_profiles to anon, authenticated;
grant insert, delete on public.listings to authenticated;
grant insert, select, update on public.business_profiles to authenticated;
grant insert, select on public.enquiries to authenticated;
revoke update on public.enquiries from authenticated;
grant update (status) on public.enquiries to authenticated;
grant select, insert, delete on public.saved_listings to authenticated;
grant select, insert on public.reports to authenticated;

-- Moderation-only status changes are performed from the trusted Supabase SQL editor
-- or a protected server-side admin function, never from a public browser key.
