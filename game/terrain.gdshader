shader_type spatial;
// Blends soil, gravel and grass photos by the vertex colour. Two sizes of each
// photo are mixed so the repetition does not show.

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic;
// upstream of the road: where the pond stood and where it stands now
uniform float old_shore = 1.4;
uniform float water_level = 1.4;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 both(sampler2D photo, float size) {
	// height counts too, so steep faces are not smeared into stripes
	vec2 at = vec2(world.x + world.y * 0.35, world.z + world.y * 1.2);
	return mix(texture(photo, at * size).rgb, texture(photo, at.yx * size * 0.23).rgb, 0.4);
}

void fragment() {
	vec3 color = both(soil, 0.55) * vec3(0.62, 0.52, 0.42);
	color = mix(color, both(grass, 0.6) * vec3(0.55, 0.6, 0.38), COLOR.g);
	color = mix(color, both(gravel, 0.8) * vec3(0.55, 0.5, 0.43), COLOR.r);
	// the old shore line is a little ragged
	float ragged = sin(world.x * 2.1) * 0.03 + sin(world.z * 3.7 + world.x) * 0.02;
	float upstream = step(0.0, world.z);
	float shore = mix(0.0, old_shore, upstream) + ragged;
	float level = mix(-0.15, water_level, upstream);
	float was_wet = 1.0 - smoothstep(shore - 0.05, shore + 0.05, world.y);
	// brown silt where the water was, stones still showing through
	vec3 silt = both(mud, 0.7) * vec3(0.66, 0.5, 0.34);
	color = mix(color, silt, was_wet * (1.0 - COLOR.r * 0.8));
	// just above the sinking water it is still dark and glistening
	float fresh = was_wet * (1.0 - smoothstep(level + 0.02, level + 0.3, world.y));
	ALBEDO = color * mix(1.0, 0.7, fresh);
	ROUGHNESS = mix(1.0, 0.75, fresh);
	// a pale line where the water touches land, lapping a little
	float lap = water_level + ragged * 0.3 + sin(TIME * 1.6 + world.x * 4.0) * 0.006;
	float line = upstream * (1.0 - smoothstep(0.008, 0.03, abs(world.y - lap)));
	ALBEDO = mix(ALBEDO, vec3(0.8, 0.72, 0.6), line * 0.8);
	EMISSION = vec3(0.25, 0.2, 0.16) * line;
	SPECULAR = 0.2;
}
