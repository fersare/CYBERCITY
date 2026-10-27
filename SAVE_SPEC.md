# Cyber City 2099 — Especificación de guardado

Fecha: 2026-09-05. Estado: contrato normativo con implementación parcial de Foundation/Core auditada en Windows. Ver PHASE_1_STATUS.md para desviaciones; no implica cumplimiento íntegro ni validación Android.

Referencias: secciones 38–42 y 47 del [Master Design](Cyber_City_2099_Master_Design.md), [Arquitectura técnica](TECH_ARCHITECTURE.md) y [Especificación de combate](COMBAT_SPEC.md).

## 1. Objetivos

El guardado debe conservar una vida larga sin mezclarla con propiedad de cuenta, sobrevivir a cierres durante escritura, migrar formatos y funcionar offline para el RPG. Ningún fallo debe sobrescribir silenciosamente la última copia válida.

La persistencia se divide canónicamente en Account, Life y Settings. Developer Mode usa otro perfil físico. Un archivo local no es autoridad suficiente para compras, Cipher, pity o propiedad.

## 2. Propiedad de datos

| Dato | Account | Life | Settings |
| --- | --- | --- | --- |
| Crew obtenidos / Neural Links | Autoritativo | Solo referencia/cache permitido | No |
| Cipher, Black Credits, pity, garantía, compras | Autoritativo servidor | No | No |
| Cosméticos/backgrounds de cuenta | Autoritativo | Selección por ID | No |
| Protagonista, nivel, atributos, skills | No | Autoritativo local | No |
| Credits, inventario, cyberware equipado | Colección de cuenta solo si se define después | Autoritativo de vida | No |
| Mundo, tiempo, facciones, misiones, propiedades | No | Autoritativo de vida | No |
| Controles, audio, gráficos, accesibilidad | No | No | Autoritativo dispositivo |
| Developer tools/fixtures | Nunca | Perfil de desarrollo | Ajustes de desarrollo separados |

NG+ transforma Life y consulta Account, pero no borra Account. Muerte y finales archivan una vida según el Master Design.

## 3. Perfiles y rutas

Rutas conceptuales Godot:

```text
user://profiles/player/settings/settings.json
user://profiles/player/account/account_cache.json
user://profiles/player/lives/<life_id>/life.json
user://profiles/player/lives/<life_id>/life.prev.json
user://profiles/player/lives/<life_id>/life.tmp.json
user://profiles/player/archive/<life_id>/...

user://profiles/development/...
```

`life_id`, `profile_id` y `operation_id` son UUID generados una vez. IDs de contenido son strings estables. No usar nombres visibles, rutas de escenas o índices de array como identidad persistente.

El juego productivo nunca enumera el perfil development como una vida jugable. Las herramientas pueden copiar una vida del jugador a development únicamente mediante acción explícita que cambie IDs y marque procedencia; nunca a la inversa automáticamente.

## 4. Envelope versionado

Cada documento contiene:

```json
{
  "format": "cyber_city_life",
  "schema_version": 1,
  "content_version": "phase_1",
  "profile_id": "...",
  "life_id": "...",
  "revision": 12,
  "created_at_utc": "diagnostic-only",
  "written_at_utc": "diagnostic-only",
  "payload_checksum": "sha256:...",
  "payload": {}
}
```

Fechas sirven para diagnóstico y conflicto de nube futuro. Nunca hacen avanzar el mundo ni expirar contratos offline. `revision` aumenta tras una escritura confirmada y es la base local de orden, no la hora del sistema.

El checksum SHA-256 se calcula sobre una serialización canónica del payload: claves ordenadas, encoding UTF-8 y representación estable de números. Detecta corrupción accidental; no prueba propiedad ni impide manipulación.

`schema_version` describe estructura. `content_version` describe compatibilidad del catálogo. No deben confundirse con versión visual o del ejecutable.

## 5. Forma inicial de Life Save

El payload de vida se separa por dominios:

```text
identity
protagonist
progression
inventory
loadout
neural
crew_references
world
factions
missions
economy
properties
time
rng_streams
resolved_operations
active_encounter
metadata
```

Cada módulo serializa una estructura de datos pura y versionable. Save Coordinator compone un snapshot consistente; no recorre nodos arbitrarios para descubrir qué guardar.

Inventario guarda instancias (`instance_id`, `definition_id`, estado y mods), no copias completas de definiciones. Al cargar, cada referencia se valida contra el catálogo compatible. Datos desconocidos se reportan y se conservan para diagnóstico; no se sustituyen silenciosamente.

`resolved_operations` registra resultados que no pueden aplicarse dos veces: recompensas de encuentro, transacciones locales y transformaciones de NG+. Se compacta mediante política futura que preserve operaciones todavía reintentables.

## 6. Escritura atómica y backups

Algoritmo obligatorio:

1. Adquirir lock lógico de esa vida; nuevas solicitudes se agrupan.
2. Solicitar snapshots inmutables a los módulos en un punto seguro.
3. Incrementar revisión en la copia propuesta.
4. Serializar de forma canónica y calcular checksum.
5. Escribir `life.tmp.json`, hacer flush y cerrar.
6. Reabrir temporal, parsear, validar esquema/checksum y comparar snapshot.
7. Si existe principal válido, rotarlo a `life.prev.json`.
8. Promover temporal a `life.json` mediante operación del adaptador de plataforma.
9. Reabrir principal y confirmar revisión/checksum.
10. Publicar `SaveCompleted`; liberar lock.

Antes de depender de la atomicidad de renombrado, probarla en Windows y Android. Si la plataforma no permite reemplazo atómico, el adaptador usa una secuencia con journal y recuperación equivalente.

Un error conserva principal y backup. Devuelve código, ruta lógica y etapa, sin incluir datos sensibles. No marca la revisión como confirmada.

## 7. Recuperación al iniciar

Orden de candidatos: principal válido, backup válido y temporal válido. Elegir la revisión válida más alta solo cuando la cadena de revisiones y el journal demuestren una escritura completa. Ante ambigüedad, iniciar con principal/backup seguro y ofrecer el temporal como recuperación explícita.

Casos:

- Principal válido: cargarlo; limpiar temporales obsoletos después de confirmar.
- Principal corrupto + backup válido: cargar backup, avisar y preservar el principal dañado con nombre de diagnóstico.
- Principal ausente + backup válido: recuperar backup.
- Temporal válido con promoción incompleta: recuperar según journal.
- Todos inválidos: mostrar error y permitir nueva vida o exportar diagnóstico; no sobrescribir archivos.
- Versión futura desconocida: rechazar en modo lectura y no modificar.

Nunca ocultar una recuperación bajo el mensaje “partida cargada” sin indicar que se usó backup.

## 8. Puntos seguros y autosave

Guardar después de cambios confirmados que importan:

- crear una vida;
- terminar viaje/WAIT/REST;
- resolver encuentro;
- aceptar/completar/fallar misión;
- cambiar equipamiento o cyberware;
- transacción económica local;
- transición de localización;
- suspensión de aplicación cuando el estado sea seguro.

Agrupar cambios cercanos mediante debounce corto sin perder el guardado obligatorio de una operación crítica. Settings puede guardarse por separado tras el cambio; abrir un menú no guarda ni consume tiempo mundial.

Durante escritura, UI puede continuar en operaciones no mutables; otra mutación crítica espera o forma parte del siguiente snapshot. No congelar la aplicación sin indicador cuando la escritura exceda el presupuesto previsto.

## 9. Encuentros, cierre y duplicación

Antes de entrar a combate se guarda checkpoint con `encounter_operation_id`. Al terminar, la aplicación construye `EncounterResult`, verifica que el operation ID no esté resuelto, aplica consecuencias al snapshot, registra el ID y guarda. Feedback/recompensa visible definitiva ocurre después de confirmar esa operación.

Si el juego se cierra:

- antes de aplicar resultado: vuelve al checkpoint/encuentro según soporte disponible;
- durante la escritura: principal o backup siguen válidos;
- después de aplicar: el operation ID impide repetir recompensa.

El soporte inicial puede restaurar el checkpoint previo. Reanudar exactamente a mitad del combate exige guardar tick, actores, acciones, contactos consumidos, buffer relevante y RNG. Hasta implementar y probar todo eso, la interfaz no promete “continuar exactamente”.

## 10. Account y modo offline

Account productivo será autoritativo en servidor durante sus fases. El cliente mantiene caché firmada/versionada suficiente para usar offline el roster ya validado. Estando offline:

- se puede jugar el RPG con roster disponible;
- no se puede ejecutar Recruitment ni comprar Cipher;
- no se inventa saldo ni pity local;
- cambios de Life se encolan para sincronización futura según contrato pendiente;
- un error de red no convierte una compra en éxito.

Receipt validation, idempotencia de servidor, rollback y conflictos de cloud pertenecen a fases 22–23. Esta especificación preserva la frontera y no selecciona proveedor.

## 11. Settings

Settings guarda controles, audio, gráficos, idioma, accesibilidad y niveles de Game Sense. Debe cargar incluso si no hay cuenta o vida válida. Valores desconocidos usan defaults documentados y conservan el archivo original si requiere migración.

Opciones críticas como haptics, flashes, shake, glitch y audio hallucinations se aplican al iniciar antes de mostrar feedback intenso.

Developer settings viven bajo el perfil development y nunca activan cheats en la build de distribución por una simple edición del archivo de jugador.

## 12. Migraciones

Solo existen migraciones secuenciales `vN → vN+1`. El pipeline:

1. Copia el archivo original.
2. Valida versión de entrada.
3. Ejecuta una transformación pura.
4. Valida versión de salida y invariantes.
5. Repite hasta la versión actual.
6. Guarda como nueva revisión; conserva copia pre-migración.

Cada migración tiene fixtures mínimos, caso realista, datos desconocidos y prueba de idempotencia donde aplique. No editar un save en sitio. Si falla, volver a la versión anterior y mostrar diagnóstico.

Cambiar valores de balance no requiere migración si el save guarda definition IDs. Cambiar significado, unidad o propiedad de un campo sí.

## 13. NG+, finales y archivo

Antes de final voluntario, muerte definitiva o NG+, crear snapshot nombrado e inmutable para recuperación. NG+ usa una matriz explícita de conservar/resetear basada en la sección 39 del maestro.

El transformador recibe Life anterior y referencias Account, produce nueva Life ID y un reporte de cada campo. Nunca borra Account ni modifica la vida fuente hasta validar la nueva.

Life Archive guarda resumen, final, estadísticas y referencias permitidas. La política de espacio/retención queda pendiente; nunca eliminar automáticamente una vida sin una decisión visible.

## 14. Seguridad y privacidad

- No guardar tokens, claves privadas o secretos de backend en Life/Settings.
- Cifrado local puede proteger privacidad casual, pero no sustituye autoridad de servidor.
- No registrar receipts completos, tokens o datos personales en logs.
- Sanitizar nombres de archivo; IDs internos determinan rutas.
- Límites de tamaño y profundidad evitan cargar archivos hostiles o dañados sin control.
- La importación de saves se valida como entrada no confiable.

## 15. Contrato del Save Coordinator

Operaciones mínimas:

```text
create_life(initial_state) -> SaveResult
load_life(life_id) -> LoadResult
save_life(life_id, expected_revision, reason) -> SaveResult
list_lives() -> LifeSummary[]
archive_life(life_id, reason) -> ArchiveResult
recover_life(life_id, candidate) -> RecoveryResult
save_settings(settings) -> SaveResult
load_settings() -> SettingsResult
```

Resultados incluyen `ok`, código estable, revisión, candidato utilizado y advertencias. UI no depende de excepciones o strings para decidir el flujo.

Solo Save Coordinator conoce archivos. Módulos conocen cómo convertir su estado a datos puros y validarlos.

## 16. Pruebas obligatorias

- Round-trip de una vida y Settings.
- Escritura crea principal legible y backup anterior.
- Fallo simulado en cada etapa conserva una copia válida.
- Principal corrupto recupera backup y preserva evidencia.
- Checksum incorrecto rechaza candidato.
- Versión futura no se sobrescribe.
- Migración por cada salto y fallo recuperable.
- IDs de contenido inexistentes producen diagnóstico.
- Reintento de EncounterResult no duplica recompensa.
- Account y Life nunca intercambian Cipher/Credits.
- Perfil development no aparece en player.
- Fecha del sistema no avanza tiempo mundial.
- Dos solicitudes cercanas mantienen orden de revisiones.
- Suspensión antes/durante/después de resolución de encuentro.

## 17. Implementación incremental

Foundation implementará primero Settings, Life mínima, envelope, checksum, escritura/backup, carga/recuperación y fixtures de fallo. Account será una interfaz con proveedor local sin compras. Cloud, monetización y autoridad remota se añadirán únicamente en sus fases.

No marcar el sistema como terminado hasta ejecutar las pruebas de corte de escritura en el almacenamiento real de Android.
