shader_type canvas_item;
uniform float age = 0.0;
uniform float density = .12;
uniform vec4 tint : source_color = vec4(.47,.57,.64,1.0);
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 s = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),s.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),s.x),s.y);
}
void fragment() {
	vec2 p = UV*vec2(4.0,3.0)+vec2(age*.018,age*.007);
	float n = noise(p)*.55+noise(p*2.03)*.3+noise(p*4.17)*.15;
	COLOR = vec4(tint.rgb,smoothstep(.2,.8,n)*density);
}
