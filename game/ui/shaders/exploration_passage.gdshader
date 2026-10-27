shader_type canvas_item;
uniform sampler2D destination : source_color, filter_linear;
uniform vec4 source_region = vec4(0.0,0.0,1.0,1.0);
uniform vec4 target_region = vec4(0.0,0.0,1.0,1.0);
uniform float progress : hint_range(0.0,1.0) = 1.0;
uniform vec2 direction = vec2(0.0,-1.0);
uniform bool doorway = false;
uniform float motion_strength = 1.0;
void fragment() {
	float advance = smoothstep(0.10,0.68,progress);
	float settle = smoothstep(0.70,1.0,progress);
	vec2 old_uv = (UV-0.5)/(1.0+advance*0.105*motion_strength)+0.5+direction*advance*0.018*motion_strength;
	vec2 new_uv = (UV-0.5)/(1.0+(1.0-settle)*0.035*motion_strength)+0.5-direction*(1.0-settle)*0.014*motion_strength;
	vec4 a = texture(TEXTURE,source_region.xy+old_uv*source_region.zw);
	vec4 b = texture(destination,target_region.xy+new_uv*target_region.zw);
	float passage = smoothstep(0.36,0.88,progress);
	float mask;
	if (doorway) {
		float edge = abs(UV.x-0.5)*2.0;
		mask = 1.0-smoothstep(passage-0.012,passage+0.012,edge);
	} else {
		float axis = abs(direction.x)>0.5 ? (direction.x>0.0 ? UV.x : 1.0-UV.x) : (1.0-UV.y);
		mask = 1.0-smoothstep(passage-0.015,passage+0.015,axis);
	}
	if (progress>=0.995) mask=1.0;
	if (progress<=0.005) mask=0.0;
	if (motion_strength==0.0) mask=smoothstep(0.0,1.0,progress);
	COLOR = mix(a,b,mask);
}
