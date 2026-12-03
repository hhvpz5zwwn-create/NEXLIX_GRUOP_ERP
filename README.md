# NEXLIX GROUP Cloud ERP — Fresh Setup

This is a NEW cloud project starter. It does not reuse the old localStorage database.

## Package contents
- `index.html` — browser application shell with Supabase login, company workspace creation, company switching, module data entry, dashboard, reports and export.
- `supabase/schema.sql` — PostgreSQL schema, automatic timestamps, workspace creation RPC and Row Level Security (RLS).
- `README.md` — setup notes.

## What is automatic
- PostgreSQL creates `id`, `created_at`, and `updated_at`.
- The browser pre-fills date fields using Malaysia time.
- Dashboard totals and record counts are recalculated from cloud records.
- Data is stored in the Supabase cloud database, not browser localStorage.
- RLS restricts company records to authenticated members of that company.

## Fresh deployment steps
1. Create a NEW Supabase project at https://supabase.com/dashboard.
2. Open SQL Editor in that project, paste all of `supabase/schema.sql`, and run it.
3. In Project Settings → API, copy the Project URL and public anon/publishable key.
   NEVER use the `service_role` key in this browser app.
4. Open `index.html` in a modern browser. Enter the new Project URL and public key.
5. Create an account. If email confirmation is enabled, confirm the email.
6. Sign in and create the first company workspace (for example, NEXLIX GROUP).

## Important current scope
This is a working cloud foundation and data-entry shell, not yet a fully finished production ERP.
The initial modules store structured form fields in a JSONB record table. The next implementation stages should add:
- company invitation and role administration;
- branch-level permissions and branch selector;
- dedicated normalized tables for invoices, stock movements, purchase orders, payroll and accounting;
- invoice PDF generation, approval workflows and file uploads;
- stock deduction/reorder alerts and proper double-entry accounting;
- automated scheduled reports, backups, monitoring and tests.

Before production use with real payroll, customer PII or financial records, complete security review, role/invitation workflow, backups and testing. Do not publish secrets. Supabase public key is designed for client use only when RLS is correctly enabled.
