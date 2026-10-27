class_name NewsService
extends RefCounted

const MAX_ACTIVE_NORMAL: int = 12
const DAILY_NORMAL: int = 4
const DAY_MINUTES: int = 1440

var _definitions: Dictionary = {}
var _normal_ids: Array[String] = []
var _story_ids: Array[String] = []
var _mission_ids: Array[String] = []
var _missions: MissionService
var _notifications: NotificationService
var _events: EventHub


func _init(missions: MissionService, notifications: NotificationService, events: EventHub = null) -> void:
	_missions = missions
	_notifications = notifications
	_events = events
	for definition: Dictionary in NewsCatalog.build():
		var news_id: String = str(definition["news_id"])
		_definitions[news_id] = definition.duplicate(true)
		match str(definition.get("kind", "normal")):
			"story": _story_ids.append(news_id)
			"mission": _mission_ids.append(news_id)
			_: _normal_ids.append(news_id)


func counts() -> Dictionary:
	return {"all": _definitions.size(), "normal": _normal_ids.size(), "story": _story_ids.size(), "mission": _mission_ids.size()}


func initialize(life: LifeState, now_minutes: int) -> void:
	_ensure(life)
	if Dictionary(life.news.get("published", {})).is_empty():
		for index: int in range(6):
			_publish(life, _next_normal_id(life, index), now_minutes, false)
		_publish(life, _story_ids[0], now_minutes, true)
		_publish(life, _mission_ids[0], now_minutes, true)
		life.news["last_daily_tick"] = now_minutes / DAY_MINUTES


func process_until(life: LifeState, target_minutes: int) -> Dictionary:
	_ensure(life)
	var expired: Array[String] = _expire(life, target_minutes)
	var published: Array[String] = []
	var current_day: int = target_minutes / DAY_MINUTES
	var last_day: int = int(life.news.get("last_daily_tick", -1))
	while last_day < current_day:
		last_day += 1
		var before: int = published.size()
		for offset: int in range(DAILY_NORMAL):
			if _active_normal_count(life) >= MAX_ACTIVE_NORMAL:
				break
			var news_id: String = _next_normal_id(life, last_day * DAILY_NORMAL + offset)
			if not news_id.is_empty() and _publish(life, news_id, target_minutes, false).get("ok", false):
				published.append(news_id)
		if published.size() > before and _notifications != null:
			_notifications.push(life, "news", "RESUMEN DE LA CIUDAD", "%d señales nuevas en CYBER://INDEX" % (published.size() - before), "nexus://internet/index", 1, "news_digest:%d" % last_day, target_minutes, (last_day + 4) * DAY_MINUTES)
		if last_day > 0 and last_day % 3 == 0:
			_publish_progressive(life, _story_ids, last_day / 3, target_minutes, published)
		if last_day > 0 and last_day % 5 == 0:
			_publish_progressive(life, _mission_ids, last_day / 5, target_minutes, published)
	life.news["last_daily_tick"] = current_day
	return {"ok": true, "code": "processed", "published": published, "expired": expired}


func article(news_id: String) -> Dictionary:
	return Dictionary(_definitions.get(news_id, {})).duplicate(true)


func active_articles(life: LifeState, include_story_archive: bool = true) -> Array:
	if life == null:
		return []
	_ensure(life)
	var result: Array = []
	for news_id: Variant in Dictionary(life.news["published"]):
		var runtime: Dictionary = Dictionary(life.news["published"][news_id])
		var definition_value: Dictionary = article(str(news_id))
		if definition_value.is_empty() or (not include_story_archive and str(definition_value.get("kind", "")) != "normal"):
			continue
		definition_value["runtime"] = runtime.duplicate(true)
		result.append(definition_value)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(Dictionary(a.get("runtime", {})).get("published_at", 0)) > int(Dictionary(b.get("runtime", {})).get("published_at", 0))
	)
	return result


func mark_read(life: LifeState, news_id: String, now_minutes: int) -> Dictionary:
	_ensure(life)
	var published: Dictionary = Dictionary(life.news["published"])
	if not published.has(news_id):
		return {"ok": false, "code": "news_not_published"}
	var runtime: Dictionary = Dictionary(published[news_id])
	runtime["read_at"] = now_minutes
	published[news_id] = runtime
	life.news["published"] = published
	var definition_value: Dictionary = article(news_id)
	if str(definition_value.get("kind", "")) == "mission":
		_missions.unlock(life, str(definition_value.get("mission_id", "")), now_minutes, news_id)
	_publish_event("news_read", {"news_id": news_id, "kind": definition_value.get("kind", "")})
	return {"ok": true, "code": "read", "article": definition_value}


func publish_story(life: LifeState, news_id: String, now_minutes: int) -> Dictionary:
	if not _definitions.has(news_id) or str(Dictionary(_definitions[news_id]).get("kind", "")) == "normal":
		return {"ok": false, "code": "not_persistent_news"}
	return _publish(life, news_id, now_minutes, true)


func _publish(life: LifeState, news_id: String, now_minutes: int, notify: bool) -> Dictionary:
	if news_id.is_empty() or not _definitions.has(news_id):
		return {"ok": false, "code": "unknown_news"}
	var published: Dictionary = Dictionary(life.news["published"])
	if published.has(news_id):
		return {"ok": true, "code": "already_published"}
	var definition_value: Dictionary = Dictionary(_definitions[news_id])
	var expires_at: int = -1
	if str(definition_value.get("kind", "")) == "normal":
		expires_at = now_minutes + int(definition_value.get("expires_after_minutes", 4320))
		var history: Array = Array(life.news.get("normal_history", []))
		history.append(news_id)
		life.news["normal_history"] = history
	published[news_id] = {"published_at": now_minutes, "expires_at": expires_at, "read_at": -1}
	life.news["published"] = published
	if notify and _notifications != null:
		var text: Dictionary = Dictionary(Dictionary(definition_value.get("text", {})).get("es", {}))
		var category: String = "mission" if str(definition_value.get("kind", "")) == "mission" else "story"
		_notifications.push(life, category, "SEÑAL NARRATIVA" if category == "story" else "INVESTIGACIÓN DISPONIBLE", str(text.get("title", news_id)), "nexus://internet/article?id=" + news_id, 2 if category == "story" else 3, "news:" + news_id, now_minutes)
	_publish_event("news_published", {"news_id": news_id, "kind": definition_value.get("kind", "")})
	return {"ok": true, "code": "published", "news_id": news_id}


func _expire(life: LifeState, now_minutes: int) -> Array[String]:
	var published: Dictionary = Dictionary(life.news["published"])
	var expired: Array[String] = []
	for news_id: Variant in published.keys():
		var runtime: Dictionary = Dictionary(published[news_id])
		var expires_at: int = int(runtime.get("expires_at", -1))
		if expires_at >= 0 and expires_at <= now_minutes:
			published.erase(news_id)
			expired.append(str(news_id))
	life.news["published"] = published
	for news_id: String in expired:
		_publish_event("news_expired", {"news_id": news_id})
	return expired


func _next_normal_id(life: LifeState, salt: int) -> String:
	var history: Array = Array(life.news.get("normal_history", []))
	if history.size() >= _normal_ids.size():
		history.clear()
		life.news["normal_history"] = history
	var start: int = posmod(int(life.world_seed) + salt * 31, _normal_ids.size())
	for offset: int in range(_normal_ids.size()):
		var news_id: String = _normal_ids[posmod(start + offset, _normal_ids.size())]
		if not history.has(news_id) and not Dictionary(life.news["published"]).has(news_id):
			return news_id
	return ""


func _publish_progressive(life: LifeState, ids: Array[String], requested_index: int, now_minutes: int, collector: Array[String]) -> void:
	if ids.is_empty():
		return
	var news_id: String = ids[clampi(requested_index, 0, ids.size() - 1)]
	var result: Dictionary = _publish(life, news_id, now_minutes, true)
	if result.get("code", "") == "published":
		collector.append(news_id)


func _active_normal_count(life: LifeState) -> int:
	var count: int = 0
	for news_id: Variant in Dictionary(life.news["published"]):
		if str(Dictionary(_definitions.get(news_id, {})).get("kind", "")) == "normal":
			count += 1
	return count


func _ensure(life: LifeState) -> void:
	if not life.news is Dictionary:
		life.news = {}
	if not life.news.get("published", {}) is Dictionary:
		life.news["published"] = {}
	if not life.news.get("normal_history", []) is Array:
		life.news["normal_history"] = []
	if not life.news.has("last_daily_tick"):
		life.news["last_daily_tick"] = -1


func _publish_event(name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(name, payload)
