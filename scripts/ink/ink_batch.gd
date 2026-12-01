## Collects procedural brush geometry (strokes and washes) into one triangle array.
class_name InkBatch
extends RefCounted

## Palette indices for the `hue` argument (shader picks the colour).
const INK := 0.0
const INDIGO := 1.0 / 7.0
const CELADON := 2.0 / 7.0
const OCHRE := 3.0 / 7.0
const WHITE := 4.0 / 7.0
const SKIN := 5.0 / 7.0
const PINK := 6.0 / 7.0
const RED := 1.0

var pts := PackedVector2Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var idx := PackedInt32Array()


func clear() -> void:
	pts.clear()
	cols.clear()
	uvs.clear()
	idx.clear()


func submit(item: RID) -> void:
	RenderingServer.canvas_item_clear(item)
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(item, idx, pts, cols, uvs)


## Catmull-Rom resample of a control polyline.
static func smooth_path(cp: PackedVector2Array, step: float = 4.0) -> PackedVector2Array:
	var m := cp.size()
	if m < 2:
		return cp
	var out := PackedVector2Array()
	for i in m - 1:
		var p0 := cp[maxi(i - 1, 0)]
		var p1 := cp[i]
		var p2 := cp[i + 1]
		var p3 := cp[mini(i + 2, m - 1)]
		var segs := maxi(1, int(p1.distance_to(p2) / step))
		for k in segs:
			out.push_back(p1.cubic_interpolate(p2, p0, p3, float(k) / segs))
	out.push_back(cp[m - 1])
	return out


## One brush stroke along a polyline.
## width: max width in px. dark: ink density. dry: 0 wet .. 1 very dry (飞白).
## hue: 0 black ink, 1 cinnabar. t_in / t_out: where the press ramp ends / taper starts.
func stroke(points: PackedVector2Array, width: float, dark: float = 0.95, dry: float = 0.25,
		hue: float = 0.0, alpha: float = 1.0, t_in: float = 0.12, t_out: float = 0.7,
		seed: float = -1.0, start_w: float = 0.35) -> void:
	var p := smooth_path(points, 3.0)
	var n := p.size()
	if n < 2:
		return
	var lens := PackedFloat32Array()
	lens.resize(n)
	var total := 0.0
	for i in range(1, n):
		total += p[i].distance_to(p[i - 1])
		lens[i] = total
	if total < 0.5:
		return
	if seed < 0.0:
		seed = fposmod(floorf(p[0].x / 8.0) * 13.1 + floorf(p[0].y / 8.0) * 7.7, 400.0)
	var base := pts.size()
	for i in n:
		var t := lens[i] / total
		var tan: Vector2
		if i == 0:
			tan = p[1] - p[0]
		elif i == n - 1:
			tan = p[n - 1] - p[n - 2]
		else:
			tan = p[i + 1] - p[i - 1]
		var nrm := tan.normalized().orthogonal()
		var ramp := smoothstep(0.0, t_in, t)
		var taper := 1.0 - smoothstep(t_out, 1.0, t)
		var press := lerpf(start_w, 1.0, ramp) * lerpf(0.06, 1.0, taper) * (0.92 + 0.08 * sin(t * PI))
		var w := width * 0.5 * press
		pts.push_back(p[i] + nrm * w)
		pts.push_back(p[i] - nrm * w)
		var c := Color(dark, clampf(dry + 0.4 * smoothstep(0.45, 1.0, t) * (0.3 + dry), 0.0, 1.0), hue, alpha)
		cols.push_back(c)
		cols.push_back(c)
		var s := lens[i] + seed
		uvs.push_back(Vector2(s, 1.0))
		uvs.push_back(Vector2(s, -1.0))
	for i in n - 1:
		var a := base + i * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])


## Radial wash: centre colour fading to rim colour (fan triangulation).
func wash_fan(center: Vector2, rim: PackedVector2Array, c_center: Color, c_rim: Color, uv_off := Vector2.ZERO) -> void:
	var n := rim.size()
	if n < 3:
		return
	var base := pts.size()
	pts.push_back(center)
	cols.push_back(c_center)
	uvs.push_back(center + uv_off)
	for q in rim:
		pts.push_back(q)
		cols.push_back(c_rim)
		uvs.push_back(q + uv_off)
	for i in n:
		idx.append_array([base, base + 1 + i, base + 1 + (i + 1) % n])


## Wash between two polylines of equal length (e.g. a ridge fading into mist).
func wash_strip(top: PackedVector2Array, bottom: PackedVector2Array, c_top: Color, c_bot: Color, uv_off := Vector2.ZERO) -> void:
	var n := mini(top.size(), bottom.size())
	if n < 2:
		return
	var base := pts.size()
	for i in n:
		pts.push_back(top[i])
		cols.push_back(c_top)
		uvs.push_back(top[i] + uv_off)
		pts.push_back(bottom[i])
		cols.push_back(c_bot)
		uvs.push_back(bottom[i] + uv_off)
	for i in n - 1:
		var a := base + i * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])


## Convenience: an irregular ink blob.
func blob(center: Vector2, rx: float, ry: float, dark: float, alpha_c: float, alpha_rim: float,
		seed: float, rough: float = 0.18, hue: float = 0.0, count: int = 28) -> void:
	wash_fan(center, blob_rim(center, rx, ry, seed, rough, count),
		Color(dark, 0, hue, alpha_c), Color(dark, 0, hue, alpha_rim), Vector2(seed * 13.0, seed * 7.0))


static func blob_rim(center: Vector2, rx: float, ry: float, seed: float, rough: float = 0.18, count: int = 28) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for i in count:
		var a := TAU * i / count
		var r := 1.0 + rough * (sin(a * 3.0 + seed) * 0.5 + sin(a * 5.0 + seed * 1.7) * 0.3 + sin(a * 9.0 + seed * 2.3) * 0.2)
		rim.push_back(center + Vector2(cos(a) * rx * r, sin(a) * ry * r))
	return rim


## Arc polyline helper (angles in radians, world orientation).
static func arc(center: Vector2, radius: float, a0: float, a1: float, steps: int = 12, squash: float = 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / steps)
		out.push_back(center + Vector2(cos(a), sin(a) * squash) * radius)
	return out


## Solid filled shape (uniform colour) - the cartoon workhorse.
func fill(poly: PackedVector2Array, hue: float, dark: float = 1.0, alpha: float = 1.0, uv_off := Vector2.ZERO) -> void:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= maxf(1.0, poly.size())
	var col := Color(dark, 0, hue, alpha)
	wash_fan(c, poly, col, col, uv_off)


## Filled blob with an ink outline (outline = slightly larger dark blob underneath).
func toon_blob(center: Vector2, rx: float, ry: float, hue: float, seed: float, rough: float = 0.08,
		outline: float = 2.5, dark: float = 1.0, count: int = 28) -> void:
	if outline > 0.0:
		fill(blob_rim(center, rx + outline, ry + outline, seed, rough, count), INK, 0.92)
	fill(blob_rim(center, rx, ry, seed, rough, count), hue, dark, 1.0, Vector2(seed * 9.0, 0))


## Stroke with an ink outline (draw a wider ink stroke, then the colour on top).
func toon_stroke(points: PackedVector2Array, width: float, hue: float, outline: float = 2.5, seed: float = -1.0,
		t_out: float = 0.8, start_w: float = 0.7) -> void:
	stroke(points, width + outline * 2.0, 0.92, 0.0, INK, 1.0, 0.1, t_out, seed, start_w)
	stroke(points, width, 1.0, 0.0, hue, 1.0, 0.1, t_out, seed, start_w)


## Pale tinted blob: ink outline, opaque white base, translucent colour on top (淡彩).
func tint_blob(center: Vector2, rx: float, ry: float, hue: float, tint: float, seed: float,
		rough: float = 0.08, outline: float = 2.5, count: int = 28) -> void:
	toon_blob(center, rx, ry, WHITE, seed, rough, outline, 1.0, count)
	fill(blob_rim(center, rx, ry, seed, rough, count), hue, 1.0, tint, Vector2(seed * 9.0, 0))


## Polygon version of tint_blob. Outline = polygon pushed out from its centre.
func tint_poly(poly: PackedVector2Array, hue: float, tint: float, outline: float = 2.5) -> void:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= maxf(1.0, poly.size())
	if outline > 0.0:
		var outer := PackedVector2Array()
		for q in poly:
			outer.push_back(q + (q - c).normalized() * outline)
		fill(outer, INK, 0.92)
	fill(poly, WHITE)
	if tint > 0.0:
		fill(poly, hue, 1.0, tint)
