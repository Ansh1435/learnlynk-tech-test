-- Enable UUID generation extension
create extension if not exists "pgcrypto";

---------------------------------------------------------
-- Leads table
---------------------------------------------------------
create table if not exists public.leads (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  owner_id uuid not null,
  email text,
  phone text,
  full_name text,
  stage text not null default 'new',
  source text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Useful indexes for leads
create index if not exists idx_leads_tenant_id on public.leads (tenant_id);
create index if not exists idx_leads_owner_id on public.leads (owner_id);
create index if not exists idx_leads_stage on public.leads (stage);
create index if not exists idx_leads_created_at on public.leads (created_at);
create index if not exists idx_leads_tenant_stage on public.leads (tenant_id, stage);


---------------------------------------------------------
-- Applications table
---------------------------------------------------------
create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  lead_id uuid not null references public.leads(id) on delete cascade,
  program_id uuid,
  intake_id uuid,
  stage text not null default 'inquiry',
  status text not null default 'open',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Useful indexes for applications
create index if not exists idx_applications_tenant_id on public.applications (tenant_id);
create index if not exists idx_applications_lead_id on public.applications (lead_id);
create index if not exists idx_applications_stage on public.applications (stage);
create index if not exists idx_applications_tenant_stage on public.applications (tenant_id, stage);


---------------------------------------------------------
-- Tasks table
---------------------------------------------------------
create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  application_id uuid not null references public.applications(id) on delete cascade,
  title text,
  type text not null,
  status text not null default 'open',
  due_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  
  -- check constraint for allowed task types
  constraint chk_task_type check (type in ('call','email','review')),

  -- check constraint ensuring due date is not before creation
  constraint chk_due_at_valid check (due_at >= created_at)
);

-- Useful indexes for tasks
-- For retrieving tasks due today per tenant and status
create index if not exists idx_tasks_tenant_due_status on public.tasks (tenant_id, due_at, status);
create index if not exists idx_tasks_due_at on public.tasks (due_at);
create index if not exists idx_tasks_status on public.tasks (status);
create index if not exists idx_tasks_tenant_id on public.tasks (tenant_id);
