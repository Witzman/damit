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
	vec2 p = world.xz * 14.0 - dir * TIME * 9.0;
	float streak = sin(p.x * 1.3 + sin(p.y)) * sin(p.y * 1.7 + sin(p.x * 0.7));
	float foam = smoothstep(0.25, 0.8, COLOR.r) * smoothstep(0.0, 0.6, streak + COLOR.r - 0.6);
	ALBEDO = mix(vec3(0.17, 0.2, 0.15), vec3(0.9, 0.86, 0.76), foam);
	EMISSION = vec3(0.22, 0.2, 0.2) * (0.25 + max(streak, 0.0) * 0.5 * min(COLOR.r * 3.0, 1.0));
	ALPHA = clamp(0.35 + COLOR.g * 0.5 + foam, 0.0, 0.95) * COLOR.a;
	ROUGHNESS = 0.2;
}
