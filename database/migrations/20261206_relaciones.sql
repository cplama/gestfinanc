-- Run after database/schema.sql. The installed clients continue to use tae_results.
lock table public.tae_results in share row exclusive mode;
create table public.bancos (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
    nombre text not null check (length(btrim(nombre)) between 1 and 150),
    unique (user_id,id)
);
create unique index bancos_nombre_usuario on public.bancos (user_id,lower(btrim(nombre)));
create table public.prestamos (
    user_id uuid not null,
    id text not null,
    banco_id uuid,
    nombre text not null,
    fecha_calculo timestamptz not null,
    modo text,
    periodicidad text,
    capital numeric,
    tin_porcentaje numeric,
    cuota_introducida numeric,
    numero_cuotas integer,
    comision_apertura_porcentaje numeric,
    otros_gastos_iniciales numeric,
    gastos_por_cuota numeric,
    base_anual_dias integer,
    dias_entre_cuotas integer,
    primary key (user_id,id),
    foreign key (user_id,id) references public.tae_results(user_id,id) on delete cascade,
    foreign key (user_id,banco_id) references public.bancos(user_id,id)
);
create index prestamos_por_banco on public.prestamos(user_id,banco_id);
create table public.resultados_tae (
    user_id uuid not null,
    prestamo_id text not null,
    tae_porcentaje numeric,
    cuota numeric,
    pago_con_gastos numeric,
    gastos_iniciales_totales numeric,
    capital_neto numeric,
    total_pagado numeric,
    coste_total numeric,
    intereses numeric,
    gastos_periodicos_totales numeric,
    dias_anualizacion integer,
    primary key (user_id,prestamo_id),
    foreign key (user_id,prestamo_id) references public.prestamos(user_id,id) on delete cascade
);
alter table public.bancos enable row level security;
revoke all on public.bancos from public, anon, authenticated;
grant select on public.bancos to authenticated;
create policy leer_propios on public.bancos for select to authenticated using (user_id = (select auth.uid()));
alter table public.prestamos enable row level security;
revoke all on public.prestamos from public, anon, authenticated;
grant select on public.prestamos to authenticated;
create policy leer_propios on public.prestamos for select to authenticated using (user_id = (select auth.uid()));
alter table public.resultados_tae enable row level security;
revoke all on public.resultados_tae from public, anon, authenticated;
grant select on public.resultados_tae to authenticated;
create policy leer_propios on public.resultados_tae for select to authenticated using (user_id = (select auth.uid()));
grant insert(nombre), update(nombre) on public.bancos to authenticated;
grant update(banco_id) on public.prestamos to authenticated;
create policy crear_banco on public.bancos for insert to authenticated with check (user_id = (select auth.uid()));
create policy editar_banco on public.bancos for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy asignar_banco on public.prestamos for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create schema if not exists gestfinanc_interno;
revoke all on schema gestfinanc_interno from public, anon, authenticated;
create function gestfinanc_interno.desglosar(fila public.tae_results) returns void
language plpgsql set search_path = '' as $$
begin
    insert into public.prestamos(user_id,id,nombre,fecha_calculo,modo,periodicidad,capital,tin_porcentaje,cuota_introducida,numero_cuotas,comision_apertura_porcentaje,otros_gastos_iniciales,gastos_por_cuota,base_anual_dias,dias_entre_cuotas)
    values (fila.user_id,fila.id,fila.name,fila.calculated_at,fila.payload->'data'->>'mode',coalesce(fila.payload->'data'->>'timing','monthly'),
        (fila.payload->'data'->>'principal')::numeric,
        (fila.payload->'data'->>'tin')::numeric,
        (fila.payload->'data'->>'payment')::numeric,
        (fila.payload->'data'->>'months')::integer,
        (fila.payload->'data'->>'opening')::numeric,
        (fila.payload->'data'->>'upfront')::numeric,
        (fila.payload->'data'->>'monthly')::numeric,
        (fila.payload->'data'->>'yearBase')::integer,
        (fila.payload->'data'->>'periodDays')::integer)
    on conflict (user_id,id) do update set
        nombre = excluded.nombre,
        fecha_calculo = excluded.fecha_calculo,
        modo = excluded.modo,
        periodicidad = excluded.periodicidad,
        capital = excluded.capital,
        tin_porcentaje = excluded.tin_porcentaje,
        cuota_introducida = excluded.cuota_introducida,
        numero_cuotas = excluded.numero_cuotas,
        comision_apertura_porcentaje = excluded.comision_apertura_porcentaje,
        otros_gastos_iniciales = excluded.otros_gastos_iniciales,
        gastos_por_cuota = excluded.gastos_por_cuota,
        base_anual_dias = excluded.base_anual_dias,
        dias_entre_cuotas = excluded.dias_entre_cuotas;
    insert into public.resultados_tae(user_id,prestamo_id,tae_porcentaje,cuota,pago_con_gastos,gastos_iniciales_totales,capital_neto,total_pagado,coste_total,intereses,gastos_periodicos_totales,dias_anualizacion)
    values (fila.user_id,fila.id,
        (fila.payload->'result'->>'apr')::numeric * 100,
        (fila.payload->'result'->>'payment')::numeric,
        (fila.payload->'result'->>'cash')::numeric,
        (fila.payload->'result'->>'fees')::numeric,
        (fila.payload->'result'->>'net')::numeric,
        (fila.payload->'result'->>'total')::numeric,
        (fila.payload->'result'->>'cost')::numeric,
        (fila.payload->'result'->>'interest')::numeric,
        (fila.payload->'result'->>'monthlyTotal')::numeric,
        (fila.payload->'result'->>'annualizationDays')::integer)
    on conflict (user_id,prestamo_id) do update set
        tae_porcentaje = excluded.tae_porcentaje,
        cuota = excluded.cuota,
        pago_con_gastos = excluded.pago_con_gastos,
        gastos_iniciales_totales = excluded.gastos_iniciales_totales,
        capital_neto = excluded.capital_neto,
        total_pagado = excluded.total_pagado,
        coste_total = excluded.coste_total,
        intereses = excluded.intereses,
        gastos_periodicos_totales = excluded.gastos_periodicos_totales,
        dias_anualizacion = excluded.dias_anualizacion;
end;
$$;
create function gestfinanc_interno.al_guardar() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
    perform gestfinanc_interno.desglosar(new);
    return new;
end;
$$;
revoke all on function gestfinanc_interno.desglosar(public.tae_results), gestfinanc_interno.al_guardar() from public, anon, authenticated;
create trigger desglosar_calculo after insert or update of payload,name,calculated_at on public.tae_results
for each row execute function gestfinanc_interno.al_guardar();
select gestfinanc_interno.desglosar(t) from public.tae_results t;
