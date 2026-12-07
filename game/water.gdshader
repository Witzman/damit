shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.16, 0.3, 0.3, 0.45);
uniform float flow = 0.15;
uniform float foam = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wave = sin(world.x * 3.1 + TIME * 1.3) * sin(world.z * 2.3 + TIME * flow * 12.0);
	ALBEDO = mix(color.rgb + wave * 0.035, vec3(0.9), foam * smoothstep(0.2, 0.8, wave));
	ALPHA = color.a;
	ROUGHNESS = 0.12;
}
