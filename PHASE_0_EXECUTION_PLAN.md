# Cyber City 2099 — Plan de ejecución de Fase 0

Fecha: 2026-09-05. Estado: planificación preparada; Fase 0 todavía abierta.

Referencias: [Master Design](Cyber_City_2099_Master_Design.md) y [Arquitectura técnica](TECH_ARCHITECTURE.md).

## 1. Resultado buscado

Convertir el diseño macro en una base técnica verificable, con decisiones trazables, interfaces iniciales y alcance reducido para comprobar el juego. Entregar documentos no significa haber construido ni probado el motor del juego.

La Fase 0 define arquitectura y prepara el proyecto. La Fase 1 implementa Foundation/Core. El primer prototipo jugable combina fundamentos con subconjuntos de Player, Combat y World de las fases 2, 3 y 6; no cierra por adelantado esas fases completas.

## 2. Estado comprobado

- Carpeta real: `C:\Users\fer06\Desktop\CyberCity`.
- Al iniciar este trabajo existía únicamente el documento maestro.
- Git está disponible en PATH.
- Godot y adb no fueron encontrados por nombre en PATH. Esto no demuestra que no estén instalados en otra carpeta.
- No hay proyecto ejecutable, exportación Android, tests ni mediciones realizadas.
- El maestro enumera fases 0–32: 33 etapas contando la preparación.

## 3. Decisiones de trabajo

Propuesta operativa: Godot 4 estándar, GDScript tipado, Compatibility y prueba inicial en Android. Referencia visual provisional: 720 × 1280 portrait. Windows será el entorno diario de desarrollo.

Estas decisiones figuran como propuestas técnicas en la arquitectura. La siguiente ejecución puede validarlas mediante un proyecto pequeño; no requieren reescribir el canon. Una elección distinta de plataforma o motor por el usuario sustituye estos supuestos antes de hacer inversión sustancial en código.

Datos que deberán concretarse para validar móvil: teléfono disponible, versión de Android, memoria y si iOS es necesario desde la primera entrega. La documentación y los tests de dominio pueden avanzar sin ellos; las pruebas físicas no pueden darse por realizadas.

## 4. Trabajo de Fase 0

| Paso | Entregable | Criterio de aceptación | Dependencia |
| --- | --- | --- | --- |
| 0.1 Consolidación | Arquitectura y este plan | Reglas canónicas identificadas, propuestas separadas de pendientes | Maestro |
| 0.2 Entorno | Registro de versión de motor, templates y herramientas | Ejecutar motor elegido; reproducir versión; identificar ruta real | Propuesta de motor |
| 0.3 Repositorio | Git local, ignores y estructura mínima | `git status` limpio tras snapshot; sin cachés, saves ni secretos | Entorno disponible |
| 0.4 Prueba técnica | Escena portrait con input y capas de prueba | Abre en Windows; exportación de prueba en Android si dispositivo disponible | 0.2–0.3 |
| 0.5 Contratos | Tipos iniciales de LifeState, acciones, datos y guardado | Un único propietario por estado; IDs estables y versiones explícitas | Arquitectura |
| 0.6 Especificaciones acotadas | Combat/Save specs del prototipo | Reglas de borde y recuperación suficientemente precisas para implementar | 0.5 |
| 0.7 Revisión | Registro de decisiones y pendientes | Evidencia de lo probado; ninguna contradicción conocida sin resolver | Pasos anteriores |

Cada decisión técnica significativa se registrará en `docs/decisions/` con contexto, elección, consecuencias, estado y condición de revisión. Crear solo los registros necesarios. No generar carpetas vacías para las 33 etapas ni stubs que aparenten sistemas terminados.

## 5. Primer recorrido jugable

Duración orientativa de prueba: 3–5 minutos; no objetivo de duración de la run final.

1. Abrir menú, ajustar volumen/feedback y crear vida de prueba.
2. Entrar a una localización pequeña por capas y moverse mediante toque.
3. Interactuar con un nodo y detectar un enemigo de entrenamiento.
4. Pasar a una instancia de combate manteniendo el estado del mapa.
5. Atacar, esquivar, bloquear y ejecutar parry contra un ataque anunciado.
6. Resolver victoria o derrota de prueba, regresar y aplicar resultado una sola vez.
7. Guardar, cerrar y continuar conservando estado, ajustes y reloj mundial.

Usar un protagonista aislado como fixture técnico inicial de combate. El sistema completo conserva protagonista + 2 compañeros; este fixture no redefine la composición del producto. El próximo hito de Crew verificará las tres plazas y permanencia del protagonista.

## 6. Alcance concreto del prototipo

### Foundation — subconjunto de Fase 1

- Bootstrap con dependencias explícitas, menú y ajustes persistentes.
- Datos de fixtures validados y catálogo separado de instancias.
- Perfil de desarrollo y Life Save versionado con backup.
- Reloj mundial por acciones y semillas/flujos RNG separados.
- Input abstracto táctil/desktop y UI adaptable a safe area.
- Game Sense mínimo y panel de debug para abrir encuentros y restaurar fixtures.
- Claves de localización para textos visibles, sin prometer traducciones completas.

### Player y Combat — subconjuntos de fases 2 y 3

- HP, stamina y arma de entrenamiento; sin creación avanzada ni árboles completos.
- Máquina de estados: idle, startup, active, recovery, dodge, block, stagger y defeated.
- Un enemigo, un ataque con telegraph, un objetivo y feedback de impacto.
- Timing y costes configurables; rechazo de acciones inválidas sin gastar recursos.
- Resultado único de encuentro y restauración segura al volver al mapa.

Antes de implementar, `COMBAT_SPEC.md` del prototipo definirá prioridad cuando coinciden golpe/parry, coste al iniciar acción, invulnerabilidad, buffer de input, interrupciones y política de hit stop. Las cifras serán fixtures provisionales.

### LocalMap — subconjunto de Fase 6

- Una localización, tres capas visuales de placeholder y zona caminable.
- Un punto interactivo y transición al encuentro.
- Estado persistente del encuentro resuelto; no regenerar recompensa al recargar.
- No generar todavía el mapa completo ni distritos definitivos.

### Diferido

World Director completo, gacha, compras, backend, facciones, romances, NG+, arte final, catálogo masivo, economía completa, cyberware/NIDS y contenido narrativo largo pertenecen a sus etapas. Los contratos básicos dejan espacio para integrarlos, sin implementar anticipadamente sus comportamientos.

## 7. Matriz de verificación

| Caso | Evidencia esperada | Momento |
| --- | --- | --- |
| Abrir inventario/ajustes y esperar | Mismos minutos mundiales antes y después | Foundation |
| Confirmar viaje de fixture | Coste configurado aplicado una vez; repetir operación no duplica | Foundation |
| Semilla reproducible | Misma secuencia con misma versión; efectos visuales no cambian loot | Foundation |
| Guardar y cargar | Igualdad semántica de estado, RNG y ajustes | Foundation |
| Principal corrupto | Recuperación desde backup y aviso, sin borrar archivo dañado | Foundation |
| Versión futura de save | Rechazo explicativo sin sobrescritura | Foundation |
| Contenido inválido | Error de archivo/ID/campo, sin entrada silenciosa al juego | Foundation |
| Ataque sin stamina | Rechazo, sin daño ni saldo negativo | Combat |
| Parry en límites | Casos antes, dentro y después de ventana con ticks controlados | Combat |
| Derrota/victoria repetida | Una resolución y una recompensa por encuentro | Combat |
| Vuelta al mapa | Posición y estado del nodo conservados | LocalMap |
| Suspender y reabrir | Política documentada de snapshot/checkpoint, sin doble loot | Prototipo móvil |
| Feedback reducido | Misma mecánica con vibración/shake desactivados | Game Sense |
| Pantallas 9:16, 19.5:9, 20:9 | Controles visibles sin recorte; safe area probada | UI y teléfono |
| Sesión sostenida de combate | FPS, p95 de frame, memoria y observaciones tras 15 min | Teléfono |
| Perfil de desarrollo | Ningún archivo ni saldo compartido con perfil de jugador | Foundation |

Las pruebas de límite usan reglas y resultados esperados, no capturas que solo reproduzcan la implementación. El proyecto se importará y los tests ejecutarán desde una copia limpia al cerrar el hito. La revisión visual y táctil complementa los tests; no puede reemplazarse con una ejecución headless.

## 8. Criterios de cierre

### Fase 0

- [x] Documento maestro localizado y reglas centrales identificadas.
- [x] Propuesta de arquitectura escrita.
- [x] Alcance inicial y matriz de verificación escritos.
- [x] Versión exacta de motor y templates fijadas y ejecutadas.
- [x] Repositorio Git local preparado en `main`, con ignores y atributos.
- [ ] Primer commit registrado; falta una identidad Git del usuario en este equipo.
- [x] Prueba técnica portrait realizada; limitaciones de exportación documentadas.
- [x] Contratos y especificaciones acotadas de combate/guardado preparados.
- [x] Revisión de arquitectura y pendientes registrada.

### Primer prototipo jugable

- [ ] Recorrido completo repetible desde instalación/inicio limpio.
- [ ] Validaciones funcionales correspondientes aprobadas.
- [ ] Guardado/recuperación sin pérdida silenciosa ni recompensas duplicadas.
- [ ] Prueba en teléfono y datos de rendimiento registrados.
- [ ] Revisión del usuario sobre controles y claridad del combate.

No marcar la Fase 0 ni el prototipo completos solo por tener estos documentos. Si falta hardware, registrar la prueba como pendiente y avanzar en trabajo independiente.

## 9. Orden posterior

Tras la Fase 0: completar Foundation, construir el fixture de combate y conectar la localización. Validar sensación de juego antes de expandir sistemas. Después retomar las fases acumulativas del maestro, registrando cuáles subconjuntos se adelantaron y cuáles faltan.

El núcleo inicial no debe depender de internet ni de cobros. En Fase 10 el gacha se prueba con moneda simulada y perfil separado. En fases 22–23 se implementa autoridad real de cuenta y transacciones, con su propia revisión; un proveedor de desarrollo nunca se convierte automáticamente en proveedor productivo.

## 10. Trabajo posterior

El primer bloque de Foundation/Core fue implementado el 2026-09-05. Su estado y validación se registran en `PHASE_1_STATUS.md`.

`main.gd` quedó como presentación de las vistas técnicas. Bootstrap compone los servicios y los módulos de dominio/persistencia permanecen separados.

Los pendientes diferidos por el usuario continúan siendo el primer commit Git y la validación Android.
