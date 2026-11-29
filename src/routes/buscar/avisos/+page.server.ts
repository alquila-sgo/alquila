import { TIPOS_PROPIEDAD } from '#lib/avisos.js';
import { etiquetaZona, leerZonas } from '#lib/zonas.js';
import type { PageServerLoad } from './$types';

const POR_PAGINA = 24;

interface Fila {
	id: string;
	titulo: string;
	tipo_propiedad: string;
	consultar_precio: boolean;
	precio: number | null;
	moneda: 'ARS' | 'USD' | null;
	dormitorios: number;
	superficie_m2: number | null;
	barrio: string | null;
	zona_id: string | null;
	localidad_otra: string | null;
	localidades: { nombre: string } | null;
	fotos: { clave: string; orden: number }[];
}

/** Número positivo del enlace ("350.000" también vale) o null. */
function numero(texto: string | null, max: number): number | null {
	if (!texto) return null;
	const n = Number(texto.replace(/\./g, '').replace(',', '.'));
	return Number.isFinite(n) && n > 0 ? Math.min(n, max) : null;
}

export const load: PageServerLoad = async ({ locals, url }) => {
	const p = url.searchParams;
	const tipos: readonly string[] = TIPOS_PROPIEDAD.map(([v]) => v);
	const filtros = {
		zonas: leerZonas(p.get('zonas')),
		tipo: tipos.includes(p.get('tipo') ?? '') ? p.get('tipo')! : '',
		dorm: ['1', '2', '3', '4'].includes(p.get('dorm') ?? '') ? p.get('dorm')! : '',
		pmin: numero(p.get('pmin'), 1e12),
		pmax: numero(p.get('pmax'), 1e12),
		smin: numero(p.get('smin'), 100000),
		smax: numero(p.get('smax'), 100000)
	};
	const pagina = Math.min(Math.max(1, Math.floor(Number(p.get('pagina')) || 1)), 20);

	// Solo publicados y vigentes (el dueño también ve sus borradores por RLS: acá no van).
	let q = locals.supabase
		.from('avisos')
		.select(
			'id, titulo, tipo_propiedad, consultar_precio, precio, moneda, dormitorios, superficie_m2, barrio, zona_id, localidad_otra, localidades(nombre), fotos(clave, orden)',
			{ count: 'exact' }
		)
		.eq('estado', 'publicado')
		.gt('vence_el', new Date().toISOString());

	if (filtros.zonas.length) q = q.in('zona_id', filtros.zonas);
	if (filtros.tipo) q = q.eq('tipo_propiedad', filtros.tipo);
	if (filtros.dorm === '4') q = q.gte('dormitorios', 4);
	else if (filtros.dorm) q = q.eq('dormitorios', Number(filtros.dorm));
	// El precio se filtra en pesos; los de "Consultar precio" o en dólares no entran.
	if (filtros.pmin || filtros.pmax) q = q.eq('moneda', 'ARS').eq('consultar_precio', false);
	if (filtros.pmin) q = q.gte('precio', filtros.pmin);
	if (filtros.pmax) q = q.lte('precio', filtros.pmax);
	if (filtros.smin) q = q.gte('superficie_m2', filtros.smin);
	if (filtros.smax) q = q.lte('superficie_m2', filtros.smax);

	const { data, count, error } = await q
		.order('publicado_el', { ascending: false })
		.range(0, pagina * POR_PAGINA - 1)
		.returns<Fila[]>();
	if (error) throw new Error(`No se pudieron leer los avisos: ${error.message}`);

	return {
		filtros,
		pagina,
		total: count ?? data.length,
		avisos: data.map((a) => ({
			id: a.id,
			titulo: a.titulo,
			tipo: a.tipo_propiedad,
			precio: a.consultar_precio ? null : a.precio,
			moneda: a.moneda,
			dormitorios: a.dormitorios,
			superficie: a.superficie_m2,
			lugar:
				etiquetaZona(a.zona_id) ??
				(a.barrio ? `B° ${a.barrio}` : (a.localidades?.nombre ?? a.localidad_otra ?? null)),
			portada: [...a.fotos].sort((x, y) => x.orden - y.orden)[0]?.clave ?? null
		}))
	};
};
