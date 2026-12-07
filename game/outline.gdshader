shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 color : source_color = vec4(1.0);
uniform float width = 0.025;

void vertex() {
	// pushes every corner away from the middle; split normals cannot open gaps
	VERTEX += sign(VERTEX) * width;
}

void fragment() {
	ALBEDO = color.rgb;
	// transparent pass: drawn after the water, readable below the surface
	ALPHA = 1.0;
}
