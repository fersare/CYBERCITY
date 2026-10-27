# Cyber City 2099 — Catálogo maestro de imágenes y recursos visuales

Fecha: 2026-09-05. Estado: inventario de producción; cantidades de contenido marcadas como provisionales o pendientes.

Referencias: [Cyber_City_2099_Master_Design.md](Cyber_City_2099_Master_Design.md), [ART_DIRECTION.md](ART_DIRECTION.md) y [COMBAT_SPEC.md](COMBAT_SPEC.md). Este catálogo enumera lo que debe diseñarse o generarse; no aprueba ningún recurso automáticamente.

## 1. Dirección común

Todo el arte parte de una **novela gráfica tecnológica con estética anime cyberpunk**, composición mobile-first vertical y lectura clara en teléfono. Debe combinar entintado controlado, sombras por planos, expresividad anime, tecnología con procedencia y una ciudad vivida. El neón será una fuente localizada, no un filtro sobre toda la imagen.

Cada recurso pasa por `PLACEHOLDER → EXPLORATION → CANDIDATE → APPROVED → FINAL`. Una imagen generada permanece en EXPLORATION o CANDIDATE hasta aprobación explícita del usuario.

### División de producción acordada

| Herramienta | Familias asignadas |
| --- | --- |
| PixelLab | Iconos, enemigos, sprites, animaciones, armas, objetos, cyberware, props, VFX modulares y demás assets de runtime. |
| ImageGen | Personajes, mapa, eventos, NPC, mood frames, exploración de estilo, key art, fondos ilustrados y escenas narrativas candidatas. |

PixelLab es la fuente prevista para el recurso final cuando una imagen necesite estados, animación, modularidad o integración directa en gameplay. ImageGen puede ayudar a definir su concepto, pero no reemplaza esa producción.

## 2. Paquete para aprobar la dirección artística

| Recurso | Cantidad | Descripción |
| --- | ---: | --- |
| Mood frame A | 1 | Calle nocturna Mid/Low City, protagonista, clínica corporativa, nodo interactivo y seguridad; entintado de alto contraste. |
| Mood frame B | 1 | La misma composición y contenido; anime cinematográfico, línea fina, cel shading y atmósfera urbana. |
| Mood frame C | 1 | La misma composición y contenido; gráfica urbana texturizada y tramas controladas. |
| Hoja de paleta | 1 | Colores globales, tonos de piel, materiales, luces, sombras y límites de uso del neón. |
| Hoja de línea y sombreado | 1 | Grosor de contorno por escala, planos de sombra, tratamiento de metal, piel, tela, vidrio y hologramas. |
| Prueba a tamaño de teléfono | 3 variantes | Cada mood frame reducido a tamaño real para evaluar silueta, texto, telegraphs y contraste. |

Estas imágenes son el **Gate A**. No conviene producir el roster o la ciudad completa antes de elegir una variante.

## 3. Identidad del juego y presentación externa

| Familia | Imágenes requeridas | Descripción |
| --- | --- | --- |
| Logotipo principal | Versión completa, compacta, monocroma y sobre fondos claros/oscuros | Identidad original de `Cyber City 2099`, legible en móvil y sin imitar marcas de otras franquicias. |
| Icono de aplicación | Master y recortes de plataforma | Símbolo reconocible a tamaño pequeño; debe conservar lectura sin texto. |
| Splash de arranque | 1 composición adaptable | Imagen de entrada ligera, con zona segura para logotipo, avisos y carga. |
| Key art | Al menos 1 principal | Protagonista, verticalidad de la ciudad, conflicto humano/corporativo y tecnología integrada. Base para tienda y comunicación. |
| Capturas promocionales | Pendiente por plataforma | Composiciones de combate, exploración, mapa, personaje y Recruitment usando UI final real. |
| Banners promocionales | Variantes vertical, horizontal y cuadrada | Derivados del key art o campañas; nunca sustituyen arte dentro del juego. |

## 4. Protagonista y creación de personaje

El protagonista requiere el mismo nivel visual que un personaje de Recruitment.

| Recurso | Variantes necesarias | Descripción |
| --- | --- | --- |
| Cuerpo base | Tipos corporales aprobados, frente/perfil/espalda | Base modular consistente con ropa, animación y cyberware. |
| Cara | Formas faciales y tonos de piel | Cabeza modular con proporciones compatibles con cabello, ojos, cicatrices y cyberware. |
| Cabello | Cortes y colores | Siluetas claras; vistas requeridas por el rig y retratos. |
| Ojos | Formas, iris naturales y ópticos | Versiones normales, aumentadas y afectadas por estados neurales. |
| Tatuajes | Rostro y cuerpo | Diseños originales, callejeros, culturales y de facción cuando correspondan. |
| Cicatrices | Rostro y cuerpo | Cortes, quemaduras, cirugía y marcas de implante con máscaras combinables. |
| Cyberware visible | Por slot y fabricante | Placas, puertos, óptica, brazos, piel y conexiones que respeten anatomía y vestuario. |
| Ropa inicial | Conjuntos por contexto/background | Capas modulares con frente, perfil, espalda, icono y compatibilidad con combate. |
| Retrato dinámico | Expresiones y estados | Neutral, alegría, enfado, miedo, dolor, sospecha, cansancio, NIDS y variaciones narrativas. |
| Hoja objetivo | 1 personaje aprobado | Turnaround, escala, materiales, llamadas de detalle, equipo y reglas de modularidad. |
| Sprites/rig de combate | Todos los estados del §8 | Silueta legible al tamaño real; piezas separadas solo donde la personalización lo requiera. |
| Silueta de mapa | Movimiento e interacción | Versión optimizada para el mundo 2.5D, consistente con el modelo de combate. |

Los cinco backgrounds y nueve Starting Situations necesitan **icono o viñeta narrativa propia** si se muestran visualmente en el creador. No requieren un protagonista distinto: reutilizan la personalización y cambian contexto, vestuario inicial o composición.

## 5. Crew y personajes reclutables

El roster inicial previsto es provisionalmente de **12–16 personajes**. Para cada personaje se requiere:

- hoja de concepto y silueta;
- turnaround frontal, lateral y posterior;
- retrato principal y miniatura;
- busto de diálogo;
- conjunto de expresiones emocionales y de daño/NIDS cuando aplique;
- ilustración de Recruitment y tarjeta para ★★★, ★★★★ o ★★★★★;
- sprite o rig del mapa local;
- sprite o rig completo de combate;
- iconos de habilidades, Ultimate, rol y Neural Link;
- arma signature con icono, render e integración en poses;
- variaciones de equipo/cyberware que cambien visualmente;
- imagen de perfil, afinidad y Character Episode;
- skin base y skins cosméticas aprobadas, sin cambios de stats;
- poses de victoria, derrota, downed, revive y selección de equipo.

Los siete roles —Assault, Vanguard, Infiltrator, Netrunner, Tech, Support y Controller— necesitan un lenguaje de silueta y un icono de rol. Los cuatro presets de IA —Aggressive, Balanced, Defensive y Support— necesitan iconos funcionales, no ilustraciones completas.

## 6. NPC, enemigos y bosses

| Grupo | Recursos por unidad/arquetipo | Descripción |
| --- | --- | --- |
| NPC principales | Hoja, turnaround, retratos, expresiones, cuerpo de mapa y variaciones de vestuario | Personajes persistentes y narrativos con identidad equivalente a su importancia. |
| NPC procedurales | Cabezas, cuerpos, ropa, accesorios y paletas modulares | Kit combinable para población civil sin repetir siluetas evidentes. |
| Comerciantes y servicios | Retrato, cuerpo, puesto/interior, icono de servicio | Clínicas, mercados, crafting, información, transporte y propiedades. |
| Enemigos básicos | Hoja, cuerpo de mapa, rig de combate, arma y telegraphs | Variantes por facción, distrito, calidad y estado de alerta. |
| Elite | Diseño propio, retrato de objetivo, VFX y ataques distintivos | Debe leerse por silueta y comportamiento antes del color. |
| Boss | Concepto completo, retrato, fases, weak points, arena y VFX | Cada fase necesita cambios visibles y telegraphs inequívocos. |
| Drones y robots | Vistas, piezas móviles, estados de daño y destrucción | Fabricante y función visibles: vigilancia, combate, medicina, carga o control. |

Roles enemigos que requieren al menos un arquetipo visual: Rifleman, Heavy, Medic, Netrunner, Drone Controller, Sniper, Elite y Boss.

Estados de exploración requeridos: Unaware, Suspicious, Alert y Combat. Deben distinguirse mediante pose, indicador y animación, sin depender únicamente del color.

## 7. Identidad visual de facciones y organizaciones

Cada grupo relevante necesita un **kit de identidad**, compuesto por emblema/logotipo, paleta secundaria, patrón gráfico, señalética, arquitectura, uniforme, equipo, interfaz interna, propaganda y marcas para vehículos/drones.

### Megacorporaciones — 6 kits

| Grupo | Descripción visual |
| --- | --- |
| FRSARE | Negro, blanco clínico, metal preciso y rojo profundo; integración orgánico-mecánica, clínicas y tecnología neural premium. |
| VANTA | Azul oscuro y violeta; superficies continuas, servidores masivos, redes, vacíos controlados e interfaces silenciosas. |
| AEGIS | Gris, verde militar y naranja de advertencia; módulos, armamento, exoesqueletos, drones y fabricación bélica. |
| NEXORA | Amarillo industrial, negro, concreto y maquinaria masiva; energía, agua, transporte y mantenimiento urbano. |
| VITARA | Blanco, vidrio, tejido y verde clínico orgánico; medicina, genética, regeneración y laboratorios limpios. |
| MIRAGE | Magenta, cyan y dorado localizados; lujo, hiperpublicidad, entretenimiento y capas de realidad aumentada. |

Las subsidiarias que aparezcan públicamente necesitarán marcas relacionadas pero distinguibles de su corporación matriz.

### Gobierno y seguridad — mínimo 4 kits

- Metropolitan Council: institucional, civil y atravesado por influencia corporativa.
- CCPD: policía urbana desgastada, recursos variables por distrito.
- Corporate Security: variantes derivadas de cada megacorporación.
- CERO: respuesta cybernética extrema con alerta, HUD, unidades, vehículos y equipo sensorial propios.

### Organizaciones clandestinas — 8 kits

- Red Veil: rojo oscuro, negro, máscaras parciales, cirugía e implantes visibles.
- Null Saints: transhumanismo filosófico y radical; cuerpos y símbolos que cuestionen la identidad biológica.
- Deadline: mercado internacional de mercenarios, contratos y rangos operativos.
- Iron Serpents: logística, carreteras, túneles y vehículos reconstruidos; origen trabajador visible.
- Glasshouse: secretos, identidades, reflejos, capas transparentes y vigilancia clandestina.
- Ash Children: supervivencia comunitaria, energía improvisada, reparación y defensa local.
- Pale Hand: material médico recuperado, órganos, implantes usados y amenaza de Harvesting.
- Blue Static: identidad digital descentralizada, interferencia azul y autoría ambigua entre células e IA.

### Movimientos sociales — 4 kits

Human First, Open Body, The Unplugged y Workers' Union 9 necesitan símbolos, carteles, ropa, espacios de reunión y propaganda con variantes internas. Sus miembros no deben parecer bloques homogéneos.

Las organizaciones menores se añaden al mismo sistema cuando su presencia en contenido quede confirmada.

## 8. Mundo, mapas y localizaciones 2.5D

### Mapa global

| Recurso | Cantidad conocida | Descripción |
| --- | ---: | --- |
| Sectores principales | 4 imágenes detalladas | Con carreteras, edificios, infraestructura, canales cuando correspondan, distritos, torres, puertos, industria y contraste social. |
| Vista completa de ciudad | 1 composición navegable | Une los cuatro sectores y comunica verticalidad; no debe parecer una cuadrícula abstracta. |
| Vistas de sector/distrito | Pendiente | Versiones de zoom con detalle progresivo y espacio para nodos. |
| Overlays | 8 sistemas | Normal, Districts, Factions, Crime, Net, Transport, Jobs y Property. Pueden usar máscaras, tramas e iconos sobre la misma base. |
| Nodos e iconos | Catálogo ampliable | Localización, misión, peligro, viaje, propiedad, comercio, intel, facción y estado de descubrimiento. |

Los cuatro sectores visuales no tienen todavía nombre ni límites físicos finales. No deben confundirse automáticamente con Sky, Mid, Low y Undercity hasta que el diseño del mapa lo confirme.

### Cada localización jugable

Cada escenario necesita estas capas o imágenes separadas:

1. cielo y atmósfera lejana;
2. arquitectura lejana;
3. arquitectura media;
4. plano de gameplay;
5. props interactivos;
6. primer plano/oclusión;
7. máscaras de luz y emisión;
8. máscaras de clima y VFX.

Además requiere miniatura de mapa, imagen de carga si se usa, variante de descubrimiento y metadatos no visuales de navegación/colisión.

Variantes que deben planificarse cuando el sistema las necesite:

- día, noche y condiciones de luz relevantes;
- lluvia, contaminación, humo, viento y fallos eléctricos;
- control de facción y propaganda;
- estado seguro, tensión, combate, crisis, abandono o reparación;
- daños persistentes derivados del World Director;
- perfil gráfico completo y versión optimizada.

Familias ambientales mínimas: Sky Districts, Mid City, Low City y Undercity; interiores corporativos, viviendas, comercio, industria, túneles, clínicas, mercados, servidores, seguridad, entretenimiento e infraestructura urbana.

## 9. Props e interacción del mundo

Se necesita arte modular para puertas, terminales, elevadores, paneles, contenedores, loot, puestos, máquinas, mobiliario, anuncios, señales, cámaras, torretas, coberturas, objetivos escaneables, accesos, trampas y puntos de viaje.

Cada prop interactivo requiere como mínimo:

- estado normal;
- resaltado/selección;
- bloqueado o inaccesible;
- usado, abierto, destruido o agotado cuando corresponda;
- icono de interacción;
- máscara de emisión si tiene luz;
- variante de facción/fabricante cuando cambie su procedencia.

## 10. Combate y animación visual

### Acciones por actor combatiente

- idle y respiración;
- preparación/startup, contacto/active y recuperación de cada ataque;
- ataque ligero, pesado, rápido, de área, grab, precision y ataques propios del kit;
- movimiento o cambio entre Close, Mid y Far;
- dodge normal y Perfect Dodge;
- block, guard impact y guard break;
- parry fallido, Perfect Parry y counter;
- aim, selección de weak point y disparo preciso;
- hit reactions por dirección/intensidad;
- stagger, Armor Break y pérdida de movilidad/arma;
- downed, revive, derrota y muerte cuando aplique;
- quickhack, counter-hack, switching y comandos de equipo;
- Ultimate y activaciones de cyberware;
- poses de victoria y resultado.

### Telegraphs e indicadores

Los ocho tipos de ataque —Standard, Heavy, Rapid, Grab, Area, Neural, Unblockable y Precision— requieren lenguaje de forma, animación y segunda señal visual. Se necesitan iconos/timers opcionales, áreas de peligro, trayectoria, objetivo, retícula y marcador de dirección.

Weak points: Head, Arm, Leg y Cyberware/Core necesitan marcadores, estado intacto, seleccionado, dañado y desactivado.

### VFX de combate

- impacto ligero, pesado, crítico y bloqueado;
- muzzle flashes, proyectiles, trazadores, casquillos y humo por familia de arma;
- cortes, chispas, fragmentos y huellas en superficies;
- escudo/armadura, penetración y Armor Break;
- Perfect Dodge, Perfect Parry, Counter Window e Interrupt;
- curación, revive, buff, debuff y Ultimate;
- Kinetic, Thermal, Electric, Neural y Chemical;
- Burn, Bleed, Shock, Stagger, Armor Break, Blind, Jam, Neural Lock, Overheat y Marked;
- fases y ataques de boss;
- hit stop, cámara y flash se implementan como comportamiento, pero pueden requerir máscaras/texturas auxiliares.

Todas las señales críticas necesitan versión accesible con menor destello, distorsión y movimiento.

## 11. Armas, armadura, loot y crafting

### Armas

Familias mínimas: Pistols, Revolvers, SMGs, Shotguns, Rifles, Snipers, Heavy, Blades y Blunt/Cyber Melee.

Cada modelo necesita:

- hoja de concepto con fabricante y tecnología;
- vista lateral limpia para inventario;
- miniatura/icono;
- sprite o piezas para manos y combate;
- puntos de montaje y versiones con mods;
- estados Pristine, Good, Used, Damaged y Unstable cuando sean visibles;
- efectos de disparo/contacto, recarga y sobrecalentamiento;
- variante de mundo/loot si aparece físicamente;
- imagen comparativa o ficha de estadísticas en UI.

Mods que requieren icono y, si son visibles, variante sobre el arma: Optic, Barrel, Magazine, Firmware, Internal y Ammo Type.

### Equipo y loot

- conjuntos de armadura y módulos visibles;
- Weapon, Armor Module, Cyber Module y Utility Module para Crew;
- munición por tipo;
- consumibles médicos, químicos y neurales;
- componentes Mechanical, Electronic, Neural, Chemical y Military;
- paquetes de información, access codes, mapas, horarios y arquitectura de red;
- contenedores, bolsas, cajas, cadáveres y depósitos de loot;
- marcos/insignias para calidad Civilian, Professional, Security, Military, Prototype y Experimental;
- indicadores de condición, comparación, mod instalado, favorito, bloqueado y objeto nuevo.

## 12. Cyberware, Neural y NIDS

### Cyberware

Slots que requieren diagrama corporal e icono: Neural, Optical, Arms, Hands, Torso, Circulatory, Skeleton, Skin, Legs e Internal.

Cada implante necesita:

- icono;
- ilustración técnica o render de inventario;
- fabricante, materiales y conectores;
- posición en diagrama anatómico;
- versión instalada visible cuando corresponda;
- estado Safe Mode y Unrestricted Mode;
- activación, cooldown y VFX;
- daño, incompatibilidad, sobrecarga y variante ilegal si aplica.

Primeros conceptos nombrados: Reflex Accelerator, Optical Camo, Neural Firewall, Combat Spine, Synthetic Tendons, Target Predictor, Neural Interrupt, Dermal Shield y Combat Drone.

### Neural/NIDS

Los seis estados necesitan tratamiento visual progresivo:

1. Stable: lectura limpia;
2. Strained: microglitches e interferencia leve;
3. Unstable: HUD inestable y señales dudosas;
4. Fractured: errores de identificación y desincronización motora;
5. Dissociative: fragmentación de memoria, amenazas falsas y feedback de cyberware;
6. Identity Collapse: evento neural crítico, CERO y consecuencias narrativas.

Recursos asociados: medidores de Capacity/Load/Stress/Degradation, overlays neurales, desplazamiento de HUD, notificaciones fantasma, señal hostil falsa, memoria fragmentada, tinnitus visualizado, Overclock y tratamientos. Cada efecto necesita Normal, Reduced y Off/alternativa estable según ajustes.

## 13. Quickhacking y red

- interfaz visual de RAM, Upload y Trace;
- iconos para Blind, Jam, Overheat, Lock y Ping;
- retícula de objetivo hackeable y líneas de conexión;
- arquitectura de red, nodos, firewalls y rutas;
- estados de upload, éxito, resistencia, detección y counter-hack;
- efectos sobre visión, movimiento, identidad, cyberware y RAM;
- variantes VANTA, corporativas, callejeras y Blue Static.

## 14. Vehículos, propiedades y negocios

### Vehículos

Cada familia/modelo confirmado necesita concepto exterior, vistas útiles, miniatura de garaje, icono de mapa, sprite 2.5D, interior cuando sea visitable, luces, daños, suciedad, modificaciones y marcas de propiedad/robo. Las variantes deben comunicar Speed, Armor, Storage, Stealth, Handling y Security mediante diseño, no solo números.

### Propiedades — 6 categorías iniciales

Cheap Room, Apartment, Workshop, Secure Condo, Penthouse y Safehouse requieren exterior/entrada, miniatura, interior 2.5D por capas y estados de mejora. Deben mostrar storage, crafting, garage, security, social y rest cuando existan.

### Negocios — 6 categorías iniciales

Clinic, Workshop, Club, Security Company, Transport y Black Market Front necesitan fachada, interior, identidad comercial, icono, mejoras y estados de operación/crisis.

## 15. Narrativa, relaciones y finales

| Familia | Descripción |
| --- | --- |
| Diálogo | Retratos/bustos, expresiones, fondos contextuales, marcos de llamada y mensajes. |
| Storylines | Key frames o paneles de novela gráfica para momentos que no puedan expresarse bien con el escenario activo. |
| Character Episodes | Ilustraciones de capítulo, recuerdos, afinidad, amistad, rivalidad y romance. |
| The Blackout | Archivo histórico, grabaciones, ruinas, datos recuperados y fragmentos de memoria. |
| Noticias | Plantillas y cabeceras de Mirage, Underground, Independent y canales de facción; fotos o ilustraciones de sucesos. |
| Contratos | Retrato de objetivo, localización, amenaza, empleador, recompensa e intel adquirida. |
| Life Archive | Retrato final del protagonista, placa/resumen y visualización de carrera. |
| Finales | Al menos una composición principal por familia: Legend, Retirement, Romance, Faction, Power, Wealth, Escape, Neural, Crime, Prison y Death. La cantidad real crece con variantes narrativas. |
| NG+ | Imágenes para elección de Loadout Carry, modificadores mundiales y nueva vida. |

## 16. UI, HUD e iconografía

### Pantallas principales

- menú, selección/creación de Life y Life Archive;
- creador y ficha de personaje;
- inventario, loadout, equipo, crafting y comparación;
- árboles de habilidades y atributos;
- cyberware, cuerpo neural, NIDS y tratamientos;
- equipo/Crew, afinidad y Character Episodes;
- combate portrait, pausa y resultados;
- mapa global, sector, distrito y localización;
- contratos, misiones, facciones, reputación, Trust y Heat;
- viaje, vehículo, propiedad y negocio;
- mercados legal, clandestino y de facción;
- noticias y mensajes;
- Recruitment, Target, pity, wishlist, Trials y Black Credit Archive;
- tienda, compra y comprobantes;
- logros, Street Status, Legend Score y finales;
- ajustes, accesibilidad y ayudas;
- Developer Mode para builds internas.

### Bibliotecas de iconos

- navegación y acciones táctiles;
- seis atributos, seis árboles y todas las skills;
- recursos: HP, stamina, RAM, Credits, Cipher y Black Credits;
- reputación, Trust, Heat, Street Status, Legend y Affinity;
- roles, órdenes de equipo y presets de IA;
- daño, ataques, status, buffs/debuffs y weak points;
- armas, mods, equipo, cyberware, consumibles y materiales;
- facciones, distritos, viajes, propiedades, negocios y servicios;
- misión, objetivo, complicación, riesgo, intel y límite semanal;
- rareza ★★★/★★★★/★★★★★, Neural Link 0–5, pity y garantía;
- guardado, conexión, offline, error, aviso y recuperación.

La UI necesita fondos de panel, divisores, marcos, cursores, botones, estados focus/pressed/disabled, barras, medidores, tooltips, tarjetas y máscaras. Muchos pueden producirse como vectores o código escalable; no deben rasterizarse sin necesidad.

## 17. Recruitment y monetización visual

Cada personaje reclutable usa el paquete del §5. Además se requieren:

- fondos de banner Corporate, Underground, Independent y Faction;
- tarjeta de Target Selection, Core Pool y Core Wishlist;
- secuencia visual de pull y revelado para ★★★, ★★★★ y ★★★★★;
- indicadores claros de pity, soft pity, garantía y 55/45;
- duplicado/Neural Link y conversión a Black Credits;
- Beginner Recruitment y recompensas 10/30/50;
- Black Credit Archive y Trials;
- iconos de Cipher y Black Credits sin variantes “paid/free”;
- paquetes y cosméticos con imagen exacta de contenido;
- estados offline, validando, compra confirmada, error y recuperación.

La presentación debe ser atractiva y transparente. No debe usar arte o animación para ocultar probabilidades, costes o el Target seleccionado.

## 18. Clima, iluminación y efectos ambientales

- lluvia cercana/lejana, gotas, charcos y reflejos;
- humo, vapor, contaminación, polvo y niebla;
- hologramas, anuncios y proyecciones AR;
- cables, tráfico, drones, trenes y maquinaria animada;
- luces emissive, ventanas, señales, emergencias y fallos eléctricos;
- agua, canales, residuos y chispas;
- foreground atmosférico y oclusión;
- huellas de crisis, guerra de facciones, NIDS outbreak, apagón y abandono.

Los efectos se separan por profundidad y perfil gráfico para reducir partículas, transparencias y overdraw en móvil.

## 19. Variantes técnicas obligatorias

Todo recurso aplicable debe contemplar:

- resolución fuente editable y versión runtime optimizada;
- recorte de transparencias y atlas;
- pivote, escala y zona de interacción;
- capas separadas para parallax o rig;
- máscara alpha, emisión, luz, clima o recolor cuando proceda;
- miniatura y fallback de baja memoria;
- adaptación 9:16, 19.5:9 y 20:9 sin cortar información esencial;
- versión legible en pantalla física;
- estados seleccionados, bloqueados, dañados y desconocidos;
- alternativa que no dependa solo del color;
- versión Reduced para flash, glitch, distorsión y movimiento;
- espacio seguro para texto localizado sin texto incrustado en la imagen.

## 20. Orden recomendado de producción

1. **Gate A:** tres mood frames comparables y elección del tratamiento.
2. **Gate B:** una localización vertical completa con ocho capas, luz y un nodo interactivo.
3. **Gate C:** protagonista objetivo y un enemigo, con turnaround, expresiones, equipo y silueta de combate.
4. **Gate D:** ataque, dodge, block, parry, hit reaction y movimiento sobre la localización aprobada.
5. **Gate E:** HUD final candidato colocado sobre el combate real de Fase 3.
6. **Gate F:** vertical slice en teléfono y optimización.
7. Crear el kit visual de armas/loot de Fase 4 y el kit neural/cyberware de Fase 5.
8. Producir los primeros escenarios definitivos durante Fase 6.
9. Expandir facciones, NPC, Crew y roster solo con el pipeline ya medido.
10. Crear CG narrativas, finales y material promocional cuando sus escenas estén cerradas.

## 21. Cantidades conocidas y cantidades pendientes

Cantidades ya definidas o provisionales en el diseño:

- 3 mood frames iniciales;
- 4 sectores de mapa global;
- 6 megacorporaciones;
- 4 grupos de gobierno/seguridad como base visual, con Corporate Security ramificada;
- 8 organizaciones clandestinas principales;
- 4 movimientos sociales;
- 5 backgrounds y 9 Starting Situations;
- 12–16 personajes reclutables iniciales, provisional;
- 7 roles de Crew y 8 roles enemigos;
- 9 familias de armas;
- 10 slots de cyberware y 9 implantes conceptuales nombrados;
- 5 tipos de daño y 10 status effects;
- 8 overlays de mapa;
- 6 categorías de propiedad y 6 de negocio;
- 11 familias de finales.

Siguen pendientes la cantidad y nombres definitivos de distritos, localizaciones, NPC principales, enemigos, bosses, modelos de armas, vehículos, skins, misiones ilustradas y CG narrativas. La lista completa de **familias visuales** ya está definida; el conteo final de archivos se cerrará cuando los catálogos de contenido de cada fase queden aprobados.

## 22. Manifiesto por recurso

Cada asset debe registrar:

```text
asset_id
category
content_owner_id
status
source_file
runtime_files
creator/responsible
prompt_and_references
generation_tool
license_and_provenance
dimensions
pivot
layers
atlas
approved_version
approval_date
usage
modification_restrictions
performance_profile
```

El manifiesto evita que un placeholder o candidato entre al juego como arte final y permite reemplazar, optimizar y auditar recursos sin perder su procedencia.
