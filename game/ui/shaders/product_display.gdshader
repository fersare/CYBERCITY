shader_type canvas_item;
// Presentation compositing for opaque studio art. Source files stay untouched.
uniform float shadow_floor = 0.012;
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float light = max(pixel.r, max(pixel.g, pixel.b));
	float coverage = smoothstep(shadow_floor, shadow_floor + 0.022, light);
	COLOR = vec4(pixel.rgb, pixel.a * coverage);
}
