// Ink wash fills. UV = local position (for noise only).
//   COLOR.r = density, COLOR.b = palette index / 7, COLOR.a = opacity (interpolated per vertex)
shader_type canvas_item;
#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/palette.gdshaderinc"

uniform float cartoon = 1.0;

void fragment() {
	vec2 p = UV;
	float a0 = COLOR.a * COLOR.r;
	// traditional: blooms + granulation
	float bloom = fbm(p * 0.018);
	float gran = vnoise(p * 0.45) * 0.6 + vnoise(p * 1.3) * 0.4;
	float a_tr = a0 * (0.70 + 0.55 * (bloom - 0.5) + 0.25 * (gran - 0.5) + 0.3);
	// cartoon: cel-banded gradient (3 steps) with soft watercolour wobble on band edges
	float wob = (fbm(p * 0.025) - 0.5) * 0.35;
	float q = a0 * 3.0 + wob;
	float a_c = clamp((floor(q) + smoothstep(0.42, 0.58, fract(q))) / 3.0, 0.0, 1.0);
	a_c = mix(a_c, a0, step(0.985, a0));   // fully opaque fills stay solid
	a_c *= 0.96 + 0.04 * vnoise(p * 0.3);
	float a = mix(a_tr, a_c, cartoon);
	COLOR = vec4(pick_palette(COLOR.b, cartoon), clamp(a, 0.0, 1.0));
}
