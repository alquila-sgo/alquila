-- Zonas (barrios) para buscar por mapa.
-- Los límites salen de OpenStreetMap (ver static/zonas.geojson): son aproximados, no oficiales.
-- No hace falta PostGIS: se usa el tipo polygon de Postgres y el operador @> (contiene).

create table public.zonas (
  id text primary key,
  nombre text not null,
  ciudad text not null
);

alter table public.zonas enable row level security;

create policy "zonas: todos leen"
  on public.zonas for select
  using (true);

-- Una zona puede tener más de una parte.
create table public.zonas_formas (
  id serial primary key,
  zona_id text not null references public.zonas (id) on delete cascade,
  forma polygon not null,
  -- Para elegir la más chica si un punto cae en dos (bordes que se pisan).
  area double precision not null
);

create index zonas_formas_zona_idx on public.zonas_formas (zona_id);

-- Sin políticas: solo la usa la base.
alter table public.zonas_formas enable row level security;

alter table public.avisos
  add column zona_id text references public.zonas (id) on delete set null;

create index avisos_zona_idx on public.avisos (zona_id);

-- Zona que contiene un punto (o null si queda afuera de todas).
create function public.zona_de(p_lat double precision, p_lng double precision)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select f.zona_id
  from public.zonas_formas f
  where f.forma @> point(p_lng, p_lat)
  order by f.area
  limit 1;
$$;

-- La zona se calcula con el pin exacto (que el público no ve) cada vez que cambia.
create function public.calcular_zona()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform set_config('alquila.interno', '1', true);
  update public.avisos
    set zona_id = public.zona_de(new.lat, new.lng)
    where id = new.aviso_id;
  perform set_config('alquila.interno', '', true);
  return new;
end;
$$;

create trigger avisos_privado_zona
  after insert or update of lat, lng on public.avisos_privado
  for each row execute function public.calcular_zona();

-- El anunciante no puede elegir la zona a mano: la pone la base.
create function public.avisos_proteger_zona()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.es_interno() or public.es_admin() then
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.zona_id := null;
  else
    new.zona_id := old.zona_id;
  end if;
  return new;
end;
$$;

create trigger avisos_proteger_zona
  before insert or update on public.avisos
  for each row execute function public.avisos_proteger_zona();

revoke execute on function public.zona_de(double precision, double precision) from public, anon, authenticated;
revoke execute on function public.calcular_zona() from public, anon, authenticated;
revoke execute on function public.avisos_proteger_zona() from public, anon, authenticated;
