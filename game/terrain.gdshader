shader_type spatial;
// Blends soil, gravel and grass photos by the vertex colour. Two sizes of each
// photo are mixed so the repetition does not show.

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 both(sampler2D photo, float size) {
	vec2 at = world.xz + vec2(world.y * 0.7);
	return mix(texture(photo, at * size).rgb, texture(photo, at.yx * size * 0.23).rgb, 0.4);
}

void fragment() {
	vec3 color = both(soil, 0.55) * vec3(0.62, 0.52, 0.42);
	color = mix(color, both(grass, 0.6) * vec3(0.55, 0.6, 0.38), COLOR.g);
	color = mix(color, both(gravel, 0.8) * vec3(0.55, 0.5, 0.43), COLOR.r);
	// wet and darker close to the water line
	ALBEDO = color * mix(0.55, 1.0, smoothstep(0.1, 0.5, world.y));
	ROUGHNESS = 1.0;
}
