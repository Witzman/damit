// THROWAWAY (#49): the pool before the pipe, with a whirl that grows with the flow.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform float strength = 0.0;
uniform vec2 eye = vec2(0.0, 2.3);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length(world.xz - eye);
	VERTEX.y -= strength * 0.22 * exp(-far * far * 18.0);
}

void fragment() {
	vec2 to = world.xz - eye;
	float far = length(to);
	float arm = sin(atan(to.y, to.x) * 3.0 + far * 17.0 - TIME * (3.0 + strength * 7.0));
	float whirl = smoothstep(0.2, 1.0, arm) * exp(-far * 1.6) * strength;
	ALBEDO = mix(vec3(0.16, 0.19, 0.14), vec3(0.88, 0.84, 0.74), whirl);
	ALBEDO *= 1.0 - strength * 0.85 * exp(-far * far * 45.0);
	EMISSION = vec3(0.2, 0.18, 0.18) * (0.3 + whirl);
	ALPHA = 0.82;
	ROUGHNESS = 0.2;
}
