# Cyber City 2099 — Especificación de combate

Fecha: 2026-09-05. Estado: contrato técnico para el primer prototipo; valores de balance provisionales.

Actualización jugable del 9 de octubre de 2026: consultar [integración de combate V3](design/COMBAT_INTEGRATION_V3.md). Los fixtures de este documento conservan sus tiempos para regresión; los encuentros de escena usan un perfil aislado más pausado, arte V3, exploración conectada y crew controlable.

Referencias: secciones 21–25 y 37 del [Master Design](Cyber_City_2099_Master_Design.md), [Arquitectura técnica](TECH_ARCHITECTURE.md) y [Plan de Fase 0](PHASE_0_EXECUTION_PLAN.md). Ante conflicto, prevalecen las reglas canónicas del Master Design.

## 1. Identidad y límites

El combate es táctico, activo y en tiempo real. Premia lectura, reacción, posición/rango, build, interrupciones y administración de recursos. No es por turnos, no tiene auto-battle y se diseña primero para portrait.

El flujo canónico es:

```text
Mapa local → detección → instancia de combate → resolución → mapa local conservado
```

El equipo final es protagonista + 2 Crew y el protagonista siempre ocupa una plaza. El primer fixture puede usar solo al protagonista para aislar timings; ese fixture no redefine la composición final.

Esta especificación cierra reglas de ejecución. Daño, stamina, duración y dificultad exactos permanecen en datos y se balancearán con pruebas.

## 2. Modelo de simulación

### 2.1 Reloj

La simulación usa ticks enteros a una frecuencia inicial de 60 Hz. La frecuencia es propuesta técnica y se revisará en móvil; las reglas nunca comparan floats de tiempo para decidir impactos.

- El tick lógico identifica un estado completo y reproducible.
- Las ventanas usan intervalos semiabiertos `[inicio, fin)`: incluyen el tick inicial y excluyen el final.
- Los segundos de los datos se convierten a ticks al cargar y se validan una vez.
- La animación representa el estado de dominio; un frame visual no concede daño por sí solo.
- El reloj mundial no avanza por cada tick de combate.
- Pausa, suspensión del sistema y pérdida de foco congelan la simulación.

El orden estable dentro de cada tick es:

1. Consumir comandos ya muestreados y ordenados por actor.
2. Validar/iniciar acciones.
3. Avanzar estados y abrir/cerrar ventanas.
4. Resolver contactos e impactos.
5. Aplicar reacciones, estados y derrotas.
6. Emitir eventos confirmados.
7. Crear el snapshot de presentación.

No ejecutar lógica de combate desde callbacks de animación.

### 2.2 Aleatoriedad

Cada encuentro recibe `encounter_seed` y su propio flujo RNG. Críticos, dispersión o procs consumen ese flujo en orden documentado. VFX, cámara, partículas y audio usan otro flujo y no alteran el resultado.

Un registro de diagnóstico incluye versión de reglas, semilla, comandos por tick y resultado. La reproducción está garantizada dentro de la misma versión de reglas, no entre versiones arbitrarias del motor.

## 3. Estado de un actor

Estados mínimos del prototipo:

| Estado | Acepta movimiento | Acepta ataque | Defiende | Interrumpible |
| --- | --- | --- | --- | --- |
| Idle | Sí | Sí | Sí | Sí |
| Startup | Según acción | No | Según cancelación | Sí |
| Active | Según acción | No | Según cancelación | Sí |
| Recovery | Según acción | Según cancelación | Según cancelación | Sí |
| Dodge | Por trayectoria | No | I-frames configurados | Según acción |
| Block | Limitado | No | Sí | Sí |
| Parry | Limitado | No | Ventana configurada | Sí |
| Stagger | No | No | No | No |
| Defeated | No | No | No | No |

Cada actor posee ID estable, equipo, HP, stamina, rango, estado actual, acción, tick dentro de la acción, cooldowns, efectos y resistencias. La presentación mantiene referencias visuales separadas.

Estados futuros como Downed, Revive, Aim, Quickhack y switching se incorporan sin cambiar las convenciones de tick y evento.

## 4. Comandos y validación

Comandos iniciales: `Attack`, `Dodge`, `BlockStart`, `BlockEnd`, `Parry`, `ChangeRange`, `SelectTarget` y `Pause`.

Un comando contiene:

- `command_id` único;
- `actor_id`;
- `requested_tick`;
- tipo de comando;
- objetivo o dirección cuando aplique;
- parámetros validados, nunca referencias a nodos.

Al aceptar una acción se comprueba, en este orden: actor operativo, estado compatible, objetivo válido, rango, cooldown y recursos. El rechazo devuelve código estable (`actor_defeated`, `state_locked`, `invalid_target`, `out_of_range`, `cooldown`, `insufficient_stamina`) y no consume recursos.

El coste se descuenta al aceptar la acción. Una interrupción posterior no reembolsa por defecto. Un reembolso excepcional debe figurar explícitamente en la definición de la acción.

La cola de input permite un buffer provisional de hasta 6 ticks. Solo conserva el último comando compatible por categoría; nunca acumula ataques infinitos. La duración exacta es configurable y deberá probarse en pantalla táctil.

## 5. Ciclo de una acción

Toda acción de combate define:

- `action_id` y versión;
- Startup, Active y Recovery en ticks;
- costes y cooldown;
- rango y objetivos válidos;
- movimiento permitido;
- contactos máximos por objetivo;
- poder de impacto e interrupción;
- reglas de cancelación;
- tags de ataque/defensa;
- perfil de telegraph y Game Sense.

Startup prepara la acción, Active habilita contactos y Recovery limita la siguiente decisión. Una acción de duración cero se rechaza salvo que su tipo permita explícitamente resolución instantánea.

### Cancelaciones iniciales

| Origen | Puede cancelar a | Regla |
| --- | --- | --- |
| Idle | cualquier acción válida | inmediata |
| Startup | Dodge/Block/Parry | solo si la definición abre ventana de cancelación |
| Active | ninguna por defecto | excepciones mediante tag explícito |
| Recovery | Dodge/Block/Parry/Attack | desde `cancel_from_tick` configurado |
| Stagger/Defeated | ninguna | estado forzado |

Cancelar cierra las ventanas restantes de la acción anterior y emite un evento. No permite que un contacto ya confirmado desaparezca.

## 6. Resolución de un contacto

Cada ataque registra un máximo de impactos por objetivo para impedir daño repetido cada frame. Cuando una ventana activa contacta a un objetivo, resolver:

1. Confirmar atacante/objetivo válidos y que ese contacto no fue consumido.
2. Comprobar targetability y línea/rango requerido.
3. Leer tags: Standard, Heavy, Rapid, Grab, Area, Neural, Unblockable o Precision.
4. Si admite parry y coincide con la ventana: `PerfectParry`.
5. Si coincide con invulnerabilidad de dodge: `Dodged`; marcar `PerfectDodge` si cae en su subventana.
6. Si el objetivo bloquea y el ataque es bloqueable: `BlockedHit`.
7. En otro caso: `Hit`.
8. Calcular mitigación, efectos, interrupción y derrota.
9. Emitir un único resultado inmutable del contacto.

El actor no puede estar simultáneamente en Parry y Dodge; las transiciones de estado evitan la ambigüedad. Las comparaciones usan las ventanas del tick lógico, no la latencia de una animación.

## 7. Defensa

### 7.1 Dodge

Dodge consume stamina al ser aceptado. Su definición separa trayectoria, duración total, ventana de invulnerabilidad y ventana Perfect. Fuera de los i-frames puede recibir daño aunque la animación continúe.

Perfect Dodge evita el contacto y abre una `CounterWindow` si la acción lo permite. Slow motion es presentación; no cambia unilateralmente reglas ni el reloj mundial.

Con stamina insuficiente, el comando se rechaza. El estado Exhausted podrá habilitar una evasión degradada en una fase posterior; no se inventará automáticamente en el prototipo.

### 7.2 Block

Block es un estado mantenido. Cada contacto bloqueado aplica coste de guardia y daño mitigado según ataque, arma, atributos y penetración. Un ataque Unblockable ignora Block y debe tener telegraph distinguible.

Si el coste rompe la guardia, el actor entra en Stagger y el excedente se resuelve según la futura fórmula de guard break. Hasta definirla, el fixture usa un resultado configurable y testeado.

### 7.3 Perfect Parry

Parry usa una ventana corta dentro de la acción. Un éxito cancela el ataque si sus tags lo permiten, aplica fuerza de stagger y abre `CounterWindow`. Bosses o Heavy pueden resistir la cancelación completa, pero deben producir una recompensa legible: mitigación, reducción de armadura o ventaja de tempo definida en datos.

Un fallo continúa hacia Recovery. Nunca convertir un parry fallido en éxito porque la animación “parecía cerca”. Ajustar la ventana o telegraph con telemetría.

## 8. Stamina

Stamina es recurso de encuentro, distinto de cualquier sistema de energía de monetización. Nunca limita la cantidad de sesiones que puede jugar una persona.

Reglas base:

- Ninguna operación deja stamina negativa.
- Ataque, dodge, cambio de rango y guardia consultan costes de datos.
- Regeneración empieza tras un retraso sin gasto; retraso y tasa son provisionales.
- Block puede pausar o reducir regeneración según definición.
- A cero se emite `StaminaExhausted` una sola vez hasta recuperar el umbral de salida.
- UI representa valor confirmado de dominio.

Valores exactos, penalizaciones de Exhausted y escalado por atributos quedan pendientes de balance.

## 9. Daño, armadura e interrupción

Tipos canónicos: Kinetic, Thermal, Electric, Neural y Chemical. El pipeline mantiene estas etapas:

```text
potencia base → modificadores de acción → crítico/weak point → penetración/armadura
→ resistencias por tipo → block → modificadores de estado → redondeo y aplicación
```

Las fórmulas exactas son pendientes. Cada etapa recibe y devuelve una estructura de desglose para Developer Mode. HP no puede subir por “daño negativo”; sanación usa otra operación. El redondeo ocurre una vez al final.

Armor mitiga y no funciona como una segunda barra enorme de HP. Weak Points pueden producir crítico o consecuencias concretas: arma desactivada, movilidad reducida o cyberware cancelado.

Interrupt compara poder de impacto contra resistencia actual después de confirmar el contacto. Un éxito inicia Stagger y cancela la acción. Un ataque cancelado no crea contactos futuros.

## 10. Distancia, objetivos y amenazas

Los rangos son Close, Mid y Far. Cambiar rango es una acción con tiempo/coste y puede ser interrumpida. El prototipo puede usar una sola distancia visual, pero el dominio no guardará posiciones de UI como rango.

Target selection es explícita. Si el objetivo deja de ser válido, no se elige silenciosamente otro para un ataque comprometido; la definición decide fallar o permitir retarget antes de Active.

En encuentros múltiples, Active Threat Slots limitan inicialmente a 2–3 atacantes simultáneos. Los demás pueden reposicionarse, recargar o preparar acciones. El coordinador debe evitar ataques inevitables superpuestos y exponer su decisión en debug.

## 11. Telegraphs y Game Sense

Cada ataque enemigo tiene como mínimo animación legible y una segunda señal configurable, visual o sonora. Icono y timer son ayudas que la dificultad puede reducir; la animación fundamental permanece.

Eventos semánticos mínimos:

- `ActionAccepted` / `ActionRejected`;
- `AttackActive`;
- `HitConfirmed` / `BlockedHit`;
- `PerfectDodge` / `PerfectParry`;
- `StaminaExhausted`;
- `ActorStaggered` / `ActorDefeated`;
- `EncounterResolved`.

Game Sense traduce eventos a audio, haptics, VFX, cámara y UI. No concede daño. Hit stop congela provisionalmente los timelines lógicos afectados durante un número entero de ticks de presentación; el gateway sigue capturando input dentro del límite de buffer. El reloj mundial nunca se congela ni avanza por hit stop.

Haptics, shake, flashes, glitch y audio adicional pueden reducirse o desactivarse sin perder información necesaria.

## 12. Inicio, suspensión y final del encuentro

`EncounterSnapshot` se crea desde el mapa local e incluye IDs, actores, loadout, estados transferibles, semilla y `encounter_operation_id`. El mapa queda suspendido, no destruido como fuente de verdad.

Un encuentro termina una sola vez con `Victory`, `Defeat`, `Escape` o resultado futuro explícito. `EncounterResult` incluye operation ID, consecuencias, recompensa propuesta y coste mundial. La aplicación valida y persiste el resultado antes de publicar feedback final. Reprocesar el mismo operation ID devuelve el resultado ya aplicado.

Hasta implementar snapshot completo durante combate, una suspensión recupera el checkpoint previo al encuentro. La idempotencia impide duplicar recompensa. No se declarará reanudación exacta a mitad de combate hasta persistir tick, actores, acciones, contactos consumidos y RNG.

## 13. Datos mínimos del fixture

El primer fixture necesita:

- protagonista con HP/stamina;
- arma simple y ataque básico;
- dodge, block y parry;
- enemigo con un ataque Standard y otro Unblockable opcional;
- telegraphs claros;
- arena/rango único;
- resultados Victory/Defeat sin economía definitiva.

Los IDs empiezan con `fixture_` o `training_` y no son contenido canónico. Todos los números viven en definiciones validadas.

## 14. Pruebas obligatorias

- Límites de Startup/Active/Recovery usando `[inicio, fin)`.
- Comando aceptado y rechazado por cada causa.
- Stamina exacta tras aceptar, cancelar e interrumpir.
- Contacto aplicado una vez aunque permanezca solapado.
- Parry antes, primer tick, último tick y después de ventana.
- Dodge normal, Perfect Dodge y contacto fuera de i-frames.
- Unblockable contra Block y telegraph asociado.
- Interrupción cancela contactos futuros.
- Misma semilla/comandos producen mismo resultado.
- RNG visual no cambia resultado.
- Victoria/derrota aplicada una sola vez tras reintento o recarga.
- Pausa/suspensión no avanza ticks ni reloj mundial.
- Feedback reducido conserva señales necesarias.

## 15. Criterio para empezar implementación

El prototipo puede implementar esta especificación cuando cada acción tenga definición versionada, el simulador use ticks enteros y los casos de borde anteriores tengan resultados esperados. Las fórmulas y cifras permanecen provisionales; cambiar balance no debe exigir reescribir la máquina de estados.
