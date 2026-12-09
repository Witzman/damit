// THROWAWAY (#49): water over the dam. COLOR r = speed, g = depth, UV2 = direction.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

varying vec3 world;
varying vec2 dir;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dir = UV2;
}

void fragment() {
	vec2 p = world.xz * 5.0 - dir * TIME * 3.0;
	float streak = 0.5 + 0.5 * sin(p.x * 1.3 + sin(p.y)) * sin(p.y * 1.7 + sin(p.x * 0.7));
	float fast = smoothstep(0.3, 1.0, COLOR.r);
	float foam = fast * smoothstep(0.55, 1.0, streak) * 0.45;
	ALBEDO = mix(vec3(0.17, 0.22, 0.2), vec3(0.78, 0.8, 0.76), foam);
	EMISSION = vec3(0.05, 0.06, 0.06) * (0.5 + streak * fast);
	ALPHA = clamp(0.4 + COLOR.g * 0.4 + foam * 0.5, 0.0, 0.85) * COLOR.a;
	ROUGHNESS = 0.15;
}
