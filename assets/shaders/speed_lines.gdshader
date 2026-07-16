shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 line_color : source_color = vec4(0.0, 0.83, 1.0, 0.8);
uniform float speed : hint_range(0.0, 20.0) = 10.0;
uniform float fade_distance : hint_range(0.1, 5.0) = 2.0;

void vertex() {
	// Stretch along Z based on speed
	VERTEX.z -= speed * 0.1;
}

void fragment() {
	float alpha = line_color.a;
	// Fade based on UV
	alpha *= (1.0 - UV.y) * UV.y * 4.0;
	alpha *= smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	
	ALBEDO = line_color.rgb;
	ALPHA = alpha;
}
