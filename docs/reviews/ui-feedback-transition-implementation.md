# Cyber City 2099 — Feedback, confirmaciones y transiciones

Fecha: 2026-09-06.

## Implementado

- `Nexus LINK` cubre la navegación entre ventanas, pestañas principales y zoom global/sector del mapa. También aparece al salir del menú hacia creador, carga, tienda o ajustes; la primera carga del menú no interrumpe al jugador.
- El barrido de carga usa fondo negro azulado, línea de escaneo, progreso segmentado y etiqueta del módulo.
- El gesto lateral conserva la dirección visual del cambio de pestaña.
- Las placas narrativas de viaje, detección, NIDS y combate entran con un fundido animado.
- Nueva partida, cargar otra vida, salir al menú, equipar, desequipar, instalar y retirar cyberware, viajar, descansar y avanzar tiempo muestran confirmación antes de ejecutar el cambio.
- Ajustes incluye `GUARDAR VIDA` con una capa de escritura y verificación visible.
- Guardados de mundo, equipo, Neural y Settings dejan un estado explícito de guardado o error.
- El creador de personaje confirma el descarte de una identidad sin guardar.
- Las confirmaciones usan un modal propio `NEXUS // CONFIRMACIÓN DE PROTOCOLO`: scrim, trama magenta, marco de placa, línea de protocolo, barrido de escaneo, texto de estado y botones `CANCELAR`/`CONFIRMAR` con `CyberButtonFX`. Ya no se usa el diálogo nativo de Godot.

## Decisiones de experiencia

- Las acciones de combate rápidas no abren modal; muestran aceptación o rechazo en la línea de estado.
- Abrir una ventana usa una transición visible de aproximadamente 2,1 s: entrada gradual, canal de datos, verificación de dependencias, aplicación visual, doble barrido de escaneo y salida suave con progreso `NEXUS LINK`. La pantalla negra más intensa se reserva para una carga de datos, una vida, un mapa o una ruta importante.
- Las transiciones narrativas siguen usando las imágenes existentes y no sustituyen el mapa ni los sistemas de juego.
- El control de intensidad de efectos de Settings queda preparado para reducir glitch, flashes, vibración y movimiento en una iteración posterior.

## Verificación

- Importación headless Godot 4.7.2: aprobada.
- Arranque de escena principal: aprobado.
- Foundation: 100 comprobaciones.
- Fases 2–7: 504 comprobaciones.
- Total: 604 comprobaciones aprobadas.
- Integración: 0 fallos.
- El arranque se mantiene sin advertencias de anclajes en `TransitionDirector` y `CyberConfirmation`.
