shader_type spatial;
// Still pond water: dark, glossy, with slow ripples that bend the sky's reflection.

uniform vec4 albedo : source_color = vec4(0.1, 0.25, 0.4, 1.0);
uniform sampler2D noise_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D ripple_map : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 a = texture(noise_normal, world.xz * 0.06 + TIME * vec2(0.006, 0.004)).xy * 2.0 - 1.0;
	vec2 b = texture(noise_normal, world.xz * 0.13 - TIME * vec2(0.005, 0.009)).xy * 2.0 - 1.0;
	vec3 n = normalize(vec3((a.x + b.x) * 0.16, 1.0, (a.y + b.y) * 0.16));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = albedo.rgb * mix(0.5, 0.2, rim);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
#ifdef TOON
	// Flat bands of blue with thin drifting lines of light.
	float wave = texture(ripple_map, world.xz * 0.045 + TIME * vec2(0.008, 0.005)).r + texture(ripple_map, world.xz * 0.07 - TIME * vec2(0.006, 0.01)).r;
	float crest = smoothstep(0.022, 0.012, abs(wave - 1.0));
	ALBEDO = mix(albedo.rgb * 1.1, albedo.rgb * 1.9 + vec3(0.0, 0.08, 0.1), smoothstep(0.98, 1.0, wave));
	EMISSION = vec3(0.35, 0.6, 0.7) * crest;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.6;
	SPECULAR = 0.1;
#endif
}
