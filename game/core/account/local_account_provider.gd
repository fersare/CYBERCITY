class_name LocalAccountProvider
extends RefCounted

const SCHEMA_VERSION: int = 3
const MAX_HISTORY: int = 200

var profile_id: String
var profile_name: String
var base_root: String
var _state: Dictionary = {}
var fail_next_save := false


func _init(next_profile_name: String, root_path: String = "user://profiles") -> void:
	profile_name = next_profile_name.to_lower().replace("/", "_").replace("\\", "_").replace(":", "_").replace(" ", "_")
	profile_id = "profile_" + profile_name
	base_root = root_path.trim_suffix("/")
	_load_or_create()


func snapshot() -> Dictionary:
	return _state.duplicate(true)


func cipher_balance() -> int:
	return int(_state.get("cipher", 0))


func grant_cipher(amount: int, operation_id: String) -> Dictionary:
	if amount <= 0 or operation_id.strip_edges().is_empty():
		return {"ok": false, "code": "invalid_grant"}
	var previous: Dictionary = _state.duplicate(true)
	if _resolved(operation_id):
		return {"ok": true, "code": "already_completed", "cipher": cipher_balance()}
	_state["cipher"] = cipher_balance() + amount
	_resolve(operation_id)
	if not _persist():
		_state = previous
		return {"ok": false, "code": "account_save_failed"}
	return {"ok": true, "code": "cipher_granted", "cipher": cipher_balance()}


func set_target(banner_id: String, character_id: String) -> Dictionary:
	if banner_id.strip_edges().is_empty() or character_id.strip_edges().is_empty():
		return {"ok": false, "code": "invalid_target"}
	var previous := snapshot()
	var targets: Dictionary = Dictionary(_state.get("targets", {}))
	targets[banner_id] = character_id
	_state["targets"] = targets
	if not _persist():
		_state = previous
		return {"ok": false, "code": "account_save_failed"}
	return {"ok": true, "code": "target_updated", "target_id": character_id}


func commit_recruitment(operation_id: String, cost: int, pulls: Array, pity: int, guaranteed_target: bool, beginner_count: int, counters: Dictionary = {}) -> Dictionary:
	if operation_id.strip_edges().is_empty() or cost <= 0 or pulls.is_empty():
		return {"ok": false, "code": "invalid_recruitment_commit"}
	if _resolved(operation_id):
		for entry: Variant in Array(_state.get("history", [])):
			if str(Dictionary(entry).get("operation_id", "")) == operation_id:
				return {"ok": true, "code": "already_completed", "pulls": Array(Dictionary(entry).get("pulls", [])).duplicate(true), "cipher": cipher_balance()}
		return {"ok": true, "code": "already_completed", "pulls": [], "cipher": cipher_balance()}
	if cipher_balance() < cost:
		return {"ok": false, "code": "insufficient_cipher"}
	var previous: Dictionary = _state.duplicate(true)
	_state["cipher"] = cipher_balance() - cost
	_state["pity"] = maxi(pity, 0)
	_state["guaranteed_target"] = guaranteed_target
	_state["beginner_count"] = maxi(beginner_count, 0)
	_state.merge(counters, true)
	var entitlements: Array = _state.get("entitlements", [])
	var roster: Dictionary = Dictionary(_state.get("roster", {}))
	for pull_value: Variant in pulls:
		var pull: Dictionary = Dictionary(pull_value)
		var character_id: String = str(pull.get("character_id", ""))
		if character_id.is_empty():
			entitlements.append(pull.duplicate(true))
			continue
		if not roster.has(character_id):
			roster[character_id] = {"character_id": character_id, "neural_link": 0, "copies": 1, "acquired_at": int(Time.get_unix_time_from_system())}
			pull["duplicate"] = false
		else:
			var owned: Dictionary = Dictionary(roster[character_id])
			owned["copies"] = int(owned.get("copies", 1)) + 1
			if int(owned.get("neural_link", 0)) < 5:
				owned["neural_link"] = int(owned.get("neural_link", 0)) + 1
				pull["conversion"] = {"type": "neural_link", "quantity": 1, "level": owned["neural_link"]}
			else:
				_state["black_credits"] = int(_state.get("black_credits", 0)) + 20
				pull["conversion"] = {"type": "black_credits", "quantity": 20}
			roster[character_id] = owned
			pull["duplicate"] = true
	_state["roster"] = roster
	_state["entitlements"] = entitlements
	var history: Array = Array(_state.get("history", []))
	history.push_front({"operation_id": operation_id, "pulls": pulls.duplicate(true), "cost": cost, "timestamp": int(Time.get_unix_time_from_system())})
	while history.size() > MAX_HISTORY:
		history.pop_back()
	_state["history"] = history
	_resolve(operation_id)
	if not _persist():
		_state = previous
		return {"ok": false, "code": "account_save_failed"}
	return {"ok": true, "code": "recruited", "pulls": pulls.duplicate(true), "cipher": cipher_balance(), "pity": pity, "guaranteed_target": guaranteed_target}


func recruitment_state() -> Dictionary:
	var result := {
		"cipher": cipher_balance(),
		"black_credits": int(_state.get("black_credits", 0)),
		"pity": int(_state.get("pity", 0)),
		"guaranteed_target": bool(_state.get("guaranteed_target", false)),
		"beginner_count": int(_state.get("beginner_count", 0)),
		"targets": Dictionary(_state.get("targets", {})).duplicate(true),
		"roster": Dictionary(_state.get("roster", {})).duplicate(true),
		"history": Array(_state.get("history", [])).duplicate(true),
	}
	for key in ["four_pity", "rng_state", "last_banner", "entitlements", "cipher_sources", "daily", "trial_wins"]:
		result[key] = _state.get(key)
	return result


func recruitment_result(operation_id: String) -> Dictionary:
	if operation_id.strip_edges().is_empty() or not _resolved(operation_id):
		return {}
	for entry_value: Variant in Array(_state.get("history", [])):
		var entry: Dictionary = Dictionary(entry_value)
		if str(entry.get("operation_id", "")) == operation_id:
			return {"ok": true, "code": "already_completed", "pulls": Array(entry.get("pulls", [])).duplicate(true), "cipher": cipher_balance()}
	return {"ok": true, "code": "already_completed", "pulls": [], "cipher": cipher_balance()}


func request_purchase(_product_id: String) -> Dictionary:
	return {"ok": false, "code": "real_money_unavailable_in_sandbox"}


func is_authoritative() -> bool:
	return false


func _account_path() -> String:
	return "%s/%s/account/account_cache.json" % [base_root, profile_name]


func _default_state() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"provider": "sandbox_local",
		"profile_id": profile_id,
		"authoritative": false,
		"cipher": 1000,
		"black_credits": 0,
		"roster": {},
		"entitlements": [],
		"pity": 0,
		"guaranteed_target": false,
		"beginner_count": 0,
		"targets": {},
		"history": [],
		"resolved_operations": [],
		"four_pity": 0, "rng_state": "", "last_banner": "banner_corporate",
		"cipher_sources": {}, "daily": {"date": "", "categories": [], "paid": false}, "trial_wins": {},
	}


func _load_or_create() -> void:
	_state = _default_state()
	var candidates := [_account_path(),_account_path().trim_suffix(".json")+".tmp.json",_account_path().trim_suffix(".json")+".prev.json"]
	for path: String in candidates:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and int(Dictionary(parsed).get("schema_version", 0)) in [2, SCHEMA_VERSION] and str(Dictionary(parsed).get("profile_id", "")) == profile_id:
			_state.merge(Dictionary(parsed).duplicate(true), true)
			_state["schema_version"] = SCHEMA_VERSION
			_persist()
			return
	if FileAccess.file_exists(_account_path()):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(_account_path()),ProjectSettings.globalize_path(_account_path().trim_suffix(".json")+".unreadable_"+str(Time.get_unix_time_from_system())+".json"))
	_persist()


func _persist() -> bool:
	if fail_next_save:
		fail_next_save = false
		return false
	var absolute_dir: String = ProjectSettings.globalize_path(_account_path().get_base_dir())
	if DirAccess.make_dir_recursive_absolute(absolute_dir) != OK:
		return false
	var temporary: String = _account_path().trim_suffix(".json") + ".tmp.json"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(CanonicalJson.stringify(_state))
	file.flush()
	file.close()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(temporary))
	if not parsed is Dictionary or CanonicalJson.stringify(parsed) != CanonicalJson.stringify(_state):
		return false
	var main_absolute: String = ProjectSettings.globalize_path(_account_path())
	var temp_absolute: String = ProjectSettings.globalize_path(temporary)
	if FileAccess.file_exists(_account_path()):
		var previous: String = _account_path().trim_suffix(".json") + ".prev.json"
		if FileAccess.file_exists(previous):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(previous))
		if DirAccess.rename_absolute(main_absolute, ProjectSettings.globalize_path(previous)) != OK:
			return false
	if DirAccess.rename_absolute(temp_absolute, main_absolute) == OK: return true
	var backup := _account_path().trim_suffix(".json") + ".prev.json"
	if FileAccess.file_exists(backup): DirAccess.rename_absolute(ProjectSettings.globalize_path(backup), main_absolute)
	return false


func _resolved(operation_id: String) -> bool:
	return Array(_state.get("resolved_operations", [])).has(operation_id)


func _resolve(operation_id: String) -> void:
	var operations: Array = Array(_state.get("resolved_operations", []))
	operations.append(operation_id)
	_state["resolved_operations"] = operations


func update_fields(fields: Dictionary) -> bool:
	var previous := snapshot()
	_state.merge(fields.duplicate(true), true)
	if _persist(): return true
	_state = previous
	return false


func acknowledge_rewards(ids: Array) -> bool:
	var remaining: Array = []
	for reward: Dictionary in _state.get("entitlements", []):
		if not ids.has(reward.get("reward_id", "")): remaining.append(reward)
	return update_fields({"entitlements": remaining})


func earn_cipher(source_id: String, amount: int, evidence: Dictionary = {}) -> Dictionary:
	var sources: Dictionary = _state.get("cipher_sources", {})
	if sources.has(source_id): return {"ok": true, "code": "already_completed", "cipher": cipher_balance()}
	if amount <= 0 or source_id.is_empty(): return {"ok": false, "code": "invalid_grant"}
	var previous := snapshot()
	sources[source_id] = {"amount": amount, "timestamp": int(Time.get_unix_time_from_system()), "evidence": evidence}
	_state["cipher_sources"] = sources
	_state["cipher"] = cipher_balance() + amount
	if not _persist():
		_state = previous
		return {"ok": false, "code": "account_save_failed"}
	return {"ok": true, "code": "cipher_granted", "cipher": cipher_balance()}
