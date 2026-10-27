# ADR-0001 — Motor, lenguaje y renderizador iniciales

Estado: aceptado para la prueba técnica; revisar al final de Fase 0. Fecha: 2026-09-05.

## Contexto

Cyber City 2099 se diseña primero para móvil vertical, con escenarios 2.5D falsos, UI táctil, combate en tiempo real y muchos sistemas dirigidos por datos. El repositorio aún no contenía código.

## Decisión

Usar Godot Engine Standard 4.7.2, GDScript tipado y Compatibility para la primera prueba. Windows es el entorno de trabajo y Android la primera plataforma móvil de validación.

## Consecuencias

- La lógica puede ejecutarse en modo headless y la escena usa herramientas 2D nativas.
- Compatibility prioriza alcance de hardware y encaja con el prototipo 2D por capas.
- Efectos que requieran funciones avanzadas del renderizador deberán justificarse con una prueba móvil.
- iOS queda contemplado en las abstracciones, pero su exportación requiere una futura prueba en macOS/Xcode.
- Un cambio de motor después de producir escenas y contenido tendrá un coste alto; revisar ahora con evidencia.

## Condiciones de revisión

Revisar si el prototipo no alcanza claridad visual o rendimiento objetivo en el teléfono de referencia, si un plugin móvil esencial no es viable o si el pipeline artístico demuestra una limitación concreta. Registrar mediciones antes de cambiar.
