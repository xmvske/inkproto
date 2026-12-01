## Seeded scenery painted with a brush: pine, rock, grass, plum.
class_name InkProp
extends InkNode

var kind := "rock"
var seed_i := 1
var radius := 30.0   # used for collision / spacing


func _paint() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	if cartoon:
		match kind:
			"pine": _pine_toon(rng)
			"rock": _rock_toon(rng)
			"grass": _grass_toon(rng)
			"plum": _plum_toon(rng)
		return
	match kind:
		"pine": _pine(rng)
		"rock": _rock(rng)
		"grass": _grass(rng)
		"plum": _plum(rng)


func _shadow(rx: float) -> void:
	wash.blob(Vector2(0, 2), rx, rx * 0.22, 0.35, 0.35, 0.0, seed_i * 1.3, 0.1)


func _pine(rng: RandomNumberGenerator) -> void:
	_shadow(46)
	var h := rng.randf_range(200, 280)
	var lean := rng.randf_range(-0.35, 0.35)
	var ph := rng.randf() * TAU
	var trunk := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		trunk.push_back(Vector2(lean * h * t + sin(t * 3.5 + ph) * 22.0 * t, -h * t))
	strokes.stroke(trunk, 22, 0.9, 0.3, 0, 1, 0.05, 0.9, -1.0, 0.9)
	var bark := PackedVector2Array()
	for q in trunk:
		bark.push_back(q + Vector2(4, 0))
	strokes.stroke(bark.slice(0, 5), 5, 0.55, 0.75, 0, 1, 0.1, 0.6)
	# bark scales
	for k in 6:
		var q := trunk[rng.randi_range(0, 4)] + Vector2(rng.randf_range(-4, 4), rng.randf_range(-15, 0))
		strokes.stroke(PackedVector2Array([q, q + Vector2(4, 2), q + Vector2(7, -1)]), 2.0, 0.7, 0.4, 0, 1)
	# branches + needle clusters
	var clusters: Array = [trunk[6]]
	var nb := rng.randi_range(3, 5)
	for k in nb:
		var t := rng.randf_range(0.45, 0.92)
		var fi := t * 6.0
		var p0 := trunk[int(fi)].lerp(trunk[mini(int(fi) + 1, 6)], fi - int(fi))
		var dir := -1.0 if k % 2 == 0 else 1.0
		var l := rng.randf_range(40, 85)
		var p1 := p0 + Vector2(dir * l * 0.5, rng.randf_range(-6, 10))
		var p2 := p0 + Vector2(dir * l, rng.randf_range(-18, 2))
		strokes.stroke(PackedVector2Array([p0, p1, p2]), 7, 0.85, 0.45, 0, 1, 0.05, 0.75)
		clusters.append(p2)
	for c in clusters:
		var cw := rng.randf_range(30, 44)
		wash.blob(c + Vector2(0, -3), cw, cw * 0.34, 0.6, 0.35, 0.7, rng.randf() * 40.0, 0.25)
		for f in 3:
			var fc: Vector2 = c + Vector2((f - 1) * cw * 0.55 + rng.randf_range(-4, 4), rng.randf_range(-4, 2))
			for j in 9:
				var a := lerpf(-PI * 0.92, -PI * 0.08, j / 8.0) + rng.randf_range(-0.08, 0.08)
				var nl := rng.randf_range(12, 19)
				strokes.stroke(PackedVector2Array([fc, fc + Vector2(cos(a), sin(a) * 0.75) * nl]), 1.6, 0.9, 0.15, 0, 1, 0.05, 0.4, -1.0, 0.6)
	for k in 4:
		var q := trunk[rng.randi_range(1, 5)] + Vector2(rng.randf_range(-7, 7), 0)
		wash.blob(q, 3, 2.2, 1.0, 1.0, 1.0, rng.randf() * 30.0, 0.3, 0.0, 10)


func _rock(rng: RandomNumberGenerator) -> void:
	# 1-3 faceted boulders; light from the upper left, texture strokes (皴) on the shaded side
	var lobes := rng.randi_range(1, 3)
	var total_w := 0.0
	var x := 0.0
	var specs: Array = []
	for i in lobes:
		var w := rng.randf_range(28, 55) * (1.0 if i == 0 else 0.7)
		var h := rng.randf_range(40, 80) * (1.0 if i == 0 else 0.6)
		specs.append([x, w, h])
		x += w * rng.randf_range(0.9, 1.3) * (1 if i % 2 == 0 else -1) * (i + 1)
	for sp in specs:
		total_w = maxf(total_w, absf(sp[0]) + sp[1])
	radius = total_w * 0.7
	_shadow(total_w * 1.2)
	# draw smaller (back) lobes first
	specs.reverse()
	for sp in specs:
		var cx: float = sp[0]
		var w: float = sp[1]
		var h: float = sp[2]
		var n := rng.randi_range(6, 8)
		var rim := PackedVector2Array()
		for i in n + 1:
			var t := float(i) / n
			var a := PI + PI * t
			var r := rng.randf_range(0.82, 1.12)
			var peak := 1.0 + 0.35 * exp(-pow((t - rng.randf_range(0.3, 0.6)) * 4.0, 2.0))
			rim.push_back(Vector2(cx + cos(a) * w * r, sin(a) * h * r * peak))
		rim[0].y = 0.0
		rim[n].y = 0.0
		var poly := rim.duplicate()
		poly.push_back(Vector2(cx, 2))
		wash.wash_fan(Vector2(cx - w * 0.3, -h * 0.65), poly, Color(0.12, 0, 0, 0.25), Color(0.55, 0, 0, 0.8), Vector2(seed_i * 5.0 + cx, 0))
		# shaded right face: a darker wash wedge
		var face := PackedVector2Array([Vector2(cx + w * 0.15, -h * 0.75), rim[n - 2], rim[n - 1], rim[n], Vector2(cx + w * 0.2, 0)])
		wash.wash_fan(Vector2(cx + w * 0.55, -h * 0.25), face, Color(0.6, 0, 0, 0.55), Color(0.6, 0, 0, 0.25), Vector2(seed_i * 3.0, cx))
		# contour in two or three broken strokes, heavier on the shaded side
		var cut := rng.randi_range(2, n - 2)
		strokes.stroke(rim.slice(0, cut + 1), rng.randf_range(4.0, 5.5), 0.9, 0.5, 0, 1, 0.1, 0.8)
		strokes.stroke(rim.slice(cut, n + 1), rng.randf_range(6.0, 8.0), 0.95, 0.4, 0, 1, 0.1, 0.8)
		# facet line from a peak vertex down
		var top := rim[cut]
		strokes.stroke(PackedVector2Array([top + Vector2(0, 3), top + Vector2(w * 0.1, h * 0.4), Vector2(cx + w * 0.2, -3)]), 3.5, 0.8, 0.6, 0, 1, 0.1, 0.6)
		for k in rng.randi_range(4, 7):
			var q := Vector2(cx + rng.randf_range(w * 0.2, w * 0.85), rng.randf_range(-h * 0.75, -h * 0.15))
			strokes.stroke(PackedVector2Array([q, q + Vector2(rng.randf_range(3, 9), rng.randf_range(10, 20))]), rng.randf_range(4, 7), 0.7, 0.8, 0, 0.9, 0.1, 0.5)
		for k in rng.randi_range(2, 4):
			var q := rim[rng.randi_range(1, n - 1)] + Vector2(0, rng.randf_range(-1, 3))
			wash.blob(q, rng.randf_range(2.5, 4.0), rng.randf_range(2, 3), 1.0, 1.0, 1.0, rng.randf() * 30.0, 0.3, 0.0, 10)
	strokes.stroke(PackedVector2Array([Vector2(-total_w * 1.3, 1), Vector2(total_w * 1.4, 0)]), 3.0, 0.35, 0.8, 0, 1, 0.1, 0.7)


func _grass(rng: RandomNumberGenerator) -> void:
	radius = 0
	for k in rng.randi_range(4, 7):
		var b := Vector2(rng.randf_range(-7, 7), 0)
		var dx := rng.randf_range(-34, 34)
		var h := rng.randf_range(22, 50)
		strokes.stroke(PackedVector2Array([b, b + Vector2(dx * 0.35, -h * 0.65), b + Vector2(dx, -h)]),
			rng.randf_range(2.5, 4.0), 0.85, 0.2, 0, 1, 0.05, 0.45, -1.0, 0.5)


func _plum(rng: RandomNumberGenerator) -> void:
	_shadow(36)
	radius = 20
	var tips: Array = []
	var trunk := PackedVector2Array([Vector2.ZERO, Vector2(rng.randf_range(-15, 15), -45), Vector2(rng.randf_range(-30, 30), -95), Vector2(rng.randf_range(-20, 40), -140)])
	strokes.stroke(trunk, 13, 0.9, 0.65, 0, 1, 0.05, 0.9, -1.0, 0.9)
	tips.append(trunk[3])
	for k in 5:
		var p0 := trunk[rng.randi_range(1, 3)]
		var cur := p0
		var dir := Vector2(rng.randf_range(-1, 1), -rng.randf_range(0.3, 1.0)).normalized()
		var pl := PackedVector2Array([cur])
		for s in 3:
			dir = dir.rotated(rng.randf_range(-0.7, 0.7))
			cur += dir * rng.randf_range(14, 26)
			pl.push_back(cur)
		strokes.stroke(pl, 5, 0.9, 0.55, 0, 1, 0.05, 0.85)
		tips.append(cur)
		tips.append(pl[1])
	for tp in tips:
		for j in rng.randi_range(2, 4):
			var c: Vector2 = tp + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 8))
			var r := rng.randf_range(3.5, 6.0)
			for pe in 5:
				var a := TAU * pe / 5.0 + j
				wash.blob(c + Vector2(cos(a), sin(a)) * r * 0.75, r * 0.55, r * 0.55, 0.7, 0.45, 0.8, rng.randf() * 20.0, 0.1, 1.0, 10)
			wash.blob(c, 1.2, 1.2, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 6)


# --- cartoon (写意卡通) versions ---------------------------------------------

func _toon_shadow(rx: float) -> void:
	wash.fill(InkBatch.blob_rim(Vector2(0, 2), rx, rx * 0.25, seed_i * 1.3, 0.05, 20), InkBatch.INDIGO, 1.0, 0.35)


func _pine_toon(rng: RandomNumberGenerator) -> void:
	_toon_shadow(40)
	var h := rng.randf_range(170, 230)
	var lean := rng.randf_range(-0.25, 0.25)
	var ph := rng.randf() * TAU
	var trunk := PackedVector2Array()
	for i in 6:
		var t := i / 5.0
		trunk.push_back(Vector2(lean * h * t + sin(t * 3.0 + ph) * 16.0 * t, -h * t))
	strokes.toon_stroke(trunk, 13.0, InkBatch.OCHRE, 2.5, 3.0, 0.85, 0.75)
	for k in 4:
		var q := trunk[rng.randi_range(0, 3)] + Vector2(rng.randf_range(-3, 3), rng.randf_range(-20, 0))
		strokes.stroke(PackedVector2Array([q, q + Vector2(5, 3)]), 2.0, 0.8, 0.0, InkBatch.INK, 1, 0.2, 0.6)
	var clusters: Array = [[trunk[5] + Vector2(0, -6), 46.0]]
	for k in rng.randi_range(2, 4):
		var t := rng.randf_range(0.45, 0.85)
		var fi := t * 5.0
		var p0 := trunk[int(fi)].lerp(trunk[mini(int(fi) + 1, 5)], fi - int(fi))
		var dir := -1.0 if k % 2 == 0 else 1.0
		var l := rng.randf_range(40, 70)
		var p2 := p0 + Vector2(dir * l, rng.randf_range(-16, 0))
		strokes.toon_stroke(PackedVector2Array([p0, p0 + Vector2(dir * l * 0.5, 4), p2]), 5.0, InkBatch.OCHRE, 2.0, 7.0 + k, 0.9, 1.0)
		clusters.append([p2, rng.randf_range(30, 40)])
	# flat layered canopy pads (outline pass, colour pass, shade, highlight) on layer 2
	for c in clusters:
		var cw: float = c[1]
		wash2.fill(InkBatch.blob_rim(c[0], cw + 3.0, cw * 0.38 + 3.0, cw, 0.12, 24), InkBatch.INK, 0.92)
	for c in clusters:
		var cw: float = c[1]
		var cc: Vector2 = c[0]
		wash2.fill(InkBatch.blob_rim(cc, cw, cw * 0.38, cw, 0.12, 24), InkBatch.CELADON)
		wash2.fill(InkBatch.blob_rim(cc + Vector2(cw * 0.1, cw * 0.14), cw * 0.85, cw * 0.18, cw + 1.0, 0.1, 20), InkBatch.INK, 1.0, 0.28)
		wash2.fill(InkBatch.blob_rim(cc + Vector2(-cw * 0.25, -cw * 0.16), cw * 0.35, cw * 0.08, cw + 2.0, 0.1, 16), InkBatch.WHITE, 1.0, 0.55)
		for j in 5:
			var q := cc + Vector2(rng.randf_range(-cw * 0.7, cw * 0.7), rng.randf_range(-cw * 0.1, cw * 0.15))
			strokes2.stroke(PackedVector2Array([q, q + Vector2(5, -1)]), 1.6, 0.6, 0.0, InkBatch.INK, 1, 0.2, 0.5)


func _rock_toon(rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(32, 60)
	var h := rng.randf_range(30, 55)
	radius = w * 0.8
	_toon_shadow(w * 1.15)
	var c := Vector2(0, -h * 0.55)
	var sd := rng.randf() * 40.0
	var rim := InkBatch.blob_rim(c, w, h * 0.6, sd, 0.14, 26)
	for i in rim.size():
		rim[i].y = minf(rim[i].y, 0.0)
	wash.tint_poly(rim, InkBatch.INDIGO, 0.45, 3.0)
	# shaded lower-right, highlight upper-left
	var shade := InkBatch.blob_rim(c + Vector2(w * 0.3, h * 0.18), w * 0.6, h * 0.32, sd + 1.0, 0.1, 18)
	for i in shade.size():
		shade[i].y = minf(shade[i].y, -1.0)
	wash.fill(shade, InkBatch.INDIGO, 1.0, 0.45)
	wash.fill(InkBatch.blob_rim(c + Vector2(-w * 0.35, -h * 0.25), w * 0.25, h * 0.1, sd + 2.0, 0.1, 14), InkBatch.WHITE, 1.0, 0.8)
	# a crack and a moss tuft
	var top := c + Vector2(w * 0.15, -h * 0.5)
	strokes.stroke(PackedVector2Array([top, top + Vector2(-4, 10), top + Vector2(3, 18)]), 2.5, 0.85, 0.0, InkBatch.INK, 1, 0.1, 0.7)
	for k in rng.randi_range(1, 3):
		var q := c + Vector2(rng.randf_range(-w * 0.6, w * 0.3), -h * 0.55 + rng.randf_range(-2, 4))
		wash.toon_blob(q, 5.0, 3.0, InkBatch.CELADON, rng.randf() * 20.0, 0.1, 1.5)


func _grass_toon(rng: RandomNumberGenerator) -> void:
	radius = 0
	for k in rng.randi_range(3, 5):
		var b := Vector2(rng.randf_range(-6, 6), 0)
		var dx := rng.randf_range(-22, 22)
		var h := rng.randf_range(16, 32)
		strokes.toon_stroke(PackedVector2Array([b, b + Vector2(dx * 0.4, -h * 0.6), b + Vector2(dx, -h)]), 3.5, InkBatch.CELADON, 1.3, float(k) * 11.0, 0.55, 1.0)


func _plum_toon(rng: RandomNumberGenerator) -> void:
	_toon_shadow(30)
	radius = 20
	var tips: Array = []
	var trunk := PackedVector2Array([Vector2.ZERO, Vector2(rng.randf_range(-12, 12), -40), Vector2(rng.randf_range(-25, 25), -85), Vector2(rng.randf_range(-15, 30), -125)])
	strokes.stroke(trunk, 12, 0.95, 0.0, InkBatch.INK, 1, 0.05, 0.9, 3.0, 1.0)
	tips.append(trunk[3])
	for k in 5:
		var cur := trunk[rng.randi_range(1, 3)]
		var dir := Vector2(rng.randf_range(-1, 1), -rng.randf_range(0.3, 1.0)).normalized()
		var pl := PackedVector2Array([cur])
		for st in 3:
			dir = dir.rotated(rng.randf_range(-0.6, 0.6))
			cur += dir * rng.randf_range(14, 22)
			pl.push_back(cur)
		strokes.stroke(pl, 5, 0.95, 0.0, InkBatch.INK, 1, 0.05, 0.85, k * 5.0, 1.0)
		tips.append(cur)
		tips.append(pl[1])
	for tp in tips:
		for j in rng.randi_range(1, 3):
			var c: Vector2 = tp + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 6))
			var r := rng.randf_range(4.5, 7.0)
			for pe in 5:
				var a := TAU * pe / 5.0 + j
				wash2.fill(InkBatch.blob_rim(c + Vector2(cos(a), sin(a)) * r * 0.62, r * 0.55 + 1.2, r * 0.55 + 1.2, 1.0, 0.0, 10), InkBatch.INK, 0.8)
			for pe in 5:
				var a := TAU * pe / 5.0 + j
				wash2.fill(InkBatch.blob_rim(c + Vector2(cos(a), sin(a)) * r * 0.62, r * 0.55, r * 0.55, 1.0, 0.0, 10), InkBatch.PINK)
			wash2.fill(InkBatch.blob_rim(c, r * 0.28, r * 0.28, 0.0, 0.0, 8), InkBatch.RED)
