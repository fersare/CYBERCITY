# Validación técnica de Fase 0 — 2026-09-05

## Entorno comprobado

- Godot `4.7.2.stable.official.ed1daf0bf`.
- Godot Standard, GDScript y Compatibility.
- Windows con GPU NVIDIA GeForce RTX 4050 Laptop GPU y OpenGL 3.3 para esta prueba.
- Viewport de referencia 720 × 1280; ventana de desarrollo renderizada a 405 × 720.
- Export templates oficiales Standard 4.7.2 instaladas.

Esta máquina no define el dispositivo móvil mínimo. Las cifras de este documento son evidencia del entorno de desarrollo, no un objetivo de hardware para el producto.

## Resultados

1. Importación headless del proyecto: aprobada, sin errores de carga o análisis de scripts.
2. Arranque headless de la escena principal durante tres iteraciones: aprobado, sin errores.
3. Render de tres frames mediante Compatibility: aprobado, sin recortes visibles en 405 × 720.
4. Pruebas de dominio: `PASS: 3 Phase 0 checks`.
5. Exportación Windows debug: aprobada; se generaron ejecutable, wrapper de consola y PCK.
6. Arranque headless del ejecutable Windows exportado: aprobado, sin errores.

## Comportamiento cubierto por pruebas

- Hora inicial explícita.
- Avance del reloj mediante una acción positiva.
- Rechazo de costes de cero o negativos sin modificar el tiempo.
- Cambio de día y formato de hora.

## Pendiente

- Android SDK y adb.
- Preset y exportación Android.
- Instalación y prueba en teléfono.
- Métricas sostenidas de FPS, frame time y memoria.
- Pruebas automatizadas de escena/input; el render actual valida composición inicial.
