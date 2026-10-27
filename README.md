# Cyber City 2099

RPG móvil vertical en Godot. El proyecto integra los sistemas construidos hasta Fase 7 dentro de un primer recorrido de jugador: menú, creador de personaje, Nexus HUD, mapa, viaje, campo, advertencia y combate.

## Requisitos fijados

- Godot Engine Standard 4.7.2.
- Windows para desarrollo inicial.
- Renderizador Compatibility.

Godot se instaló mediante WinGet. Si una terminal que ya estaba abierta no reconoce `godot`, ciérrala y abre una nueva.

## Abrir el proyecto

```powershell
godot --editor --path .\game
```

También puedes importar `game\project.godot` desde el Project Manager.

## Ejecutar

```powershell
godot --path .\game
```

Controles:

- El menú permite continuar, crear una identidad, cargar, abrir Ajustes y consultar la Tienda.
- Nexus reúne Misiones, Mapa, Noticias, Mensajes, Mercado y Campo.
- La barra inferior abre Inventario, Cyberware y Perfil.
- Toca o haz clic dentro de la zona central para mover el marcador.
- Usa WASD o las flechas como entrada de desarrollo.
- `SCAN NODE` consume 15 minutos del mundo.
- `WAIT 30 MIN` consume 30 minutos del mundo.
- La detección enlaza Campo con la advertencia y el combate.

## Pruebas

```powershell
godot --headless --path .\game --script res://tests/run_tests.gd
godot --headless --path .\game --script res://tests/run_phase2_tests.gd
godot --headless --path .\game --script res://tests/run_phase3_tests.gd
godot --headless --path .\game --script res://tests/run_integration.gd
godot --headless --path .\game --script res://tests/run_music_tests.gd
godot --headless --path .\game --script res://tests/run_news_assets_tests.gd
```

La suite verifica guardados versionados, backups, recuperación, fallos de escritura, conflictos de revisión, aislamiento de perfiles y Account local, reloj por acciones, datos, eventos, Game Sense, logs, telemetría, semillas, localización, navegación, el catálogo de música con playlist TP aleatoria y las 50 imágenes panorámicas de Noticias. Android y rendimiento en dispositivo todavía están pendientes.

## Exportar la build de desarrollo para Windows

```powershell
New-Item -ItemType Directory -Path .\builds\windows -Force
godot --headless --path .\game --export-debug "Windows Desktop — Development"
```

La salida queda en `builds\windows` y no se añade a Git.

## Documentos

- `Cyber_City_2099_Master_Design.md`: fuente de verdad de diseño.
- `TECH_ARCHITECTURE.md`: propuesta técnica.
- `PHASE_0_EXECUTION_PLAN.md`: alcance, validación y criterios de cierre.
- `COMBAT_SPEC.md`: contrato de simulación y resolución del combate.
- `SAVE_SPEC.md`: propiedad, escritura, recuperación y migración de guardados.
- `ART_DIRECTION.md`: dirección visual propuesta y puertas de aprobación.
- `VISUAL_ASSET_CATALOG.md`: inventario maestro de imágenes, variantes y orden de producción.
- `TRANSITION_VISUAL_CATALOG.md`: placas ambientales para desplazamiento, eventos y Game Sense.
- `docs/MUSIC_AND_SUNO_PROMPTS.md`: catálogo conceptual y asignación del paquete musical importado.
- `docs/NEWS_IMAGE_CATALOG.md`: lote de 50 banners, etiquetas y reglas de selección para Noticias.
- `UX_VISUAL_SYSTEM.md`: recorrido canónico, Nexus HUD, lenguaje visual y reglas de recorte e integración.
- `ENVIRONMENT.md`: herramientas y evidencia del entorno.
- `PHASE_1_STATUS.md`: matriz de implementación y pendientes de Foundation/Core.
- `PHASE_2_STATUS.md`: implementación y pendientes del protagonista/RPG base.
- `PHASE_3_STATUS.md`: implementación, validación y límites del prototipo de combate.
