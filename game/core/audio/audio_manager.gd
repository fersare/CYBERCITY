class_name AudioManager
extends RefCounted

## Owns the short, diegetic sounds used by Nexus UI surfaces. It deliberately
## stays separate from game state: callers can play feedback before an action,
## while the service that owns the action remains responsible for committing it.

const SOUND_PATHS: Dictionary = {
	"terminal_contact": "res://assets/audio/terminal_contact.wav",
	"terminal_reject": "res://assets/audio/terminal_contact.wav",
	"terminal_validate": "res://assets/audio/terminal_validate.wav",
	"transport_departure": "res://assets/audio/transport_departure.wav",
	"vehicle_ignition": "res://assets/audio/vehicle_ignition.wav",
	"vehicle_drive": "res://assets/audio/vehicle_drive.wav",
}
const MUSIC_MANIFEST_PATH: String = "res://content/definitions/music.json"
const MUSIC_FADE_SECONDS: float = 2.0

var _host: Node
var _players: Dictionary = {}
var _streams: Dictionary = {}
var _channel_tweens: Dictionary = {}
var _music_manifest_loaded: bool = false
var _music_tracks: Dictionary = {}
var _music_playlists: Dictionary = {}
var _music_contexts: Dictionary = {}
var _music_streams: Dictionary = {}
var _music_players: Array = []
var _music_tweens: Dictionary = {}
var _music_queue: Array[String] = []
var _music_playlist_id: String = ""
var _music_track_id: String = ""
var _music_active_slot: int = -1


func apply_settings(settings: GameSettings) -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_ensure_bus("UI")
	_set_bus_volume("Master", settings.master_volume)
	_set_bus_volume("Music", settings.music_volume)
	_set_bus_volume("SFX", settings.sfx_volume)
	_set_bus_volume("UI", settings.ui_volume)


## Attach playback nodes to a live scene node. Audio calls stay harmless until
## this has happened, which keeps headless catalog and save tests independent
## from an active scene tree.
func attach(host: Node) -> void:
	if host == null or not is_instance_valid(host):
		return
	if _host == host and is_instance_valid(_host):
		_repair_players_for_host()
		return
	_stop_and_release_players()
	_host = host


func detach() -> void:
	_stop_and_release_players()
	_host = null
	_streams.clear()
	_music_streams.clear()


func play_ui(sound_id: StringName, channel: StringName = &"ui", pitch: float = 1.0) -> bool:
	return _play(sound_id, channel, &"UI", pitch)


func play_sfx(sound_id: StringName, channel: StringName = &"sfx", pitch: float = 1.0) -> bool:
	return _play(sound_id, channel, &"SFX", pitch)


## Starts the music assigned to a semantic screen context. Menu and creator
## contexts use their authored tracks; every gameplay screen uses the TP queue.
## The currently playing context is left alone so opening inventory or map does
## not restart the soundtrack.
func play_music_for_context(context: StringName, force_restart: bool = false) -> bool:
	_load_music_manifest()
	var definition: Dictionary = _music_contexts.get(String(context), {}) as Dictionary
	if definition.is_empty():
		return false
	var playlist_id: String = str(definition.get("playlist_id", ""))
	if not playlist_id.is_empty():
		return play_music_playlist(StringName(playlist_id), force_restart)
	var track_id: String = str(definition.get("track_id", ""))
	if track_id.is_empty():
		return false
	return play_music_track(StringName(track_id), force_restart)


func play_music_track(track_id: StringName, force_restart: bool = false, fade_seconds: float = MUSIC_FADE_SECONDS) -> bool:
	_load_music_manifest()
	var id: String = String(track_id)
	if not _music_tracks.has(id):
		return false
	if not force_restart and _music_playlist_id.is_empty() and _music_track_id == id and _music_slot_is_playing():
		return true
	_music_playlist_id = ""
	_music_queue.clear()
	return _start_music_track(id, fade_seconds)


func play_music_playlist(playlist_id: StringName, force_restart: bool = false, fade_seconds: float = MUSIC_FADE_SECONDS) -> bool:
	_load_music_manifest()
	var id: String = String(playlist_id)
	var definition: Dictionary = _music_playlists.get(id, {}) as Dictionary
	var tracks_value: Variant = definition.get("tracks", [])
	if not tracks_value is Array or (tracks_value as Array).is_empty():
		return false
	if not force_restart and _music_playlist_id == id and _music_slot_is_playing():
		return true
	_music_playlist_id = id
	_music_queue.clear()
	for track_value: Variant in tracks_value as Array:
		var track: String = str(track_value)
		if _music_tracks.has(track):
			_music_queue.append(track)
	if _music_queue.is_empty():
		_music_playlist_id = ""
		return false
	_music_queue.shuffle()
	return _play_next_music_track(fade_seconds)


func stop_music(fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	for tween_value: Variant in _music_tweens.values():
		if tween_value is Tween and is_instance_valid(tween_value):
			(tween_value as Tween).kill()
	_music_tweens.clear()
	_music_playlist_id = ""
	_music_queue.clear()
	_music_track_id = ""
	_music_active_slot = -1
	for index: int in range(_music_players.size()):
		var player_value: Variant = _music_players[index]
		var player: AudioStreamPlayer = player_value as AudioStreamPlayer
		if player == null or not is_instance_valid(player):
			continue
		if fade_seconds <= 0.0 or _host == null or not is_instance_valid(_host):
			player.stop()
			player.volume_db = 0.0
			continue
		var tween: Tween = _host.create_tween()
		_music_tweens[index] = tween
		tween.tween_property(player, "volume_db", -60.0, fade_seconds)
		tween.tween_callback(func() -> void:
			if is_instance_valid(player):
				player.stop()
				player.volume_db = 0.0
			_music_tweens.erase(index)
		)


func current_music_track() -> StringName:
	return StringName(_music_track_id)


func current_music_playlist() -> StringName:
	return StringName(_music_playlist_id)


func music_track_ids() -> PackedStringArray:
	_load_music_manifest()
	var result := PackedStringArray()
	for track_id: Variant in _music_tracks.keys():
		result.append(str(track_id))
	return result


func music_playlist_ids() -> PackedStringArray:
	_load_music_manifest()
	var result := PackedStringArray()
	for playlist_id: Variant in _music_playlists.keys():
		result.append(str(playlist_id))
	return result


func music_playlist_tracks(playlist_id: StringName) -> PackedStringArray:
	_load_music_manifest()
	var result := PackedStringArray()
	var definition: Dictionary = _music_playlists.get(String(playlist_id), {}) as Dictionary
	var tracks_value: Variant = definition.get("tracks", [])
	if tracks_value is Array:
		for track_value: Variant in tracks_value as Array:
			result.append(str(track_value))
	return result


func music_asset_path(track_id: StringName) -> String:
	_load_music_manifest()
	var definition: Dictionary = _music_tracks.get(String(track_id), {}) as Dictionary
	return str(definition.get("file", ""))


func _load_music_manifest() -> void:
	if _music_manifest_loaded:
		return
	_music_manifest_loaded = true
	if not FileAccess.file_exists(MUSIC_MANIFEST_PATH):
		push_warning("Music manifest missing: %s" % MUSIC_MANIFEST_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MUSIC_MANIFEST_PATH))
	if not parsed is Dictionary:
		push_warning("Music manifest is not a JSON object")
		return
	var data: Dictionary = parsed as Dictionary
	var tracks_value: Variant = data.get("tracks", [])
	if tracks_value is Array:
		for track_value: Variant in tracks_value as Array:
			if not track_value is Dictionary:
				continue
			var track: Dictionary = track_value as Dictionary
			var track_id: String = str(track.get("track_id", ""))
			var file_path: String = str(track.get("file", ""))
			if not track_id.is_empty() and not file_path.is_empty():
				_music_tracks[track_id] = track.duplicate(true)
	var playlists_value: Variant = data.get("playlists", {})
	if playlists_value is Dictionary:
		for playlist_value: Variant in (playlists_value as Dictionary).keys():
			var playlist_id: String = str(playlist_value)
			var definition: Variant = (playlists_value as Dictionary).get(playlist_value)
			if definition is Dictionary:
				_music_playlists[playlist_id] = (definition as Dictionary).duplicate(true)
	var contexts_value: Variant = data.get("contexts", {})
	if contexts_value is Dictionary:
		for context_value: Variant in (contexts_value as Dictionary).keys():
			var context_id: String = str(context_value)
			var context_definition: Variant = (contexts_value as Dictionary).get(context_value)
			if context_definition is Dictionary:
				_music_contexts[context_id] = (context_definition as Dictionary).duplicate(true)


func _music_slot_is_playing() -> bool:
	if _music_active_slot < 0 or _music_active_slot >= _music_players.size():
		return false
	var player: AudioStreamPlayer = _music_players[_music_active_slot] as AudioStreamPlayer
	return player != null and is_instance_valid(player) and player.playing


func _play_next_music_track(fade_seconds: float) -> bool:
	if _music_queue.is_empty():
		var definition: Dictionary = _music_playlists.get(_music_playlist_id, {}) as Dictionary
		var tracks_value: Variant = definition.get("tracks", [])
		if tracks_value is Array:
			for track_value: Variant in tracks_value as Array:
				var track: String = str(track_value)
				if _music_tracks.has(track):
					_music_queue.append(track)
		_music_queue.shuffle()
	if _music_queue.is_empty():
		return false
	if _music_queue.size() > 1 and _music_queue[0] == _music_track_id:
		var first: String = _music_queue.pop_front()
		_music_queue.append(first)
	var next_track: String = _music_queue.pop_front()
	return _start_music_track(next_track, fade_seconds)


func _start_music_track(track_id: String, fade_seconds: float) -> bool:
	if _host == null or not is_instance_valid(_host):
		return false
	if DisplayServer.get_name() == "headless":
		_music_active_slot = -1
		_music_track_id = track_id
		return true
	var stream: AudioStream = _music_stream_for(track_id)
	if stream == null:
		return false
	if not _ensure_music_players():
		return false
	var target_slot: int = 0 if _music_active_slot != 0 else 1
	if _music_active_slot < 0:
		target_slot = 0
	var target: AudioStreamPlayer = _music_players[target_slot] as AudioStreamPlayer
	var previous: AudioStreamPlayer = _music_players[_music_active_slot] as AudioStreamPlayer if _music_active_slot >= 0 else null
	var target_tween: Tween = _music_tweens.get(target_slot) as Tween
	if target_tween != null and is_instance_valid(target_tween):
		target_tween.kill()
	var old_tween: Tween = _music_tweens.get(_music_active_slot) as Tween
	if old_tween != null and is_instance_valid(old_tween):
		old_tween.kill()
	if previous != null and is_instance_valid(previous) and previous != target:
		if fade_seconds > 0.0:
			var fade_out := _host.create_tween()
			_music_tweens[_music_active_slot] = fade_out
			fade_out.tween_property(previous, "volume_db", -60.0, fade_seconds)
			fade_out.tween_callback(func() -> void:
				if is_instance_valid(previous):
					previous.stop()
					previous.volume_db = 0.0
			)
		else:
			previous.stop()
			previous.volume_db = 0.0

	target.stop()
	target.bus = "Music"
	target.stream = stream
	target.volume_db = -60.0 if fade_seconds > 0.0 else 0.0
	target.play()
	_music_active_slot = target_slot
	_music_track_id = track_id
	if fade_seconds > 0.0:
		var fade_in := _host.create_tween()
		_music_tweens[target_slot] = fade_in
		fade_in.tween_property(target, "volume_db", 0.0, fade_seconds)
	return true
func _music_stream_for(track_id: String) -> AudioStream:
	var cached: Variant = _music_streams.get(track_id)
	if cached is AudioStream:
		return cached as AudioStream
	var definition: Dictionary = _music_tracks.get(track_id, {}) as Dictionary
	var path: String = str(definition.get("file", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resource: Resource = ResourceLoader.load(path)
	if not (resource is AudioStream):
		return null
	var stream: AudioStream = resource as AudioStream
	_music_streams[track_id] = stream
	return stream


func _ensure_music_players() -> bool:
	if _host == null or not is_instance_valid(_host):
		return false
	if _music_players.size() < 2:
		_music_players.resize(2)
	for index: int in range(2):
		var player: AudioStreamPlayer = _music_players[index] as AudioStreamPlayer
		if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
			player = AudioStreamPlayer.new()
			player.name = "NexusMusic_%d" % index
			player.process_mode = Node.PROCESS_MODE_ALWAYS
			player.bus = "Music"
			player.finished.connect(_on_music_finished.bind(index))
			_host.add_child(player)
			_music_players[index] = player
		elif player.get_parent() != _host:
			if player.get_parent() == null:
				_host.add_child(player)
			else:
				player.reparent(_host)
	return true


func _on_music_finished(slot_index: int) -> void:
	if slot_index != _music_active_slot or _music_playlist_id.is_empty():
		return
	_play_next_music_track(MUSIC_FADE_SECONDS)


func stop_channel(channel: StringName, fade_seconds: float = 0.0) -> void:
	var player: AudioStreamPlayer = _players.get(channel) as AudioStreamPlayer
	if player == null or not is_instance_valid(player):
		return
	var previous_tween: Tween = _channel_tweens.get(channel) as Tween
	if previous_tween != null and is_instance_valid(previous_tween):
		previous_tween.kill()
	_channel_tweens.erase(channel)
	if fade_seconds <= 0.0 or _host == null or not is_instance_valid(_host):
		player.stop()
		player.volume_db = 0.0
		return
	var tween: Tween = _host.create_tween()
	_channel_tweens[channel] = tween
	tween.tween_property(player, "volume_db", -60.0, fade_seconds)
	tween.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.stop()
			player.volume_db = 0.0
		_channel_tweens.erase(channel)
	)


func _play(sound_id: StringName, channel: StringName, bus: StringName, pitch: float) -> bool:
	if _host == null or not is_instance_valid(_host):
		return false
	if DisplayServer.get_name() == "headless":
		return String(sound_id).begins_with("combat_") or String(sound_id) in ["exploration_step","exploration_door"] or ResourceLoader.exists(str(SOUND_PATHS.get(String(sound_id), "")))
	var stream: AudioStream = _stream_for(sound_id)
	if stream == null:
		return false
	_ensure_bus(String(bus))
	var player: AudioStreamPlayer = _player_for(channel)
	if player == null:
		return false
	var previous_tween: Tween = _channel_tweens.get(channel) as Tween
	if previous_tween != null and is_instance_valid(previous_tween):
		previous_tween.kill()
	_channel_tweens.erase(channel)
	player.stop()
	player.bus = String(bus)
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.50, 1.75)
	player.volume_db = 0.0
	player.play()
	return true


func _stream_for(sound_id: StringName) -> AudioStream:
	var cached: Variant = _streams.get(sound_id)
	if cached is AudioStream:
		return cached as AudioStream
	var path: String = str(SOUND_PATHS.get(String(sound_id), ""))
	if String(sound_id) in ["exploration_step","exploration_door"]:
		var passage: AudioStream = preload("res://exploration/exploration_audio.gd").stream(String(sound_id))
		_streams[sound_id]=passage
		return passage
	if String(sound_id) in ["combat_attack","combat_rifle","combat_melee","combat_neural","combat_reload","combat_heal","combat_hit","combat_parry"]:
		var synthetic: AudioStream = preload("res://combat/combat_audio.gd").stream(String(sound_id))
		_streams[sound_id] = synthetic
		return synthetic
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resource: Resource = ResourceLoader.load(path)
	if not (resource is AudioStream):
		return null
	var stream: AudioStream = resource as AudioStream
	_streams[sound_id] = stream
	return stream


func _player_for(channel: StringName) -> AudioStreamPlayer:
	var existing: AudioStreamPlayer = _players.get(channel) as AudioStreamPlayer
	if existing != null and is_instance_valid(existing) and not existing.is_queued_for_deletion():
		if existing.get_parent() != _host:
			if existing.get_parent() == null:
				_host.add_child(existing)
			else:
				existing.reparent(_host)
		return existing
	if _host == null or not is_instance_valid(_host):
		return null
	var player := AudioStreamPlayer.new()
	player.name = "NexusAudio_%s" % String(channel)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	_host.add_child(player)
	_players[channel] = player
	return player


func _repair_players_for_host() -> void:
	for channel_value: Variant in _players.keys():
		var channel: StringName = StringName(channel_value)
		var player: AudioStreamPlayer = _players.get(channel) as AudioStreamPlayer
		if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
			var tween: Tween = _channel_tweens.get(channel) as Tween
			if tween != null and is_instance_valid(tween):
				tween.kill()
			_channel_tweens.erase(channel)
			_players.erase(channel)
			continue
		if player.get_parent() == _host:
			continue
		if player.get_parent() == null:
			_host.add_child(player)
		else:
			player.reparent(_host)
	_ensure_music_players()


func _stop_and_release_players() -> void:
	for tween_value: Variant in _channel_tweens.values():
		if tween_value is Tween and is_instance_valid(tween_value):
			(tween_value as Tween).kill()
	_channel_tweens.clear()
	for tween_value: Variant in _music_tweens.values():
		if tween_value is Tween and is_instance_valid(tween_value):
			(tween_value as Tween).kill()
	_music_tweens.clear()
	for player_value: Variant in _players.values():
		if player_value is AudioStreamPlayer and is_instance_valid(player_value):
			var player: AudioStreamPlayer = player_value as AudioStreamPlayer
			player.stop()
			player.stream = null
			player.free()
	_players.clear()
	for player_value: Variant in _music_players:
		if player_value is AudioStreamPlayer and is_instance_valid(player_value):
			var music_player: AudioStreamPlayer = player_value as AudioStreamPlayer
			music_player.stop()
			music_player.stream = null
			music_player.free()
	_music_players.clear()
	_music_active_slot = -1


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func _set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var value: float = clampf(linear_volume, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value <= 0.0001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
