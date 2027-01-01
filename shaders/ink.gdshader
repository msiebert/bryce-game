shader_type spatial;
// Comic ink: dark lines wherever depth or surface direction jumps. Drawn over
// the whole view by a single quad, before anything see-through.
render_mode unshaded, fog_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, cull_disabled;

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_map : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec4 ink : source_color = vec4(0.07, 0.04, 0.12, 0.92);
uniform float width = 1.0; // in pixels on a 900 pixel tall view

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float far(vec2 uv, mat4 unproject) {
	vec4 p = unproject * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).r, 1.0);
	return min(-p.z / p.w, 400.0);
}

void fragment() {
	vec2 px = width * clamp(VIEWPORT_SIZE.y / 900.0, 0.7, 2.0) / VIEWPORT_SIZE;
	vec2 x = vec2(px.x, 0.0);
	vec2 y = vec2(0.0, px.y);
	float c = far(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = far(SCREEN_UV - x, INV_PROJECTION_MATRIX);
	float r = far(SCREEN_UV + x, INV_PROJECTION_MATRIX);
	float u = far(SCREEN_UV - y, INV_PROJECTION_MATRIX);
	float d = far(SCREEN_UV + y, INV_PROJECTION_MATRIX);
	float near = min(c, min(min(l, r), min(u, d)));
	// Bend in depth, so floors seen at a low angle stay clean.
	float jump = max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c)) / near;
	float line = smoothstep(0.03, 0.06, jump);

	vec4 nl = texture(normal_map, SCREEN_UV - x);
	vec4 nr = texture(normal_map, SCREEN_UV + x);
	vec4 nu = texture(normal_map, SCREEN_UV - y);
	vec4 nd = texture(normal_map, SCREEN_UV + y);
	float turn = max(distance(nl.xyz, nr.xyz), distance(nu.xyz, nd.xyz));
	line = max(line, smoothstep(0.35, 0.55, turn) * 0.75 * step(c, 399.0));
	// Grass marks itself with full roughness: no lines between its blades.
	vec4 here = texture(normal_map, SCREEN_UV);
	float grassy = max(here.a, max(max(nl.a, nr.a), max(nu.a, nd.a)));
	float solid = min(here.a, min(min(nl.a, nr.a), min(nu.a, nd.a)));
	line *= 1.0 - step(0.95, solid) * step(solid, 1.1);
	line *= mix(1.0, 0.8, step(0.95, grassy));
	// Lines thin out into the distance.
	line *= smoothstep(130.0, 25.0, near);
	ALBEDO = ink.rgb;
	ALPHA = line * ink.a;
}
