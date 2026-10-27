# Manifiesto de assets — PixelLab (CANDIDATE)

> **Fuente vigente de producción 2026-09-10:** este archivo conserva el inventario candidato/legado de PixelLab. El estado aceptado del arte está en `design/ART_PRODUCTION_LEDGER.md`; la resolución en ejecución de personajes, equipo, NIA, vehículos y propiedades vive en `ui/visual_asset_registry.gd`. Un renglón `PENDING` de este manifiesto no invalida un asset v2/v3 ya aceptado y registrado.

> **Integración visual 2026-09-06:** los 60 iconos de ejecución en `game/assets/icons` se aislaron de sus fondos como PNG RGBA, se recortaron al contenido y se verificaron sobre fondo claro. Son derivados de las láminas aprobadas para uso inmediato en la interfaz. La futura sustitución PixelLab descrita abajo sigue siendo un trabajo distinto.

> **Anatomía UI 2026-09-06:** Inventario utiliza `ui/inventory/player_silhouette_{masculine,feminine}.png` como bustos blancos de hombros hacia arriba. Cyberware utiliza `ui/cyberware/anatomy_{masculine,feminine}.png` como escáneres anatómicos completos. Los cuatro archivos son PNG RGBA con alfa real verificado; marcos, conectores y slots se dibujan en Godot.

> **Traspaso 2026-09-06:** la generación con PixelLab la continúa **otra IA** por decisión del usuario. El API token queda en poder del usuario (nunca se almacenó en el repo). El intento de sonda fue rechazado con `402 Insufficient generations (0.0/2000.0)`; la cuenta debe recargarse o esperar reset antes de generar. Todo sigue PENDING.

> **HUD técnico v4:** el pack legible de 16 iconos de mapa y 6 iconos de
> aplicaciones Nexus vive en `icons/nexus_map_v3/`. Son PNG RGBA de 256×256,
> con siluetas gruesas para conservar lectura a 38–56 px. El pack v2 se
> mantiene intacto como referencia anterior.

> **Cartografía técnica v3:** `maps/global_city_v3_flat_signal.png` sustituye
> la base global anterior por una lectura plana de cuatro sectores, con rutas
> y bloques simplificados para no competir con las señales interactivas.

> **Cartografía técnica v4:** el mapa maestro `maps/global_city_v4_master_signal.png`
> y los cuatro sectores independientes `maps/sector_*_v4_signal.png` comparten
> la misma gramática visual. El maestro fue corregido en la zona portuaria para
> conservar muelles, agua y utilidades en el ancla aproximada 78% × 66.4%.

> **Tema KERNEL // VERDANT:** `ui/nexus_hub_atmosphere_kernel_verdant_v1.png`
> es la atmósfera vertical del quinto perfil de Nexus. El master generado se
> conserva en `art/ui/nexus_hub_atmosphere_kernel_verdant_source.png`; el PNG
> de runtime está normalizado a 941×1672 para coincidir con el resto del hub.


- Origen: generados con PixelLab API v2 (cuenta del usuario, tier Pixel Apprentice).
- Licencia/uso: según Terms of Service de PixelLab; assets ligados a la cuenta que los genera.
- Estado global: **PENDING** (saldo 0 generations el 2026-09-06; pendiente de recarga para generar).
- Regla de proyecto: todo asset generado entra como **CANDIDATE** como máximo; requiere revisión del usuario (Gate A de `ART_DIRECTION.md`) antes de cablearse a la UI.
- Coste previsto: 1 generation por asset, métodos mínimos (pixflux 64px sin fondo para iconos; character standard 4 direcciones sin animar para enemigos). Sin pro/v3, sin animaciones, sin tilesets.
- Convención de fichero: `game/assets/<grupo>/<asset_id>.png` (PNG, fondo transparente).

Ancla de estilo (se repite en cada prompt para consistencia entre jobs):
`pixel art, anime-influenced, dark cyberpunk palette with cyan and magenta accents, clean single-color outline, transparent background, centered, no shadow`

## Lote 1 — Iconos P1 (39)

### `icons/weapons/` (13, pixflux 64×64, no_background)

| asset_id | prompt (más ancla) | estado |
| --- | --- | --- |
| w_kestrel_p9 | compact military pistol, side view icon | PENDING |
| w_volk_snub | cheap snub-nose revolver, side view icon | PENDING |
| w_onom_exec | sleek corporate pistol with gold trim, side view icon | PENDING |
| w_volk_scatter | industrial pump shotgun, side view icon | PENDING |
| w_kestrel_breacher | heavy military shotgun, side view icon | PENDING |
| w_kestrel_rifle_k7 | military assault rifle, side view icon | PENDING |
| w_onom_marksman | long precision rifle with glowing thermal coil, side view icon | PENDING |
| w_volk_carbine | short industrial carbine, side view icon | PENDING |
| w_street_machete | worn street machete, diagonal icon | PENDING |
| w_onom_monoedge | mono-edge katana with faint energy edge, diagonal icon | PENDING |
| w_heliox_torchblade | burning thermal blade, diagonal icon | PENDING |
| w_volk_sledge | heavy industrial sledgehammer, diagonal icon | PENDING |
| w_oathkeeper | ornate oathkeeper blade with wrapped hilt, diagonal icon, signature aura | PENDING |

### `icons/mods/` (10, pixflux 64×64, no_background)

| asset_id | prompt (más ancla) | estado |
| --- | --- | --- |
| mod_optic_reflex | small reflex sight, top view icon | PENDING |
| mod_optic_longeye | long sniper scope, side view icon | PENDING |
| mod_barrel_comp | gun compensator muzzle, side view icon | PENDING |
| mod_barrel_vented | vented gun barrel with heat slots, side view icon | PENDING |
| mod_mag_extended | extended pistol magazine, icon | PENDING |
| mod_mag_drum | round drum magazine, icon | PENDING |
| mod_firmware_smart | glowing microchip with circuit traces, icon | PENDING |
| mod_firmware_overdrive | overclocked chip with red glow and cracks, icon | PENDING |
| mod_internal_grip | rubberized gun grip, icon | PENDING |
| mod_ammo_ap | three armor-piercing bullets with blue tips, icon | PENDING |

### `icons/armor/` (4, pixflux 64×64, no_background)

| asset_id | prompt (más ancla) | estado |
| --- | --- | --- |
| a_street_weave | patched street jacket vest, front icon | PENDING |
| a_volk_plate | heavy industrial chest plate, front icon | PENDING |
| a_kestrel_shell | military exoshell torso armor, front icon | PENDING |
| a_heliox_mesh | glowing prototype mesh vest, front icon | PENDING |

### `icons/items/` (12, pixflux 64×64, no_background)

| asset_id | prompt (más ancla) | estado |
| --- | --- | --- |
| medkit | white medkit box with red cross, icon | PENDING |
| ammo_pistol | box of pistol bullets, icon | PENDING |
| ammo_rifle | box of rifle bullets, icon | PENDING |
| ammo_shell | four red shotgun shells, icon | PENDING |
| ammo_cell | glowing energy cell, icon | PENDING |
| mat_mechanical | pile of scrap metal gears, icon | PENDING |
| mat_electronic | broken circuit board, icon | PENDING |
| mat_neural | glowing neural tissue sample in vial, icon | PENDING |
| mat_chemical | two chemical flasks with green liquid, icon | PENDING |
| mat_military | military dog tags with bullet holes, icon | PENDING |
| hacking_deck | handheld hacking deck with screen, icon | PENDING |
| toolkit | open toolbox with tools, icon | PENDING |

## Lote 2 — P2 (7)

### `icons/weapons/` legacy Fase 2 (5, pixflux 64×64, no_background)

| asset_id | prompt (más ancla) | estado |
| --- | --- | --- |
| street_knife | worn switchblade, diagonal icon | PENDING |
| field_knife | field combat knife, diagonal icon | PENDING |
| police_baton | police stun baton, diagonal icon | PENDING |
| corporate_pistol | elegant corporate pistol, side view icon | PENDING |
| military_pistol | rugged military pistol, side view icon | PENDING |

### `enemies/` (2, create-character standard, 4 direcciones, sin animar)

| asset_id | prompt (más ancla de personaje: `pixel art anime character, expressive serious face, clean outline, transparent background, full body front view`) | estado |
| --- | --- | --- |
| training_guard | young corporate security guard, dark tactical uniform with cyan visor | PENDING |
| training_boss | huge heavy thug with visible cybernetic jaw implant and metal fists | PENDING |

## Registro de generación (rellenar al generar)

| fecha | asset_id | job_id | coste | fichero | estado |
| --- | --- | --- | --- | --- | --- |
| — | — | — | — | — | — |
