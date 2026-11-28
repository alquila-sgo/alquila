<script lang="ts">
	import './layout.css';
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import favicon from '#lib/assets/favicon.svg';
	import type { LayoutProps } from './$types';

	let { children, data }: LayoutProps = $props();
	const enInicio = $derived(page.url.pathname === '/');
	// Pantallas que ocupan justo el alto de la pantalla, sin pie (portada y mapa de zonas).
	const pantallaCompleta = $derived(enInicio || page.url.pathname === '/buscar/zonas');
	let fotoRota = $state('');
</script>

<svelte:head>
	<link rel="icon" href={favicon} />
	<title>Alquilá Sgo · Alquileres en Santiago del Estero</title>
	<meta
		name="description"
		content="Encontrá y publicá alquileres en Santiago del Estero. Gratis, directo con el dueño y con la ubicación en el mapa."
	/>
</svelte:head>

<!-- La portada ocupa justo la pantalla: sin deslizar y sin pie. -->
<div class={['flex flex-col', pantallaCompleta ? 'h-dvh overflow-hidden' : 'min-h-dvh']}>
	<header class="sticky top-0 z-20 border-b border-slate-200/70 bg-crema/85 backdrop-blur-md">
		<div class="mx-auto flex max-w-5xl items-center justify-between gap-3 px-4 py-3">
			<a href={resolve('/')} class="flex items-center gap-2" aria-label="Alquilá Sgo, inicio">
				<img src={favicon} alt="" class="h-9 w-9" />
				<span class="text-lg font-extrabold tracking-tight text-marca-800">
					Alquilá<span class="text-sol-500">Sgo</span>
				</span>
			</a>
			<nav class="flex items-center gap-1 text-sm font-semibold text-slate-700 sm:gap-2">
				{#if data.usuario}
					<a href={resolve('/mis-avisos')} class="rounded-lg px-2.5 py-2 hover:bg-white">
						Mis avisos
					</a>
					<a
						href={resolve('/cuenta')}
						class="ml-1 rounded-full ring-2 ring-white transition hover:ring-marca-200"
						aria-label="Mi cuenta"
						title="Mi cuenta"
					>
						{#if data.usuario.foto && fotoRota !== data.usuario.foto}
							<img
								src={data.usuario.foto}
								alt=""
								class="h-9 w-9 rounded-full object-cover"
								referrerpolicy="no-referrer"
								onerror={() => (fotoRota = data.usuario?.foto ?? '')}
							/>
						{:else}
							<span
								class="grid h-9 w-9 place-items-center rounded-full bg-marca-700 font-bold text-white uppercase"
							>
								{(data.usuario.nombre || data.usuario.email || '?').charAt(0)}
							</span>
						{/if}
					</a>
				{:else}
					<a href={resolve('/ingresar')} class="rounded-lg px-2.5 py-2 hover:bg-white">Ingresar</a>
					<a href={resolve('/publicar')} class="btn btn-acento btn-chico hidden sm:inline-flex">
						Publicar gratis
					</a>
				{/if}
			</nav>
		</div>
	</header>

	<main
		class={[
			'flex-1',
			pantallaCompleta ? 'flex min-h-0 flex-col' : 'mx-auto w-full max-w-3xl px-4 py-8'
		]}
	>
		{@render children()}
	</main>

	{#if !pantallaCompleta}
		<footer class="mt-16 border-t border-slate-200/70 py-6 text-center text-sm text-slate-500">
			Alquilá<span class="font-semibold text-sol-500">Sgo</span> · Hecho en Santiago del Estero
		</footer>
	{/if}
</div>
