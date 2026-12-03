-- NEXLIX GROUP CLOUD ERP - fresh Supabase database schema
-- Run this entire file in Supabase SQL Editor for a NEW project.
create extension if not exists pgcrypto;

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  registration_no text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.company_memberships (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'staff' check (role in ('owner','admin','manager','staff','viewer')),
  created_at timestamptz not null default now(),
  unique(company_id,user_id)
);

create table if not exists public.erp_records (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  module text not null check (module in
    ('sales','inventory','purchases','customers','finance','people','assets','projects','documents','approvals')),
  data jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists erp_records_company_module_created_idx
  on public.erp_records(company_id,module,created_at desc);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end; $$;

drop trigger if exists companies_updated_at on public.companies;
create trigger companies_updated_at before update on public.companies
for each row execute function public.set_updated_at();
drop trigger if exists erp_records_updated_at on public.erp_records;
create trigger erp_records_updated_at before update on public.erp_records
for each row execute function public.set_updated_at();

create or replace function public.is_company_member(p_company uuid)
returns boolean language sql stable security definer
set search_path = public
as $$ select exists (
  select 1 from public.company_memberships m
  where m.company_id=p_company and m.user_id=auth.uid()
); $$;

create or replace function public.company_role(p_company uuid)
returns text language sql stable security definer
set search_path = public
as $$ select m.role from public.company_memberships m
where m.company_id=p_company and m.user_id=auth.uid() limit 1; $$;

-- Secure first-workspace creation: the signed-in user becomes owner.
create or replace function public.create_company_workspace(p_name text, p_registration_no text default null)
returns uuid language plpgsql security definer
set search_path = public
as $$
declare new_company_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if length(trim(coalesce(p_name,''))) < 2 then raise exception 'Company name is required'; end if;
  insert into public.companies(name,registration_no)
  values(trim(p_name),nullif(trim(p_registration_no),'')) returning id into new_company_id;
  insert into public.company_memberships(company_id,user_id,role)
  values(new_company_id,auth.uid(),'owner');
  return new_company_id;
end; $$;

alter table public.companies enable row level security;
alter table public.company_memberships enable row level security;
alter table public.erp_records enable row level security;

drop policy if exists "members can view their companies" on public.companies;
create policy "members can view their companies" on public.companies
for select to authenticated using (public.is_company_member(id));

drop policy if exists "members can view memberships in their companies" on public.company_memberships;
create policy "members can view memberships in their companies" on public.company_memberships
for select to authenticated using (public.is_company_member(company_id));

drop policy if exists "members can view company records" on public.erp_records;
create policy "members can view company records" on public.erp_records
for select to authenticated using (public.is_company_member(company_id));

drop policy if exists "company admins can insert records" on public.erp_records;
create policy "company admins can insert records" on public.erp_records
for insert to authenticated with check (
  public.is_company_member(company_id)
  and created_by = auth.uid()
  and public.company_role(company_id) in ('owner','admin','manager','staff')
);

drop policy if exists "company admins can update records" on public.erp_records;
create policy "company admins can update records" on public.erp_records
for update to authenticated using (
  public.is_company_member(company_id)
  and public.company_role(company_id) in ('owner','admin','manager')
) with check (
  public.is_company_member(company_id)
  and public.company_role(company_id) in ('owner','admin','manager')
);

drop policy if exists "company owners admins can delete records" on public.erp_records;
create policy "company owners admins can delete records" on public.erp_records
for delete to authenticated using (
  public.is_company_member(company_id)
  and public.company_role(company_id) in ('owner','admin')
);

grant usage on schema public to authenticated;
grant select on public.companies, public.company_memberships to authenticated;
grant select,insert,update,delete on public.erp_records to authenticated;
grant execute on function public.create_company_workspace(text,text) to authenticated;
grant execute on function public.is_company_member(uuid) to authenticated;
grant execute on function public.company_role(uuid) to authenticated;

-- Important: new user registration is not automatically assigned to an existing company.
-- The workspace owner should invite/add members through a separately secured admin workflow.
