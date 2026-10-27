# Auditoría integrada de Fases 2–7

Fecha: 2026-09-06. Alcance: implementación, arquitectura, persistencia, recuperación, determinismo, rendimiento básico y límites Account/Life/Settings. No se inició la Fase 8.

## Conclusión

Las Fases 2 a 7 están implementadas y verificadas en el alcance definido por el Master Design. La revisión encontró que las suites aisladas estaban en verde, pero cuatro enlaces de aplicación seguían incompletos: equipo hacia combate, Neural hacia combate y Game Sense, detección local hacia encuentro, y viaje/descanso hacia Action Time y scheduling. Esos enlaces ya se implementaron y se añadieron regresiones específicas.

El estado técnico de las seis fases queda **aprobado y listo para aceptación del usuario**. Las ampliaciones de contenido, balance final, World Director completo, Crew, optimización móvil y arte definitivo conservan sus fases posteriores.

## Correcciones aplicadas

### Fase 2 — Protagonista y RPG

- La semilla mundial ahora forma parte explícita del payload Life y sobrevive al round trip; antes se perdía al recargar.
- Crear una identidad conserva género, piel y cabello elegidos.
- Nueva partida crea otra Life cuando ya existe una identidad, en vez de sobrescribir la partida activa.
- El cambio de vida usa `ActionTimeService.bind_life()` y vuelve a enlazar reloj y RNG sin tocar campos privados.
- El máximo de presets pasó a datos y los presets manipulados con atributos o skills fuera de rango se rechazan.

### Fase 3 — Combate

- El checkpoint previo al encuentro continúa siendo la política explícita de recuperación móvil.
- El resultado se confirma mediante la transacción temporal compartida y publica hechos después del guardado.
- `EncounterResult` incluye versión, `operation_id` y `life_id`.
- La versión de reglas se elevó a `phase_7_integrated_v1` porque el pipeline ya consume equipo y Neural.

### Fase 4 — Armas, loot y equipo

- Daño base, tipo, penetración, impacto, coste, crítico, condición, mods, armadura y resistencias del equipo llegan al actor real.
- El ataque normal usa el arma equipada.
- Un arma de fuego vacía rechaza el ataque; cada contacto confirmado consume una ronda.
- La munición restante vuelve a la instancia persistente al confirmar el encuentro y se revierte si falla el guardado.
- La UI de combate muestra el equipo real y dejó de afirmar que siempre existe una Kestrel P9.
- Equipar y desequipar desde UI restaura inventario y loadout si falla la persistencia.

### Fase 5 — Cyberware y Neural

- Instalar exige una instancia real poseída; se mueve el mismo `instance_id` de inventario al slot y deja de crear una copia temporal.
- La UI exige estar en una localización con clínica y usa la clínica de esa localización.
- Instalación/remoción y cobro se restauran en memoria si falla el guardado.
- Collapse impide iniciar combate; Overclock aplica bonus de daño y coste de dodge desde datos.
- Un resultado de combate añade Stress configurado una sola vez.
- Cambios neurales confirmados y expiración de Overclock tienen perfiles de Game Sense.

### Fase 6 — Mundo 2.5D y exploración

- Tap-to-move y teclado ahora hacen avanzar el dominio cada frame; antes el objetivo táctil se fijaba pero no se procesaba sin input de teclado.
- Detección de un guardia abre advertencia y crea un encuentro ligado a `map_id` y `npc_id`.
- Victoria vuelve al mapa conservando posición, puertas, terminales y NPCs, y resuelve al NPC de origen.
- El estado `alert` de un civil produce alerta de testigo sin convertirlo en enemigo.
- Terminal + loot se guardan como una sola operación; un fallo restaura terminal y RNG.

### Fase 7 — Mapa, viaje y tiempo

- Viaje, REST, WAIT y combate comparten `ActionTimeService` para reloj, idempotencia, persistencia y eventos.
- Viaje y descanso restauran sus dominios completos ante fallo; incluye Overclock y RNG.
- Los horarios admiten ventanas diurnas, 24 h y ventanas que cruzan medianoche.
- `WorldScheduleService` persiste eventos futuros y los procesa por minuto, prioridad e ID dentro de la transacción temporal.
- Los eventos vencidos se publican solo después de guardar; una escritura fallida restaura la cola pendiente.

## Límites de estado

- Account permanece separado: estas fases no leen ni escriben Cipher, Black Credits, pity, roster o propiedad de compra.
- Life contiene protagonista, progresión, inventario, equipo, Neural, mundo, tiempo, RNG y operaciones resueltas.
- Settings conserva únicamente configuración local y referencia a la última Life.
- Developer Mode continúa usando el perfil `development`, separado de `player`.

## Verificación final

- Foundation/Fase 1: 100 comprobaciones.
- Fase 2: 123 comprobaciones.
- Fase 3: 70 comprobaciones.
- Fase 4: 107 comprobaciones.
- Fase 5: 87 comprobaciones.
- Fase 6: 67 comprobaciones.
- Fase 7: 50 comprobaciones.
- Integración: 0 fallos.
- Total: **604 comprobaciones aprobadas**, más la matriz de integración.
- Importación headless Godot 4.7.2 Compatibility: aprobada.

## Trabajo posterior que no invalida estas fases

- Reanudación exacta a mitad de combate; el checkpoint previo actual sí cumple la política documentada.
- Más mapas, distritos, localizaciones, armas, cyberware y enemigos en Fase 20.
- Crew en Fase 8, quickhacking en Fase 9 y World Director completo en fases posteriores.
- Balance en Fase 26, QA prolongado en Fase 27 y optimización/dispositivos físicos en Fase 24.
