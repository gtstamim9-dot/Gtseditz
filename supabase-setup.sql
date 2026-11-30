-- 𝐆𝐓𝐒〢𝐄𝐃𝐈𝐓𝐈𝐍𝐆 𝐙𝐎𝐍𝐄 — Supabase database setup
-- Run this entire script in Supabase > SQL Editor > New query.
create extension if not exists pgcrypto;

create table if not exists public.gts_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.gts_content (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('preset','app','prompt','update','link')),
  title text not null,
  description text default '',
  category text default '',
  image_url text default '',
  download_url text default '',
  prompt_text text,
  badge text default '',
  featured boolean not null default false,
  published boolean not null default true,
  sort_order integer not null default 10,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.gts_settings (
  key text primary key,
  value text not null default ''
);

alter table public.gts_admins enable row level security;

drop policy if exists "Admins can read own admin record" on public.gts_admins;
create policy "Admins can read own admin record" on public.gts_admins
for select to authenticated using (auth.uid() = user_id);

alter table public.gts_content enable row level security;
alter table public.gts_settings enable row level security;

create or replace function public.is_gts_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.gts_admins where user_id = auth.uid());
$$;

grant execute on function public.is_gts_admin() to anon, authenticated;

drop policy if exists "Public can read published content" on public.gts_content;
create policy "Public can read published content" on public.gts_content
for select to anon, authenticated using (published = true or public.is_gts_admin());

drop policy if exists "Admins can insert content" on public.gts_content;
create policy "Admins can insert content" on public.gts_content
for insert to authenticated with check (public.is_gts_admin());

drop policy if exists "Admins can update content" on public.gts_content;
create policy "Admins can update content" on public.gts_content
for update to authenticated using (public.is_gts_admin()) with check (public.is_gts_admin());

drop policy if exists "Admins can delete content" on public.gts_content;
create policy "Admins can delete content" on public.gts_content
for delete to authenticated using (public.is_gts_admin());

drop policy if exists "Public can read settings" on public.gts_settings;
create policy "Public can read settings" on public.gts_settings
for select to anon, authenticated using (true);

drop policy if exists "Admins can insert settings" on public.gts_settings;
create policy "Admins can insert settings" on public.gts_settings
for insert to authenticated with check (public.is_gts_admin());

drop policy if exists "Admins can update settings" on public.gts_settings;
create policy "Admins can update settings" on public.gts_settings
for update to authenticated using (public.is_gts_admin()) with check (public.is_gts_admin());

-- After creating your admin account in Authentication > Users,
-- copy that user's UUID and run the next statement with your actual UUID:
-- insert into public.gts_admins (user_id) values (b4b1a171-3560-4e51-935e-fe67e8207645);
