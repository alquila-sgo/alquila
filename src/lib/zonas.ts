import datos from './zonas.json';

export interface Zona {
	nombre: string;
	ciudad: string;
}

/** Barrios de Capital y La Banda (límites aproximados, de OpenStreetMap). */
export const ZONAS: Record<string, Zona> = datos;

/** Lee la lista "a,b,c" del enlace y deja solo ids que existen, sin repetir. */
export function leerZonas(texto: string | null): string[] {
	if (!texto) return [];
	return [...new Set(texto.split(','))].filter((id) => id in ZONAS).slice(0, 150);
}

// Nombres que están en las dos ciudades (por ejemplo "Centro").
const repetidos = new Set(
	Object.values(ZONAS)
		.map((z) => z.nombre)
		.filter((n, i, todos) => todos.indexOf(n) !== i)
);

/** Nombre para mostrar; si se repite en la otra ciudad, se aclara cuál es. */
export function etiquetaZona(id: string | null | undefined): string | null {
	const z = id ? ZONAS[id] : undefined;
	if (!z) return null;
	return repetidos.has(z.nombre)
		? `${z.nombre} (${z.ciudad === 'La Banda' ? 'La Banda' : 'Capital'})`
		: z.nombre;
}
