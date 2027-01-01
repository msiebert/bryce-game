shader_type spatial;
// Still pond water: dark, glossy, with slow ripples that bend the sky's reflection.

uniform vec4 albedo : source_color = vec4(0.1, 0.25, 0.4, 1.0);
uniform sampler2D noise_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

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
}
