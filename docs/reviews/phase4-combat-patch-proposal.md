# Propuesta de parche mínimo Fase 4 → Combate (para revisión de la IA principal)

Fecha: 2026-09-06. Autor: IA secundaria (Fase 4). Estado: **propuesta sin aplicar**.

## Contexto

La Fase 4 entrega el runtime de armas/loot (`game/gear/`) y la función pura `GearService.equipped_combat_profile(player)`, que resuelve el arma y armadura equipadas a un perfil de combate:

```gdscript
{
  "action_id": "gear_pistol_shot",  # o "training_basic_attack" sin arma
  "damage_type": "kinetic",
  "damage_multiplier": 1.0,         # condición × desgaste × mods
  "armor_penetration": 3.0,         # base del arma + bonus de mods
  "impact": 10.0,
  "stamina_cost": 10,
  "range_ids": ["close", "mid"],
  "armor_value": 4.0,
  "resistances": {"kinetic": 0.05},
}
```

El simulador de Fase 3 no puede consumir este perfil hoy: la penetración se lee de la definición de acción (sin override por actor), el actor no conoce su acción equipada y `_apply_player_stats` no suma armadura de equipo. Este documento especifica el parche mínimo para conectarlo. **No se ha modificado ningún fichero de `game/combat/`.**

## Parche propuesto

### 1. `game/combat/combat_actor_state.gd`

```diff
 var damage_multiplier: float = 1.0
 var critical_chance_bonus: float = 0.0
 var critical_multiplier: float = 1.5
+var armor_penetration_override: float = -1.0
+var equipped_action_id: String = ""
```

Y en `snapshot()`, añadir:

```diff
 		"damage_multiplier": damage_multiplier,
+		"armor_penetration_override": armor_penetration_override,
+		"equipped_action_id": equipped_action_id,
 	}
```

Semántica: `armor_penetration_override < 0` significa "sin override" (comportamiento actual intacto).

### 2. `game/combat/combat_simulator.gd` — `_apply_damage`

```diff
-	var effective_armor: float = maxf(target.armor - float(definition.get("armor_penetration", 0.0)), 0.0)
+	var penetration: float = attacker.armor_penetration_override if attacker.armor_penetration_override >= 0.0 else float(definition.get("armor_penetration", 0.0))
+	var effective_armor: float = maxf(target.armor - penetration, 0.0)
```

El `breakdown` puede añadir `"penetration": penetration` con fines diagnósticos (opcional).

### 3. `game/combat/combat_encounter_service.gd` — `_apply_player_stats`

Aceptar el perfil (inyectar `GearService` o pasar el diccionario ya resuelto; se recomienda el diccionario para no acoplar el encuentro al módulo gear):

```gdscript
func apply_gear_profile(actor: CombatActorState, profile: Dictionary) -> void:
	if actor == null or profile.is_empty():
		return
	actor.armor_penetration_override = float(profile.get("armor_penetration", -1.0))
	actor.damage_multiplier *= float(profile.get("damage_multiplier", 1.0))
	actor.armor = maxf(actor.armor + float(profile.get("armor_value", 0.0)), 0.0)
	for damage_type: Variant in Dictionary(profile.get("resistances", {})).keys():
		var combined: float = float(actor.resistances.get(str(damage_type), 0.0)) + float(profile["resistances"][damage_type])
		actor.resistances[str(damage_type)] = combined
	var equipped_action: String = str(profile.get("action_id", ""))
	if not equipped_action.is_empty():
		actor.equipped_action_id = equipped_action
		if not actor.action_ids.has(equipped_action):
			actor.action_ids.append(equipped_action)
```

Notas:

- Las resistencias ya se limitan a `[0, 1]` en `_apply_damage`, por lo que la suma no necesita tope nuevo.
- `damage_multiplier` se multiplica sobre el existente (stats derivados de Fase 2), no se sustituye.
- Llamar a `apply_gear_profile` desde `start_fixture` después de `_apply_player_stats`, solo cuando el perfil existe.

### 4. Alcance explícitamente excluido

- **Consumo de munición por disparo**: requiere mutar `ammo_loaded` en la instancia durante `_resolve_contact` y rechazar con `magazine_empty`. Los campos de datos (`ammo_item_id`, `magazine_size`) ya existen; la integración se deja a criterio principal por tocar el núcleo del simulador y el guardado a mitad de encuentro.
- **Vista de combate**: cablear `equipped_action_id` a los botones del fixture portrait.
- **`RULES_VERSION`**: se propone `phase_4_v1` si el parche altera resultados del pipeline; decisión principal.

## Tests que debería añadir la IA principal

- Override de penetración cambia `breakdown.effective_armor` frente a la misma acción sin override.
- Sin override (`-1.0`), el pipeline produce resultados idénticos a `phase_3_v1` (regresión).
- `apply_gear_profile` suma armadura, fusiona resistencias y registra la acción equipada sin duplicarla.
- Las 70 comprobaciones de Fase 3 siguen en verde.

## Verificación Fase 4 (sin el parche)

- `GearService.equipped_combat_profile` verificado con 8 comprobaciones en `run_phase4_tests.gd` (acción por defecto, resolución de arma, tipo de daño, penetración, multiplicador, armadura y resistencias).
- Todas las referencias `combat_action_id` de `weapons.json` validadas contra el catálogo real de Fase 3 mediante `set_combat_data`.
