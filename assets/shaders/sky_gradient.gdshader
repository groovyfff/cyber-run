shader_type spatial;
render_mode unshaded;

uniform vec4 color_top : source_color = vec4(0.0, 0.05, 0.15, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.05, 0.0, 0.1, 1.0);
uniform vec4 color_horizon : source_color = vec4(0.1, 0.02, 0.2, 1.0);
uniform float horizon_height : hint_range(-1.0, 1.0) = 0.0;
uniform float horizon_blend : hint_range(0.01, 1.0) = 0.3;
uniform float cloud_speed : hint_range(0.0, 1.0) = 0.02;
uniform float cloud_density : hint_range(0.0, 1.0) = 0.3;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void sky() {
	float y = EYEDIR.y;
	
	// Base gradient
	vec3 col;
	if (y > horizon_height) {
		float t = smoothstep(horizon_height, horizon_height + horizon_blend, y);
		col = mix(color_horizon.rgb, color_top.rgb, t);
	} else {
		float t = smoothstep(horizon_height, horizon_height - horizon_blend, y);
		col = mix(color_horizon.rgb, color_bottom.rgb, t);
	}
	
	// Simple cloud layer
	if (y > 0.0) {
		vec2 uv = EYEDIR.xz / max(EYEDIR.y, 0.001) * 0.5;
		uv += TIME * cloud_speed;
		float n = noise(uv * 3.0) * 0.5 + noise(uv * 7.0) * 0.3 + noise(uv * 13.0) * 0.2;
		n = smoothstep(1.0 - cloud_density, 1.0, n);
		col = mix(col, color_horizon.rgb * 1.5, n * 0.3);
	}
	
	COLOR = col;
}
