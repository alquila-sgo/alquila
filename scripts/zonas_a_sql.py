"""Genera la migración de zonas (barrios) a partir de static/zonas.geojson.

Uso: python3 scripts/zonas_a_sql.py > supabase/migrations/<fecha>_zonas_datos.sql
También escribe src/lib/zonas.json (id → nombre y ciudad) para las páginas.
"""
import json
import pathlib

raiz = pathlib.Path(__file__).resolve().parent.parent
fc = json.loads((raiz / 'static/zonas.geojson').read_text(encoding='utf-8'))


def area(anillo):
    # Fórmula del zapato: alcanza para ordenar por tamaño.
    return abs(sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(anillo, anillo[1:]))) / 2


def q(s):
    return "'" + s.replace("'", "''") + "'"


lineas = [
    '-- Datos de zonas (barrios). Generado por scripts/zonas_a_sql.py desde static/zonas.geojson.',
    '-- ' + fc['fuente'],
    'begin;',
    'delete from public.zonas_formas;',
    'delete from public.zonas;',
]
nombres = {}
for f in fc['features']:
    p = f['properties']
    nombres[f['id']] = {'nombre': p['nombre'], 'ciudad': p['ciudad']}
    lineas.append(
        f"insert into public.zonas (id, nombre, ciudad) values ({q(f['id'])}, {q(p['nombre'])}, {q(p['ciudad'])})"
        " on conflict (id) do update set nombre = excluded.nombre, ciudad = excluded.ciudad;"
    )
    g = f['geometry']
    partes = [g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']
    for parte in partes:
        exterior = parte[0]  # los huecos no se usan: los barrios no los tienen
        puntos = ','.join(f'({x},{y})' for x, y in exterior[:-1])
        lineas.append(
            f"insert into public.zonas_formas (zona_id, forma, area) values ({q(f['id'])}, '({puntos})'::polygon, {area(exterior):.10f});"
        )
lineas += [
    '-- Recalcula la zona de los avisos que ya existen.',
    "select set_config('alquila.interno', '1', true);",
    'update public.avisos a set zona_id = public.zona_de(p.lat, p.lng)',
    '  from public.avisos_privado p where p.aviso_id = a.id;',
    "select set_config('alquila.interno', '', true);",
    'commit;',
]
print('\n'.join(lineas))
(raiz / 'src/lib/zonas.json').write_text(
    json.dumps(nombres, ensure_ascii=False, indent='\t', sort_keys=True), encoding='utf-8'
)
