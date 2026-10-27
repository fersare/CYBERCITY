extends SceneTree

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	var manifest_path := "res://content/definitions/news_images.json"
	_expect_true(FileAccess.file_exists(manifest_path), "news image manifest exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path)) if FileAccess.file_exists(manifest_path) else null
	_expect_true(parsed is Dictionary, "news image manifest is valid JSON")
	if parsed is Dictionary:
		var data: Dictionary = parsed as Dictionary
		var entries: Array = []
		for section_id: String in ["generated", "generated_extra"]:
			var section: Variant = data.get(section_id, [])
			if section is Array:
				entries.append_array(section as Array)
		_expect_equal(entries.size(), 50, "news catalog contains exactly 50 images")
		var ids := {}
		for entry_value: Variant in entries:
			_expect_true(entry_value is Dictionary, "news catalog entry is an object")
			if not entry_value is Dictionary:
				continue
			var entry: Dictionary = entry_value as Dictionary
			var image_id: String = str(entry.get("image_id", ""))
			var path: String = str(entry.get("file", ""))
			_expect_true(not image_id.is_empty(), "news catalog entry has an id")
			_expect_true(not ids.has(image_id), "news catalog ids are unique: %s" % image_id)
			ids[image_id] = true
			_expect_true(FileAccess.file_exists(path), "news asset exists: %s" % image_id)
			var texture: Texture2D = load(path) as Texture2D
			_expect_true(texture != null, "news asset imports: %s" % image_id)
			if texture != null:
				var ratio: float = float(texture.get_width()) / maxf(float(texture.get_height()), 1.0)
				_expect_true(ratio >= 2.7 and ratio <= 3.3, "news asset keeps panoramic ratio: %s" % image_id)
	if _failures == 0:
		print("PASS: %d news asset checks" % _checks)
	else:
		printerr("FAIL: %d of %d news asset checks" % [_failures, _checks])
	quit(_failures)


func _expect_true(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("FAIL: " + label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_expect_true(actual == expected, "%s (actual=%s expected=%s)" % [label, str(actual), str(expected)])
