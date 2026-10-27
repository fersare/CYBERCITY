# Cyber City 2099 — Estado de Fase 1 Foundation/Core

Fecha: 2026-09-05. Estado: **ACEPTADA** por el usuario tras auditoría y correcciones verificadas en Windows. Las limitaciones indicadas abajo quedan registradas como deuda técnica y validación futura.

## Resultado

El proyecto inicia desde una raíz Bootstrap que compone servicios explícitos. La interfaz técnica permite navegar entre menú, campo, ajustes y Developer Mode. Settings y Life mínima persisten bajo perfiles separados mediante documentos versionados, checksum, temporal y backup.

## Cobertura de la fase

| Requisito del Master Design | Implementación | Estado |
| --- | --- | --- |
| Main menu | Vista con vida activa, hora y perfil | Implementado |
| Navigation | Vistas Menu/Field/Settings/Developer y SceneRouter | Implementado |
| Settings | Idioma, volumen y opciones iniciales de Game Sense | Implementado |
| Scene loading | Registro/carga validada de PackedScene | Implementado |
| Global events | EventHub con secuencia y payload copiado | Implementado |
| Save Manager | Settings/Life, revisiones, checksum, temporal, backup y recuperación | Implementado en Windows |
| Account boundary de `SAVE_SPEC.md` | Proveedor local sin autoridad, moneda premium ni compras | Implementado |
| Data Manager | Catálogo JSON de Action Time con validación y diagnósticos | Implementado |
| Localization | Tablas ES/EN y fallback | Implementado |
| Audio Manager | Buses Master/Music/SFX/UI y aplicación de volumen | Implementado |
| Touch input | Movimiento por toque/clic; teclado para desarrollo | Implementado |
| Portrait scaling | Viewport 720×1280 y layout adaptable | Implementado |
| Safe areas | Márgenes calculados y convertidos a coordenadas lógicas | Implementado; móvil pendiente |
| Action Time | Acciones configuradas, operación idempotente y rollback si falla el save | Implementado |
| Seeds | RNG por streams separados con snapshot/restore | Implementado |
| Logs | JSONL por perfil con sanitización de contexto | Implementado |
| Local telemetry | Contadores en memoria y snapshot local al pausar/salir | Implementado |
| Developer Mode | Solo debug/editor, perfil físico separado y panel de diagnóstico | Implementado para sistemas existentes |
| Game Sense | Perfiles semánticos, selección por prioridad y máximo de un feedback por frame | Infraestructura implementada |

## Persistencia

Las rutas se mantienen bajo `user://profiles/development` en editor/debug y `user://profiles/player` en release. El perfil de desarrollo no comparte Settings, Life, logs ni telemetría con player.

Settings guarda idioma, audio, accesibilidad/Game Sense, calidad, escala y última Life. Life mínima contiene los dominios previstos, hora mundial, seed, streams RNG y operaciones resueltas. El proveedor Account de Foundation expone una frontera local vacía, rechaza compras y nunca declara autoridad. Account productivo continúa como frontera futura y no se simulan Cipher, pity o saldos premium locales.

La escritura confirma temporal y checksum antes de rotar el principal. Una carga corrupta puede recuperar el backup y conserva el archivo dañado para diagnóstico. Un esquema futuro se rechaza y bloquea escrituras sobre ese archivo.

## Verificación

- Importación Godot headless: aprobada.
- Arranque Bootstrap: aprobado y Life reutilizada entre ejecuciones.
- Suite: 100 comprobaciones aprobadas y 30 escrituras adicionales de medición.
- Integración: navegación de cuatro vistas a 720×1280, 720×1560 y 720×1600, sin desbordamiento de mínimos; reloj invariable y ruta Developer bloqueada al deshabilitarla.
- Render Compatibility a 405×720: aprobado.
- Exportaciones Windows debug/release verificadas: development y player respectivamente, con Life diferentes.

## Límites de esta entrega

- Interfaz y escena urbana siguen marcadas como PLACEHOLDER.
- No hay Account autoritativo/backend, Recruitment, compras ni sincronización cloud.
- No existe combate, protagonista RPG o World Director; pertenecen a fases posteriores.
- No hay migración histórica porque el único esquema existente es v1; el rechazo de versiones futuras está probado.
- Android SDK, safe area física, haptics, almacenamiento y rendimiento en teléfono fueron diferidos por el usuario.
- El primer commit Git fue diferido por falta de identidad configurada.

## Resultado de la auditoría

Se contrastaron el Master Design (Foundation, Game Sense, Developer y guardados), TECH_ARCHITECTURE.md, PHASE_0_EXECUTION_PLAN.md y SAVE_SPEC.md. No se avanzó a Fase 2.

Correcciones verificadas:

- El arranque ya no crea otra vida silenciosamente cuando falla la seleccionada, ni sustituye Settings corruptos por defaults persistidos. Conserva archivos y referencia original; muestra error.
- La recuperación de backup se anuncia mediante diálogo. Un temporal válido sin principal/backup se ofrece como recuperación explícita; no sustituye automáticamente un principal válido.
- Validación estructural antes de deserializar, revisiones enteras positivas, profundidad máxima 32 y tamaño máximo 4 MiB comprobado antes de leer todo. Un checksum válido no legitima una estructura incorrecta.
- Los fallos al preservar evidencia bloquean la escritura. La verificación final comprueba revisión y restaura backup ante fallo.
- RNG usa strings decimales para estados de 64 bits, conserva precisión y se incluye en el snapshot de acciones. Recarga exacta probada.
- Life conserva dominios aún no implementados y Settings conserva campos desconocidos al serializar. Las operaciones temporales guardan IDs y no se aplican dos veces al reintentar.
- IDs nuevos de Life/operación usan UUID v4; los IDs históricos de las primeras pruebas siguen siendo legibles.
- Logs redactan secretos anidados y rotan a 1 MiB con una copia anterior. El control de volumen agrupa escrituras durante 250 ms y las vacía al suspender/cerrar por ventana.
- Los textos principales de navegación, ajustes y estados usan ES/EN. El feedback se arbitra por prioridad, con presupuesto de uno por frame.

## Deuda aceptada y validación futura

- Android sigue diferido por el usuario: cortes reales durante escritura, safe areas físicas, hápticos y sesión sostenida. No se declara persistencia móvil terminada.
- Guardado síncrono en el hilo principal, adecuado solo al fixture medido. En 30 Settings writes: mediana 16,299 ms, p95 24,764 ms y máximo 43,784 ms. No demuestra 60 FPS bajo escritura ni escala con partidas grandes; antes de ampliar snapshots se requiere medir y trasladar I/O fuera del frame si excede el presupuesto.
- El profile_id histórico sigue siendo `profile_development`/`profile_player`, no un UUID por instalación. Se conserva para no invalidar saves existentes; su migración necesita contrato y fixture explícitos antes de sincronización. Account continúa siendo proveedor local vacío sin autoridad.
- La recuperación de temporales es explícita y conservadora, sin journal que permita promover automáticamente la revisión más alta. No hay UI completa para administrar/archivar vidas o exportar diagnóstico; la pantalla de error conserva el material.
- Las escrituras son seriales en el hilo principal; no hay coordinador de múltiples hilos, debounce de operaciones críticas ni evento SaveCompleted general. Ningún consumidor debe iniciar saves desde workers hasta implementar ese contrato.
- Migraciones históricas, archivo/NG+, resultados de encuentro, catálogo RPG y autoridad remota corresponden a sistemas que aún no existen. No se consideran implementados por disponer de campos vacíos.
- Las medidas de layout son comprobaciones automáticas de geometría, no sustituyen validación visual/táctil en teléfono. La pantalla de error temprana conserva texto bilingüe/técnico fuera de las tablas.

La revisión técnica está realizada y el usuario aceptó la Fase 1 el 2026-09-05 con esta deuda explícita. La aceptación permite iniciar la Fase 2, pero no equivale a declarar cumplimiento íntegro de `SAVE_SPEC.md` ni validación Android. Detalle reproducible en `docs/validation/2026-09-05-phase1-audit.md`.
