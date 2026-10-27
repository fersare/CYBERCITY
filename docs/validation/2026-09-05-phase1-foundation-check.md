# Validación de Fase 1 Foundation/Core — 2026-09-05

Entorno: Godot Standard 4.7.2, GDScript tipado, Compatibility, Windows.

## Comandos

```powershell
godot --headless --editor --path .\game --quit
godot --headless --path .\game --script res://tests/run_tests.gd
godot --headless --path .\game --quit-after 5
godot --headless --path .\game --export-debug "Windows Desktop — Development"
```

## Resultado

- Scripts y recursos importados sin errores.
- Bootstrap inició con servicios compuestos y perfil development.
- 79 comprobaciones Foundation aprobadas.
- La misma Life ID fue cargada en ejecuciones posteriores.
- Render inicial aprobado a 405×720 con Compatibility.
- Exportación `CyberCityFoundation.exe` y arranque headless aprobados.

## Casos cubiertos

- Settings: round-trip, backup, JSON corrupto, preservación de evidencia y esquema futuro.
- Life: creación, rechazo de duplicado, carga, seed/hora, actualización y conflicto de revisión.
- Fallos inyectados antes del temporal, tras verificarlo y después de rotar backup: principal anterior conservado.
- Payload alterado: checksum rechazado.
- Perfiles development/player separados físicamente.
- Catálogo Action Time válido e inválido.
- Tiempo persistido antes de comunicar éxito; rechazo sin avance.
- Eventos secuenciados y Game Sense respetando haptics desactivados.
- RNG reproducible y streams independientes.
- Localización ES/EN y SceneRouter.
- Logs JSONL: creación, append y eliminación de contexto sensible.
- Telemetría local: escritura y persistencia de contadores.
- Frontera Account local: perfil aislado, sin autoridad, compras ni moneda premium inventada.

## Pendiente en otro entorno

- Android: exportación, instalación, suspensión durante escritura, safe area, haptics y sesión sostenida.
