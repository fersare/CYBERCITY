# Entorno reproducible

Última comprobación: 2026-09-05.

| Componente | Estado |
| --- | --- |
| Sistema de desarrollo | Windows |
| Godot | Standard 4.7.2, instalado mediante `GodotEngine.GodotEngine` de WinGet |
| Lenguaje | GDScript con tipado estático |
| Renderizador | Compatibility |
| Git | Disponible; repositorio local inicializado en `main`; identidad de autor aún no configurada |
| Android SDK / adb | No comprobado como disponible |
| Export templates | Standard 4.7.2 instaladas en el perfil de Godot del usuario |
| Dispositivo Android | Pendiente de identificar y probar |

La versión exacta se fija en `game/project.godot` mediante `config/features`. El ejecutable instalado por WinGet queda bajo el directorio de paquetes del usuario y añade el alias `godot` a nuevas terminales.

## Evidencia requerida antes de cerrar Fase 0

- Resultado de importación headless sin errores. **Comprobado.**
- Resultado de la suite de pruebas. **3 comprobaciones aprobadas.**
- Ejecución visual en Windows. **Comprobada a 405 × 720 con Compatibility.**
- Instalación de export templates 4.7.2. **Comprobada.**
- Exportación e instalación en un teléfono Android disponible.
- Registro de resolución, versión de Android, memoria y métricas básicas del teléfono.

No se considera realizada una prueba móvil hasta ejecutarla físicamente.
