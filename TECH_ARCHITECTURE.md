# Cyber City 2099 — Arquitectura técnica

Fecha: 2026-09-05. Estado: arquitectura de Fase 0 con prueba técnica inicial implementada.

Referencia normativa: [Master Design](Cyber_City_2099_Master_Design.md), especialmente secciones 11, 21, 25, 27, 35 y 39–48. Este documento concreta una arquitectura; no convierte decisiones de diseño pendientes en canon. Ante conflicto, prevalece el Master Design.

## 1. Base técnica propuesta

| Decisión | Propuesta | Estado y validación |
| --- | --- | --- |
| Motor | Godot Standard 4.7.2 | Fijado para el prototipo; importación, render y exportación Windows verificados |
| Lenguaje | GDScript con tipado estático | Propuesta: integración directa con escenas y lógica verificable sin interfaz |
| Renderizador | Compatibility | Propuesta inicial para 2D por capas; validar transparencias y efectos en Android |
| Primera plataforma de prueba | Android; Windows para desarrollo | Supuesto operativo, no exclusión de iOS |
| iOS | Mantener abstracciones de plataforma | Exportación necesita macOS y Xcode; recursos y calendario pendientes |
| Lienzo de referencia | 720 × 1280, portrait | Provisional; no fija resolución física ni arte final |
| Simulación de combate | Paso fijo inicial de 60 Hz | Provisional, independiente del frame de presentación |
| Datos de contenido | JSON validado, recursos de Godot para presentación | Propuesta; definiciones no contienen estado de partida |
| Backend | Contrato de servicio y proveedor local de desarrollo | Tecnología y despliegue diferidos a su fase |

La elección de Godot es una inferencia de adecuación al proyecto: el primer objetivo usa escenas 2D, controles táctiles, UI y lógica sistémica. No depende de renderizado 3D avanzado. Compatibility ofrece una base apropiada para experimentar con ese alcance. Si el prototipo evidencia una necesidad técnica que no cubre, registrar la prueba y revisar esta decisión antes de producir contenido masivo.

No se ha realizado un benchmark comparativo de motores. La versión exacta, dispositivo mínimo y viabilidad de plugins de compras/haptics siguen abiertos. La compatibilidad del motor con un teléfono no equivale a rendimiento aceptable del juego.

## 2. Límites canónicos

- Mundo local 2.5D falso con fondos por capas y coordenadas internas; mapa visual artístico.
- Combate táctico en tiempo real; protagonista siempre presente y equipo final de protagonista + 2 Crew.
- Reloj mundial por acciones; abrir inventario o cerrar la aplicación no consume tiempo mundial.
- RPG offline-first; compras, propiedad y Recruitment productivo validados online.
- Cuenta, vida y ajustes separados; muerte o NG+ no borran roster, Cipher ni pity.
- Generación mediante reglas, datos y semillas; ninguna dependencia de IA en runtime.
- Developer Mode con guardados separados; Game Sense desacoplado de reglas y presente desde Fase 1.
- Configuración para todos los valores provisionales; ningún GameManager concentra el juego entero.

## 3. Capas y dirección de dependencias

1. **Dominio:** reglas, estructuras de estado y cálculos. No conoce botones, audio, rutas de escena ni HTTP.
2. **Aplicación:** coordina operaciones completas como viajar, resolver un encuentro o guardar.
3. **Adaptadores:** persistencia, cuenta, reloj de dispositivo, input, audio e integración móvil.
4. **Presentación:** escenas, animaciones, HUD y paneles de desarrollo. Envía comandos y representa resultados.

La raíz de composición crea servicios y conecta dependencias explícitas. Preferir objetos tipados; usar nodos donde exista ciclo de vida de escena. Un autoload de arranque puede conectar el proyecto, pero no debe contener reglas de combate, economía o misiones. No introducir un framework genérico ni ECS sin una necesidad medida.

| Módulo | Estado o responsabilidad propia | Comunicación |
| --- | --- | --- |
| Core/Data | Catálogos validados y resolución de IDs | Lectura por módulos de dominio |
| Core/Time | Minutos mundiales y acciones temporales confirmadas | Ordena ticks estratégicos |
| Core/Save | Versiones, snapshots, recuperación y migraciones | Recibe estados serializables |
| Player | Protagonista y progresión | Expone atributos calculados |
| Combat | Encuentro, actores, ventanas, daño y resultado | Recibe snapshot; entrega resultado |
| Neural | Carga, capacidad, estrés y degradación | Modificadores y eventos de estado |
| Crew | Composición y estado de compañeros | Proporciona actores de combate |
| Inventory/Economy | Instancias de objetos y Credits | Operaciones validadas con saldo suficiente |
| World | Localizaciones, distritos y simulación agregada | Consume acciones temporales e impactos |
| Missions/Factions | Objetivos, consecuencias y relaciones | Procesa resultados ya confirmados |
| Recruitment/Online | Contratos de cuenta, pity y propiedad | Servidor autoritativo en producción |
| GameSense | Traducción de eventos a feedback | Nunca determina daño ni recompensas |
| Developer | Herramientas y fixtures | Usa comandos de aplicación en perfil separado |

Un módulo modifica únicamente su estado. Las operaciones que abarcan varios módulos se coordinan en aplicación. Evitar que World Director invoque botones o que una animación conceda loot.

## 4. Comandos, eventos y consistencia

Un comando solicita un cambio y puede fallar: `Attack`, `Travel`, `ResolveEncounter`, `SaveLife`. Un evento informa de un cambio confirmado: `DamageApplied`, `WorldTimeAdvanced`, `EncounterResolved`.

Cada operación relevante incluye `operation_id`, `life_id` y versión esperada del estado cuando corresponde. El resultado expresa éxito o un error tipado; UI muestra el error sin inventar un éxito local. Los eventos incluyen versión de payload y IDs, nunca referencias a nodos que puedan desaparecer.

Usar llamadas directas para consultas y coordinación que requiera resultado inmediato; señales locales dentro de una escena. Reservar el bus compartido para hechos entre módulos. Procesar eventos en orden estable y evitar emisiones recursivas durante una transacción. Suscriptores desconectados al liberar escenas.

Ejemplo: `ResolveEncounter` valida el identificador del encuentro, construye el nuevo estado de vida con recompensa y coste temporal, registra su resolución y persiste un snapshot consistente. Solo entonces publica hechos para UI y Game Sense. Reintentar el mismo identificador no vuelve a entregar recompensa. Un fallo de escritura mantiene el snapshot anterior y permite reintento explícito.

## 5. Dos relojes

**Combate:** reloj de simulación local, con ticks enteros. Startup, Active, Recovery, esquiva y parry se evalúan sobre ese reloj. Las animaciones representan su estado. Hit stop tiene una política explícita y compartida para actores y ventanas; no altera por accidente el reloj mundial. Pausar/suspender congela el encuentro.

**Mundo:** minutos enteros acumulados por acciones confirmadas. Viaje, descanso o actividad aportan un coste de datos. Las vistas de inventario, ajustes, mapa y Recruitment no lo modifican. No calcular progreso mundial a partir de la hora del sistema ni de días fuera de la aplicación.

El coste mundial de una misión/encuentro está pendiente de balance: inicialmente será una propiedad del fixture. No convertir automáticamente segundos reales de combate a minutos mundiales.

Al avanzar mucho tiempo, procesar eventos vencidos cronológicamente y por prioridad/ID como desempate. Limitar trabajo por lote y continuar hasta alcanzar el objetivo antes de aceptar otra acción mundial. La fragmentación de procesamiento no puede omitir eventos. World Director futuro usa simulación agregada y protecciones narrativas.

## 6. Datos y aleatoriedad

Definiciones con IDs estables en `snake_case`, prefijadas por tipo: `weapon_training_blade`, `enemy_training_guard`, `location_test_alley`. Los IDs del prototipo son fixtures técnicos y no nombres canónicos del universo.

Separar definición (`weapon_id`, daño base, ventanas, coste de stamina, tags) de instancia (`instance_id`, definición, condition y mods). El catálogo es inmutable durante una sesión. Validar al cargar:

- Campos obligatorios, tipos, versiones y valores finitos.
- IDs duplicados, referencias inexistentes y claves desconocidas.
- Rangos: tiempos y costes no negativos, HP máximo positivo, porcentajes dentro de límites.
- Reglas cruzadas: duración de Active válida, rol conocido y recursos de presentación existentes.

Los errores señalan archivo, ID y campo. No sustituir datos inválidos silenciosamente por valores arbitrarios.

Mantener flujos RNG separados para combate, loot, misiones y mundo; persistir semilla y estado de cada flujo. La misma secuencia y versión de reglas debe ser reproducible. RNG visual no altera resultados. No prometer replay bit a bit entre versiones del motor. El gacha de producción usa autoridad del servidor, nunca la semilla mundial.

## 7. Persistencia

| Capa | Contenido | Autoridad |
| --- | --- | --- |
| Account | Roster, Neural Links, Cipher, Black Credits, pity, garantía, cosméticos y compras | Servidor futuro; caché local para uso offline del roster |
| Life | Protagonista, inventario, Credits, facciones, misiones, mundo, tiempo y RNG | Estado local del RPG, sincronización futura definida aparte |
| Settings | Controles, audio, gráficos y accesibilidad | Dispositivo |

Envelope propuesto: `schema_version`, `content_version`, `profile_id`, `life_id` cuando corresponda, `revision`, `payload` y checksum. Hora de escritura solo para diagnóstico, nunca para simular el mundo. El checksum detecta daños accidentales; no acredita propiedad ni evita manipulación.

Rutas conceptuales bajo `user://profiles/development/` y `user://profiles/player/`. Producción no carga datos de desarrollo. No compartir saldos entre proveedores. Nunca guardar secretos de servidor en el cliente.

Escritura: serializar snapshot consistente → temporal en el mismo volumen → comprobar lectura/validación → conservar copia anterior válida → reemplazar principal. Verificar comportamiento de reemplazo en cada plataforma. Al arrancar, validar principal y después backup; si ambos fallan, informar y ofrecer nueva vida sin sobrescribir los archivos dañados. Una versión futura desconocida se rechaza sin alterar el archivo.

Migraciones secuenciales `vN → vN+1`, ejecutadas sobre copia, con fixture anterior y comprobación de equivalencia semántica. Persistir claves de operaciones resueltas necesarias para evitar doble loot. Definir retención antes de que el historial crezca indefinidamente.

Primero guardar en límites seguros. Antes de llamar al prototipo compatible con sesiones móviles, probar suspensión y recuperación del encuentro: snapshot de actores, tick, ventanas, RNG e identificador, o checkpoint explícito previo al combate que no duplique recompensas. La política elegida se documentará en la especificación de combate.

NG+ será una transformación explícita con matriz de conservar/resetear y snapshot previo. No implementarlo mediante borrar todo y reconstruir la cuenta. La sección 39 del maestro rige la futura matriz; colección conservada y estado de vida requieren todavía una especificación detallada.

## 8. Escenas, entrada y presentación

Escenas iniciales previstas: Bootstrap, MainMenu, Settings, LocalMapTest, CombatTest y DeveloperPanel. El mapa mantiene un estado serializable independiente de su escena para poder volver del combate sin regenerar enemigos o contenedores.

Capas locales: fondo, plano jugable y primer plano. Colisiones, navegación y nodos de interacción usan coordenadas propias. La interfaz usa anchors/containers y área segura obtenida del dispositivo; no posicionar botones únicamente con píxeles absolutos.

Acciones abstractas de input: atacar, esquivar, bloquear, seleccionar objetivo, interactuar y pausar. Mouse/teclado sirven para desarrollo; touch debe recorrer las mismas reglas. Consumir la entrada de UI antes de movimiento. Comprobar que mantener block y tocar otra acción no produzca pulsaciones fantasma.

720 × 1280 es referencia de diseño, con adaptación de alto y márgenes para 19.5:9 y 20:9. No estirar sprites de forma no uniforme. Legibilidad y tamaño físico de controles requieren prueba en teléfono.

## 9. Game Sense y accesibilidad

Desde Fase 1, eventos semánticos se traducen mediante perfiles de feedback. Perfiles iniciales: interacción confirmada, error de acción, daño recibido y parry. Audio, animación, vibración y efectos visuales tienen intensidades configurables y presupuesto de concurrencia.

Haptics usa adaptador: implementación móvil y fallback sin vibración. Desactivar haptics, shake o destellos no elimina información esencial. Cada ataque conserva señal visual legible y aviso sonoro opcional. Efectos neurales complejos quedan para su fase, con reducción de intensidad y prioridades previstas desde el contrato.

## 10. Organización propuesta

```text
CyberCity/
  Cyber_City_2099_Master_Design.md
  TECH_ARCHITECTURE.md
  PHASE_0_EXECUTION_PLAN.md
  docs/decisions/
  game/
    project.godot
    core/{data,time,save,events}/
    player/
    combat/
    world/
    ui/
    game_sense/
    developer/
    content/{definitions,fixtures}/
    assets/{sprites,backgrounds,audio,fonts}/
    tests/
  tools/
```

Árbol futuro, no archivos ya implementados. Crear otros módulos al necesitarlos. Código y archivos en inglés; documentación en español; texto visible mediante claves de localización desde Fase 1. No introducir nombres de nodos como identificadores persistentes.

Git local con commits por cambio verificable; excluir `.godot/`, exportaciones, saves y credenciales. Mantener `.uid` y metadatos necesarios para referencias según la versión fijada. No almacenar fuentes gráficas enormes sin definir primero su política de versionado.

## 11. Pipeline y verificación

Arte inicial: placeholders explícitos, suficiente contraste y siluetas claras. Registrar para cada recurso origen, licencia, dimensiones, pivote y uso. Los fondos finales se producirán por capas; validar alpha/overdraw y memoria antes de aumentar resolución. No producir roster masivo antes de validar el pipeline de un personaje.

Probar dominio sin escenas con runner headless del motor elegido. Prioridades: tiempo por acciones, ventanas de combate, coste de stamina, persistencia/recuperación, idempotencia y validación de datos. Una comprobación de importación no sustituye jugar el prototipo.

Objetivo provisional: 60 FPS para combate en el teléfono de referencia, con frame budget aproximado de 16.7 ms. Registrar mediana y percentil 95, memoria y sesión sostenida de 15 minutos. Aún no hay presupuesto de memoria ni dispositivo mínimo aprobado: establecerlos con mediciones, sin declarar rendimiento validado desde Windows.

## 12. Fuentes técnicas y asuntos abiertos

Consultadas el 2026-09-05; la documentación estable puede cambiar. Fijar documentación/versiones al implementar.

- [Renderizadores Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html): Compatibility como punto de partida para 2D y hardware amplio.
- [Tipado estático GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html): base del lenguaje propuesto.
- [Exportación iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html): herramientas y plataforma de exportación.

Pendientes: teléfono de referencia, resolución validada, pipeline artístico final y plugins móviles. Las especificaciones iniciales de combate y guardado están en `COMBAT_SPEC.md` y `SAVE_SPEC.md`; su implementación pertenece a los siguientes hitos. Backend, balance de gacha, roster y fórmulas completas permanecen en sus fases. La estrategia de modelos del maestro se conserva como referencia de proceso; aquí no se verifican precios, cuotas ni se cambian modelos automáticamente.
