<script lang="ts">
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import { formatearMiles } from '#lib/avisos.js';
	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
	const f = $derived(data.filtros);

	const TIPOS = [
		['', 'Todos'],
		['departamento', 'Depto'],
		['monoambiente', 'Monoamb.'],
		['casa', 'Casa'],
		['habitacion', 'Habitación'],
		['otro', 'Otro']
	] as const;
	const DORMS = [
		['', 'Todos'],
		['1', '1'],
		['2', '2'],
		['3', '3'],
		['4', '4+']
	] as const;

	let formulario: HTMLFormElement;
	let abierto = $state<'' | 'precio' | 'superficie' | 'dorm'>('');

	const miles = (n: number | null) => (n ? formatearMiles(String(Math.round(n))) : '');
	const rango = (min: number | null, max: number | null, pre: string, suf: string) =>
		min && max
			? `${pre}${miles(min)} a ${miles(max)}${suf}`
			: min
				? `Desde ${pre}${miles(min)}${suf}`
				: max
					? `Hasta ${pre}${miles(max)}${suf}`
					: '';
	const etiquetas = $derived({
		precio: rango(f.pmin, f.pmax, '$ ', '') || 'Precio',
		superficie: rango(f.smin, f.smax, '', ' m²') || 'Superficie',
		dorm: f.dorm ? `${f.dorm === '4' ? '4+' : f.dorm} dorm.` : 'Dormitorios'
	});
	const activos = $derived({
		precio: !!(f.pmin || f.pmax),
		superficie: !!(f.smin || f.smax),
		dorm: !!f.dorm
	});
	const hayFiltros = $derived(f.tipo || activos.precio || activos.superficie || activos.dorm);

	// Arma el enlace sin campos vacíos y vuelve a cargar la lista sin saltar arriba.
	function aplicar(ev?: SubmitEvent) {
		ev?.preventDefault();
		const partes: string[] = [];
		for (const [k, v] of new FormData(formulario)) {
			const t = typeof v === 'string' ? v.trim() : '';
			if (t) partes.push(`${k}=${encodeURIComponent(t)}`);
		}
		abierto = '';
		// La ruta sale de resolve(); solo se le suma la consulta.
		// eslint-disable-next-line svelte/no-navigation-without-resolve
		void goto(`${resolve('/buscar/avisos')}?${partes.join('&')}`, { reset: false, replace: true });
	}

	// Mismos filtros, una página más.
	const consultaMas = $derived(
		[...page.url.searchParams]
			.filter(([k]) => k !== 'pagina')
			.map(([k, v]) => `${k}=${encodeURIComponent(v)}`)
			.concat(`pagina=${data.pagina + 1}`)
			.join('&')
	);

	const plata = (n: number, moneda: string | null) =>
		`${moneda === 'USD' ? 'US$' : '$'} ${n.toLocaleString('es-AR', { maximumFractionDigits: 0 })}`;
</script>

<svelte:head><title>Avisos · Alquilá Sgo</title></svelte:head>

<section class="space-y-4">
	<div class="flex items-center justify-between gap-3">
		<h1 class="titulo-pagina">
			{f.zonas.length
				? `En ${f.zonas.length} ${f.zonas.length === 1 ? 'zona' : 'zonas'}`
				: 'Todos los avisos'}
		</h1>
		<a
			href="{resolve('/buscar/zonas')}{f.zonas.length ? `?zonas=${f.zonas.join(',')}` : ''}"
			class="btn btn-secundario btn-chico shrink-0"
		>
			<svg
				viewBox="0 0 24 24"
				class="h-4 w-4"
				fill="none"
				stroke="currentColor"
				stroke-width="2"
				stroke-linecap="round"
				stroke-linejoin="round"
				aria-hidden="true"
			>
				<path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2ZM9 4v14M15 6v14" />
			</svg>
			{f.zonas.length ? 'Cambiar zonas' : 'Por zonas'}
		</a>
	</div>

	<!-- Filtros -->
	<form bind:this={formulario} onsubmit={aplicar} class="space-y-2">
		{#if f.zonas.length}<input type="hidden" name="zonas" value={f.zonas.join(',')} />{/if}

		<div class="-mx-4 flex gap-2 overflow-x-auto px-4 pb-1">
			{#each TIPOS as [valor, texto] (valor)}
				<label class="shrink-0 cursor-pointer">
					<input
						type="radio"
						name="tipo"
						value={valor}
						checked={f.tipo === valor}
						class="peer sr-only"
						onchange={() => aplicar()}
					/>
					<span
						class="block rounded-full bg-white px-4 py-2 text-sm font-semibold ring-1 ring-slate-200 transition peer-checked:bg-marca-700 peer-checked:text-white peer-checked:ring-marca-700 peer-focus-visible:ring-2 peer-focus-visible:ring-marca-600"
					>
						{texto}
					</span>
				</label>
			{/each}
		</div>

		<div class="grid grid-cols-3 gap-2">
			{#each ['precio', 'superficie', 'dorm'] as const as clave (clave)}
				<button
					type="button"
					class="flex items-center justify-center gap-1 truncate rounded-xl px-2 py-2.5 text-sm font-semibold ring-1 transition {activos[
						clave
					]
						? 'bg-sol-50 text-sol-600 ring-sol-400'
						: 'bg-white text-slate-700 ring-slate-200'}"
					aria-expanded={abierto === clave}
					onclick={() => (abierto = abierto === clave ? '' : clave)}
				>
					<span class="truncate">{etiquetas[clave]}</span>
					<svg
						viewBox="0 0 24 24"
						class="h-4 w-4 shrink-0 transition {abierto === clave ? 'rotate-180' : ''}"
						fill="none"
						stroke="currentColor"
						stroke-width="2.2"
						stroke-linecap="round"
						stroke-linejoin="round"
						aria-hidden="true"
					>
						<path d="m6 9 6 6 6-6" />
					</svg>
				</button>
			{/each}
		</div>

		<!-- Los paneles siempre están en el formulario (aunque no se vean) para no perder lo elegido. -->
		<div class={['tarjeta space-y-3 p-4', abierto === 'precio' ? '' : 'hidden']}>
			<div class="grid grid-cols-2 gap-3">
				<label class="space-y-1">
					<span class="etiqueta">Desde $</span>
					<input
						name="pmin"
						inputmode="numeric"
						class="campo"
						placeholder="Sin mínimo"
						value={miles(f.pmin)}
						oninput={(e) => (e.currentTarget.value = formatearMiles(e.currentTarget.value))}
					/>
				</label>
				<label class="space-y-1">
					<span class="etiqueta">Hasta $</span>
					<input
						name="pmax"
						inputmode="numeric"
						class="campo"
						placeholder="Sin tope"
						value={miles(f.pmax)}
						oninput={(e) => (e.currentTarget.value = formatearMiles(e.currentTarget.value))}
					/>
				</label>
			</div>
			<button class="btn btn-primario w-full">Listo</button>
		</div>

		<div class={['tarjeta space-y-3 p-4', abierto === 'superficie' ? '' : 'hidden']}>
			<div class="grid grid-cols-2 gap-3">
				<label class="space-y-1">
					<span class="etiqueta">Desde m²</span>
					<input
						name="smin"
						inputmode="numeric"
						class="campo"
						placeholder="Sin mínimo"
						value={f.smin ?? ''}
						oninput={(e) => (e.currentTarget.value = e.currentTarget.value.replace(/\D/g, ''))}
					/>
				</label>
				<label class="space-y-1">
					<span class="etiqueta">Hasta m²</span>
					<input
						name="smax"
						inputmode="numeric"
						class="campo"
						placeholder="Sin tope"
						value={f.smax ?? ''}
						oninput={(e) => (e.currentTarget.value = e.currentTarget.value.replace(/\D/g, ''))}
					/>
				</label>
			</div>
			<button class="btn btn-primario w-full">Listo</button>
		</div>

		<div class={['tarjeta p-4', abierto === 'dorm' ? '' : 'hidden']}>
			<div class="grid grid-cols-5 gap-2">
				{#each DORMS as [valor, texto] (valor)}
					<label class="cursor-pointer">
						<input
							type="radio"
							name="dorm"
							value={valor}
							checked={f.dorm === valor}
							class="peer sr-only"
							onchange={() => aplicar()}
						/>
						<span
							class="block rounded-xl py-2.5 text-center text-sm font-bold ring-1 ring-slate-200 transition peer-checked:bg-marca-700 peer-checked:text-white peer-checked:ring-marca-700"
						>
							{texto}
						</span>
					</label>
				{/each}
			</div>
		</div>
	</form>

	<div class="flex items-center justify-between text-sm text-slate-600">
		<span>{data.total} {data.total === 1 ? 'aviso' : 'avisos'}</span>
		{#if hayFiltros}
			<a
				href="{resolve('/buscar/avisos')}{f.zonas.length ? `?zonas=${f.zonas.join(',')}` : ''}"
				class="font-semibold text-marca-700"
				data-sveltekit-reset="false"
				data-sveltekit-replacestate=""
			>
				Limpiar filtros
			</a>
		{/if}
	</div>

	{#if data.avisos.length === 0}
		<div class="tarjeta space-y-3 py-10 text-center">
			<p class="text-lg font-bold">No hay avisos con esto todavía</p>
			{#if f.zonas.length || hayFiltros}
				<a href={resolve('/buscar/avisos')} class="btn btn-secundario">Ver todos los avisos</a>
			{/if}
		</div>
	{/if}

	<ul class="grid gap-4 sm:grid-cols-2">
		{#each data.avisos as a (a.id)}
			<li>
				<a
					href={resolve('/aviso/[id]', { id: a.id })}
					class="block overflow-hidden rounded-2xl bg-white shadow-sm ring-1 ring-slate-200 transition hover:-translate-y-0.5 hover:shadow-md"
				>
					{#if a.portada}
						<img
							src="/fotos/{a.portada}"
							alt=""
							class="aspect-[4/3] w-full bg-slate-100 object-cover"
							loading="lazy"
						/>
					{:else}
						<div class="aspect-[4/3] w-full bg-slate-100"></div>
					{/if}
					<div class="space-y-1 p-3">
						<p class="text-xl font-extrabold text-marca-800">
							{a.precio != null ? plata(a.precio, a.moneda) : 'Consultar precio'}
						</p>
						<p class="line-clamp-1 font-semibold">{a.titulo}</p>
						<p class="flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-slate-600">
							{#if a.lugar}
								<span class="flex items-center gap-1">
									<svg
										viewBox="0 0 24 24"
										class="h-4 w-4 text-sol-500"
										fill="none"
										stroke="currentColor"
										stroke-width="2"
										stroke-linecap="round"
										stroke-linejoin="round"
										aria-hidden="true"
									>
										<path d="M12 21s-7-6.2-7-11a7 7 0 0 1 14 0c0 4.8-7 11-7 11Z" /><circle
											cx="12"
											cy="10"
											r="2.5"
										/>
									</svg>
									{a.lugar}
								</span>
							{/if}
							{#if a.dormitorios > 0}<span>{a.dormitorios} dorm.</span>{/if}
							{#if a.superficie}<span>{a.superficie} m²</span>{/if}
						</p>
					</div>
				</a>
			</li>
		{/each}
	</ul>

	{#if data.avisos.length < data.total}
		<div class="text-center">
			<a
				href="{resolve('/buscar/avisos')}?{consultaMas}"
				class="btn btn-secundario"
				data-sveltekit-reset="false"
			>
				Ver más
			</a>
		</div>
	{/if}
</section>
