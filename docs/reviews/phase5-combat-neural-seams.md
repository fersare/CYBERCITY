# Seams Fase 5 → Combate y Game Sense (para revisión de la IA principal)

Fecha: 2026-09-06. Autor: IA secundaria (Fase 5, parte Sol/implementación). Estado: **propuesta sin aplicar**.

## Contexto

La Fase 5 entrega el runtime neural (`game/neural/`) con estado, NIDS, Overclock y cyberware instalado. Dos integraciones pertenecen a la parte Astra y no se han tocado: interacción con combate y Game Sense neural. Este documento las especifica. No se ha modificado `game/combat/`, `EventHub` ni `GameSenseManager`.

## Datos disponibles para el parche

- `NeuralService.nids(player)` → `{level, state, zone, load, capacity, pct, critical, flags}`.
- `NeuralService.load_report(player)` → `{load, capacity, pct, zone}`.
- `GearService.equipped_combat_profile(player)` (Fase 4) — perfil de arma/armadura.
- `ProgressionService.derived_stats(player)` ya incluye deltas de cyberware y `ram_mult` de Overclock (los consume el puente existente en `CombatEncounterService._apply_player_stats` sin cambios).
- `NeuralState.to_dict()` — serializable y versionable para futuros checkpoints.

## 1. Interacción con combate (propuesta)

En `CombatEncounterService._apply_player_stats` (o su equivalente principal), tras aplicar stats derivados:

```gdscript
var neural_report: Dictionary = neural.nids(life.player)  # inyectar NeuralService
if player.neural.overclock_active():
    var bonuses: Dictionary = neural overclock bonuses from neural_config
    actor.damage_multiplier *= float(bonuses.get("damage_mult", 1.0))  # si se aprueba
    actor.action_cost_overrides["training_dodge"] *= float(bonuses.get("dodge_mult", 1.0))
actor.critical_chance_bonus *= 1.0 - float(neural glitch penalty by state)  # p. ej. fractured+
```

Reglas propuestas (provisionales, a validar por Astra):

- Overclock activo: `damage_mult` 1.15 y `dodge_cost_mult` 0.9 (los `ram_mult` ya fluyen vía derived stats).
- NIDS Fractured+: penalizador de crítico 0.5 y riesgo de `Cyberware Feedback` (glitch que cancela la acción actual, probabilidad por estado en datos).
- NIDS Collapse: el encuentro no puede iniciarse (`neural_critical`); el jugador debe tratarse primero.
- Stress de combate: `add_stress(player, 8.0)` al confirmar resultado de encuentro (idempotente, junto a `commit_result`).

## 2. Game Sense neural (propuesta, sin publicar eventos aún)

Nuevos eventos semánticos propuestos (nombres, payloads mínimos):

- `neural_state_changed {previous_state, state, level}` — al cruzar bandas NIDS.
- `neural_glitch {state, glitch_id}` — glitches flavor por estado (tabla en `neural.json` → ampliar con `glitches` por banda).
- `critical_neural_event {level}` — al entrar en Collapse.
- `overclock_started {until_minutes}` / `overclock_expired {}`.

Traducción a feedback (para `GameSenseManager`, parte Astra): distorsión HUD por banda (intensidad por nivel), aviso háptico en Fractured+, paleta fría en Overclock. Perfiles de feedback ajustables como los de combate (Fase 3).

## 3. Alcance explícitamente excluido

- Publicar eventos en `EventHub` (contrato transversal; requiere revisión principal).
- Tocar el simulador, el servicio de encuentro o los perfiles Game Sense existentes.
- Efectos de flags `quickhack`/`drone` (Fases 9 y 8 respectivamente).
- Consecuencias narrativas del colapso (hospitalización, CERO, finales): sistemas futuros.

## Verificación Fase 5 (sin los seams)

- `run_phase5_tests.gd`: 81 comprobaciones (catálogos, round-trip, install/remove/modos, dinámica NIDS, overclock, tratamientos).
- Regresiones 1–4 en verde; `neural` persiste en el dominio Life existente.
