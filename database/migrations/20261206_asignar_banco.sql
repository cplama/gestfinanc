create or replace function gestfinanc_interno.al_guardar() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
    nombre_banco text := nullif(btrim(new.payload #>> '{data,banco}'), '');
    banco_asignado uuid;
begin
    perform gestfinanc_interno.desglosar(new);
    if nombre_banco is not null then
        insert into public.bancos (user_id, nombre)
        values (new.user_id, nombre_banco)
        on conflict (user_id, lower(btrim(nombre))) do update
            set nombre = bancos.nombre
        returning id into banco_asignado;

        update public.prestamos set banco_id = banco_asignado
        where user_id = new.user_id and id = new.id;
    end if;
    return new;
end;
$$;