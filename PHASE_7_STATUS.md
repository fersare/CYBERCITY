# Cyber City 2099 — Estado de Fase 7: mapa global, viaje y tiempo

Fecha: 2026-09-06. Estado: **implementación integrada y validada**.

Referencias: `Cyber_City_2099_Master_Design.md`, `TECH_ARCHITECTURE.md`, `SAVE_SPEC.md` y `docs/reviews/phase2-7-integrated-audit.md`.

## Resultado verificado

El visor muestra el mapa global y cuatro sectores registrados: comercial/residencial (`sector_street`), corporativo (`sector_corporate`), industrial (`sector_industrial`) y puerto/utilities (`sector_port`). El catálogo contiene 20 ubicaciones con imagen, coordenadas, descubrimiento, icono y nodo de carretera. El punto inicial sigue siendo `loc_neon_market`.

La capa de puntos de interés usa las 16 clases de icono del catálogo con significado contextual: comercio, servicio, peligro, facción, inteligencia, objetivo, misión, transporte, viaje, propiedad, evento temporal y crisis. El icono de posición actual se superpone al icono semántico de la ubicación; una señal oculta permanece visible como `NO DESCUBIERTA` y no es seleccionable hasta revelarse. La vista global contiene nodos de sector y señales compactas de actividad; al abrir un distrito, el filtro vuelve a Normal y muestra todos sus puntos conocidos.

El mapa se abre a pantalla completa, conserva sus overlays transparentes y usa nodos compactos, filtros discretos y una capa de rutas animada. Las rutas se calculan sobre el grafo explícito de `game/content/definitions/map_routes.json`; A* / Dijkstra no traza líneas directas a través de edificios y los saltos entre sectores solo pasan por portales registrados. Los modos de viaje mantienen sus costes, horarios y restricciones.

La infraestructura M1 // Vector Transit aparece en verde ácido sobre el esquema global y las cuatro vistas de sector. Sus polilíneas, estaciones, derivación de clínica y portales se declaran explícitamente; no se infieren desde el arte. La ruta personal sigue siendo cian y queda por encima de la red fija.

Metro y Taxi piden una credencial que se desliza por un validador; Vehículo pide girar una llave 90° a la derecha. Esos gestos solo autorizan: `TravelService` sigue actualizando y guardando el estado persistente de manera atómica. La transición muestra origen, destino, modo, ruta, tarifa, paquetes, etapas de enlace y progreso; se cierra automáticamente al terminar, sin botón `CONTINUAR`, y bloquea entradas duplicadas. Las transiciones anteriores se invalidan al cambiar de pantalla, por lo que un temporizador viejo no puede abrir Campo sobre el mapa actual.

El menú usa `game/assets/ui/menu_backdrop_signal_bwbr_v1.png`. Los controles dinámicos, mapa, transiciones, creador, ajustes, bootstrap y ventanas de recuperación usan los roles tipográficos display/operational/telemetry del sistema Nexus. Equipar armas y armaduras es inmediato; las operaciones destructivas mantienen confirmación y restauran el estado si falla la persistencia.

Viaje, descanso, espera y resultado de combate usan la misma transacción `ActionTimeService`. Esta confirma reloj, Life, RNG, operación idempotente y eventos en ese orden. Un fallo restaura tiempo, localización, Credits, Neural, Overclock, agenda y RNG.

`WorldScheduleService` cubre scheduling persistente: ordena vencimientos por minuto, prioridad e ID, los procesa dentro de la acción temporal y publica `world_schedule_due` solo después del guardado. El contrato queda listo para que el World Director futuro consuma hechos confirmados sin acoplarse a UI.

## Verificación

- Suite Fase 7: **110 comprobaciones aprobadas**.
- Incluye cuatro sectores, catálogo semántico de iconos, señal cifrada, vista global de actividad, rutas, ubicación inicial, portales y rollback con fallo inyectado.
- Suite base Fases 0–7: **674 comprobaciones aprobadas**.
- Integración: **0 fallos**.
- Smoke visual: **79 comprobaciones aprobadas**.
- UX de transporte: **26 comprobaciones aprobadas** para la red M1 visible, tarjeta Metro/Taxi, llave de Vehículo, cancelación, saldo insuficiente, gesto incompleto y prevención de dobles autorizaciones.
- Importación headless Godot 4.7.2 Compatibility: aprobada.

Pendientes posteriores: World Director completo, simulación agregada, más distritos/eventos, balance y optimización móvil. Pertenecen a fases posteriores y no bloquean el cierre técnico de Fase 7.
