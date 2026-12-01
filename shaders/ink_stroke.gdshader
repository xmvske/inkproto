// Brush stroke. Geometry comes from InkBatch.stroke():
//   UV.x  = arc length in px (+ per-stroke seed)   UV.y = -1..1 across the brush
//   COLOR.r = ink density, COLOR.g = dryness (grows toward the stroke end),
//   COLOR.b = palette index / 7, COLOR.a = opacity
shader_type canvas_item;
#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/palette.gdshaderinc"

uniform float cartoon = 1.0;

void fragment() {
	float s = UV.x;
	float v = UV.y;
	float av = abs(v);
	float dark = COLOR.r;
	float dry = COLOR.g;

	// --- traditional: ragged fibrous edge, bristle streaks, flying white, mottled tone
	float en = fbm(vec2(s * 0.07, v * 1.5 + 4.0));
	float edge = 1.0 - smoothstep(0.62, 0.98, av + (en - 0.5) * 0.55);
	float br = vnoise(vec2(s * 0.010, v * 5.0 + 3.0)) * 0.55
	         + vnoise(vec2(s * 0.045, v * 13.0)) * 0.30
	         + vnoise(vec2(s * 0.2, v * 30.0)) * 0.15;
	float dry_edge = dry + av * 0.25 * dry;
	float bristle = smoothstep(dry_edge - 0.12, dry_edge + 0.12, br);
	float ink_tr = edge * mix(1.0, bristle, clamp(dry * 1.6, 0.0, 1.0));
	float tone_tr = dark * (0.82 + 0.18 * smoothstep(0.35, 0.85, av));
	tone_tr *= 0.88 + 0.24 * vnoise(vec2(s * 0.03, v * 2.0 + 9.0));

	// --- cartoon: crisp, slightly wobbly edge; only very dry strokes break up; flat tone
	float en2 = vnoise(vec2(s * 0.05, v + 2.0));
	float edge_c = 1.0 - smoothstep(0.88, 0.99, av + (en2 - 0.5) * 0.10);
	float br_c = vnoise(vec2(s * 0.02, v * 4.0 + 3.0));
	float brk = smoothstep(dry - 0.05, dry + 0.05, br_c + 0.35);
	float ink_c = edge_c * mix(1.0, brk, smoothstep(0.5, 0.8, dry));
	float tone_c = dark;

	float ink = mix(ink_tr, ink_c, cartoon);
	float tone = mix(tone_tr, tone_c, cartoon);
	vec3 base = pick_palette(COLOR.b, cartoon);
	COLOR = vec4(base, clamp(ink * tone * COLOR.a, 0.0, 1.0));
}
