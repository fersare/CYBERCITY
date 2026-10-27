shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.44;

void fragment() {
	// Background readability only; no lighting, depth or gradients on controls.
	float fade = 1.0 - smoothstep(0.11, 0.34, UV.y);
	COLOR = vec4(0.003, 0.008, 0.018, fade * strength);
}
