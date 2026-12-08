shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.16, 0.3, 0.3, 0.45);
uniform float flow = 0.15;
uniform float foam = 0.0;
// how far the far end of a jet falls
uniform float dip = 0.0;
uniform vec2 notch = vec2(0.0, 2.4);
uniform float suction = 0.0;
uniform vec2 ripple_at = vec2(0.0, 0.0);
uniform float ripple_age = 100.0;

varying vec3 world;

void vertex() {
	float falling = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	VERTEX.y -= falling * falling * dip;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wave = sin(world.x * 3.1 + TIME * 1.3) * sin(world.z * 2.3 + TIME * flow * 12.0);
	ALBEDO = color.rgb;
	// tea-coloured creek water that mirrors the evening sky at a flat angle
	vec3 ripple = vec3(
		cos(world.x * 3.1 + TIME * 1.3) + 0.6 * cos((world.x + world.z) * 7.0 - TIME * 2.1), 0.0,
		cos(world.z * 2.3 + TIME * flow * 12.0) + 0.6 * cos((world.z - world.x) * 5.3 + TIME * 1.7)) * 0.07;
	// lines running into the notch, and rings where something was moved
	vec2 to_notch = world.xz - notch;
	float far = length(to_notch);
	// both only cost something while there is something to show
	float drawn = 0.0;
	if (suction > 0.0) {
		drawn = sin(far * 16.0 + TIME * 7.0) * exp(-far * 1.1) * suction;
	}
	vec2 from_pull = world.xz - ripple_at;
	float away = length(from_pull);
	float ring = 0.0;
	if (ripple_age < 3.0) {
		ring = sin((away - ripple_age * 0.9) * 22.0) * exp(-ripple_age * 1.4)
			* (1.0 - smoothstep(0.0, 0.35, abs(away - ripple_age * 0.9)));
	}
	vec2 tilt = to_notch / max(far, 0.05) * drawn + from_pull / max(away, 0.05) * ring;
	ripple.xz += tilt * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(ripple + vec3(0.0, 1.0, 0.0)), 0.0)).xyz);
	float flat_look = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// a little sky in it from every angle, so the surface can be seen
	EMISSION = vec3(0.34, 0.31, 0.32) * (0.16 + flat_look * 0.6) + max(wave, 0.0) * 0.05;
	// glints and crests, so the surface and its movement can be seen
	float glint = smoothstep(0.82, 1.0, sin(world.x * 5.0 + sin(world.z * 2.0 + TIME)) * sin(world.z * 6.0 + TIME * (1.0 + flow * 4.0)));
	EMISSION += vec3(0.5, 0.42, 0.34) * (glint * 0.18 + max(drawn, 0.0) * 0.3 + max(ring, 0.0) * 0.5);
	ALPHA = clamp(color.a + flat_look * 0.25 + wave * 0.03, 0.0, 1.0);
	if (foam > 0.0) {
		// broken white streaks running into the pipe, fading out at the edges
		float streak = smoothstep(0.35, 0.9,
			sin(world.x * 31.0 + sin(world.z * 5.0 + TIME * 2.0) * 2.0) * 0.6
			+ sin(world.z * 3.0 + TIME * flow * 9.0 + world.x * 7.0) * 0.4);
		float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x)
			* smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(vec3(0.45, 0.38, 0.26), vec3(0.92), streak);
		EMISSION = vec3(0.0);
		ALPHA = (0.25 + streak * 0.75) * edge * foam;
	}
	ROUGHNESS = 0.3;
	SPECULAR = 0.25;
}
