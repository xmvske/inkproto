## Transient combat effects, all painted with the same brush engine.
class_name InkFX
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")

var game: Node
var effects: Array = []


func _setup() -> void:
	animated = true
	style_lock = 0   # combat effects always use the minimalist ink style


func add_slash(center: Vector2, a0: float, a1: float, combo: int, r := -1.0) -> void:
	var rad := r if r > 0.0 else (82.0 if combo < 3 else 110.0)
	effects.append({"type": "slash", "t": 0.0, "life": 0.34 if combo < 3 else 0.45, "c": center,
		"a0": a0, "a1": a1, "r": rad, "combo": combo, "seed": randf() * 300.0})


func add_qi(pos: Vector2, dir: Vector2) -> void:
	effects.append({"type": "qi", "t": 0.0, "life": 0.85, "p": pos, "v": dir * 640.0, "hits": [], "seed": randf() * 300.0})


func add_fsword(pos: Vector2, dir: Vector2, dmg: float, spd: float, rng: float, pierce := true, size := 1.0) -> void:
	effects.append({"type": "fsword", "t": 0.0, "life": rng / spd, "p": pos, "v": dir * spd, "hits": [], "dmg": dmg,
		"pierce": pierce, "size": size, "seed": randf() * 300.0})


func add_fist(pos: Vector2, dir: Vector2, reach: float, combo: int) -> void:
	effects.append({"type": "fist", "t": 0.0, "life": 0.32, "p": pos, "d": dir, "reach": reach, "combo": combo, "seed": randf() * 300.0})


func add_breakthrough(pos: Vector2) -> void:
	effects.append({"type": "realm", "t": 0.0, "life": 1.2, "p": pos, "seed": randf() * 300.0})


func add_tele_line(p: Vector2, d: Vector2, length: float, width: float, life: float) -> void:
	effects.append({"type": "tele_line", "t": 0.0, "life": life, "p": p, "d": d, "len": length, "w": width, "seed": randf() * 300.0})


func add_tele_circle(p: Vector2, r: float, life: float) -> void:
	effects.append({"type": "tele_circle", "t": 0.0, "life": life, "p": p, "r": r, "seed": randf() * 300.0})


func add_quake(p: Vector2, delay: float, life: float) -> void:
	effects.append({"type": "quake", "t": -delay, "life": life, "p": p, "seed": randf() * 300.0})


func add_drops(pos: Vector2, dir: Vector2, count: int, hue: float = 0.0, spd: float = 260.0, size: float = 1.0) -> void:
	for i in count:
		var d := dir.rotated(randf_range(-0.9, 0.9)) * randf_range(0.3, 1.0) * spd
		effects.append({"type": "drop", "t": 0.0, "life": 3.0, "p": pos + Vector2(randf_range(-6, 6), 0),
			"v": d, "z": randf_range(16, 34), "vz": randf_range(80, 260), "r": randf_range(1.6, 4.2) * size,
			"hue": hue, "seed": randf() * 50.0})


func add_ring(pos: Vector2, r: float, hue: float = 0.0) -> void:
	effects.append({"type": "ring", "t": 0.0, "life": 0.35, "p": pos, "r": r, "hue": hue, "a": randf() * TAU, "seed": randf() * 300.0})


## 惊雷拳影 trail; the player keeps updating "b" (head) and clears "live" when the rush ends.
func add_fdash(from: Vector2, dir: Vector2, kind: String = "fist") -> Dictionary:
	var e := {"type": "fdash", "kind": kind, "t": 0.0, "life": 0.7, "a": from, "b": from, "d": dir, "live": true, "seed": randf() * 300.0}
	effects.append(e)
	return e


func add_dash(from: Vector2, to: Vector2) -> void:
	effects.append({"type": "dash", "t": 0.0, "life": 0.45, "a": from + Vector2(0, -44), "b": to + Vector2(0, -44), "seed": randf() * 300.0})


func add_burst(pos: Vector2) -> void:
	var rays := []
	for i in 16:
		rays.append([TAU * i / 16.0 + randf_range(-0.15, 0.15), randf_range(130, 200), randf_range(10, 18)])
	effects.append({"type": "burst", "t": 0.0, "life": 0.7, "p": pos, "rays": rays, "seed": randf() * 300.0})


func add_dissolve(pos: Vector2, facing: float, size: float) -> void:
	effects.append({"type": "dissolve", "t": 0.0, "life": 0.8, "p": pos, "f": facing, "s": size, "seed": randf() * 300.0})


func _update(delta: float) -> void:
	var keep: Array = []
	for e in effects:
		e.t += delta
		match e.type:
			"qi", "fsword":
				e.p += e.v * delta
			"drop":
				e.p += e.v * delta
				e.v *= exp(-2.0 * delta)
				e.vz -= 900.0 * delta
				e.z += e.vz * delta
				if e.z <= 0.0:
					game.decals.add_blot(e.p, e.r * 1.6, 0.75, e.hue)
					continue
		if e.t < e.life:
			keep.append(e)
	effects = keep


func _paint() -> void:
	if toon():
		_paint_toon()
		return
	for e in effects:
		var f: float = e.t / e.life
		match e.type:
			"slash": _paint_slash(e, f)
			"qi": _paint_qi(e, f)
			"tele_line", "tele_circle", "quake": _paint_boss_fx(e, f)
			"fsword": _paint_fsword(e, f, false)
			"fist": _paint_fist(e, f, false)
			"realm": _paint_realm(e, f, false)
			"drop":
				var q: Vector2 = e.p - Vector2(0, e.z)
				wash.blob(q, e.r, e.r * 1.15, 1.0, 1.0, 1.0, e.seed, 0.15, e.hue, 10)
			"ring":
				var r: float = e.r * (1.0 + 1.2 * (1.0 - pow(1.0 - f, 2.0)))
				strokes.stroke(InkBatch.arc(e.p, r, e.a, e.a + TAU * 0.85, 20, 0.55), 9.0 * (1.0 - f) + 2.0,
					0.95, 0.3 + f * 0.6, e.hue, 1.0 - f * f, 0.1, 0.7, e.seed)
			"dash":
				var a: Vector2 = e.a
				var b: Vector2 = e.b
				var mid := a.lerp(b, 0.5) + (b - a).orthogonal().normalized() * 4.0
				strokes.stroke(PackedVector2Array([a, mid, b]), 22.0 * (1.0 - f * 0.5), 0.8, 0.55 + f * 0.45, 0, 1.0 - f, 0.2, 0.6, e.seed, 0.2)
				strokes.stroke(PackedVector2Array([a + Vector2(0, 12), b + Vector2(0, 12)]), 6.0, 0.6, 0.7 + f * 0.3, 0, 1.0 - f, 0.2, 0.5, e.seed + 40.0)
			"fdash": _paint_fdash(e, f)
			"burst": _paint_burst(e, f)
			"dissolve": _paint_dissolve(e, f)


func _paint_slash(e: Dictionary, f: float) -> void:
	var draw := clampf(e.t / 0.08, 0.0, 1.0)
	draw = 1.0 - pow(1.0 - draw, 2.0)
	var a0: float = e.a0
	var a1: float = lerpf(e.a0, e.a1, draw)
	var steps := 14 if e.combo < 3 else 22
	var r: float = e.r
	var c: Vector2 = e.c
	var fade := 1.0 - f * f
	var w := (40.0 if e.combo < 3 else 52.0) * (1.0 - f * 0.4)
	var dry := 0.12 + f * 0.9
	strokes.stroke(InkBatch.arc(c, r, a0, a1, steps, 0.72), w, 1.0, dry, 0, fade, 0.06, 0.45, e.seed, 0.9)
	# split-bristle trails (飞白)
	strokes.stroke(InkBatch.arc(c, r * 1.22, a0 + 0.25, a1 - 0.1, steps, 0.72), w * 0.25, 0.9, 0.45 + f * 0.5, 0, fade, 0.1, 0.4, e.seed + 50.0)
	strokes.stroke(InkBatch.arc(c, r * 0.72, a0 + 0.4, a1 - 0.3, steps, 0.72), w * 0.2, 0.8, 0.5 + f * 0.5, 0, fade, 0.1, 0.4, e.seed + 90.0)
	if e.combo == 3:
		strokes.stroke(InkBatch.arc(c, r * 1.05, a0 + 0.2, a1 - 0.2, steps, 0.72), 4.0, 0.95, 0.2 + f * 0.6, 1.0, fade, 0.1, 0.5, e.seed + 130.0)
	# a few flicked ink specks off the leading edge
	if f < 0.5:
		for i in 3:
			var aa := a1 - 0.15 * i
			var q := c + Vector2(cos(aa), sin(aa) * 0.72) * (r * (1.3 + 0.25 * i + f))
			wash.blob(q, 2.4 - i * 0.5, 2.0 - i * 0.4, 1.0, 1.0, 1.0, e.seed + i, 0.2, 0.0, 8)


func _paint_qi(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var dir: Vector2 = (e.v as Vector2).normalized()
	var ang := dir.angle()
	var fade := 1.0 - pow(f, 3.0)
	var cc := p - dir * 20.0
	strokes.stroke(InkBatch.arc(cc, 40.0, ang - 1.25, ang + 1.25, 14, 1.0), 22.0, 1.0, 0.15 + f * 0.4, 0, fade, 0.15, 0.5, e.seed, 0.4)
	strokes.stroke(InkBatch.arc(cc + dir * 3.0, 40.0, ang - 1.0, ang + 1.0, 12, 1.0), 3.0, 1.0, 0.2, 1.0, fade, 0.1, 0.6, e.seed + 10.0)
	for i in 4:
		var off := dir.orthogonal() * (i - 1.5) * 9.0
		var l := 50.0 + 20.0 * sin(e.seed + i * 2.0)
		strokes.stroke(PackedVector2Array([p + off - dir * 8.0, p + off - dir * l]), 7.0 - absf(i - 1.5) * 2.0, 0.85, 0.65 + f * 0.3, 0, fade * 0.8, 0.05, 0.4, e.seed + 20.0 + i * 13.0, 0.9)


func _paint_burst(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var grow := 1.0 - pow(1.0 - clampf(f / 0.35, 0.0, 1.0), 3.0)
	var fade := 1.0 - pow(f, 2.0)
	wash.blob(p, 60.0 * grow + 10.0, 30.0 * grow + 6.0, 0.9, 0.6 * fade, 0.0, e.seed, 0.3, 0.0)
	wash.blob(p, 18.0 * (1.0 - f) + 4.0, 10.0 * (1.0 - f) + 3.0, 1.0, 0.9 * fade, 0.9 * fade, e.seed + 3.0, 0.2, 1.0, 14)
	var i := 0
	for ray in e.rays:
		var a: float = ray[0]
		var l: float = ray[1] * grow
		var d := Vector2(cos(a), sin(a) * 0.6)
		var bend := d.orthogonal() * sin(e.seed + i) * 10.0
		strokes.stroke(PackedVector2Array([p + d * 20.0, p + d * l * 0.55 + bend, p + d * (l + 10.0)]), ray[2], 1.0, 0.2 + f * 0.8, 0, fade, 0.05, 0.5, e.seed + i * 17.0, 1.0)
		i += 1
	strokes.stroke(InkBatch.arc(p, 190.0 * grow, e.seed, e.seed + TAU * 0.9, 30, 0.6), 10.0 * (1.0 - f) + 2.0, 0.9, 0.4 + f * 0.6, 0, fade, 0.1, 0.8, e.seed + 200.0)
	strokes.stroke(InkBatch.arc(p, 150.0 * grow, e.seed + 2.0, e.seed + 2.0 + TAU * 0.7, 26, 0.6), 4.0, 0.95, 0.4 + f * 0.6, 1.0, fade, 0.1, 0.8, e.seed + 260.0)


func _paint_dissolve(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p - Vector2(0, f * 30.0)
	var s: float = e.s
	var fc: float = e.f
	var fade := 1.0 - f
	var spine := PackedVector2Array()
	for v in [Vector2(-26, -14), Vector2(-10, -27), Vector2(8, -27), Vector2(20, -22)]:
		spine.push_back(p + Vector2(v.x * fc, v.y) * s * 1.6 * (1.0 + f * 0.6))
	strokes.stroke(spine, 16.0 * s, 0.95, 0.5 + f * 0.6, 0, fade, 0.08, 0.75, e.seed, 0.8)
	wash.blob(p + Vector2(0, -26 * s), 38 * s * (1.0 + f), 19 * s * (1.0 + f), 0.55, 0.3 * fade, 0.6 * fade, e.seed + f, 0.35)


# --- cartoon effects ---------------------------------------------------------

func _paint_toon() -> void:
	for e in effects:
		var f: float = e.t / e.life
		match e.type:
			"slash": _toon_slash(e, f)
			"qi": _toon_qi(e, f)
			"tele_line", "tele_circle", "quake": _paint_boss_fx(e, f)
			"fsword": _paint_fsword(e, f, true)
			"fist": _paint_fist(e, f, true)
			"realm": _paint_realm(e, f, true)
			"drop":
				var q: Vector2 = e.p - Vector2(0, e.z)
				var hue: float = e.hue
				wash2.fill(InkBatch.blob_rim(q, e.r * 1.1, e.r * 1.3, 0.0, 0.0, 10), hue, 1.0)
			"ring": _toon_hit(e, f)
			"dash":
				var a: Vector2 = e.a
				var b: Vector2 = e.b
				var fade := 1.0 - f
				strokes.stroke(PackedVector2Array([a, b]), 26.0 * fade, 1.0, 0.0, I.INDIGO, 0.45 * fade, 0.3, 0.7, e.seed, 0.1)
				var nrm := (b - a).orthogonal().normalized()
				for k in 3:
					var off := nrm * (k - 1) * 14.0
					strokes2.stroke(PackedVector2Array([a + off + (b - a) * 0.2, b + off]), 3.0, 1.0, 0.0, I.INK, fade, 0.2, 0.6, e.seed + k, 0.2)
			"burst": _toon_burst(e, f)
			"dissolve": _toon_poof(e, f)


func _paint_fdash(e: Dictionary, f: float) -> void:
	if e.kind == "sword":
		_paint_sride(e, f)
		return
	var a: Vector2 = e.a
	var b: Vector2 = e.b
	var d: Vector2 = e.d
	var fade := 1.0 if e.live else clampf(1.0 - (f - 0.3) / 0.7, 0.0, 1.0)
	if a.distance_to(b) > 4.0:
		var nrm := d.orthogonal()
		# a fat dry-brush streak with two thin speed lines either side
		strokes.stroke(PackedVector2Array([a, a.lerp(b, 0.5) + nrm * 3.0, b]), 40.0 * (0.6 + 0.4 * fade), 0.9, 0.5 + (1.0 - fade) * 0.4, 0, fade, 0.2, 0.55, e.seed, 0.15)
		for k in 2:
			var off := nrm * (k * 2 - 1) * 26.0
			strokes2.stroke(PackedVector2Array([a.lerp(b, 0.25) + off, b + off - d * 20.0]), 3.0, 1.0, 0.3, 0, fade, 0.2, 0.6, e.seed + 5.0 + k, 0.3)
	if e.live:
		# the hero *is* the fist: a big knuckle shape leading the streak, with two ghost fists behind
		for k in 3:
			var c := b - d * (k * 26.0)
			_fist_shape(c, d, 32.0 - k * 7.0, 1.0 if k == 0 else 0.35, false, e.seed + 20.0 + k)


## 御剑掠影: a pale double contrail and the sword the hero stands on.
func _paint_sride(e: Dictionary, f: float) -> void:
	var a: Vector2 = e.a + Vector2(0, 44)
	var b: Vector2 = e.b + Vector2(0, 44)
	var d: Vector2 = e.d
	var fade := 1.0 if e.live else clampf(1.0 - (f - 0.3) / 0.7, 0.0, 1.0)
	var nrm := d.orthogonal()
	if a.distance_to(b) > 4.0:
		for k in 2:
			var off := nrm * (k * 2 - 1) * 7.0
			strokes.stroke(PackedVector2Array([a + off, a.lerp(b, 0.5) + off * 1.6, b + off]), 5.0 * fade + 1.0, 0.6, 0.2 + (1.0 - fade) * 0.6, I.INDIGO, fade, 0.3, 0.5, e.seed + k, 0.15)
		strokes.stroke(PackedVector2Array([a.lerp(b, 0.3), b]), 16.0 * fade, 0.35, 0.6, 0, fade * 0.5, 0.3, 0.6, e.seed + 9.0, 0.1)
	if e.live:
		var tip := b + d * 46.0
		var tail := b - d * 40.0
		strokes2.stroke(PackedVector2Array([tail, tip]), 9.0, 1.0, 0.0, 0, 1.0, 0.0, 0.95, e.seed + 20.0, 1.0)
		strokes2.stroke(PackedVector2Array([tail + d * 6.0, tip - d * 4.0]), 5.0, 0.15, 0.0, I.INDIGO, 1.0, 0.0, 0.9, e.seed + 21.0, 1.0)
		strokes2.stroke(PackedVector2Array([tail + nrm * 10.0, tail - nrm * 10.0]), 4.0, 1.0, 0.0, 0, 1.0, 0.0, 1.0, e.seed + 22.0, 1.0)
		strokes2.stroke(PackedVector2Array([tail, tail - d * 14.0]), 4.0, 1.0, 0.0, I.RED, 1.0, 0.0, 1.0, e.seed + 23.0, 1.0)


func _toon_slash(e: Dictionary, f: float) -> void:
	var draw := 1.0 - pow(1.0 - clampf(e.t / 0.07, 0.0, 1.0), 2.0)
	var a0: float = e.a0
	var a1: float = lerpf(e.a0, e.a1, draw)
	# the tail of the swoosh retracts toward the head as it fades
	var a0f := lerpf(a0, a1, clampf((f - 0.2) / 0.8, 0.0, 1.0))
	var steps := 16 if e.combo < 3 else 26
	var r: float = e.r
	var c: Vector2 = e.c
	var w := (34.0 if e.combo < 3 else 44.0) * (1.0 - f * 0.6)
	if e.combo == 3:
		strokes.stroke(InkBatch.arc(c, r * 1.08, a0f, a1, steps, 0.72), w * 1.25, 1.0, 0.0, I.RED, 1.0, 0.15, 0.6, e.seed + 1.0, 0.1)
	strokes.stroke(InkBatch.arc(c, r, a0f, a1, steps, 0.72), w, 1.0, 0.0, I.INK, 1.0, 0.15, 0.6, e.seed, 0.1)
	strokes.stroke(InkBatch.arc(c, r * 0.95, a0f, a1, steps, 0.72), w * 0.28, 1.0, 0.0, I.WHITE, 0.9, 0.2, 0.55, e.seed + 2.0, 0.1)
	if f < 0.6:
		for k in 3:
			var rr := r * (1.3 + 0.12 * k)
			strokes.stroke(InkBatch.arc(c, rr, lerpf(a0f, a1, 0.3 + 0.15 * k), a1, 8, 0.72), 2.5, 1.0, 0.0, I.INK, 1.0 - f, 0.2, 0.5, e.seed + 3.0 + k, 0.3)


func _toon_qi(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var dir: Vector2 = (e.v as Vector2).normalized()
	var ang := dir.angle()
	var cc := p - dir * 20.0
	strokes.toon_stroke(InkBatch.arc(cc, 40.0, ang - 1.2, ang + 1.2, 14, 1.0), 14.0, I.INDIGO, 3.0, e.seed, 0.6, 0.2)
	strokes.stroke(InkBatch.arc(cc + dir * 2.0, 40.0, ang - 0.9, ang + 0.9, 12, 1.0), 4.0, 1.0, 0.0, I.WHITE, 1.0, 0.2, 0.6, e.seed + 1.0, 0.2)
	for k in 3:
		var off := dir.orthogonal() * (k - 1) * 16.0
		strokes.stroke(PackedVector2Array([p + off - dir * 25.0, p + off - dir * (70.0 + 15.0 * k)]), 4.0, 1.0, 0.0, I.INDIGO, 0.8, 0.1, 0.4, e.seed + 5.0 + k, 1.0)


func _toon_hit(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var r: float = e.r * (1.0 + 1.3 * (1.0 - pow(1.0 - f, 2.0)))
	var fade := 1.0 - f
	if f < 0.35:
		wash2.toon_blob(p, r * 0.9, r * 0.75, I.WHITE, e.seed, 0.3, 2.5, 1.0, 10)
	for k in 6:
		var a: float = e.a + k * TAU / 6.0
		var d := Vector2(cos(a), sin(a) * 0.8)
		strokes2.stroke(PackedVector2Array([p + d * r * 1.1, p + d * r * 1.9]), 5.0 * fade + 1.0, 1.0, 0.0, e.hue, 1.0, 0.1, 0.5, e.seed + k, 1.0)


func _toon_burst(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var grow := 1.0 - pow(1.0 - clampf(f / 0.3, 0.0, 1.0), 3.0)
	var fade := 1.0 - f
	wash.fill(InkBatch.blob_rim(p, 200.0 * grow, 120.0 * grow, e.seed, 0.08, 40), I.INDIGO, 1.0, 0.3 * fade)
	var i := 0
	for ray in e.rays:
		var a: float = ray[0]
		var l: float = ray[1] * grow
		var d := Vector2(cos(a), sin(a) * 0.6)
		strokes.stroke(PackedVector2Array([p + d * 24.0, p + d * l]), ray[2] * 1.2 * fade + 2.0, 1.0, 0.0, I.INK, 1.0, 0.05, 0.4, e.seed + i, 1.0)
		i += 1
	strokes.stroke(InkBatch.arc(p, 200.0 * grow, 0.0, TAU, 40, 0.6), 8.0 * fade + 2.0, 1.0, 0.0, I.WHITE, 1.0, 0.0, 1.0, e.seed + 50.0, 1.0)
	strokes.stroke(InkBatch.arc(p, 160.0 * grow, 0.0, TAU, 36, 0.6), 4.0 * fade + 1.0, 1.0, 0.0, I.RED, 1.0, 0.0, 1.0, e.seed + 60.0, 1.0)
	wash2.toon_blob(p, 22.0 * fade + 4.0, 14.0 * fade + 3.0, I.RED, e.seed, 0.2, 3.0, 1.0, 14)


func _toon_poof(e: Dictionary, f: float) -> void:
	var p: Vector2 = e.p
	var s: float = e.s
	var fade := 1.0 - f
	var gr := 1.0 - pow(1.0 - f, 2.0)
	for k in 5:
		var a: float = e.seed + k * TAU / 5.0
		var c := p + Vector2(0, -24 * s) + Vector2(cos(a), sin(a) * 0.6) * (10.0 + 40.0 * gr) * s
		var r := (12.0 + 6.0 * sin(e.seed + k)) * s * (0.4 + 0.8 * fade)
		if r > 1.0:
			wash2.toon_blob(c, r, r * 0.85, I.WHITE, e.seed + k, 0.1, 2.5, 1.0, 16)
	if f < 0.5:
		wash2.fill(InkBatch.blob_rim(p + Vector2(0, -24 * s), 26 * s * (1.0 - f * 2.0), 16 * s * (1.0 - f * 2.0), e.seed, 0.2, 18), I.INK, 1.0)


# --- martial skill effects (both styles) ------------------------------------

func _paint_fsword(e: Dictionary, f: float, toon: bool) -> void:
	var p: Vector2 = e.p
	var d: Vector2 = (e.v as Vector2).normalized()
	var n := d.orthogonal()
	var tip := p + d * 22.0
	var hilt := p - d * 16.0
	var fade := 1.0 - pow(f, 4.0)
	if toon:
		# trail
		strokes.stroke(PackedVector2Array([hilt - d * 70.0, hilt]), 12.0, 1.0, 0.0, I.INDIGO, 0.45 * fade, 0.9, 0.95, e.seed, 0.05)
		for k in 2:
			var off := n * (k * 2 - 1) * 9.0
			strokes.stroke(PackedVector2Array([hilt + off - d * 40.0, hilt + off - d * 5.0]), 2.5, 1.0, 0.0, I.INK, fade, 0.3, 0.5, e.seed + k, 0.3)
		strokes2.toon_stroke(PackedVector2Array([hilt, tip]), 5.0, I.WHITE, 1.6, e.seed + 3.0, 0.75, 1.0)
		strokes2.stroke(PackedVector2Array([hilt + n * 6.0, hilt - n * 6.0]), 3.5, 1.0, 0.0, I.INK, 1.0, 0.2, 0.95, e.seed + 4.0, 1.0)
		strokes2.stroke(PackedVector2Array([hilt, hilt - d * 9.0]), 3.5, 1.0, 0.0, I.INK, 1.0, 0.2, 0.95, e.seed + 5.0, 1.0)
		strokes2.toon_stroke(PackedVector2Array([hilt - d * 9.0, hilt - d * 14.0 + n * 4.0, hilt - d * 20.0 - n * 2.0]), 2.0, I.RED, 0.9, e.seed + 6.0, 0.6)
	else:
		var sz: float = e.get("size", 1.0)
		var tip2 := p + d * 22.0 * sz
		var hilt2 := p - d * 16.0 * sz
		strokes.stroke(PackedVector2Array([hilt2 - d * 80.0 * sz, hilt2]), 10.0 * sz, 0.7, 0.75, 0.0, fade, 0.9, 0.95, e.seed, 0.05)
		strokes.stroke(PackedVector2Array([hilt2, tip2]), 4.0 * sz, 1.0, 0.1, 0.0, 1.0, 0.05, 0.8, e.seed + 1.0, 1.0)
		strokes.stroke(PackedVector2Array([hilt2 + n * 6.0 * sz, hilt2 - n * 6.0 * sz]), 3.0 * sz, 1.0, 0.1, 0.0, 1.0, 0.2, 0.9, e.seed + 2.0)
		strokes.stroke(PackedVector2Array([hilt2, hilt2 - d * 6.0 * sz + n * 4.0, hilt2 - d * 12.0 * sz]), 2.0, 0.9, 0.2, 1.0, 1.0, 0.1, 0.5, e.seed + 3.0)


func _paint_fist(e: Dictionary, f: float, toon: bool) -> void:
	# fist shadows (拳影): a few translucent fists rushing forward, then a big fist + impact
	var d: Vector2 = e.d
	var dd := Vector2(d.x, d.y * 0.8).normalized()
	var n := dd.orthogonal()
	var reach: float = e.reach
	var base: Vector2 = e.p
	var pr := clampf(f / 0.35, 0.0, 1.0)
	var fade := 1.0 - clampf((f - 0.35) / 0.65, 0.0, 1.0)
	var big := 1.0 + (0.35 if e.combo == 3 else 0.0)
	for k in 3:
		var lag := float(k) * 0.18
		var t := clampf(pr - lag, 0.0, 1.0)
		if t <= 0.0:
			continue
		var c := base + dd * (20.0 + reach * t) + n * (k - 1) * 10.0 * (1.0 - t)
		var r := (11.0 - k * 2.0) * big
		var a := fade * (1.0 if k == 0 else 0.45)
		_fist_shape(c, dd, r, a, toon, e.seed + k)
	if pr >= 1.0 and f < 0.75:
		var c2 := base + dd * (20.0 + reach)
		var sr := (30.0 + 40.0 * (f - 0.35)) * big
		for k in 8:
			var ang: float = e.seed + k * TAU / 8.0
			var v := Vector2(cos(ang), sin(ang) * 0.75)
			if toon:
				strokes2.stroke(PackedVector2Array([c2 + v * sr * 0.75, c2 + v * sr * 1.25]), 5.0 * fade + 1.0, 1.0, 0.0, I.INK, 1.0, 0.1, 0.5, e.seed + 10.0 + k, 1.0)
			else:
				strokes2.stroke(PackedVector2Array([c2 + v * sr * 0.6, c2 + v * sr * 1.3]), 6.0 * fade + 1.0, 1.0, 0.5 + f * 0.4, 0.0, fade, 0.1, 0.5, e.seed + 10.0 + k, 1.0)
		if toon:
			strokes2.stroke(InkBatch.arc(c2, sr * 0.7, 0.0, TAU, 20, 0.75), 3.0, 1.0, 0.0, I.RED if e.combo == 3 else I.INK, fade, 0.0, 1.0, e.seed + 30.0, 1.0)


func _fist_shape(c: Vector2, d: Vector2, r: float, a: float, toon: bool, sd: float) -> void:
	var n := d.orthogonal()
	if toon:
		# forearm streak + knuckle block with finger lines
		strokes.stroke(PackedVector2Array([c - d * r * 3.0, c - d * r * 0.6]), r * 1.1, 1.0, 0.0, I.INDIGO, a * 0.6, 0.6, 0.95, sd, 0.1)
		var rim := PackedVector2Array()
		for i in 12:
			var ang := TAU * i / 12.0
			var q := Vector2(cos(ang) * r * 1.1, sin(ang) * r * 0.95)
			rim.push_back(c + d * q.x + n * q.y)
		if a >= 0.99:
			wash2.tint_poly(rim, I.SKIN, 1.0, 2.6)
		else:
			wash2.fill(rim, I.INK, 1.0, a * 0.7)
		for k in 3:
			var fo := n * (k - 1) * r * 0.55
			strokes2.stroke(PackedVector2Array([c + fo + d * r * 0.2, c + fo + d * r * 0.95]), 1.6, 1.0, 0.0, I.INK, a, 0.2, 0.9, sd + k, 1.0)
	else:
		strokes.stroke(PackedVector2Array([c - d * r * 3.0, c - d * r * 0.5]), r * 1.2, 0.6, 0.7, 0.0, a, 0.6, 0.95, sd, 0.1)
		wash.blob(c, r * 1.1, r * 0.95, 0.95, a * 0.8, a, sd, 0.2)
		strokes.stroke(InkBatch.arc(c, r * 1.1, -PI * 0.5, PI * 0.5, 8), 3.0, 1.0, 0.4, 0.0, a, 0.1, 0.8, sd + 3.0)


func _paint_realm(e: Dictionary, f: float, toon: bool) -> void:
	var p: Vector2 = e.p
	var fade := 1.0 - f
	for k in 3:
		var r := 30.0 + (f * 220.0 - k * 40.0)
		if r <= 0.0:
			continue
		var hue := I.RED if k == 1 else (I.OCHRE if toon else I.INK)
		strokes.stroke(InkBatch.arc(p, r, 0.0, TAU, 40, 0.55), 6.0 * fade + 1.0, 1.0, 0.0 if toon else 0.4, hue, fade, 0.0, 1.0, e.seed + k, 1.0)
	for k in 10:
		var ang: float = e.seed + k * TAU / 10.0
		var v := Vector2(cos(ang) * 30.0, -60.0 - f * 140.0 - 20.0 * sin(e.seed + k))
		strokes2.stroke(PackedVector2Array([p + v, p + v + Vector2(0, 26.0)]), 3.0, 1.0, 0.0, I.OCHRE if toon else I.RED, fade, 0.2, 0.6, e.seed + 20.0 + k, 1.0)


# --- boss telegraphs (both styles) --------------------------------------------

func _paint_boss_fx(e: Dictionary, f: float) -> void:
	match e.type:
		"tele_line":
			var p: Vector2 = e.p
			var d: Vector2 = Vector2(e.d.x, e.d.y * 0.8).normalized()
			var n: Vector2 = d.orthogonal() * (e.w * 0.5)
			var L: float = e.len
			var lane := PackedVector2Array([p + n, p + n + d * L, p - n + d * L, p - n])
			wash.fill(lane, I.RED, 1.0, 0.12 + 0.18 * f)
			var fill_len: float = L * f
			wash.fill(PackedVector2Array([p + n * 0.9, p + n * 0.9 + d * fill_len, p - n * 0.9 + d * fill_len, p - n * 0.9]), I.RED, 1.0, 0.22)
			strokes.stroke(PackedVector2Array([p + n, p + n + d * L]), 3.0, 1.0, 0.0, I.RED, 0.9, 0.0, 1.0, e.seed, 1.0)
			strokes.stroke(PackedVector2Array([p - n, p - n + d * L]), 3.0, 1.0, 0.0, I.RED, 0.9, 0.0, 1.0, e.seed + 1.0, 1.0)
			for k in 4:
				var c := p + d * (L * (0.2 + k * 0.2))
				strokes.stroke(PackedVector2Array([c + n * 0.5 - d * 14.0, c, c - n * 0.5 - d * 14.0]), 4.0, 1.0, 0.0, I.RED, 0.8, 0.1, 0.9, e.seed + 2.0 + k, 1.0)
		"tele_circle":
			var p2: Vector2 = e.p
			var r: float = e.r
			wash.fill(InkBatch.blob_rim(p2, r, r * 0.6, 0.0, 0.0, 28), I.RED, 1.0, 0.12)
			wash.fill(InkBatch.blob_rim(p2, r * f, r * 0.6 * f, 0.0, 0.0, 28), I.RED, 1.0, 0.28)
			strokes.stroke(InkBatch.arc(p2, r, 0.0, TAU, 28, 0.6), 3.0, 1.0, 0.0, I.RED, 1.0, 0.0, 1.0, e.seed, 1.0)
			# the falling blob, growing as it approaches
			if f > 0.6:
				var h := (1.0 - f) * 600.0
				var br := 10.0 + 20.0 * f
				wash2.toon_blob(p2 - Vector2(0, h), br * 0.8, br, I.INK, e.seed, 0.1, 0.0, 1.0, 16)
		"quake":
			if e.t < 0.0:
				return
			var p3: Vector2 = e.p
			var rad: float = e.t * 420.0
			var fade := 1.0 - f
			strokes.stroke(InkBatch.arc(p3, rad / 1.0, 0.0, TAU, 48, 1.0 / 1.6), 16.0 * fade + 3.0, 1.0, 0.0, I.INK, fade, 0.0, 1.0, e.seed, 1.0)
			strokes.stroke(InkBatch.arc(p3, rad * 0.96, 0.0, TAU, 48, 1.0 / 1.6), 4.0, 1.0, 0.0, I.RED, fade, 0.0, 1.0, e.seed + 1.0, 1.0)
