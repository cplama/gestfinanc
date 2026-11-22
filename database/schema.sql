create table public.tae_results (
 user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
 id text not null check (length(id) between 1 and 100),
 name text not null check (length(name) between 1 and 100),
 calculated_at timestamptz not null,
 payload jsonb not null check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 65536),
 created_at timestamptz not null default now(),
 primary key (user_id,id)
);
alter table public.tae_results enable row level security;
revoke all on public.tae_results from anon,authenticated;
grant select,insert,delete on public.tae_results to authenticated;
create policy own_results_read on public.tae_results for select to authenticated using ((select auth.uid()) = user_id);
create policy own_results_insert on public.tae_results for insert to authenticated with check ((select auth.uid()) = user_id);
create policy own_results_delete on public.tae_results for delete to authenticated using ((select auth.uid()) = user_id);
create index tae_results_owner_date on public.tae_results(user_id,calculated_at desc);
comment on table public.tae_results is 'User-owned TAE calculator snapshots. Client results are estimates, not bank-certified values.';