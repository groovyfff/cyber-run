shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 filament_color : source_color = vec4(0.0, 0.83, 1.0, 0.9);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float pulse_speed : hint_range(0.5, 10.0) = 4.0;
uniform float glow_width : hint_range(0.01, 0.3) = 0.1;
uniform float time_offset : hint_range(0.0, 6.28) = 0.0;

void fragment() {
	float center_dist = abs(UV.y - 0.5) * 2.0;
	
	// Core glow
	float core = smoothstep(glow_width, 0.0, center_dist);
	
	// Outer glow
	float outer = smoothstep(0.5, glow_width, center_dist);
	
	// Pulse animation
	float pulse = sin(UV.x * 20.0 - TIME * pulse_speed + time_offset) * 0.5 + 0.5;
	
	vec3 color = mix(filament_color.rgb, core_color.rgb, core);
	float alpha = outer * (0.6 + 0.4 * pulse);
	
	// Fade at endpoints
	alpha *= smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	
	ALBEDO = color;
	ALPHA = alpha;
	EMISSION = color * 0.5;
}
