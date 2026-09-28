-- ============================================================
-- SAFARLY CONTENT APPROVAL PORTAL
-- Run once in: Supabase Dashboard -> SQL Editor -> New query
-- Safe to re-run: every statement checks before creating.
-- ============================================================

begin;

create extension if not exists pgcrypto;

-- ------------------------------------------------------------
-- Core tables
-- ------------------------------------------------------------
create table if not exists public.brands (
    id uuid primary key default gen_random_uuid(),
    slug text not null unique,
    name text not null,
    tagline text,
    logo_url text,
    primary_color text not null default '#162F40',
    secondary_color text not null default '#B97A2F',
    accent_color text not null default '#DEA253',
    registration_number text,
    active boolean not null default true,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- One row per post. A day can hold several posts, numbered by slot_order.
create table if not exists public.post_slots (
    id uuid primary key default gen_random_uuid(),
    brand_id uuid not null references public.brands(id) on delete cascade,
    scheduled_date date not null,
    slot_order integer not null default 1,
    current_status text not null default 'pending'
        check (current_status in ('drafting','pending','pending_review','approved','rejected')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table if not exists public.post_versions (
    id uuid primary key default gen_random_uuid(),
    slot_id uuid not null references public.post_slots(id) on delete cascade,
    version_number integer not null default 1,
    caption text not null default '',
    is_approved boolean,
    created_at timestamptz not null default now(),
    unique (slot_id, version_number)
);

create table if not exists public.media_assets (
    id uuid primary key default gen_random_uuid(),
    version_id uuid not null references public.post_versions(id) on delete cascade,
    file_url text not null,
    storage_path text,
    media_type text not null default 'image'
        check (media_type in ('image','video')),
    order_index integer not null default 0,
    created_at timestamptz not null default now()
);

create table if not exists public.comments (
    id uuid primary key default gen_random_uuid(),
    version_id uuid not null references public.post_versions(id) on delete cascade,
    author_role text not null default 'client'
        check (author_role in ('client','admin')),
    content text not null,
    created_at timestamptz not null default now()
);

create table if not exists public.weekly_approvals (
    id uuid primary key default gen_random_uuid(),
    brand_id uuid not null references public.brands(id) on delete cascade,
    week_start_date date not null,
    status text not null default 'drafting'
        check (status in ('drafting','pending','pending_review','approved','rejected')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (brand_id, week_start_date)
);

create table if not exists public.feedback_requests (
    id uuid primary key default gen_random_uuid(),
    brand_id uuid not null references public.brands(id) on delete cascade,
    week_start_date date not null,
    request_type text not null default 'note'
        check (request_type in ('note','call_requested')),
    message text not null,
    status text not null default 'open'
        check (status in ('open','resolved')),
    resolved_at timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Helpful indexes
-- ------------------------------------------------------------
create index if not exists idx_post_slots_brand_date
    on public.post_slots (brand_id, scheduled_date, slot_order);
create index if not exists idx_post_versions_slot
    on public.post_versions (slot_id, version_number desc);
create index if not exists idx_media_assets_version
    on public.media_assets (version_id, order_index);
create index if not exists idx_comments_version
    on public.comments (version_id, created_at);
create index if not exists idx_feedback_brand_week
    on public.feedback_requests (brand_id, week_start_date, created_at desc);

-- ------------------------------------------------------------
-- updated_at trigger
-- ------------------------------------------------------------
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

drop trigger if exists brands_set_updated_at on public.brands;
create trigger brands_set_updated_at
before update on public.brands
for each row execute function public.set_updated_at();

drop trigger if exists post_slots_set_updated_at on public.post_slots;
create trigger post_slots_set_updated_at
before update on public.post_slots
for each row execute function public.set_updated_at();

drop trigger if exists weekly_approvals_set_updated_at on public.weekly_approvals;
create trigger weekly_approvals_set_updated_at
before update on public.weekly_approvals
for each row execute function public.set_updated_at();

drop trigger if exists feedback_requests_set_updated_at on public.feedback_requests;
create trigger feedback_requests_set_updated_at
before update on public.feedback_requests
for each row execute function public.set_updated_at();

-- ------------------------------------------------------------
-- Seed the Safarly brand (the admin page uses this fixed id)
-- ------------------------------------------------------------
insert into public.brands (
    id, slug, name, tagline, primary_color, secondary_color, accent_color
)
values (
    '6e80a75c-2a13-4e53-8f1b-52cd47f4d481',
    'safarly',
    'Safarly Travels',
    'Travel made meaningful',
    '#162F40',
    '#B97A2F',
    '#DEA253'
)
on conflict (slug) do update set
    name = excluded.name,
    tagline = excluded.tagline,
    primary_color = excluded.primary_color,
    secondary_color = excluded.secondary_color,
    accent_color = excluded.accent_color;

-- ------------------------------------------------------------
-- Link-accessible portal: no login required
-- ------------------------------------------------------------
alter table public.brands disable row level security;
alter table public.post_slots disable row level security;
alter table public.post_versions disable row level security;
alter table public.media_assets disable row level security;
alter table public.comments disable row level security;
alter table public.weekly_approvals disable row level security;
alter table public.feedback_requests disable row level security;

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.brands to anon, authenticated;
grant select, insert, update, delete on public.post_slots to anon, authenticated;
grant select, insert, update, delete on public.post_versions to anon, authenticated;
grant select, insert, update, delete on public.media_assets to anon, authenticated;
grant select, insert, update, delete on public.comments to anon, authenticated;
grant select, insert, update, delete on public.weekly_approvals to anon, authenticated;
grant select, insert, update, delete on public.feedback_requests to anon, authenticated;

-- ------------------------------------------------------------
-- Public media bucket (100 MB per file). No MIME restriction so
-- pasted images from any app upload; the admin page still checks
-- that each file is an image or video.
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 104857600, null)
on conflict (id) do update set
    public = true,
    file_size_limit = 104857600,
    allowed_mime_types = null;

-- Remove policies with the same names so this script can be rerun.
drop policy if exists "Safarly public media read" on storage.objects;
drop policy if exists "Safarly public media upload" on storage.objects;
drop policy if exists "Safarly public media update" on storage.objects;
drop policy if exists "Safarly public media delete" on storage.objects;

create policy "Safarly public media read"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'media');

create policy "Safarly public media upload"
on storage.objects for insert
to anon, authenticated
with check (bucket_id = 'media');

create policy "Safarly public media update"
on storage.objects for update
to anon, authenticated
using (bucket_id = 'media')
with check (bucket_id = 'media');

create policy "Safarly public media delete"
on storage.objects for delete
to anon, authenticated
using (bucket_id = 'media');

commit;

-- Quick check: should list the Safarly brand.
select id, slug, name from public.brands;
