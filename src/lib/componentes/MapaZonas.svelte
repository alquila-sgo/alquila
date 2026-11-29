<script lang="ts">
	import 'maplibre-gl/dist/maplibre-gl.css';
	import { onMount } from 'svelte';
	import type { ExpressionSpecification } from 'maplibre-gl';
	import { LIMITES_PROVINCIA } from '#lib/avisos.js';

	// Ids de las zonas elegidas (se comparte con la página).
	let { elegidas = $bindable([]) }: { elegidas?: string[] } = $props();

	let contenedor: HTMLDivElement;
	let error = $state('');
	let cargando = $state(true);
	let pintar: ((ids: string[]) => void) | null = null;

	$effect(() => {
		// Leer la lista antes de llamar: así el efecto se repite cada vez que cambia.
		const ids = [...elegidas];
		pintar?.(ids);
	});

	onMount(() => {
		let destruir = () => {};
		void (async () => {
			try {
				const ml = await import('maplibre-gl');
				const { default: workerUrl } = await import('maplibre-gl/dist/maplibre-gl-worker.mjs?url');
				ml.setWorkerUrl(workerUrl);

				const resp = await fetch('/zonas.geojson');
				if (!resp.ok) throw new Error('zonas');
				const datos: {
					type: 'FeatureCollection';
					features: { id: string; properties: Record<string, unknown>; geometry: never }[];
				} = await resp.json();
				// El estado "elegida" se guarda por id de zona.
				for (const f of datos.features) f.properties = { ...f.properties, zid: f.id };

				const L = LIMITES_PROVINCIA;
				const mapa = new ml.Map({
					container: contenedor,
					style: 'https://tiles.openfreemap.org/styles/liberty',
					bounds: [
						[-64.318, -27.862],
						[-64.196, -27.71]
					],
					fitBoundsOptions: { padding: 12 },
					maxBounds: [
						[L.lngMin - 1, L.latMin - 1],
						[L.lngMax + 1, L.latMax + 1]
					],
					attributionControl: {
						compact: true,
						customAttribution: 'Barrios aproximados: © colaboradores de OpenStreetMap'
					},
					dragRotate: false,
					pitchWithRotate: false,
					touchPitch: false
				});
				mapa.touchZoomRotate.disableRotation();
				mapa.addControl(new ml.NavigationControl({ showCompass: false }), 'top-right');
				destruir = () => mapa.remove();

				mapa.on('load', () => {
					mapa.addSource('zonas', { type: 'geojson', data: datos, promoteId: 'zid' });
					const elegida: ExpressionSpecification = ['boolean', ['feature-state', 'elegida'], false];
					mapa.addLayer({
						id: 'zonas-relleno',
						type: 'fill',
						source: 'zonas',
						paint: {
							'fill-color': ['case', elegida, '#f97316', '#0f766e'],
							'fill-opacity': ['case', elegida, 0.55, 0.12]
						}
					});
					mapa.addLayer({
						id: 'zonas-borde',
						type: 'line',
						source: 'zonas',
						paint: {
							'line-color': ['case', elegida, '#c2410c', '#0f766e'],
							'line-width': ['case', elegida, 2.5, 1]
						}
					});
					mapa.addLayer({
						id: 'zonas-nombre',
						type: 'symbol',
						source: 'zonas',
						minzoom: 13,
						layout: {
							'text-field': ['get', 'nombre'],
							'text-font': ['Noto Sans Bold'],
							'text-size': 12,
							'text-max-width': 7
						},
						paint: {
							'text-color': '#0b3f3b',
							'text-halo-color': '#ffffff',
							'text-halo-width': 1.5
						}
					});

					let pintadas = new Set<string>();
					pintar = (ids) => {
						const nuevas = new Set(ids);
						for (const id of pintadas)
							if (!nuevas.has(id))
								mapa.setFeatureState({ source: 'zonas', id }, { elegida: false });
						for (const id of nuevas)
							mapa.setFeatureState({ source: 'zonas', id }, { elegida: true });
						pintadas = nuevas;
					};
					pintar(elegidas);

					mapa.on('click', 'zonas-relleno', (ev) => {
						const id: unknown = ev.features?.[0]?.properties?.zid;
						if (typeof id !== 'string') return;
						elegidas = elegidas.includes(id) ? elegidas.filter((z) => z !== id) : [...elegidas, id];
					});
					mapa.on('mouseenter', 'zonas-relleno', () => (mapa.getCanvas().style.cursor = 'pointer'));
					mapa.on('mouseleave', 'zonas-relleno', () => (mapa.getCanvas().style.cursor = ''));
					cargando = false;
				});
			} catch {
				error = 'No se pudo cargar el mapa. Revisá tu conexión y recargá la página.';
			}
		})();
		return () => destruir();
	});
</script>

<div class="relative h-full w-full">
	<div bind:this={contenedor} class="h-full w-full bg-slate-100"></div>
	{#if cargando && !error}
		<div class="absolute inset-0 grid place-items-center bg-slate-100/80">
			<span
				class="h-10 w-10 animate-spin rounded-full border-4 border-marca-200 border-t-marca-700"
				aria-label="Cargando mapa"
			></span>
		</div>
	{/if}
	{#if error}
		<p class="absolute inset-0 grid place-items-center bg-white/90 p-4 text-center text-sm">
			{error}
		</p>
	{/if}
</div>
