shader_type spatial;
render_mode unshaded;

uniform vec4 base_color : source_color = vec4(0.2, 0.2, 0.3, 1.0);
uniform vec4 rim_color : source_color = vec4(0.0, 0.83, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;
uniform float rim_intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 shadow_color : source_color = vec4(0.05, 0.05, 0.1, 1.0);
uniform float cel_steps : hint_range(1.0, 8.0) = 3.0;
uniform vec3 light_dir = vec3(0.3, 0.8, 0.5);

void fragment() {
	vec3 normal = NORMAL;
	vec3 view = VIEW;
	
	// Cel shading
	float ndotl = dot(normal, normalize(light_dir));
	float cel = floor(ndotl * cel_steps) / cel_steps;
	cel = clamp(cel, 0.0, 1.0);
	
	vec3 diffuse = mix(shadow_color.rgb, base_color.rgb, cel);
	
	// Rim lighting
	float rim = 1.0 - dot(normal, view);
	rim = pow(rim, rim_power) * rim_intensity;
	
	vec3 final_color = diffuse + rim_color.rgb * rim;
	
	ALBEDO = final_color;
}
