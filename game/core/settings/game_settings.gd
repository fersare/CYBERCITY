class_name GameSettings
extends RefCounted

const SUPPORTED_LANGUAGES: PackedStringArray = ["es", "en"]

var language: String = "es"
var master_volume: float = 0.85
var music_volume: float = 0.75
var sfx_volume: float = 0.85
var ui_volume: float = 0.85
var haptics_intensity: int = 2
var screen_shake: int = 2
var flash_intensity: int = 1
var glitch_intensity: int = 1
var audio_hallucinations: int = 1
var quality_profile: String = "auto"
var ui_scale: float = 1.0
var reduced_motion: bool = false
var theme_id: String = NexusTheme.DEFAULT_ID
var last_life_id: String = ""
var _preserved: Dictionary = {}


func to_dict() -> Dictionary:
	var result: Dictionary = {
		"language": language,
		"audio": {
			"master": master_volume,
			"music": music_volume,
			"sfx": sfx_volume,
			"ui": ui_volume,
		},
		"game_sense": {
			"haptics": haptics_intensity,
			"screen_shake": screen_shake,
			"flash": flash_intensity,
			"glitch": glitch_intensity,
			"audio_hallucinations": audio_hallucinations,
		},
		"graphics": {"quality_profile": quality_profile},
		"interface": {"ui_scale": ui_scale, "theme_id": theme_id, "reduced_motion": reduced_motion},
		"last_life_id": last_life_id,
	}
	for key: Variant in _preserved:
		if not result.has(key):
			result[key] = _preserved[key]
		elif result[key] is Dictionary and _preserved[key] is Dictionary:
			for field: Variant in _preserved[key]:
				if not result[key].has(field):
					result[key][field] = _preserved[key][field]
	return result


static func from_dict(data: Dictionary) -> GameSettings:
	var settings := GameSettings.new()
	settings._preserved = data.duplicate(true)
	settings.language = str(data.get("language", settings.language))

	var audio: Dictionary = data.get("audio", {})
	settings.master_volume = float(audio.get("master", settings.master_volume))
	settings.music_volume = float(audio.get("music", settings.music_volume))
	settings.sfx_volume = float(audio.get("sfx", settings.sfx_volume))
	settings.ui_volume = float(audio.get("ui", settings.ui_volume))

	var game_sense: Dictionary = data.get("game_sense", {})
	settings.haptics_intensity = int(game_sense.get("haptics", settings.haptics_intensity))
	settings.screen_shake = int(game_sense.get("screen_shake", settings.screen_shake))
	settings.flash_intensity = int(game_sense.get("flash", settings.flash_intensity))
	settings.glitch_intensity = int(game_sense.get("glitch", settings.glitch_intensity))
	settings.audio_hallucinations = int(game_sense.get("audio_hallucinations", settings.audio_hallucinations))

	var graphics: Dictionary = data.get("graphics", {})
	settings.quality_profile = str(graphics.get("quality_profile", settings.quality_profile))
	var interface_data: Dictionary = data.get("interface", {})
	settings.ui_scale = float(interface_data.get("ui_scale", settings.ui_scale))
	settings.reduced_motion = bool(interface_data.get("reduced_motion", false))
	settings.theme_id = str(interface_data.get("theme_id", settings.theme_id))
	settings.last_life_id = str(data.get("last_life_id", ""))
	settings.sanitize()
	return settings


func sanitize() -> void:
	if not SUPPORTED_LANGUAGES.has(language):
		language = "es"
	master_volume = clampf(master_volume, 0.0, 1.0)
	music_volume = clampf(music_volume, 0.0, 1.0)
	sfx_volume = clampf(sfx_volume, 0.0, 1.0)
	ui_volume = clampf(ui_volume, 0.0, 1.0)
	haptics_intensity = clampi(haptics_intensity, 0, 3)
	screen_shake = clampi(screen_shake, 0, 2)
	flash_intensity = clampi(flash_intensity, 0, 2)
	glitch_intensity = clampi(glitch_intensity, 0, 2)
	audio_hallucinations = clampi(audio_hallucinations, 0, 2)
	if quality_profile not in ["auto", "low", "medium", "high"]:
		quality_profile = "auto"
	ui_scale = clampf(ui_scale, 0.8, 1.4)
	theme_id = NexusTheme.sanitize(theme_id)
