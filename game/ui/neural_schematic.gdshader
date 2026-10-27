shader_type canvas_item;
render_mode unshaded;

uniform vec4 signal_color : source_color = vec4(0.125, 0.835, 0.922, 1.0);

void fragment() {
	vec4 modulation = COLOR;
	vec4 source = texture(TEXTURE, UV);
	float light = max(source.r, max(source.g, source.b));
	// Remove the black backing while retaining antialiased wireframe detail.
	float coverage = smoothstep(0.012, 0.055, light);
	vec3 wire_color = mix(vec3(0.62, 0.73, 0.78), signal_color.rgb, 0.28);
	float detail = mix(0.65, 1.0, smoothstep(0.025, 0.5, light));
	COLOR = vec4(wire_color * detail, source.a * coverage) * modulation;
}
