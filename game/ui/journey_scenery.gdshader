shader_type canvas_item;
uniform float distance = 0.0;
uniform bool sideways = false;
uniform float moving = 0.0;
varying vec4 modulation;
void vertex() {
	modulation = COLOR;
}
void fragment() {
	vec2 uv = UV;
	if (sideways) {
		uv.x = fract(uv.x + distance * .135);
	} else {
		vec2 horizon = vec2(.5,.49);
		uv = (uv-horizon)/(1.0+distance*.025)+horizon;
	}
	vec4 scene = texture(TEXTURE,uv);
	if (sideways && moving > .01) {
		scene = mix(scene,(texture(TEXTURE,uv+vec2(.003*moving,0.0))+texture(TEXTURE,uv-vec2(.003*moving,0.0)))*.5,.3);
	}
	// Fragment COLOR already includes the unshifted texture in canvas shaders.
	// Multiply by vertex modulation only, otherwise scenery becomes a dark ghost.
	COLOR = scene * modulation;
}
