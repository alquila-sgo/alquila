-- Pruebas de zonas. Correr en una base nueva después de 00_simular_supabase.sql y todas las migraciones.
\set ON_ERROR_STOP 1
\set QUIET 1
create schema if not exists pruebas;
grant usage on schema pruebas to anon, authenticated;
create or replace function pruebas.igual(a anyelement, b anyelement, msg text) returns void language plpgsql as $$
begin if a is distinct from b then raise exception 'FALLO [%]: % <> %', msg, a, b; end if; raise notice 'OK [%]', msg; end $$;
create or replace function pruebas.como(uid text, rol text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(uid,''), false); execute 'set role ' || rol; end $$;
grant execute on all functions in schema pruebas to anon, authenticated;

insert into auth.users (id, raw_user_meta_data) values ('00000000-0000-0000-0000-0000000000a1', '{"full_name":"Zoe"}');

select pruebas.igual((select count(*) > 100 from zonas), true, 'zonas cargadas');
select pruebas.igual(public.zona_de(-27.7951, -64.2615), 'sde-congreso', 'punto en Capital');
select pruebas.igual(public.zona_de(-27.735, -64.243), 'lb-centro', 'punto en La Banda');
select pruebas.igual(public.zona_de(-27.5, -64.0), null::text, 'punto fuera de todas');

select pruebas.como('00000000-0000-0000-0000-0000000000a1', 'authenticated');
select pruebas.igual((select count(*) > 100 from zonas), true, 'usuario lee zonas');
select pruebas.igual((select count(*) from zonas_formas), 0::bigint, 'usuario no lee formas');
insert into avisos (id, titulo, tipo_propiedad, localidad_id, descripcion, precio, moneda, ambientes, dormitorios, mascotas, zona_id)
values ('22222222-2222-2222-2222-222222222222', 'Depto en Congreso', 'departamento', 122, null, 300000, 'ARS', 2, 1, 'si', 'lb-centro');
select pruebas.igual((select zona_id from avisos where id = '22222222-2222-2222-2222-222222222222'), null::text, 'insert no elige zona');
insert into avisos_privado (aviso_id, lat, lng) values ('22222222-2222-2222-2222-222222222222', -27.7951, -64.2615);
select pruebas.igual((select zona_id from avisos where id = '22222222-2222-2222-2222-222222222222'), 'sde-congreso', 'zona sale del pin');
update avisos set zona_id = 'lb-centro' where id = '22222222-2222-2222-2222-222222222222';
select pruebas.igual((select zona_id from avisos where id = '22222222-2222-2222-2222-222222222222'), 'sde-congreso', 'dueño no cambia la zona a mano');
update avisos_privado set lat = -27.735, lng = -64.243 where aviso_id = '22222222-2222-2222-2222-222222222222';
select pruebas.igual((select zona_id from avisos where id = '22222222-2222-2222-2222-222222222222'), 'lb-centro', 'mover el pin cambia la zona');
reset role;
select 'ZONAS_OK';
