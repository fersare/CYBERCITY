class_name NexusTheme
extends RefCounted

const DEFAULT_ID: String = "nexus_cyan"
const FONT_DISPLAY_PATH: String = "res://assets/fonts/Oxanium-Variable.ttf"
const FONT_BODY_PATH: String = "res://assets/fonts/IBMPlexSans-Regular.ttf"
const FONT_MONO_PATH: String = "res://assets/fonts/IBMPlexMono-Regular.ttf"

const VISUAL_DEFAULTS: Dictionary = {
	"cut_size": 10.0,
	"border_width": 1.0,
	"active_border_width": 2.0,
	"surface_alpha": 0.88,
	"quiet_alpha": 0.035,
	"ambient_alpha": 0.075,
	"signal_alpha": 0.72,
	"motion_speed": 1.0,
	"motion_budget": 3,
	"entry_duration": 0.22,
	"selection_duration": 0.14,
	"map_zoom_duration": 0.34,
	"combat_warning_duration": 0.72,
	"transition_flash_duration": 0.24,
}

const _PALETTES: Dictionary = {
	"nexus_cyan": {
		"label": "NEXUS // CYAN",
		"description": "La interfaz urbana de enlace rápido.",
		"hub_background": "res://assets/ui/nexus_hub_atmosphere_nexus_cyan_v1.png",
		"background": Color("050a11"), "surface": Color("091722"), "surface_alt": Color("0d2230"),
		"primary": Color("20e6dc"), "secondary": Color("d62d65"), "highlight": Color("7dfcf5"),
		"line": Color("285365"), "text_primary": Color("f2f7fa"), "text_secondary": Color("b5c7d1"),
		"muted": Color("7893a3"), "warning": Color("f4b942"), "danger": Color("ff365e"),
		"success": Color("66e39a"), "glow": Color("20e6dc55")
	},
	"vanta_violet": {
		"label": "VANTA // ULTRAVIOLET",
		"description": "Una capa silenciosa para leer la red en profundidad.",
		"hub_background": "res://assets/ui/nexus_hub_atmosphere_vanta_violet_v1.png",
		"background": Color("070711"), "surface": Color("101124"), "surface_alt": Color("171936"),
		"primary": Color("a78bfa"), "secondary": Color("4ab9ff"), "highlight": Color("d8c9ff"),
		"line": Color("44416d"), "text_primary": Color("f4f3ff"), "text_secondary": Color("c1c4e0"),
		"muted": Color("8589ad"), "warning": Color("f4b942"), "danger": Color("ff416b"),
		"success": Color("70e3a1"), "glow": Color("a78bfa55")
	},
	"aegis_amber": {
		"label": "AEGIS // AMBER",
		"description": "Un perfil industrial de señal clara y lectura táctica.",
		"hub_background": "res://assets/ui/nexus_hub_atmosphere_aegis_amber_v1.png",
		"background": Color("0c0a07"), "surface": Color("1a1510"), "surface_alt": Color("2a2115"),
		"primary": Color("f4b942"), "secondary": Color("5fd7be"), "highlight": Color("ffe39a"),
		"line": Color("665333"), "text_primary": Color("fff7e6"), "text_secondary": Color("d7c6a4"),
		"muted": Color("a29170"), "warning": Color("ffcf4d"), "danger": Color("ff5260"),
		"success": Color("6ce29d"), "glow": Color("f4b94255")
	},
	"mirage_rose": {
		"label": "MIRAGE // ROSE",
		"description": "Una identidad mediática, cálida y peligrosamente atractiva.",
		"hub_background": "res://assets/ui/nexus_hub_atmosphere_mirage_rose_v1.png",
		"background": Color("10070f"), "surface": Color("21101d"), "surface_alt": Color("32162a"),
		"primary": Color("ef4d9a"), "secondary": Color("36d5cf"), "highlight": Color("ff9dc9"),
		"line": Color("6b3455"), "text_primary": Color("fff2f8"), "text_secondary": Color("e0bbcf"),
		"muted": Color("aa7894"), "warning": Color("f4c24d"), "danger": Color("ff4569"),
		"success": Color("6be4a0"), "glow": Color("ef4d9a55")
	},
	"verdant_kernel": {
		"label": "KERNEL // VERDANT",
		"description": "Una señal industrial de alto contraste para una lectura técnica y silenciosa.",
		"hub_background": "res://assets/ui/nexus_hub_atmosphere_kernel_verdant_v1.png",
		"background": Color("060c0a"), "surface": Color("0a1915"), "surface_alt": Color("102820"),
		"primary": Color("b7f34a"), "secondary": Color("69d3c8"), "highlight": Color("e8ffb0"),
		"line": Color("2d573f"), "text_primary": Color("f2f8e8"), "text_secondary": Color("b5c7b6"),
		"muted": Color("7d9883"), "warning": Color("f7c65a"), "danger": Color("ff586b"),
		"success": Color("8de6a2"), "glow": Color("b7f34a55")
	}
}


static func ids() -> PackedStringArray:
	return PackedStringArray(_PALETTES.keys())


static func sanitize(theme_id: String) -> String:
	return theme_id if _PALETTES.has(theme_id) else DEFAULT_ID


static func palette(theme_id: String) -> Dictionary:
	var safe_id: String = sanitize(theme_id)
	return (_PALETTES[safe_id] as Dictionary).duplicate(true)


static func label(theme_id: String) -> String:
	return str(palette(theme_id).get("label", "NEXUS // CYAN"))


static func description(theme_id: String) -> String:
	return str(palette(theme_id).get("description", "Perfil visual del dispositivo Nexus."))


static func visual_tokens(theme_palette: Dictionary) -> Dictionary:
	var tokens: Dictionary = VISUAL_DEFAULTS.duplicate(true)
	var glitch: float = clampf(float(theme_palette.get("glitch_intensity", 0.5)), 0.0, 1.0)
	var flash: float = clampf(float(theme_palette.get("flash_intensity", 0.5)), 0.0, 1.0)
	var shake: float = clampf(float(theme_palette.get("screen_shake", 1.0)), 0.0, 1.0)
	tokens["glitch_alpha"] = glitch
	tokens["flash_alpha"] = flash
	tokens["shake_alpha"] = shake
	tokens["ambient_alpha"] = float(tokens["ambient_alpha"]) * (0.72 + glitch * 0.28)
	tokens["signal_alpha"] = float(tokens["signal_alpha"]) * (0.72 + flash * 0.28)
	tokens["motion_speed"] = 0.82 + glitch * 0.28
	return tokens


static func duration(theme_palette: Dictionary, key: StringName, fallback: float) -> float:
	var tokens := visual_tokens(theme_palette)
	var value: float = float(tokens.get(String(key), fallback))
	return value / maxf(float(tokens.get("motion_speed", 1.0)), 0.01)


static func font_display() -> Font:
	return load(FONT_DISPLAY_PATH) as Font


static func font_body() -> Font:
	return load(FONT_BODY_PATH) as Font


static func font_mono() -> Font:
	return load(FONT_MONO_PATH) as Font
