shader_type sky;
// Dusk: amber afterglow around the sun, violet band, indigo above, first stars.
// Below the horizon it fades to a dim lawn colour, so ambient light taken from
// this sky is a hemisphere fill: cool from above, a little green from below.

uniform vec3 zenith : source_color = vec3(0.09, 0.12, 0.28);
uniform vec3 middle : source_color = vec3(0.36, 0.31, 0.52);
uniform vec3 horizon : source_color = vec3(0.72, 0.5, 0.52);
uniform vec3 afterglow : source_color = vec3(1.0, 0.55, 0.26);
uniform vec3 ground : source_color = vec3(0.13, 0.17, 0.15);
uniform float comic = 0.0; // 1 gives clouds hard painted edges and no stars
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap, hint_default_black;

float star_field(vec3 dir) {
	vec3 cell = floor(dir * 130.0);
	float pick = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float shape = smoothstep(0.35, 0.0, length(fract(dir * 130.0) - 0.5));
	return step(0.9975, pick) * shape * fract(pick * 7919.0);
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.28, up));
	color = mix(color, zenith, smoothstep(0.15, 0.75, up));
	if (LIGHT0_ENABLED) {
		// The glow hugs the horizon and spreads sideways from the sun.
		float toward = max(dot(normalize(vec3(EYEDIR.x, 0.0001, EYEDIR.z)), normalize(vec3(LIGHT0_DIRECTION.x, 0.0, LIGHT0_DIRECTION.z))), 0.0);
		float low = exp(-max(up, 0.0) * 4.5);
		color = mix(color, afterglow, pow(toward, 3.0) * low * 0.85);
	}
	// Thin cloud streaks, lit from below by the afterglow.
	if (up > 0.02) {
		vec2 uv = EYEDIR.xz / (up + 0.25);
		float cloud = texture(noise_map, uv * vec2(0.10, 0.22)).r * 0.65 + texture(noise_map, uv * vec2(0.27, 0.5) + 0.3).r * 0.35;
		float puff = texture(noise_map, uv * 0.13 + 0.2).r * 0.7 + texture(noise_map, uv * 0.4).r * 0.3;
		cloud = smoothstep(0.5, 0.78, cloud) * smoothstep(0.02, 0.16, up) * (1.0 - comic);
		float shape = smoothstep(0.53, 0.545, puff) * smoothstep(0.03, 0.1, up) * comic;
		vec3 puffy = mix(vec3(0.62, 0.66, 0.92), vec3(1.0, 0.95, 0.88), smoothstep(0.585, 0.6, puff));
		color = mix(color, puffy, shape * 0.85);
		color = mix(color, mix(horizon, middle, smoothstep(0.1, 0.7, up)) * 1.12, cloud * 0.5);
		if (!AT_CUBEMAP_PASS) {
			color += vec3(0.8, 0.86, 1.0) * star_field(EYEDIR) * smoothstep(0.25, 0.6, up) * (1.0 - cloud) * (1.0 - comic);
		}
	}
	COLOR = mix(color, ground, smoothstep(0.0, -0.4, up));
}
