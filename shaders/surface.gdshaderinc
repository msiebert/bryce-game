// Shared PBR surface. Noise is projected from three sides in the object's own
// space (so it sticks to moving bugs) and drives colour, roughness and bumps.
// EDGED: knows the box or cylinder it is on, for rounded edges and edge wear.
// CLEAR: see-through (wings, shields). SOFT: lawn patches with a ragged rim.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float detail_scale = 0.7; // noise tiles per unit
uniform float variation = 0.15;
uniform float bump = 0.3;
uniform float rough_low = 0.35;
uniform float rough_high = 0.6;
uniform float metal = 0.0;
uniform float shine = 0.5;
uniform float grain = 1.0; // stretch along the longest side, for wood
uniform float wear = 0.0;
uniform float anchor = 0.0; // 1 lines noise up with the world; 0 for anything that moves
uniform float translucency = 0.0;
uniform float root_shade = 0.0; // height over which blades darken toward the soil
uniform float glow = 0.0;
uniform float pixel = 0.0; // size of one texture pixel; 0 paints smoothly
uniform float sway = 0.0; // how far tips move in the breeze
uniform float soften = 0.0; // light thin blades as if they faced the sky

#ifdef EDGED
// Box: half size, w = 1. Cylinder: bottom radius, half height, top radius, w = 2.
instance uniform vec4 form = vec4(0.0);
#endif

varying vec3 at;
varying vec3 facing;
varying flat vec3 offset;
varying flat vec3 stretch;
varying flat mat3 to_view;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
#ifdef SWAY
	if (sway > 0.0 && root_shade > 0.0) {
		vec3 spot = MODEL_MATRIX[3].xyz;
		float tip = clamp(VERTEX.y / root_shade + 0.5, 0.0, 1.2);
		VERTEX.xz += tip * tip * sway * vec2(sin(TIME * 1.3 + spot.x * 0.35 + spot.z * 0.2), cos(TIME * 1.0 + spot.z * 0.3));
	}
#endif
	stretch = max(vec3(length(m[0]), length(m[1]), length(m[2])), vec3(0.0001));
	to_view = mat3(VIEW_MATRIX) * mat3(m[0] / stretch.x, m[1] / stretch.y, m[2] / stretch.z);
	at = VERTEX * stretch;
	facing = NORMAL / stretch;
	offset = MODEL_MATRIX[3].xyz * anchor;
}

float noise3(vec3 p, vec3 w) {
	return texture(noise_map, p.zy).r * w.x + texture(noise_map, p.xz).r * w.y + texture(noise_map, p.xy).r * w.z;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 along = vec3(1.0);
	float worn = 0.0;
	vec3 bend = vec3(0.0);
#ifdef EDGED
	vec3 h = form.xyz * stretch;
	float edge = 1000.0;
	float soft = 0.0;
	if (form.w > 1.5) {
		float across = length(at.xz / stretch.xz) + 0.00001;
		float wall = mix(form.x, form.z, clamp(at.y / max(h.y, 0.0001) * 0.5 + 0.5, 0.0, 1.0));
		float out_r = (wall - across) * min(stretch.x, stretch.z);
		float out_y = h.y - abs(at.y);
		edge = max(out_r, out_y);
		soft = min(0.1, 0.4 * min(h.y, wall));
		vec2 over = max(vec2(soft - out_r, soft - out_y), 0.0);
		if (edge < soft) {
			vec2 side = at.xz / stretch.xz / across;
			bend = normalize(vec3(side.x * over.x, sign(at.y) * over.y, side.y * over.x) + n * 0.0001) - n;
		}
		along.y = 1.0 / grain;
	} else if (form.w > 0.5) {
		vec3 q = h - abs(at);
		edge = q.x + q.y + q.z - min(q.x, min(q.y, q.z)) - max(q.x, max(q.y, q.z));
		soft = min(0.1, 0.4 * min(h.x, min(h.y, h.z)));
		if (edge < soft) {
			bend = normalize(sign(at) * max(soft - q, 0.0) + n * 0.0001) - n;
		}
		along = vec3(h.x >= h.y && h.x >= h.z, h.y > h.x && h.y >= h.z, h.z > h.x && h.z > h.y);
		along = mix(vec3(1.0), vec3(1.0 / grain), along);
	}
#endif
	vec3 p = (at + offset) * detail_scale * along;
	float fine = noise3(p, w);
	float broad = noise3(p * 0.17 + 0.37, w);
	vec3 chip = vec3(0.0);
	if (pixel > 0.0) {
		// One flat shade and one slight tilt per pixel, blending away with distance.
		vec3 cell = floor((at + offset - n * pixel * 0.5) / pixel);
		vec3 h = fract(cell * vec3(0.1031, 0.1030, 0.0973));
		h += dot(h, h.yxz + 33.33);
		h = fract((h.xxy + h.yxx) * h.zyx);
		vec3 q = (cell + 0.5) * pixel * detail_scale * along;
		float patchy = textureLod(noise_map, q.zy, 0.0).r * w.x + textureLod(noise_map, q.xz, 0.0).r * w.y + textureLod(noise_map, q.xy, 0.0).r * w.z;
		float blocky = floor(mix(patchy, h.x, 0.5) * 5.0) / 4.0;
		float near = smoothstep(1.1, 0.35, length(fwidth(at)) / pixel);
		fine = mix(fine, blocky, near);
		chip = (h - 0.5) * 0.35 * near;
	}
#ifdef EDGED
	// Paint and polish go first on the corners, in an uneven line.
	worn = smoothstep(soft * 1.5, 0.0, edge + (fine - 0.4) * soft * 2.4) * wear;
#endif
	// Scuffs on the highest grain, for rounded shapes with no corners.
	worn = max(worn, smoothstep(0.72, 0.9, fine) * wear * 0.35);

	vec3 color = albedo.rgb * COLOR.rgb;
	color *= 1.0 + (broad - 0.5) * variation * 2.4 + (fine - 0.5) * variation * 1.6;
	color = mix(color, color * 1.5 + 0.035, worn);
	if (root_shade > 0.0) {
		color *= mix(0.62, 1.25, clamp(at.y / (root_shade * stretch.y) + 0.5, 0.0, 1.0));
	}

	vec2 bx = texture(noise_normal, p.zy).xy * 2.0 - 1.0;
	vec2 by = texture(noise_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bz = texture(noise_normal, p.xy).xy * 2.0 - 1.0;
	vec3 push = vec3(0.0, bx.y, bx.x) * w.x + vec3(by.x, 0.0, by.y) * w.y + vec3(bz, 0.0) * w.z;

	ALBEDO = max(color, vec3(0.0));
	NORMAL = normalize(NORMAL + to_view * (push * bump + bend + chip * bump));
#ifdef SWAY
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, soften));
#endif
	ROUGHNESS = clamp(mix(rough_low, rough_high, fine) + worn * 0.12, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = shine;
	AO = mix(1.0, 0.6 + fine * 0.6, clamp(bump, 0.0, 1.0));
	if (glow > 1.0) {
		// Light sources keep their hue instead of clipping to white.
		ALBEDO *= 0.3;
		EMISSION = pow(albedo.rgb, vec3(2.5)) * glow * (0.6 + 0.4 * clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	} else {
		EMISSION = albedo.rgb * glow;
	}
#ifdef CLEAR
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	ALPHA = clamp(albedo.a * (0.85 + fine * 0.3) + rim * 0.35, 0.0, 1.0);
	// A faint oil-film tint, as on real insect wings.
	ALBEDO = mix(ALBEDO, 0.5 + 0.5 * cos(6.28 * (rim + broad + vec3(0.0, 0.33, 0.67))), 0.14);
#endif
#ifdef SOFT
	float reach = length(at.xz / stretch.xz) / max(form.x, 0.001);
	ALPHA = albedo.a * smoothstep(1.0, 0.45, reach + (fine - 0.5) * 0.5) * smoothstep(1.0, 0.9, reach);
#endif
#ifdef LEAFY
	BACKLIGHT = ALBEDO * translucency;
#endif
}
