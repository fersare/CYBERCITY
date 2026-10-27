extends SceneTree

## Catalog and runtime checks for the supplied soundtrack package.  The tests
## intentionally exercise the same AudioManager API used by the shell so a
## missing import cannot silently leave the game without music.

var _checks: int = 0
var _failures: int = 0
var _host: Node
var _audio: AudioManager


func _initialize() -> void:
	_host = Node.new()
	_host.name = "MusicTestHost"
	root.add_child(_host)
	_audio = AudioManager.new()
	_audio.attach(_host)
	await process_frame
	_test_catalog()
	_test_contexts_and_playlist()
	_audio.detach()
	_host.queue_free()
	await process_frame
	if _failures == 0:
		print("PASS: %d music package checks" % _checks)
	else:
		printerr("FAIL: %d of %d music package checks" % [_failures, _checks])
	quit(_failures)


func _test_catalog() -> void:
	var track_ids: PackedStringArray = _audio.music_track_ids()
	_expect_equal(track_ids.size(), 7, "music manifest contains all supplied tracks")
	_expect_true(track_ids.has("music_main_menu"), "main menu track is catalogued")
	_expect_true(track_ids.has("music_character_creation"), "character creation track is catalogued")
	var playlist_ids: PackedStringArray = _audio.music_playlist_ids()
	_expect_true(playlist_ids.has("tp_random"), "TP playlist is catalogued")
	var tp_tracks: PackedStringArray = _audio.music_playlist_tracks(&"tp_random")
	_expect_equal(tp_tracks.size(), 5, "all TP-prefixed supplied tracks are in the random playlist")
	for track_id: String in tp_tracks:
		var path: String = _audio.music_asset_path(StringName(track_id))
		_expect_true(FileAccess.file_exists(path), "music asset exists for %s" % track_id)


func _test_contexts_and_playlist() -> void:
	_expect_true(_audio.play_music_for_context(&"menu"), "menu context starts its authored track")
	_expect_equal(_audio.current_music_track(), &"music_main_menu", "menu context selects Cyber City Awakening")
	_expect_equal(_audio.current_music_playlist(), &"", "menu context is not a playlist")
	_expect_true(_audio.play_music_for_context(&"creator"), "creator context starts its authored track")
	_expect_equal(_audio.current_music_track(), &"music_character_creation", "creator context selects Nobody in the Megacity")
	_expect_true(_audio.play_music_for_context(&"gameplay"), "gameplay context starts TP playlist")
	_expect_equal(_audio.current_music_playlist(), &"tp_random", "gameplay uses the TP random playlist")
	_expect_true(_audio.current_music_track() in _audio.music_playlist_tracks(&"tp_random"), "playlist selects a supplied TP track")
	var previous_track: StringName = _audio.current_music_track()
	_audio._on_music_finished(_audio._music_active_slot)
	_expect_true(_audio.current_music_track() != previous_track, "playlist advances automatically when a track finishes")
	_expect_true(not _audio.play_music_for_context(&"missing_context"), "unknown music context fails safely")


func _expect_true(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("FAIL: " + label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_expect_true(actual == expected, "%s (actual=%s expected=%s)" % [label, str(actual), str(expected)])
