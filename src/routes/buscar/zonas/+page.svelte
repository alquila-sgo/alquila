<script lang="ts">
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import MapaZonas from '#lib/componentes/MapaZonas.svelte';
	import { etiquetaZona, leerZonas } from '#lib/zonas.js';

	// Si vuelve desde la lista, las zonas que ya había elegido siguen marcadas.
	let elegidas = $state(leerZonas(page.url.searchParams.get('zonas')));

	function buscar() {
		if (!elegidas.length) return;
		// La ruta sale de resolve(); solo se le suma la consulta.
		// eslint-disable-next-line svelte/no-navigation-without-resolve
		void goto(`${resolve('/buscar/avisos')}?zonas=${elegidas.join(',')}`);
	}
</script>

<svelte:head><title>Buscar por zonas · Alquilá Sgo</title></svelte:head>

<div class="relative min-h-0 flex-1">
	<MapaZonas bind:elegidas />
	{#if !elegidas.length}
		<p
			class="pointer-events-none absolute top-3 left-1/2 -translate-x-1/2 rounded-full bg-white/95 px-4 py-2 text-sm font-semibold whitespace-nowrap shadow-md"
		>
			Tocá los barrios que te interesan
		</p>
	{/if}
</div>

<div class="shrink-0 space-y-3 border-t border-slate-200 bg-white px-4 pt-3 pb-4">
	{#if elegidas.length}
		<ul class="-mx-4 flex gap-2 overflow-x-auto px-4 pb-1">
			{#each elegidas as id (id)}
				<li class="shrink-0">
					<button
						type="button"
						class="flex items-center gap-1.5 rounded-full bg-sol-100 py-1.5 pr-2.5 pl-3 text-sm font-semibold text-sol-600"
						onclick={() => (elegidas = elegidas.filter((z) => z !== id))}
						aria-label="Quitar {etiquetaZona(id)}"
					>
						{etiquetaZona(id)}
						<span aria-hidden="true" class="text-base leading-none">×</span>
					</button>
				</li>
			{/each}
		</ul>
	{/if}
	<button
		type="button"
		class="btn btn-acento w-full py-3.5 text-lg"
		disabled={!elegidas.length}
		onclick={buscar}
	>
		Buscar en estas zonas{elegidas.length ? ` (${elegidas.length})` : ''}
	</button>
</div>
