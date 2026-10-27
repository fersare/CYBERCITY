# Phase 2 Protagonista y RPG Base Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implementar los sistemas de dominio de la Fase 2 (creación de personaje, background, Starting Situation, nivel/XP, atributos, skills, stats derivados, inventario, equipamiento, consumibles, build presets, respec) como datos puros serializables + servicios RefCounted, integrados en LifeState y Bootstrap, con catálogos JSON validados y suite de pruebas propia.

**Architecture:** Seguir el patrón de Fase 1: clases `RefCounted` con `class_name` para dominio, catálogos JSON bajo `game/content/definitions/` validados por un manager, servicios compuestos explícitamente en `bootstrap.gd`, serialización pura en `LifeState.to_dict()/from_dict()`. NO tocar `SaveCoordinator`, `EventHub`, arquitectura de eventos, seguridad, probabilidades ni autoridad de cuenta.

**Tech Stack:** Godot 4.7.2 Standard, GDScript tipado estático, renderer Compatibility, JSON versionado para datos, test runner headless propio (`game/tests/run_phase2_tests.gd`).

**Spec:** `Cyber_City_2099_Master_Design.md` secciones 12 (creación de personaje), 13 (atributos y progresión), 14 (árboles de habilidades), 30 (economía RPG, solo Credits base), 31 (loot y equipo, solo estructura de inventario/equipamiento; armas/loot detallado es Fase 4). Reglas de entrega IA secundaria en sección 50.9.

## Global Constraints

- Código y archivos en inglés; documentación en español; texto visible mediante claves de localización (ES/EN) desde el primer commit de la fase.
- IDs de contenido estables en `snake_case`: `street_kid`, `arriving_in_cyber_city`, `strength`, `melee_mastery`, `street_knife`, `medkit`.
- Todo valor provisional vive en datos versionados con `schema_version`, nunca hardcodeado sin configuración. Provisionales de esta fase: max Level 60, +2 Attribute Points y +1 Skill Point por nivel, costes 1/2/3 por rangos 1–10/11–15/16–20, curva XP `base=100, growth=1.15`, puntos iniciales 4/2, stats derivados con base + `attribute * per_point`.
- Account, Life y Settings separados: Credits viven en `LifeState.economy`, nunca en Account. Sin Cipher, pity, compras ni saldos premium en estos sistemas.
- NO modificar `game/core/save/save_coordinator.gd`, `game/core/events/event_hub.gd`, `game/core/account/local_account_provider.gd` ni contratos transversales. Cambios de schema de guardado quedan fuera de esta fase (los dominios ya existen como placeholders vacíos).
- Payloads de guardado deben seguir siendo `_bounded_json` válido (profundidad ≤ 32, números finitos, claves String).
- TDD obligatorio: test que falla primero, ver el fallo, implementación mínima, ver el pasar, refactor. Cada test debe observarse fallar por la razón esperada.
- No marcar la fase como cerrada: entregar `PHASE_2_STATUS.md` con requisitos, evidencia y pendientes. La auditoría final corresponde a la IA principal.

---

## File Structure

**Create (datos):**
- `game/content/definitions/attributes.json` — 6 atributos + curva de coste.
- `game/content/definitions/progression.json` — max_level, puntos por nivel/iniciales, curva XP.
- `game/content/definitions/backgrounds.json` — 5 backgrounds con bonos iniciales.
- `game/content/definitions/starting_situations.json` — 9 Starting Situations con créditos/deuda/objetos.
- `game/content/definitions/skills.json` — 6 árboles × 3 ramas, 18 skills (incluye `street_knowledge`, `negotiation`, `driving`, `firearms`, `engineering`).
- `game/content/definitions/items.json` — fixture de objetos (armas iniciales, herramientas, `medkit`, `ammo_pistol`).
- `game/content/definitions/derived_stats.json` — 17 stats derivados con base + coeficiente por atributo.

**Create (dominio):**
- `game/player/player_state.gd` (`class_name PlayerState`) — datos puros del protagonista: identidad, background, situación, nivel/XP, puntos, atributos, skills, inventario, loadout, presets. Serializa a los dominios `protagonist/progression/inventory/loadout`.
- `game/player/player_data_manager.gd` (`class_name PlayerDataManager`) — carga y valida los 7 catálogos, expone getters y `attribute_cost(valor_actual)`.
- `game/player/progression_service.gd` (`class_name ProgressionService`) — `create_character`, `xp_to_next_level`, `add_xp`, `spend_attribute_point`, `spend_skill_point`, `respec`, `derived_stats`.
- `game/player/inventory_service.gd` (`class_name InventoryService`) — `add_item`, `remove_item`, `equip`, `unequip`, `use_consumable`.
- `game/player/build_preset_service.gd` (`class_name BuildPresetService`) — `save_preset`, `apply_preset`, `delete_preset`.
- `game/economy/economy_service.gd` (`class_name EconomyService`) — `credits`, `add_credits`, `spend_credits` sobre `LifeState.economy`.
- `game/tests/run_phase2_tests.gd` — suite headless propia de Fase 2 (no tocar `run_tests.gd`).

**Modify:**
- `game/core/save/life_state.gd` — añadir `var player: PlayerState` y `var economy: Dictionary = {"credits": 0}`; `create_new()` crea PlayerState base; `to_dict()` puebla los dominios existentes; `from_dict()` reconstruye ambos con preservación de campos desconocidos.
- `game/core/bootstrap/bootstrap.gd` — componer `PlayerDataManager` + 4 servicios, aplicar personaje por defecto (`street_kid` + `arriving_in_cyber_city`) al crear vida nueva, exponer en `services`. Rechazo explícito si el catálogo no valida.
- `game/content/localization/es.json`, `en.json` — claves nuevas (backgrounds, situaciones, atributos, skills, objetos, stats, vista de personaje).
- `game/ui/main.gd` — vista `_show_character` mínima (PLACEHOLDER; nivel, vida de stats, atributos, skills, créditos) + entrada en navegación.
- `game/tests/run_integration.gd` — incluir `_show_character` en el recorrido de vistas.
- `PHASE_2_STATUS.md` (raíz) — requisitos, evidencia, pendientes.

---

### Task 1: Catálogos JSON + PlayerDataManager

**Files:**
- Create: `game/content/definitions/attributes.json`, `progression.json`, `backgrounds.json`, `starting_situations.json`, `skills.json`, `items.json`, `derived_stats.json`
- Create: `game/player/player_data_manager.gd`
- Test: `game/tests/run_phase2_tests.gd` (función `_test_player_data_validation`)

**Interfaces:**
- Consumes: nada (lee JSON de disco).
- Produces: `PlayerDataManager.load_all(base_path) -> bool`, `background(id)`, `starting_situation(id)`, `attribute(id)`, `attribute_ids()`, `attribute_cost(current:int) -> int`, `skill(id)`, `skill_ids()`, `item(id)`, `progression_config()`, `derived_stat_definitions()`, `errors: Array[String]`. Todo getter devuelve `Dictionary` vacío / `Array` vacío si no existe.

- [ ] **Step 1: Write the failing test.** Crear `game/tests/run_phase2_tests.gd` con la estructura del runner (`extends SceneTree`, contadores `_checks/_failures`, `_initialize()` que ejecuta `_test_player_data_validation()`, imprime `PASS: N Phase 2 checks` y hace `quit(_failures)`), más helpers `_expect_true/_expect_equal/_write_text`. El test carga `PlayerDataManager`, exige `load_all()` true, `background("street_kid")` no vacío, `attribute_cost(10) == 2` (subir de 10 a 11 cuesta 2), `skill("melee_mastery")` no vacío, `item("medkit").stackable == true`, `progression_config().max_level == 60`, y que un catálogo inválido escrito a disco temporal sea rechazado con `errors` no vacío.

- [ ] **Step 2: Run test to verify it fails.** Run: `godot --headless --path .\game --script res://tests/run_phase2_tests.gd` (usar la ruta completa del ejecutable WinGet si `godot` no está en PATH). Expected: FAIL — `PlayerDataManager` no existe (error de compilación del script de test). Confirmar que falla por clase ausente, no por typo.

- [ ] **Step 3: Write minimal implementation.** Escribir los 7 JSON según los contenidos de referencia del plan (ver "Contenidos JSON de referencia" al final) e implementar `PlayerDataManager` con validación estricta: `schema_version == 1`, campos requeridos y tipos, IDs no vacíos y sin duplicados dentro de su catálogo, claves desconocidas → error, `minutes`-like numéricos finitos donde aplique, referencias cruzadas (`starting_attributes`/`starting_skills`/`starting_items` deben existir en `attributes.json`/`skills.json`/`items.json`; `attribute` de cada stat derivado debe existir; `attribute_id` de cada árbol debe existir). `attribute_cost(current)`: subir a `current+1` cuesta `low_cost` si `current+1 <= low_ceiling`, `mid_cost` si `<= mid_ceiling`, `high_cost` en otro caso.

- [ ] **Step 4: Run test to verify it passes.** Run: el mismo comando. Expected: `PASS`. Además correr regresión: `run_tests.gd` debe seguir imprimiendo `PASS: 100 Foundation checks`.

- [ ] **Step 5: Commit.** `git add game/content/definitions/ game/player/player_data_manager.gd game/tests/run_phase2_tests.gd` + `git commit -m "feat(phase2): player catalogs and validated data manager"`. Si Git no tiene identidad configurada (pendiente conocido de Fase 0/1), registrarlo en `PHASE_2_STATUS.md` y continuar sin commit.

---

### Task 2: PlayerState + integración en LifeState

**Files:**
- Create: `game/player/player_state.gd`
- Modify: `game/core/save/life_state.gd`
- Test: `game/tests/run_phase2_tests.gd` (función `_test_player_state_round_trip`)

**Interfaces:**
- Consumes: `PlayerDataManager` solo en tests para comprobar que los dominios aceptan datos reales; `PlayerState` no depende de datos (es puro).
- Produces: `PlayerState.create_default()`, `to_dict() -> {protagonist, progression, inventory, loadout}`, `PlayerState.from_dict(data)`, preservando campos desconocidos (patrón `_preserved` como `GameSettings`). `LifeState.player: PlayerState`, `LifeState.economy: Dictionary`.

- [ ] **Step 1: Write the failing test.** Añadir `_test_player_state_round_trip`: crear `PlayerState.create_default()` (nivel 1, atributos a 1, puntos 0, inventario vacío), fijar `background_id="street_kid"`, serializar con `to_dict()`, reconstruir con `from_dict()`, exigir igualdad de `level`, `attributes.strength`, `background_id`; exigir que un campo desconocido (`protagonist["nickname"]="Rook"`, item con campo `"mystery": 7`) sobrevive al round-trip. Además exigir que `LifeState.create_new()` incluye `player` no nulo y que `economy.credits == 0`, y que `to_dict()/from_dict()` de `LifeState` preservan `inventory=[{"instance_id":"fixture","definition_id":"fixture"}]` (regresión del test de auditoría de Fase 1).

- [ ] **Step 2: Run test to verify it fails.** Expected: FAIL — `PlayerState` no existe.

- [ ] **Step 3: Write minimal implementation.** Implementar `PlayerState` (campos: `name, background_id, starting_situation_id, level, xp, attribute_points, skill_points, attributes:Dictionary, skills:Dictionary, inventory:Array, loadout:Dictionary, build_presets:Array, _preserved`). `create_default()` pone los 6 atributos a 1. `to_dict()` emite los 4 dominios mezclando `_preserved` desconocido (sin sobrescribir conocidos). `from_dict()` lee con defaults seguros y guarda el crudo en `_preserved`. Modificar `LifeState`: `var player: PlayerState`, `var economy: Dictionary = {"credits": 0}`; `create_new()` asigna `PlayerState.create_default()`; `to_dict()` escribe `protagonist/progression/inventory/loadout` desde `player` (o placeholders vacíos si es nulo por compatibilidad) y `economy` real; `from_dict()` reconstruye `player` desde los 4 dominios y `economy` desde su dominio (default `{"credits": 0}`); excluir esos 5 dominios del re-emit de `_preserved` (ya gestionados).

- [ ] **Step 4: Run test to verify it passes.** Correr `run_phase2_tests.gd` (PASS) y `run_tests.gd` (sigue `PASS: 100 Foundation checks`, en particular la regresión de inventario preservado).

- [ ] **Step 5: Commit.** `git commit -m "feat(phase2): player state and life domains integration"`.

---

### Task 3: ProgressionService (creación, XP, atributos, skills, respec, stats derivados)

**Files:**
- Create: `game/player/progression_service.gd`
- Test: `game/tests/run_phase2_tests.gd` (funciones `_test_character_creation`, `_test_progression`, `_test_derived_stats`)

**Interfaces:**
- Consumes: `PlayerDataManager` (`_init(data)`), `PlayerState`, `LifeState` (solo para créditos en `create_character`).
- Produces: `create_character(life, background_id, situation_id) -> {ok,code,...}`, `xp_to_next_level(level) -> int`, `add_xp(player, amount) -> {ok,code,levels_gained,attribute_points_gained,skill_points_gained,level,xp}`, `spend_attribute_point(player, attr) -> {ok,code,...}`, `spend_skill_point(player, skill) -> {ok,code,...}`, `respec(player) -> {ok,code,refunded_attributes,refunded_skills}`, `derived_stats(player) -> {stat_id: float}`. Códigos de error estables: `unknown_background`, `unknown_starting_situation`, `invalid_xp_amount`, `no_attribute_points`, `unknown_attribute`, `attribute_at_max`, `insufficient_attribute_points`, `no_skill_points`, `unknown_skill`, `skill_at_max`.

- [ ] **Step 1: Write the failing tests.**
  - `_test_character_creation`: `create_character(life,"street_kid","arriving_in_cyber_city")` ok; `life.player.background_id=="street_kid"`; atributos base 1 + bonos (`agility==2`); `skills` incluye `street_knowledge==1`; `life.economy.credits == 200+400`; inventario contiene `street_knife`; IDs desconocidos → `unknown_background` / `unknown_starting_situation`.
  - `_test_progression`: `xp_to_next_level(1)==100`; `add_xp(player,120)` sube a nivel 2 con `xp==20`, `+2` attribute points, `+1` skill point; `add_xp(player,-5)` → `invalid_xp_amount`; gastar atributo: con puntos suficientes `strength` 1→2 costando 1 punto; coste de curva: poner `strength=10` y 2 puntos, gastar → `strength==11`, puntos −2; sin puntos → `no_attribute_points`; en 20 → `attribute_at_max`; skill: `melee_mastery` 0→1; sin puntos → `no_skill_points`; rango máximo → `skill_at_max`; desconocido → `unknown_skill`. `respec`: tras gastar, devuelve puntos y deja atributos en base de background (no en 1 pelado: `agility==2` para street_kid) y skills en rangos de background.
  - `_test_derived_stats`: `derived_stats` devuelve las 17 claves (`hp,stamina,armor,critical_chance,critical_damage,attack_speed,carry_capacity,ram,hack_power,hack_resistance,neural_capacity,neural_recovery,detection,stealth,movement,parry_window,dodge_cost`); `hp == 100 + endurance*10`; al subir `endurance`, `hp` crece.

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL — `ProgressionService` no existe.

- [ ] **Step 3: Write minimal implementation.** `xp_to_next_level(level) = floori(base * pow(growth, level-1))` con `base/growth` de `progression.json` (level ≥ max_level → `-1`). `add_xp` valida `amount > 0`, acumula y promociona en bucle hasta `max_level`. `spend_attribute_point` valida puntos, definición, `current < max_value`, coste vía `data.attribute_cost(current)`. `spend_skill_point` valida puntos, definición, `rank < max_rank`. `respec` calcula base desde background (1 + bonos), reembolsa `sum(coste(base..actual))` en atributos y `sum(rangos − base)` en skills, resetea a base. `derived_stats` aplica `base + atributos[attribute]*per_point` con clamp a `min_value` (default 0.0). `create_character` resetea a `create_default()`, aplica background (atributos, skills, créditos a `life.economy`, objetos vía estructura de instancia `{instance_id: uuid, definition_id, quantity, condition}` — delegar creación de instancias a `InventoryService` si ya existe; si no, crear dict mínimo con `LifeState.create_id()` y documentar la dependencia de orden: Task 4 refina), luego situación (créditos, `debt` en `life.economy["debt"]`, objetos), puntos iniciales de `progression.json`.

- [ ] **Step 4: Run tests to verify they pass.** `run_phase2_tests.gd` PASS + regresión `run_tests.gd` PASS.

- [ ] **Step 5: Commit.** `git commit -m "feat(phase2): progression service with creation xp attributes skills respec"`.

---

### Task 4: InventoryService

**Files:**
- Create: `game/player/inventory_service.gd`
- Test: `game/tests/run_phase2_tests.gd` (función `_test_inventory`)

**Interfaces:**
- Consumes: `PlayerDataManager` (`_init(data)`), `PlayerState`.
- Produces: `add_item(player, item_id, quantity=1) -> {ok,code,instance_id,quantity}`, `remove_item(player, instance_id, quantity=1)`, `equip(player, instance_id, slot)`, `unequip(player, slot)`, `use_consumable(player, instance_id) -> {ok,code,effect}`. Instancia: `{instance_id, definition_id, quantity, condition}`. Códigos: `unknown_item`, `invalid_quantity`, `instance_not_found`, `insufficient_quantity`, `cannot_equip`, `slot_occupied` (no se usa: equipar reemplaza y devuelve lo anterior al inventario), `not_equippable`, `not_consumable`, `slot_empty`.

- [ ] **Step 1: Write the failing test.** `add_item(player,"medkit",3)` ok y apila (`quantity==3`); `add_item(player,"street_knife")` crea instancia no apilable; `add_item` desconocido → `unknown_item`; cantidad 0 → `invalid_quantity`; `equip(player, knife_id, "weapon")` ok y `loadout.weapon == knife_id`; equipar en slot inválido para el objeto → `cannot_equip`; equipar segunda arma devuelve la primera al inventario; `unequip(player,"weapon")` vacía el slot; `unequip` en slot vacío → `slot_empty`; `use_consumable(player, medkit_id)` decrementa y devuelve `effect.type=="heal"`; usar no-consumible → `not_consumable`; `remove_item` con cantidad mayor → `insufficient_quantity`.

- [ ] **Step 2: Run test to verify it fails.** Expected: FAIL — `InventoryService` no existe.

- [ ] **Step 3: Write minimal implementation.** Apilado solo si `stackable==true` y misma `definition_id` (respeta `max_stack` dividiendo en varias entradas si hace falta). `equip` valida que la instancia está en inventario, que `slot` está en `definition.slots`, mueve la instancia (la retira de la lista, guarda el `instance_id` en `loadout[slot]`; si había otra, la devuelve a la lista). `unequip` retira el `instance_id` del slot y lo re-añade a la lista (buscando la instancia original: guardar caché mínima `{instance_id: instance}` — NO: mantener las instancias equipadas en una lista paralela `player` no prevista... Decisión: al equipar, la instancia completa se mueve a `loadout[slot] = instance` (dict, no solo id). Al desequipar, vuelve a la lista. `loadout` serializa igual. Documentar esta decisión en el código y el status). `use_consumable` valida `category=="consumable"`, decrementa/elimina y devuelve `definition.effect` (sin aplicar HP: los efectos sobre stats llegan con combate en Fase 3; documentado).

- [ ] **Step 4: Run test to verify it passes.** PASS fase 2 + regresión fase 1.

- [ ] **Step 5: Commit.** `git commit -m "feat(phase2): inventory equipment and consumables"`.

---

### Task 5: BuildPresetService + EconomyService

**Files:**
- Create: `game/player/build_preset_service.gd`, `game/economy/economy_service.gd`
- Test: `game/tests/run_phase2_tests.gd` (funciones `_test_build_presets`, `_test_economy`)

**Interfaces:**
- Consumes: `PlayerDataManager` (presets), `PlayerState`/`LifeState` (economía).
- Produces: `save_preset(player, name) -> {ok,code,preset_id}`, `apply_preset(player, preset_id) -> {ok,code,spent_attributes,spent_skills}`, `delete_preset(player, preset_id)`; `credits(life) -> int`, `add_credits(life, amount)`, `spend_credits(life, amount) -> {ok,code,...}` con códigos `preset_not_found`, `insufficient_attribute_points`, `insufficient_skill_points`, `preset_name_required`, `invalid_credit_amount`, `insufficient_credits`.

- [ ] **Step 1: Write the failing tests.** Preset: guardar con atributos/skills/equipo actuales devuelve `preset_id`; modificar el personaje y aplicar el preset restaura `attributes/skills/loadout` gastando puntos; sin puntos suficientes → `insufficient_attribute_points`; eliminar y aplicar → `preset_not_found`; nombre vacío → `preset_name_required`. Economía: `credits==0` inicial; `add_credits(life,500)` → 500; `spend_credits(life,200)` → 300; gastar de más → `insufficient_credits` y saldo intacto; cantidad ≤ 0 → `invalid_credit_amount`.

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL — clases ausentes.

- [ ] **Step 3: Write minimal implementation.** Preset = `{preset_id: uuid, name, attributes, skills, loadout}` en `player.build_presets` (máx. 8 presets; código `preset_limit_reached` si se excede). `apply_preset`: coste de atributos = `sum(max(0, coste(preset−actual)))` por incrementos; coste de skills = `sum(max(0, preset−actual))`; valida saldos, descuenta y fija valores del preset (si preset < actual, fija sin reembolso — comportamiento provisional documentado). Economía: `add_credits`/`spend_credits` validan `amount > 0`, enteros, sin negativos; `spend` con saldo insuficiente no muta.

- [ ] **Step 4: Run tests to verify they pass.** PASS + regresión.

- [ ] **Step 5: Commit.** `git commit -m "feat(phase2): build presets and life credits"`.

---

### Task 6: Integración Bootstrap + vista de personaje + localización

**Files:**
- Modify: `game/core/bootstrap/bootstrap.gd`, `game/ui/main.gd`, `game/tests/run_integration.gd`, `game/content/localization/es.json`, `game/content/localization/en.json`
- Test: verificación manual headless + `run_integration.gd` ampliado.

**Interfaces:**
- Consumes: servicios de Tasks 1–5.
- Produces: `services` incluye `player_data, progression, inventory, build_presets, economy`; vida nueva con personaje `street_kid/arriving_in_cyber_city` persistido; vista `_show_character` accesible desde navegación.

- [ ] **Step 1: Write the failing check.** Añadir `_show_character` al recorrido de `run_integration.gd` y exigir que la vista existe y no avanza el reloj. Añadir claves de localización necesarias y exigir en un test rápido que `localization.text("character.title")` no devuelve la clave. Expected: FAIL (vista y claves ausentes).

- [ ] **Step 2: Run to verify it fails.** `run_integration.gd` falla en `_show_character` desconocido.

- [ ] **Step 3: Write minimal implementation.** En `bootstrap.gd`: crear `PlayerDataManager`, `load_all()` con error explícito si falla; crear los 4 servicios + `EconomyService`; en creación de vida nueva, `progression.create_character(life, "street_kid", "arriving_in_cyber_city")` antes de `saves.create_life(life)`; añadir a `services`. En `main.gd`: botón de navegación y `_show_character` con resumen (nombre/background/situación, nivel/XP, puntos, lista de atributos, top stats derivados, créditos). Localización ES/EN completa para la vista y los 7 catálogos (etiquetas y descripciones de 5 backgrounds, 9 situaciones, 6 atributos, 18 skills, 9 objetos, 17 stats).

- [ ] **Step 4: Run to verify it passes.** `run_integration.gd` → `INTEGRATION: 0 failures`; `run_tests.gd` PASS; `run_phase2_tests.gd` PASS; arranque headless 5 s sin errores.

- [ ] **Step 5: Commit.** `git commit -m "feat(phase2): bootstrap wiring and character view"`.

---

### Task 7: PHASE_2_STATUS.md + verificación completa

**Files:**
- Create: `PHASE_2_STATUS.md` (raíz).
- Test: los tres comandos de verificación.

- [ ] **Step 1: Escribir `PHASE_2_STATUS.md`.** Fecha, alcance (lista cerrada de la Fase 2 del Master: creation, background, Starting Situation, level, XP, attributes, skills, derived stats, inventory, equipment, consumables, build presets, respec), decisiones provisionales tomadas (curva XP, costes, stats derivados, semántica de presets, `loadout` con instancia completa, efectos de consumibles sin aplicar hasta Fase 3), evidencia (comandos y resultados), matriz requisito→test, límites y pendientes devueltos a la IA principal (migraciones si cambian dominios, balance, UI final de creación, efectos de skills en gameplay, integración con combate).

- [ ] **Step 2: Verificación completa.** En orden: 1) `godot --headless --path .\game --editor --quit` (importación limpia); 2) `run_phase2_tests.gd` (PASS, anotar Nº de comprobaciones); 3) `run_tests.gd` (sigue `PASS: 100 Foundation checks`); 4) `run_integration.gd` (`0 failures`); 5) arranque `godot --headless --path .\game --quit-after 5` sin errores. Registrar salidas exactas en el status.

- [ ] **Step 3: Commit final (si hay identidad Git).** `git commit -m "docs(phase2): phase 2 status and verification evidence"`. Si no hay identidad, dejarlo como pendiente explícito como en Fase 1.

---

## Contenidos JSON de referencia

`progression.json`: `{"schema_version":1,"max_level":60,"starting_attribute_points":4,"starting_skill_points":2,"attribute_points_per_level":2,"skill_points_per_level":1,"xp_curve":{"base":100,"growth":1.15}}`

`attributes.json`: `cost: {low_ceiling:10, mid_ceiling:15, low_cost:1, mid_cost:2, high_cost:3}`; atributos `strength, agility, endurance, technique, intelligence, neural_integrity` con `min_value:1, max_value:20` y `label_key/description_key`.

`backgrounds.json` (5): `street_kid` (+1 agility, +1 intelligence, skill `street_knowledge` 1, 200 CR, `street_knife`); `corporate_family` (+1 intelligence, +1 technique, `negotiation` 1, 1500 CR, `corporate_pistol`); `nomad_outsider` (+1 endurance, +1 agility, `driving` 1, 300 CR, `field_knife`); `military_childhood` (+1 strength, +1 endurance, `firearms` 1, 100 CR, `military_pistol`); `tech_family` (+1 technique, +1 intelligence, `engineering` 1, 500 CR, `toolkit`). Cada uno con `label_key/description_key` y `tags`.

`starting_situations.json` (9): `disowned` (0 CR, deuda 5000), `gang_member` (100 CR, `street_knife`), `arriving_in_cyber_city` (400 CR, default), `debtor` (200 CR, deuda 12000), `corporate_fugitive` (800 CR, `corporate_pistol`), `ex_cop` (600 CR, `police_baton`), `military_deserter` (150 CR, `military_pistol`), `failed_celebrity` (1000 CR, deuda 3000), `underground_netrunner` (250 CR, `hacking_deck`). Todas con `label_key/description_key/tags`.

`skills.json` (6 árboles × 3 ramas × 1 skill): strength(`heavy_weapons/heavy_weapons_mastery r5, melee/melee_mastery r5, physical_dominance/guard_break r3`), agility(`reflex/firearms r5 + driving r3, blades/blade_mastery r5, stealth/stealth_mastery r5`), endurance(`survival/survival_mastery r5, armor/armor_mastery r5, stamina/stamina_mastery r5`), technique(`engineering/engineering r5 + cyberware_maintenance r3, drones/drone_mastery r3, weapon_modification/weapon_modification r3`), intelligence(`netrunning/netrunning_mastery r5, quickhacking/quickhacking_mastery r5, information/street_knowledge r3 + negotiation r3`), neural_integrity(`stability/neural_stability r5, overclock/overclock_mastery r3, cyberware_synchronization/cyberware_sync r3`). 18 skills.

`items.json` (9): `street_knife` (weapon/civilian/used, slots [weapon]), `field_knife` (weapon/professional/good), `police_baton` (weapon/security/good), `corporate_pistol` (weapon/professional/good), `military_pistol` (weapon/military/good), `hacking_deck` (tool/professional/good, slots [tool]), `toolkit` (tool/professional/good, slots [tool]), `medkit` (consumable, stackable max 10, effect heal 50), `ammo_pistol` (consumable, stackable max 100, effect ammo 12). Todos con `label_key`, `quality`, `condition`, `slots`, `tags`, `stackable`.

`derived_stats.json` (17): `hp(100,endurance,10)`, `stamina(80,endurance,8)`, `armor(0,strength,1)`, `critical_chance(5.0,agility,0.5)`, `critical_damage(150.0,technique,1.0)`, `attack_speed(1.0,agility,0.01)`, `carry_capacity(50,strength,10)`, `ram(4,intelligence,0.5)`, `hack_power(0,intelligence,2)`, `hack_resistance(0,neural_integrity,2)`, `neural_capacity(50,neural_integrity,5)`, `neural_recovery(1,neural_integrity,0.1)`, `detection(10,agility,−0.2)`, `stealth(0,agility,0.5)`, `movement(100,agility,2)`, `parry_window(0.15,agility,0.005)`, `dodge_cost(20,agility,−0.5,min 5.0)`.

## Self-Review

1. **Spec coverage:** Creación (background+situación+atributos iniciales) → Task 3; level/XP/puntos → Task 3; atributos+costes → Tasks 1+3; skills+árboles → Tasks 1+3 (juego de efectos en Fase 3+, documentado); derived stats → Task 3; inventory/equipment/consumables → Task 4; build presets → Task 5; respec → Task 3. Apariencia visual (12.1) queda para arte/UI futura (documentado como pendiente). Monetización de backgrounds (12.3, todo desbloqueable jugando) se respeta: sin pagos en estos sistemas.
2. **Placeholder scan:** sin TBD/TODO; cada paso indica comando esperado y códigos de error exactos; las decisiones provisorias (semántica de preset, loadout con instancia, efectos sin aplicar) están fijadas, no abiertas.
3. **Type consistency:** `PlayerState` es el único dueño de los 4 dominios; `LifeState` delega; servicios reciben `PlayerDataManager` en `_init`; resultados `Dictionary` con `ok/code`; `EconomyService` opera sobre `LifeState`; IDs en `snake_case`; localización por claves.

## Execution Handoff

Plan completo y guardado en `docs/superpowers/plans/2026-09-05-phase2-protagonist-rpg.md`. Dos opciones de ejecución:

**1. Subagent-Driven (recomendado)** — dispatch fresco por tarea con revisión entre tareas.
**2. Inline Execution** — ejecutar las tareas en esta sesión con checkpoints.

**¿Qué enfoque prefieres?** Por defecto continúo en línea (opción 2) con TDD tarea por tarea.
