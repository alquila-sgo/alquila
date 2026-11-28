<script lang="ts">
	import { resolve } from '$app/paths';

	const opciones = [
		{
			href: resolve('/buscar/avisos'),
			texto: 'Ver todos los avisos',
			clase: 'bg-sol-500 text-white shadow-sol-600/30 hover:bg-sol-600',
			fondo: 'bg-white/20',
			// Lista
			icono: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01'
		},
		{
			href: resolve('/buscar/zonas'),
			texto: 'Ver por zonas',
			clase: 'bg-white text-slate-900 ring-1 ring-slate-200 hover:ring-marca-200',
			fondo: 'bg-marca-50 text-marca-700',
			// Mapa
			icono: 'M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2ZM9 4v14M15 6v14'
		}
	];
</script>

<svelte:head><title>Buscar alquiler · Alquilá Sgo</title></svelte:head>

<section class="space-y-5">
	<h1 class="titulo-pagina">Buscar alquiler</h1>
	<div class="grid gap-3 sm:grid-cols-2">
		{#each opciones as o (o.href)}
			<a
				href={o.href}
				class="flex items-center gap-4 rounded-3xl p-5 shadow-xl transition hover:-translate-y-0.5 {o.clase}"
			>
				<span class="grid h-14 w-14 shrink-0 place-items-center rounded-2xl {o.fondo}">
					<svg
						viewBox="0 0 24 24"
						class="h-8 w-8"
						fill="none"
						stroke="currentColor"
						stroke-width="1.8"
						stroke-linecap="round"
						stroke-linejoin="round"
						aria-hidden="true"
					>
						<path d={o.icono} />
					</svg>
				</span>
				<span class="text-xl font-extrabold">{o.texto}</span>
			</a>
		{/each}
	</div>
</section>
