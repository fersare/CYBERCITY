# Phase 5 Cyberware y Neural Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implementar la parte Sol (implementación) de la Fase 5 sobre el modelo de Master Design §§18–20: slots de cyberware, Capacity/Load/Stress/Degradation, NIDS con estados, Overload, Overclock, compatibilidad, manufacturers, cyberware ilegal, clínicas, tratamientos y datos para Game Sense neural. La interacción con combate y el Game Sense neural (parte Astra) se entregan como seams documentados sin tocar `game/combat/` ni `EventHub`.

**Architecture:** Patrón Fases 1–4: `RefCounted` + `class_name`, JSON versionado con validación estricta en `PlayerDataManager`, `run_phase5_tests.gd` propio, `PHASE_5_STATUS.md`, sin cierre de fase. Sin tocar `SaveCoordinator`, `EventHub`, `game/combat/`, ni añadir dominios Life nuevos (el estado neural vive en el dominio `neural` existente; el cyberware instalado viaja dentro de él).

**Tech Stack:** Godot 4.7.2 Standard, GDScript tipado, Compatibility, JSON versionado, test runners headless propios.

**Spec:** Master Design §§18–20 (sistema neural, NIDS, cyberware), bullets de Fase 5 (§Fase 5: slots, Capacity, Load, Stress, Degradation, NIDS, Overload, Overclock, compatibility, manufacturers, illegal cyberware, clinics, treatments, neural Game Sense) y §50-estrategia (Dominantes Astra+Sol; revisión Astra obligatoria). Nota de encargo: el usuario asigna esta fase a la IA secundaria; se ejecuta la parte Sol y la revisión Astra queda pendiente explícita.

## Global Constraints

- Código y archivos en inglés; documentación en español; texto visible por claves ES/EN desde el primer commit de la fase.
- IDs estables `snake_case`: `cw_reflex_accelerator`, `clinic_street_ripper`, `neural_therapy`, slots `neural/optical/arms/hands/torso/circulatory/skeleton/skin/legs/internal`.
- Todo valor provisional en datos versionados, nunca hardcodeado: bandas NIDS, zonas de Load, pesos de fórmula NIDS, costes de Stress, tasas de recuperación, parámetros de Overclock, fees de instalación/remoción, rendimientos de tratamientos.
- Account/Life/Settings separados; créditos solo en Life vía `EconomyService`; sin Cipher ni pagos premium.
- NO modificar `SaveCoordinator`, `EventHub`, `LocalAccountProvider`, `game/combat/*` ni contratos transversales. Sin cambios de esquema de guardado (solo se puebla el dominio `neural` existente).
- Payloads `_bounded_json` válidos. TDD obligatorio con fallo observado primero. No marcar la fase como cerrada.

## Provisional Data Model (fijado, no abierto)

- **Capacity** = stat derivado `neural_capacity` (Fase 2). **Load** = Σ load instalado × penalizadores. Sin bloqueo absoluto para superar capacidad (§19.2).
- **Zonas Load** (diseño): Green 0–80%, Yellow 81–100%, Orange 101–120%, Red 121–150%, Black 150%+.
- **NIDS %** = clamp(degradation×0.7 + stress×0.1 + penalty_zona{0,5,15,30,50}). Estados: Stable 0–19, Strained 20–39, Unstable 40–59, Fractured 60–79, Dissociative 80–94, Identity Collapse 95–100.
- **Stress** 0–100 temporal; **Degradation** 0–100 persistente (quitar implantes no la borra); solo tratamientos costosos la reducen, con suelos por tratamiento.
- **Overclock**: requiere stress < 70, sin Fractured+, sin evento crítico; coste +15 stress +2 degradation; duración 30 min mundo; bonus `{ram_mult: 1.5}` aplicado en `derived_stats`; expira por `tick()`.
- **Mecánica de estados mínima**: Fractured+ bloquea Overclock; Collapse (95+) fija flag `critical` (bloquea Overclock e instalación; consecuencias narrativas en fases futuras). Resto de efectos = flags en datos para Game Sense futuro.
- **Compatibilidad**: `incompatible_with` explícito → instalar pieza en clash permitido con +load plano y +stress (datos). Tags manufacturer/technology/system validados y almacenados para matrices futuras.
- **Clínicas**: instalar/remover exige `clinic_id` válido; cyberware `illegal` exige clínica con tag `illegal`. Fees instalación por calidad × `price_multiplier`.
- **Remoción** devuelve la instancia al inventario (provisional). Desmontar cyberware a materiales: no (fuera de alcance; documentado).
- **Rest** reduce stress según `neural_recovery` y avanza `WorldClock` (uso normal de infra Fase 1, sin tocar `ActionTimeService`).

---

## File Structure

**Create (datos):**
- `game/content/definitions/cyberware.json` — 13 piezas (todos los slots), `condition_effects` reutiliza tiers de items, `install_fee` por calidad, `stat_deltas` sobre los 17 stats derivados, `gameplay_flags` (p. ej. `quickhack`, `drone`) para fases futuras, `modes` safe/unrestricted opcional.
- `game/content/definitions/neural.json` — bandas NIDS, zonas Load + penalizadores, pesos fórmula, costes Stress, recuperación, parámetros Overclock, `state_effects` (labels + flags), glitch flavor por estado.
- `game/content/definitions/treatments.json` — rest, medication, neural_therapy (floor 20), deep_reset (floor 5, solo frsare), red_veil_experimental.
- `game/content/definitions/clinics.json` — street_ripper (illegal), corpo_care, frsare_center, red_veil (illegal+experimental); tags, `price_multiplier`, `services`.
- Extender `game/content/definitions/items.json` — `item_neuro_dampener` (consumible apilable, effect `stress_relief`).
- Extender `game/content/definitions/manufacturers.json` — `mfg_frsare`, `mfg_vitara` (neural/biotech canon-plausible, provisional).

**Create (dominio `game/neural/`):**
- `neural_state.gd` (`class_name NeuralState`) — `stress, degradation, overclock {active, until_minutes}, cyberware {slot: instance}, critical`; `to_dict()/from_dict()` con preservación de desconocidos.
- `neural_service.gd` (`class_name NeuralService`) — `install/remove/toggle_mode/add_stress/rest/overclock_start/overclock_stop/tick/nids/load_report`. Códigos: `unknown_cyberware, unknown_clinic, illegal_not_allowed, slot_occupied, insufficient_credits, overclock_locked, overclock_active, stress_too_high, nothing_to_remove, instance_not_found`.
- `treatment_service.gd` (`class_name TreatmentService`) — `apply(player, life, treatment_id, clinic_id?, hours?)`; respeta suelos de degradation, consume items/créditos/materiales atómicamente. Códigos: `unknown_treatment, clinic_required, clinic_not_offered, insufficient_credits, missing_materials, missing_item, invalid_hours`.
- `run_phase5_tests.gd` — suite propia.

**Modify:**
- `game/player/player_state.gd` — `var neural: NeuralState`; `to_dict()` emite dominio `neural`; `from_dict()` lo reconstruye.
- `game/core/save/life_state.gd` — `to_dict()` puebla `neural` desde player; `from_dict()` simétrico.
- `game/player/player_data_manager.gd` — loaders + getters (`cyberware/cyberware_ids/manufacturer` ya existe, `treatment/treatment_ids/clinic/clinic_ids/neural_config`), `item()`/`definition_kind()` con fallback a cyberware, validación cruzada (slots cerrados, manufacturers, stat_deltas ⊆ stats derivados, incompatible_with existentes, unlock/clinic refs, suelos y costes).
- `game/player/progression_service.gd` — `derived_stats()` suma `stat_deltas` del cyberware instalado (modo safe; unrestricted × `effect_mult`) y `ram_mult` de Overclock activo. Sin cyberware instalado el resultado es idéntico (regresión 114 protegida).
- `game/core/bootstrap/bootstrap.gd` — componer `NeuralService` + `TreatmentService`, exponer en `services`. Sin migraciones (dominio existía vacío).
- `game/ui/main.gd` — vista `_show_neural` PLACEHOLDER (banda, stress/degradation, zona load, lista instalada, botones Rest/Therapy/Overclock/Install demo) + navegación.
- `game/tests/run_integration.gd` — incluir `_show_neural`.
- `game/content/localization/es.json`, `en.json` — ~70 claves.
- `PHASE_5_STATUS.md` (raíz) — matriz, provisionales, seams Astra (interacción combate, Game Sense neural), pendientes.

---

### Task 1: Catálogos + PlayerDataManager + derived_stats

**Files:** Create 4 JSON + extender items/manufacturers; Modify `player_data_manager.gd`, `progression_service.gd`; Test `run_phase5_tests.gd::_test_neural_data_validation` (+ extensión de derived stats con cyberware).

- [ ] **Step 1: Write the failing test.** `load_all()` true; `cyberware("cw_reflex_accelerator")` con slot neural; `treatment("neural_therapy")` existe; `clinic("clinic_street_ripper")` con tag illegal; `item("item_neuro_dampener")` stackable; `neural_config()` con bandas y zonas; catálogo inválido (campo desconocido) rechazado con diagnostics; `derived_stats` con ware instalado suma deltas (requiere Task 2 state — test completo en Task 3; aquí solo validación).
- [ ] **Step 2: Run to verify it fails** (clase/métodos ausentes).
- [ ] **Step 3: Implement.** JSONs según contenidos de referencia; loaders con validación estricta + refs (slots ⊆ 10 conceptuales; manufacturers existen; stat_deltas ⊆ 17 stats; incompatible_with ⊆ cyberware; treatment clinic refs/services; floors 0–100; fees ≥ 0). `item()` fallback a cyberware. `derived_stats()`: tras cómputo base, si `player.neural != null`, sumar deltas instalados y `ram_mult` si overclock activo.
- [ ] **Step 4: PASS** fase 5 + regresiones 1–4 (100/114/70/97 intactas).
- [ ] **Step 5: Registrar** (sin commit: identidad Git diferida).

### Task 2: NeuralState + cableado Life

**Files:** Create `neural_state.gd`; Modify `player_state.gd`, `life_state.gd`; Test `_test_neural_round_trip`.

- [ ] **Step 1: Test.** `NeuralState.create_default()` (stress 0, degradation 0, overclock inactivo, sin ware, sin critical); round-trip con campo desconocido preservado; `LifeState.create_new().player.neural != null`; `to_dict()/from_dict()` de Life preserva dominio `neural` con instancia de ejemplo.
- [ ] **Step 2: FAIL** esperado (clase ausente).
- [ ] **Step 3: Implement.** `NeuralState` puro con `_preserved`; `PlayerState.neural` + dominio `neural` en `to_dict()/from_dict()`; `LifeState` delega igual que Tasks Fase 2 (excluir `neural` del re-emit `_preserved`).
- [ ] **Step 4: PASS** + regresiones.
- [ ] **Step 5: Registrar.**

### Task 3: NeuralService install/remove/modes/compat

**Files:** Create `neural_service.gd`; Test `_test_cyberware_install`.

- [ ] **Step 1: Test.** Instalar `cw_reflex_accelerator` en `clinic_street_ripper` con créditos: ok, ocupa slot neural, cobra fee; slot ocupado → `slot_occupied`; ilegal (`cw_neural_interrupt`) en clínica legal → `illegal_not_allowed`, en street_ripper → ok; clash (`cw_combat_drone` + interrupt) aplica bonus de load y stress; `toggle_mode` a unrestricted multiplica efectos y load; `remove` devuelve instancia al inventario y cobra fee; remover inexistente → `nothing_to_remove`.
- [ ] **Step 2: FAIL.**
- [ ] **Step 3: Implement.** Validación en orden: definición, clínica, gating ilegal, slot libre, créditos; fee = `install_fee[quality] × price_multiplier`; instancia `{instance_id, definition_id, quantity 1, condition, mode: "safe"}`; clash detectado contra instalados (ambas direcciones); load efectivo por pieza = base × modo × (1 + clash_bonus si aplica).
- [ ] **Step 4: PASS** + regresiones.
- [ ] **Step 5: Registrar.**

### Task 4: Stress/rest/NIDS/Overclock/Overload

**Files:** Test `_test_neural_dynamics` (+ `_test_overclock`); Implement en `neural_service.gd`.

- [ ] **Step 1: Test.** `add_stress` acumula y reporta cambio de banda; `rest(8)` reduce según recovery y avanza `WorldClock`; `nids()` en fresco = Stable/0/Green; build cargada (load >150% + degradation 100) → Collapse + `critical` true; Overclock: inicio ok con costes, segundo inicio → `overclock_active`, con stress 80 → `stress_too_high`, en Fractured → `overclock_locked`; `tick()` expira overclock al pasar `until_minutes`; zona OrangeRW: instalar por encima de 100% permitido (sin bloqueo) con penalizador NIDS.
- [ ] **Step 2: FAIL.**
- [ ] **Step 3: Implement.** `nids()` puro: load_pct, zona, level, state, critical; `add_stress` clamp 0–100 + transiciones; `rest` valida hours 1–8, `stress -= recovery×hours×factor`, `clock.advance(hours×60)` (WorldClock por `_init(data, clock?)` — clock opcional; sin clock no avanza tiempo pero sí recupera, documentado); overclock con `until = now_minutes + duration` (now pasado por parámetro); `tick(now)` limpia expirados.
- [ ] **Step 4: PASS** + regresiones.
- [ ] **Step 5: Registrar.**

### Task 5: TreatmentService + clínicas

**Files:** Create `treatment_service.gd`; Test `_test_treatments`.

- [ ] **Step 1: Test.** Therapy con créditos en clínica que la ofrece: degradation −5 respetando floor 20; reset profundo solo en frsare (en street → `clinic_not_offered`); medication consume `item_neuro_dampener` del inventario (sin él → `missing_item`); rest sin clínica; terapia sin créditos → `insufficient_credits` sin mutar; hours inválidas → `invalid_hours`.
- [ ] **Step 1b: FAIL.**
- [ ] **Step 3: Implement.** Validación antes de mutar (atómico): clínica requerida/ofrecida, créditos, materiales, items; aplicar deltas con clamps y floors; `services: ["all"]` soportado.
- [ ] **Step 4: PASS** + regresiones.
- [ ] **Step 5: Registrar.**

### Task 6: Bootstrap + vista neural + localización

**Files:** Modify `bootstrap.gd`, `main.gd`, `run_integration.gd`, `es/en.json`.

- [ ] **Step 1: Check que falla.** Añadir `_show_neural` al recorrido de integración + exigir clave `neural.title` resuelta.
- [ ] **Step 2: FAIL** (`_show_neural` inexistente).
- [ ] **Step 3: Implement.** Bootstrap compone `NeuralService(data)` + `TreatmentService(data, inventory, economy)` y expone `neural/treatments`; vista PLACEHOLDER con banda NIDS, stress/degradation, zona load/capacidad, lista instalada y botones (Rest 8h, Therapy demo en street_ripper, Overclock on/off, Install demo reflex). Localización completa.
- [ ] **Step 4: PASS**: integración 0 fallos (8 vistas), suites 1–5, arranque 5 s.
- [ ] **Step 5: Registrar.**

### Task 7: Status + verificación + seams Astra

**Files:** Create `PHASE_5_STATUS.md`, `docs/reviews/phase5-combat-neural-seams.md` (propuesta, sin aplicar).

- [ ] **Step 1: Escribir status.** Alcance Sol, matriz requisito→test, provisionales, evidencia, pendientes: revisión Astra obligatoria (modelo, estados, interacción combate, compatibilidad, riesgos, Game Sense neural), contenido Terra (definiciones/tratamientos/perfiles revisables), balance F26, vendors F14, NIDS narrativo (hospitalización/CERO/finales), quickhacking F9, drones F8.
- [ ] **Step 2: Seams doc.** Overclock bonuses → parche combate (RAM/daño/velocidad aplicados en `apply_gear_profile` o equivalente principal); cyberware flags → hooks; eventos Game Sense neural propuestos (`neural_state_changed`, `neural_glitch`, `critical_neural_event`) sin publicar (EventHub intacto).
- [ ] **Step 3: Verificación completa.** Importación; suites 1 (100), 2 (114), 3 (70), 4 (97), 5 (nueva); integración 0 fallos; arranque 5 s. Registrar salidas.

## Contenidos JSON de referencia

`cyberware.json` (13): accelerator(Neural/frsare/L18/effects{attack_speed:0.05}), optical_camo(Optical/heliox/L15/{stealth:5}), neural_firewall(Neural/frsare/L12/{hack_resistance:4}), combat_spine(Skeleton/kestrel/L22/{armor:2}), synthetic_tendons(Legs/volk/L14/{movement:10}), target_predictor(Optical/onom/L12/{critical_chance:2}), neural_interrupt(Neural/street/L16/illegal/flags[quickhack]/{ram:1}, clash↔drone), dermal_shield(Skin/volk/L14/{armor:3}), combat_drone(Internal/heliiox-prototype/L20/flags[drone]/{detection:-1}, clash↔interrupt), blood_filter(Circulatory/vitara/L10/{stamina:10}), grip_hands(Hands/street/L8/{attack_speed:0.03}), pain_editor(Torso/vitara/L16/{hp:20}), hydraulic_frame(Arms/kestrel/L20/{carry_capacity:20}). Todas con quality/condition/manufacturer/technology/system/slots implícito/incompatible_with/unrestricted opcional/signature:false.

`neural.json`: `nids_bands`, `load_zones{green:80,yellow:100,orange:120,red:150}`, `zone_penalty{0,5,15,30,50}`, `nids_weights{degradation:0.7,stress:0.1}`, `stress{overclock_start:15,install_clash:5,overclock_degradation:2,max_start_stress:70}`, `recovery{rest_factor_per_hour:1.0}`, `overclock{duration_minutes:30,bonuses:{ram_mult:1.5}}`, `clash{load_bonus:4}`, `state_effects` (6 estados: label/desc/flags).

`treatments.json` (5): rest(sin clínica, por horas), medication_dampener(item), neural_therapy(800cr, −5, floor 20), deep_reset(frsare, 3000cr, −20, floor 5, +20 stress), red_veil_experimental(red_veil, 1500cr, −12, +30 stress).

`clinics.json` (4): street_ripper(illegal, ×1.0, all), corpo_care(×1.5, [therapy]), frsare_center(×2.0, [therapy, deep_reset]), red_veil(illegal+experimental, ×1.2, [red_veil_experimental, therapy]).

`items.json` += `item_neuro_dampener` (consumable/stack 5/effect stress_relief 30). `manufacturers.json` += `mfg_frsare`, `mfg_vitara`.

## Self-Review

1. **Spec coverage:** slots→Task 1/3; Capacity→derived stat existente; Load→Task 3/4; Stress→Task 4/5; Degradation→Task 4/5; NIDS→Task 4; Overload→zonas sin bloqueo + penalizadores; Overclock→Task 4 (+seam combate); compatibility→Task 3; manufacturers→Task 1; illegal→Task 3; clinics→Task 5; treatments→Task 5; neural Game Sense→seam doc (Astra).
2. **Placeholder scan:** sin TBD; pasos con códigos y comandos; decisions fijadas como provisionales.
3. **Type consistency:** `NeuralState` dueño del dominio `neural`; servicios reciben `PlayerDataManager` (+`WorldClock` opcional, `InventoryService`/`EconomyService` donde tocan inventario/créditos); resultados `{ok,code}`; sin eventos nuevos; sin tocar combate.

## Execution Handoff

Plan guardado en `docs/superpowers/plans/2026-09-06-phase5-cyberware-neural.md`. Ejecución en línea con TDD tarea por tarea (opción 2), como Fases 2 y 4.
