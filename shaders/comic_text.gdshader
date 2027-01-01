shader_type canvas_item;
// Fills lettering with two flat tones and printed dots between them. Dark
// pixels, which are the outline, are left alone.

uniform vec4 low : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform float top = 0.0;
uniform float bottom = 100.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float down = clamp((at.y - top) / (bottom - top), 0.0, 1.0);
	vec2 grid = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * at / 7.0;
	float spot = length(fract(grid) - 0.5);
	float size = smoothstep(0.35, 0.9, down) * 0.75;
	float ink = smoothstep(size, size - 0.12, spot);
	float fill = smoothstep(0.5, 0.7, max(COLOR.r, max(COLOR.g, COLOR.b)));
	COLOR.rgb = mix(COLOR.rgb, low.rgb, ink * fill);
}
