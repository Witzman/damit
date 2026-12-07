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
	ALBEDO = color.rgb + wave * 0.035;
	ALPHA = color.a;
	if (foam > 0.0) {
		// broken white streaks running into the pipe, fading out at the edges
		float streak = smoothstep(0.35, 0.9,
			sin(world.x * 23.0 + sin(world.z * 3.0) * 2.0) * 0.5
			+ sin(world.z * 7.0 + TIME * flow * 9.0 + world.x * 11.0) * 0.5);
		float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x)
			* smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = vec3(0.92);
		ALPHA = streak * edge * foam;
	}
	ROUGHNESS = 0.12;
}
