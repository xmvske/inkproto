// Screen pass: hand-drawn line boil, ink bleed halo, rice-paper fibres, stains, vignette.
shader_type canvas_item;
#include "res://shaders/noise.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec3 paper_col : source_color = vec3(0.925, 0.894, 0.827);
uniform float wobble = 0.0013;
uniform float bleed = 0.55;
uniform float boil_fps = 6.0;
uniform float cartoon = 1.0;
uniform float danger = 0.0;   // boss fights: darker, desaturated, red-edged vignette

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 pp = uv / px;   // pixel coords

	// line boil: low-frequency warp re-rolled a few times per second
	float tq = floor(TIME * boil_fps);
	vec2 w = vec2(vnoise(uv * vec2(7.0, 5.0) + tq * 1.71),
	              vnoise(uv * vec2(7.0, 5.0) + 31.0 + tq * 1.37)) - 0.5;
	uv += w * wobble * mix(1.0, 0.45, cartoon);

	vec3 col = texture(screen_tex, uv).rgb;

	// ink bleed: dark pigment creeps a couple of px into the paper
	vec3 mn = col;
	vec3 avg = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398 + 0.3;
		float rr = 1.6 + 1.4 * vnoise(pp * 0.15 + float(i) * 7.0);
		vec3 c = texture(screen_tex, uv + vec2(cos(ang), sin(ang)) * px * rr).rgb;
		mn = min(mn, c);
		avg += c;
	}
	avg /= 8.0;
	col = mix(col, mix(avg, mn, 0.5), bleed * 0.45 * mix(1.0, 0.25, cartoon));

	// rice paper: fine grain + long fibres in two directions
	float grain = vnoise(pp * 0.9) * 0.5 + vnoise(pp * 0.3) * 0.5;
	mat2 r1 = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
	mat2 r2 = mat2(vec2(0.50, -0.87), vec2(0.87, 0.50));
	float f1 = smoothstep(0.72, 0.95, vnoise((r1 * pp) * vec2(0.035, 0.6)));
	float f2 = smoothstep(0.75, 0.97, vnoise((r2 * pp) * vec2(0.03, 0.5) + 50.0));
	float paper = 0.955 + 0.07 * (grain - 0.5) - 0.035 * f1 + 0.025 * f2;
	paper = mix(paper, 0.985 + 0.03 * (grain - 0.5) - 0.012 * f1, cartoon);
	col *= paper;

	// old-paper stains + vignette
	float st = fbm(uv * vec2(2.2, 1.4) + 3.0);
	col *= mix(vec3(1.0), vec3(0.93, 0.88, 0.80), smoothstep(0.45, 0.85, st) * mix(0.6, 0.3, cartoon));
	vec2 c = uv - 0.5;
	float vig = smoothstep(0.85, 0.25, length(c * vec2(1.0, 1.25)));
	col *= mix(mix(vec3(0.80, 0.75, 0.68), vec3(0.92, 0.88, 0.82), cartoon), vec3(1.0), vig);

	// boss pressure: crush the paper towards ink, red bleed at the edges
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum) * vec3(0.9, 0.86, 0.84), danger * 0.35);
	col *= 1.0 - danger * 0.12;
	float edge = smoothstep(0.32, 0.9, length(c * vec2(1.0, 1.4)));
	float pulse = 0.85 + 0.15 * sin(TIME * 2.4);
	col = mix(col, vec3(0.30, 0.04, 0.03), edge * danger * 0.55 * pulse);
	COLOR = vec4(col, 1.0);
}
