# Cyber City 2099 — Reestructuración inmersiva del Nexus

Fecha: 2026-09-06  
Estado: implementado y revisado visualmente en el viewport configurado del prototipo.

## Resultado

El Nexus dejó de reutilizar la cartografía global como fondo. Cada tema del dispositivo selecciona una ilustración vertical propia del interior tecnológico del Nexus, con reflejos urbanos en los bordes y un centro oscuro para conservar la lectura de botones y datos.

La capa ambiental `NexusAmbientTelemetry` permanece detrás del contenido y dibuja rutas, paquetes, pulsos, anillos y tres bandas de estado. Su snapshot usa hora, ubicación, vida, revisión, neural, créditos y secuencia de eventos existentes; los identificadores de red son decorativos y no modifican la partida.

Las transiciones reciben un contexto verificable desde `main.gd`. `NexusTransitionTelemetry` presenta rails laterales, paquetes en movimiento por rutas rectas hacia el enlace central, lluvia vertical de caracteres alfanuméricos tipo Matrix, ticker de etapas y datos de destino sobre el scrim. La lluvia es ambiental y deja libre el bloque central; no representa estadísticas jugables. La duración y el bloqueo de entrada de cada tipo de transición se conservan.

Las confirmaciones usan `NexusFingerprintPad`. El modo `SI // EJECUTAR` es el valor inicial; el switch alterna a `NO // RECHAZAR`, cambia la huella al color de peligro y mantiene la misma acción de contacto. Una pulsación de 0,8 s ejecuta la decisión, una liberación temprana reinicia y el modo NO cierra sin invocar el callback ni modificar `LifeState`.

## Assets

Los fondos se generaron como arte original sin texto, logos, botones, mapas ni personajes. Todos tienen 941 × 1672 píxeles y la misma intención de composición vertical:

- `game/assets/ui/nexus_hub_atmosphere_nexus_cyan_v1.png`
- `game/assets/ui/nexus_hub_atmosphere_vanta_violet_v1.png`
- `game/assets/ui/nexus_hub_atmosphere_aegis_amber_v1.png`
- `game/assets/ui/nexus_hub_atmosphere_mirage_rose_v1.png`

`NexusTheme.palette()` registra la ruta `hub_background` para cada tema. Si un tema no es válido, se conserva el fallback `nexus_cyan` existente.

Las capturas de validación quedan en `docs/reviews/visual-captures/`: las cuatro variantes del Nexus, transiciones de pestaña, mapa y viaje, confirmación SI/NO y huella durante una pulsación. Se generaron con el renderer gráfico de Godot para comprobar el resultado compuesto, no solo la importación de texturas.

## Validación

- Arranque e importación headless de Godot sin errores.
- Smoke visual: selección de los cuatro fondos, HUD Nexus, mapa, telemetría, transición y huella.
- Confirmación NO: callback no ejecutado y vida sin cambios.
- Confirmación SI: callback ejecutado una sola vez después de completar la pulsación.
- Integración: navegación y carrusel principal conservan el tema activo.
- Resoluciones verificadas por las pruebas existentes: 720 × 1280 y 540 × 960.
- Los fondos se comprobaron a 941 × 1672 y las capturas se generaron con la configuración vertical del proyecto; el layout queda cubierto por las verificaciones 720 × 1280 y 540 × 960.
