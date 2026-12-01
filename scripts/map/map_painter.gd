## The painted world map: rivers, lake, mountain ranges, forests, fields, roads, location icons.
class_name MapPainter
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")
const SIZE := Vector2(4000, 2800)


func _paint() -> void:
	if not cartoon:
		_paint_trad()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var locs: Array = GameData.LOCATIONS
	# soft land tint patches
	for k in 26:
		var c := Vector2(rng.randf_range(100, SIZE.x - 100), rng.randf_range(100, SIZE.y - 100))
		wash.fill(InkBatch.blob_rim(c, rng.randf_range(160, 340), rng.randf_range(90, 200), k * 3.0, 0.3, 24), I.CELADON if k % 3 else I.OCHRE, 1.0, 0.1)
	# 江: the great river that names the province, plus tributaries and lakes
	_river(PackedVector2Array([Vector2(-40, 1450), Vector2(500, 1300), Vector2(1100, 1420), Vector2(1600, 1300), Vector2(2200, 1450), Vector2(2700, 1500), Vector2(3300, 1400), Vector2(4100, 1520)]), 64.0)
	_river(PackedVector2Array([Vector2(1350, 2800), Vector2(1450, 2400), Vector2(1350, 1980), Vector2(1420, 1700), Vector2(1600, 1300)]), 34.0)
	_river(PackedVector2Array([Vector2(2350, -40), Vector2(2250, 400), Vector2(2380, 900), Vector2(2280, 1450)]), 34.0)
	for lk in [[Vector2(700, 520), 200.0, 110.0], [Vector2(1480, 2560), 170.0, 90.0]]:
		wash.tint_blob(lk[0] + Vector2(0, 50), lk[1], lk[2], I.INDIGO, 0.45, 4.0, 0.2, 3.0, 40)
	# roads
	var by_id := {}
	for l in locs:
		by_id[l.id] = l
	var cities := {}
	for l in locs:
		if l.type == "city":
			cities[l.tier] = l
	for l in locs:
		if l.type != "city":
			_road(cities[l.tier].pos, l.pos, l.id.length())
	for pair in [["qingshi", "linjiang"], ["linjiang", "bailu"], ["bailu", "chixia"], ["chixia", "yunmeng"], ["yunmeng", "shiqiao"], ["qingshi", "liuxi"]]:
		_road(by_id[pair[0]].pos, by_id[pair[1]].pos, 3)
	# fields around villages
	for l in locs:
		if l.type == "village":
			for f in 2:
				var o: Vector2 = l.pos + Vector2(-120 + f * 110, 80 + (f % 2) * 14)
				for row in 4:
					strokes.stroke(PackedVector2Array([o + Vector2(0, row * 9), o + Vector2(80, row * 9 - 6)]), 4.0, 1.0, 0.0, I.CELADON if f % 2 else I.OCHRE, 0.75, 0.1, 0.8, f * 7.0 + row)
	# scatter mountains and forests, keeping clear of places, roads are drawn underneath anyway
	var icons: Array = []
	var tries := 0
	while icons.size() < 230 and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(60, SIZE.x - 60), rng.randf_range(80, SIZE.y - 40))
		var ok := true
		for l in locs:
			if p.distance_to(l.pos) < (210.0 if l.type == "city" else 150.0):
				ok = false
				break
		if not ok or absf(p.y - _river_y(p.x)) < 70.0:
			continue
		# mountains cluster in the north/east; forests elsewhere
		var mountain_bias := 0.35 + 0.4 * (1.0 - p.y / SIZE.y) + 0.2 * (p.x / SIZE.x)
		if rng.randf() < mountain_bias:
			icons.append(["mtn", p, rng.randf_range(0.7, 1.3), rng.randf() * 50.0])
		else:
			for k in rng.randi_range(3, 6):
				icons.append(["tree", p + Vector2(rng.randf_range(-40, 40), rng.randf_range(-24, 24)), 1.0, rng.randf() * 50.0])
	# dark forests mark the wild areas
	for l in locs:
		if l.type == "wild":
			for k in 22:
				var a := rng.randf() * TAU
				var r := 60.0 + sqrt(rng.randf()) * 120.0
				icons.append(["tree", l.pos + Vector2(cos(a) * r * 1.3, sin(a) * r * 0.7), -1.0, rng.randf() * 50.0])
	icons.sort_custom(func(a, b): return a[1].y < b[1].y)
	for ic in icons:
		match ic[0]:
			"mtn": _mountain(ic[1], ic[2], ic[3])
			"tree": _tree(ic[1], ic[2], ic[3])
	for l in locs:
		match l.type:
			"city": _town(l.pos)
			"village": _village(l.pos, l.id.length())
			"field": _field(l.pos)
			"wild": _zone(l.pos, l.id)
			"lair": _lair(l.pos)
	# map border
	var w := SIZE.x
	var h := SIZE.y
	for sd in [[Vector2(10, 10), Vector2(w - 10, 10)], [Vector2(w - 10, 10), Vector2(w - 10, h - 10)], [Vector2(w - 10, h - 10), Vector2(10, h - 10)], [Vector2(10, h - 10), Vector2(10, 10)]]:
		strokes2.stroke(PackedVector2Array([sd[0], sd[1]]), 10.0, 0.95, 0.3, I.INK, 1, 0.02, 0.98, (sd[0] as Vector2).x, 0.9)


func _river_y(x: float) -> float:
	return 1420.0 + 80.0 * sin(x * 0.0021 + 1.0)


func _river(pts: PackedVector2Array, w: float) -> void:
	strokes.stroke(pts, w + 6.0, 0.92, 0.0, I.INK, 1, 0.02, 0.98, w, 1.0)
	strokes.stroke(pts, w, 1.0, 0.0, I.WHITE, 1, 0.02, 0.98, w + 1.0, 1.0)
	strokes.stroke(pts, w, 1.0, 0.0, I.INDIGO, 0.5, 0.02, 0.98, w + 2.0, 1.0)


func _road(a: Vector2, b: Vector2, sd: int) -> void:
	var mid := a.lerp(b, 0.5) + (b - a).orthogonal().normalized() * 40.0 * (1.0 if sd % 2 else -1.0)
	var path := InkBatch.smooth_path(PackedVector2Array([a, mid, b]), 6.0)
	var i := 0
	while i < path.size() - 4:
		strokes.stroke(path.slice(i, i + 4), 7.0, 1.0, 0.0, I.OCHRE, 0.9, 0.2, 0.7, float(i), 0.6)
		i += 6


func _field(p: Vector2) -> void:
	# open countryside: grass tufts around a jade seal
	for k in 10:
		var q := p + Vector2(cos(k * 2.1) * 70.0, sin(k * 2.1) * 34.0)
		strokes2.toon_stroke(PackedVector2Array([q, q + Vector2(-5, -12)]), 3.0, I.CELADON, 1.0, k, 0.5)
		strokes2.toon_stroke(PackedVector2Array([q, q + Vector2(5, -14)]), 3.0, I.CELADON, 1.0, k + 0.5, 0.5)
	wash2.toon_blob(p + Vector2(0, -40), 24, 24, I.CELADON, 1.0, 0.05, 2.5, 1.0, 20)


func _range(icons: Array, rng: RandomNumberGenerator, c: Vector2, n: int, rx: float, ry: float, sc: float) -> void:
	for i in n:
		var p := c + Vector2(rng.randf_range(-rx, rx), rng.randf_range(-ry, ry))
		if (p - c).length() > maxf(rx, ry) * 1.1:
			continue
		icons.append(["mtn", p, rng.randf_range(0.7, 1.3) * sc, rng.randf() * 50.0])


func _forest(icons: Array, rng: RandomNumberGenerator, c: Vector2, n: int, rx: float, ry: float, dark: bool) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		icons.append(["tree", c + Vector2(cos(a) * rx * r, sin(a) * ry * r), 1.0 if not dark else -1.0, rng.randf() * 50.0])


func _mountain(p: Vector2, s: float, sd: float) -> void:
	var w := 70.0 * s
	var h := 80.0 * s
	var peak := p + Vector2(w * 0.08 * sin(sd), -h)
	var poly := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(-w * 0.45, -h * 0.55), peak, p + Vector2(w * 0.5, -h * 0.5), p + Vector2(w, 0)])
	wash2.tint_poly(InkBatch.smooth_path(poly, 8.0), I.INDIGO, 0.42, 2.6)
	# shaded right flank
	wash2.fill(InkBatch.smooth_path(PackedVector2Array([peak, p + Vector2(w * 0.5, -h * 0.5), p + Vector2(w * 0.95, -2), p + Vector2(w * 0.1, -2)]), 8.0), I.INDIGO, 1.0, 0.45)
	# snow cap
	wash2.fill(PackedVector2Array([peak, peak + Vector2(w * 0.2, h * 0.22), peak + Vector2(0, h * 0.16), peak + Vector2(-w * 0.18, h * 0.24)]), I.WHITE, 1.0, 0.95)
	strokes2.stroke(PackedVector2Array([peak + Vector2(0, 8), p + Vector2(w * 0.1, -h * 0.3)]), 2.0, 0.7, 0.0, I.INK, 1, 0.1, 0.7, sd)
	wash2.fill(InkBatch.blob_rim(p + Vector2(0, 2), w * 0.9, 6, sd, 0.1, 16), I.CELADON, 1.0, 0.5)


func _tree(p: Vector2, kind: float, sd: float) -> void:
	strokes2.stroke(PackedVector2Array([p, p + Vector2(0, -12)]), 4.0, 1.0, 0.0, I.INK, 1, 0.1, 0.95, sd, 1.0)
	if kind < 0.0:
		wash2.toon_blob(p + Vector2(0, -20), 11, 13, I.INK, sd, 0.15, 0.0, 1.0, 14)
		wash2.fill(InkBatch.blob_rim(p + Vector2(-3, -25), 3, 3, sd, 0.0, 8), I.INDIGO, 1.0, 0.7)
	else:
		wash2.toon_blob(p + Vector2(0, -20), 12, 12, I.CELADON, sd, 0.15, 2.0, 1.0, 14)
		wash2.fill(InkBatch.blob_rim(p + Vector2(-4, -24), 4, 3, sd, 0.0, 8), I.WHITE, 1.0, 0.6)


func _roof(c: Vector2, w: float, h: float, hue: float) -> void:
	var poly := PackedVector2Array([c + Vector2(-w * 0.62, -2), c + Vector2(-w * 0.5, -h * 0.2), c + Vector2(-w * 0.3, -h), c + Vector2(w * 0.3, -h),
		c + Vector2(w * 0.5, -h * 0.2), c + Vector2(w * 0.62, -2), c + Vector2(w * 0.5, h * 0.12), c + Vector2(-w * 0.5, h * 0.12)])
	wash2.tint_poly(poly, hue, 0.85, 2.4)
	strokes2.stroke(PackedVector2Array([c + Vector2(-w * 0.62, -2), c + Vector2(-w * 0.72, -h * 0.35)]), 2.5, 1.0, 0.0, I.INK, 1, 0.1, 0.7, w)
	strokes2.stroke(PackedVector2Array([c + Vector2(w * 0.62, -2), c + Vector2(w * 0.72, -h * 0.35)]), 2.5, 1.0, 0.0, I.INK, 1, 0.1, 0.7, w + 1.0)


func _house(c: Vector2, w: float, h: float, roof_hue: float) -> void:
	var body := PackedVector2Array([c + Vector2(-w * 0.45, 0), c + Vector2(w * 0.45, 0), c + Vector2(w * 0.45, -h), c + Vector2(-w * 0.45, -h)])
	wash2.tint_poly(body, I.WHITE, 0.0, 2.2)
	wash2.fill(PackedVector2Array([c + Vector2(-w * 0.12, 0), c + Vector2(w * 0.12, 0), c + Vector2(w * 0.12, -h * 0.6), c + Vector2(-w * 0.12, -h * 0.6)]), I.INK, 0.9)
	_roof(c + Vector2(0, -h), w, h * 0.7, roof_hue)


func _town(p: Vector2) -> void:
	# wall ring + gate + three roofs
	var wall := PackedVector2Array([p + Vector2(-110, 10), p + Vector2(110, 10), p + Vector2(110, -40), p + Vector2(-110, -40)])
	wash2.tint_poly(wall, I.OCHRE, 0.35, 2.6)
	for k in 9:
		var x := -100.0 + k * 25.0
		strokes2.stroke(PackedVector2Array([p + Vector2(x, -40), p + Vector2(x, -50)]), 9.0, 0.95, 0.0, I.INK, 1, 0.0, 1.0, k, 1.0)
	_house(p + Vector2(-60, -48), 60, 34, I.INDIGO)
	_house(p + Vector2(62, -48), 60, 34, I.INDIGO)
	_house(p + Vector2(0, -60), 80, 52, I.RED)
	wash2.fill(PackedVector2Array([p + Vector2(-16, 10), p + Vector2(16, 10), p + Vector2(16, -22), p + Vector2(-16, -22)]), I.INK, 0.95)
	_roof(p + Vector2(0, -24), 48, 18, I.RED)


func _village(p: Vector2, sd: int) -> void:
	_house(p + Vector2(-40, 0), 52, 28, I.OCHRE)
	_house(p + Vector2(30, 14), 46, 24, I.OCHRE)
	strokes2.stroke(PackedVector2Array([p + Vector2(-80, 30), p + Vector2(80, 34)]), 3.0, 1.0, 0.0, I.INK, 1, 0.1, 0.9, sd, 1.0)
	for k in 7:
		var x := -78.0 + k * 26.0
		strokes2.stroke(PackedVector2Array([p + Vector2(x, 36), p + Vector2(x, 18)]), 3.0, 1.0, 0.0, I.INK, 1, 0.1, 0.9, k + sd, 1.0)


func _zone(p: Vector2, id: String) -> void:
	# a red danger seal (the 荒 character is a label placed by world_map.gd)
	wash2.toon_blob(p + Vector2(0, -40), 26, 26, I.RED, 1.0, 0.05, 3.0, 1.0, 20)
	if false:
		for k in 5:
			var q := p + Vector2(-60 + k * 30, 10 + (k % 2) * 10)
			wash2.tint_poly(PackedVector2Array([q + Vector2(-14, 0), q + Vector2(-4, -36 - k * 3), q + Vector2(10, -20), q + Vector2(14, 0)]), I.INDIGO, 0.6, 2.4)


func _lair(p: Vector2) -> void:
	# 妖王巢穴: jagged black crags around a cave mouth, a cinnabar seal ringed in gold above
	for k in 5:
		var q := p + Vector2(-64 + k * 32, 14 + (k % 2) * 8)
		var h := 46.0 + (k % 3) * 14.0 + (18.0 if k == 2 else 0.0)
		var crag := PackedVector2Array([q + Vector2(-22, 0), q + Vector2(-8, -h), q + Vector2(4, -h * 0.7), q + Vector2(14, -h * 0.9), q + Vector2(24, 0)])
		wash.fill(crag, I.INK, 1.0)
	wash2.fill(InkBatch.blob_rim(p + Vector2(0, 6), 18, 14, 3.0, 0.08, 16), I.RED, 0.85)
	wash2.toon_blob(p + Vector2(0, -40), 30, 30, I.OCHRE, 2.0, 0.05, 3.0, 1.0, 22)
	wash2.toon_blob(p + Vector2(0, -40), 25, 25, I.RED, 1.0, 0.05, 2.0, 1.0, 20)


func _paint_trad() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	strokes.stroke(PackedVector2Array([Vector2(-40, 1450), Vector2(1100, 1420), Vector2(2200, 1450), Vector2(3300, 1400), Vector2(4100, 1520)]), 50, 0.35, 0.6, 0.0, 1, 0.05, 0.95, 1.0, 0.6)
	for i in 120:
		var p := Vector2(rng.randf_range(100, SIZE.x - 100), rng.randf_range(120, SIZE.y - 100))
		var h := rng.randf_range(40, 90)
		strokes.stroke(PackedVector2Array([p + Vector2(-h, 0), p + Vector2(0, -h), p + Vector2(h, 0)]), 5.0, 0.8, 0.5, 0.0, 1, 0.1, 0.8)
	for loc in GameData.LOCATIONS:
		wash.blob(loc.pos, 40, 20, 0.9, 0.6, 0.9, 3.0, 0.2, 1.0 if loc.type == "wild" else 0.0)
