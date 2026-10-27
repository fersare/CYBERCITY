# Revisión arquitectónica de Fase 0 — 2026-09-05

Resultado: **aprobación condicionada para comenzar Foundation/Core**.

## Alcance revisado

- Master Design y reglas canónicas.
- Arquitectura técnica.
- Plan de Fase 0.
- Especificaciones de combate, guardado y dirección artística.
- Proyecto Godot mínimo, reloj por acciones, escena portrait, tests y exportación Windows.

## Conclusiones

No se detectaron contradicciones críticas con el Master Design. Las fronteras Account/Life/Settings, combate/mundo, dominio/presentación y datos/código están definidas. El proyecto técnico demuestra motor, renderizador, layout vertical e input sin afirmar que contiene sistemas finales.

La arquitectura puede avanzar a Fase 1 si se mantienen estas condiciones:

- `main.gd` es un arnés de prueba. Debe dividirse en Bootstrap, aplicación y presentación antes de acumular sistemas.
- UI, colores y polígonos actuales permanecen PLACEHOLDER según `ART_DIRECTION.md`.
- Guardado se implementa detrás de Save Coordinator; ningún módulo escribe archivos por su cuenta.
- Combate usa ticks y eventos semánticos; animación/Game Sense no decide reglas.
- Valores provisionales viven en datos versionados.
- Android se mide antes de afirmar compatibilidad o rendimiento móvil.

## Decisiones aceptadas para implementación

| Decisión | Estado | Revisión |
| --- | --- | --- |
| Godot Standard 4.7.2 | Aceptada para prototipo | Final de Foundation y prueba Android |
| GDScript tipado | Aceptada | Si tooling o rendimiento muestran limitación concreta |
| Compatibility | Aceptada para 2D por capas | Vertical slice visual en teléfono |
| 720 × 1280 | Referencia provisional | Gate B/E y ratios reales |
| 60 Hz lógico en combate | Propuesta implementable | Profiling móvil y pruebas de sensación |
| JSON versionado para saves iniciales | Propuesta implementable | Tamaño, velocidad y recuperación real |

## Riesgos abiertos

1. **Android sin validar.** No hay SDK/adb ni teléfono identificado. Impacto: alto para plataforma principal.
2. **Guardado todavía no implementado.** El contrato existe, falta probar fallos durante escritura y almacenamiento Android.
3. **Combate todavía no implementado.** Timings están especificados, sensación y controles necesitan prototipo físico.
4. **Ejecución artística pendiente.** El usuario propuso novela gráfica tecnológica con estética anime cyberpunk. Falta revisar variantes visuales dentro de esa base; el Gate A impide convertir la maqueta técnica en estética final.
5. **Main de prototipo concentra UI.** Aceptable para prueba; no debe convertirse en GameManager.
6. **Git sin identidad/commit inicial.** Repositorio preparado, historial aún no establecido.
7. **Dispositivo mínimo pendiente.** No existen presupuestos de memoria y carga aprobados.

## Deuda permitida del prototipo

- UI creada por código y assets geométricos.
- Un único reloj simple sin persistencia.
- Solo tres tests de dominio.
- Sin localización real, audio, haptics, Save Coordinator ni catálogo.

Esta deuda se permite únicamente porque está marcada y acotada. Foundation no puede declararse completa con ella.

## Criterios de entrada a Fase 1

- Especificaciones de combate/guardado disponibles: cumplido.
- Revisión arquitectónica registrada: cumplido.
- Motor/importación/exportación Windows verificadas: cumplido.
- Placeholders protegidos por gate visual: cumplido.
- Identidad Git y primer commit: pendiente administrativo.
- Android: puede avanzar trabajo independiente; no puede cerrarse validación móvil.

## Próximo cambio recomendado

Implementar Foundation en este orden: Bootstrap/composición, modelos de estado, catálogo/validación, Settings Save, Life Save mínimo, reloj por acciones persistente, eventos semánticos, Game Sense básico y Developer Profile. Cada bloque debe añadir pruebas del contrato correspondiente.
