
alter table public.leads enable row level security;

-- SELECT policy:
-- - counselors: see leads where they own the lead OR the lead is in one of their teams
-- - admins: see all leads in their tenant

create policy "leads_select_policy"
on public.leads
for select
using (
  (
    (current_setting('request.jwt.claims', true)::jsonb ->> 'role') = 'admin'
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'tenant_id')::uuid
  )
  OR
  (
    (current_setting('request.jwt.claims', true)::jsonb ->> 'role') = 'counselor'
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'tenant_id')::uuid
    AND (
      owner_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'user_id')::uuid
      
      OR EXISTS (
        select 1
        from public.user_teams ut
        join public.lead_teams lt on lt.team_id = ut.team_id
        where ut.user_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'user_id')::uuid
          and ut.tenant_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'tenant_id')::uuid
          and lt.lead_id  = public.leads.id
      )
    )
  )
);

-- INSERT policy:
-- - counselors and admins may insert leads for *their* tenant only
-- - tenant_id on the row must match tenant_id from the JWT

create policy "leads_insert_policy"
on public.leads
for insert
with check (
  (
    (current_setting('request.jwt.claims', true)::jsonb ->> 'role') in ('admin', 'counselor')
  )
  AND
  (
    tenant_id = (current_setting('request.jwt.claims', true)::jsonb ->> 'tenant_id')::uuid
  )
);




