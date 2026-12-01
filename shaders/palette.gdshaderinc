// Palette shared by stroke + wash shaders. COLOR.b selects an entry (index / 7).
// Traditional mode only uses entries 0 (ink) and 7 (cinnabar).
vec3 pick_palette(float b, float cartoon) {
	int i = int(floor(clamp(b, 0.0, 1.0) * 7.0 + 0.5));
	vec3 c = vec3(0.0);
	if (i == 0) c = mix(vec3(0.06, 0.06, 0.07), vec3(0.13, 0.13, 0.19), cartoon);   // ink
	else if (i == 1) c = vec3(0.38, 0.50, 0.66);   // indigo (花青)
	else if (i == 2) c = vec3(0.50, 0.70, 0.58);   // celadon
	else if (i == 3) c = vec3(0.84, 0.66, 0.42);   // ochre (赭石)
	else if (i == 4) c = vec3(0.99, 0.98, 0.95);   // white
	else if (i == 5) c = vec3(0.99, 0.88, 0.77);   // skin
	else if (i == 6) c = vec3(0.95, 0.55, 0.58);   // plum pink
	else c = mix(vec3(0.70, 0.12, 0.09), vec3(0.86, 0.22, 0.17), cartoon);  // cinnabar
	return c;
}
