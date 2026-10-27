class_name NotificationService
extends RefCounted

const MAX_NOTIFICATIONS: int = 100


func initialize(life: LifeState) -> void:
	if life == null:
		return
	if life.notifications == null:
		life.notifications = []


func push(life: LifeState, category: String, title: String, body: String, deep_link: String, priority: int, dedupe_key: String, created_at: int, expires_at: int = -1) -> Dictionary:
	if life == null or category.strip_edges().is_empty() or title.strip_edges().is_empty() or not _valid_deep_link(deep_link):
		return {"ok": false, "code": "invalid_notification"}
	for value: Variant in life.notifications:
		var current: Dictionary = Dictionary(value)
		if not dedupe_key.is_empty() and str(current.get("dedupe_key", "")) == dedupe_key:
			return {"ok": true, "code": "deduplicated", "notification_id": str(current.get("notification_id", ""))}
	var notification: Dictionary = {
		"notification_id": LifeState.create_id(),
		"category": category,
		"title": title,
		"body": body,
		"deep_link": deep_link,
		"priority": clampi(priority, 0, 3),
		"dedupe_key": dedupe_key,
		"created_at": maxi(created_at, 0),
		"expires_at": expires_at,
		"read": false,
	}
	life.notifications.push_front(notification)
	while life.notifications.size() > MAX_NOTIFICATIONS:
		life.notifications.pop_back()
	return {"ok": true, "code": "created", "notification_id": notification["notification_id"]}


func mark_read(life: LifeState, notification_id: String) -> Dictionary:
	if life == null:
		return {"ok": false, "code": "missing_life"}
	for index: int in range(life.notifications.size()):
		var entry: Dictionary = Dictionary(life.notifications[index])
		if str(entry.get("notification_id", "")) == notification_id:
			entry["read"] = true
			life.notifications[index] = entry
			return {"ok": true, "code": "read", "deep_link": str(entry.get("deep_link", ""))}
	return {"ok": false, "code": "unknown_notification"}


func active(life: LifeState, now_minutes: int) -> Array:
	if life == null:
		return []
	var result: Array = []
	for value: Variant in life.notifications:
		var entry: Dictionary = Dictionary(value)
		var expires_at: int = int(entry.get("expires_at", -1))
		if expires_at < 0 or expires_at > now_minutes:
			result.append(entry.duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("priority", 0)) != int(b.get("priority", 0)):
			return int(a.get("priority", 0)) > int(b.get("priority", 0))
		return int(a.get("created_at", 0)) > int(b.get("created_at", 0))
	)
	return result


func unread_count(life: LifeState, now_minutes: int, category: String = "") -> int:
	var count: int = 0
	for value: Variant in active(life, now_minutes):
		var entry: Dictionary = Dictionary(value)
		if not bool(entry.get("read", false)) and (category.is_empty() or str(entry.get("category", "")) == category):
			count += 1
	return count


func _valid_deep_link(value: String) -> bool:
	return value.begins_with("nexus://") and value.length() <= 256 and " " not in value
