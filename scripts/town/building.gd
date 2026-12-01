## A procedurally painted Chinese-style building facade. Origin = centre of the ground line.
class_name Building
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")

var kind := "inn"
var width := 260.0
var door_x := 0.0
var t := 0.0


func _setup() -> void:
	animated = kind in ["pill_tower", "inn"]   # smoke / swaying lanterns
	plaque_y = {"treasure_pavilion": -108.0, "pill_tower": -98.0, "inn": -100.0, "herb_shop": -80.0}.get(kind, -100.0)


func _update(delta: float) -> void:
	t += delta


func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


func _roof(cy: float, w: float, h: float, hue: float, b: InkBatch, s: InkBatch) -> void:
	# curved roof with upturned eaves and tile lines
	var pts := PackedVector2Array()
	pts.push_back(Vector2(-w * 0.62, cy - h * 0.25))
	pts.push_back(Vector2(-w * 0.5, cy - h * 0.05))
	pts.push_back(Vector2(-w * 0.38, cy - h * 0.55))
	pts.push_back(Vector2(-w * 0.32, cy - h))
	pts.push_back(Vector2(w * 0.32, cy - h))
	pts.push_back(Vector2(w * 0.38, cy - h * 0.55))
	pts.push_back(Vector2(w * 0.5, cy - h * 0.05))
	pts.push_back(Vector2(w * 0.62, cy - h * 0.25))
	pts.push_back(Vector2(w * 0.5, cy + h * 0.12))
	pts.push_back(Vector2(-w * 0.5, cy + h * 0.12))
	b.tint_poly(pts, hue, 0.9, 3.0)
	for k in 9:
		var x := lerpf(-w * 0.42, w * 0.42, k / 8.0)
		s.stroke(PackedVector2Array([Vector2(x * 0.75, cy - h * 0.92), Vector2(x, cy + h * 0.05)]), 2.0, 0.8, 0.0, I.INK, 1, 0.1, 0.9, k + w)
	s.stroke(PackedVector2Array([Vector2(-w * 0.36, cy - h), Vector2(w * 0.36, cy - h)]), 6.0, 1.0, 0.0, I.INK, 1, 0.05, 0.95, w, 1.0)
	for sd in [-1.0, 1.0]:
		var e := Vector2(sd * w * 0.36, cy - h)
		var curl := PackedVector2Array()
		for i in 8:
			var a := i * 0.7
			curl.push_back(e + Vector2(sd * (6.0 + sin(a) * 5.0), -cos(a) * 5.0 - i * 0.6))
		s.stroke(curl, 3.0, 1.0, 0.0, I.INK, 1, 0.1, 0.8, w + sd, 1.0)
	s.stroke(PackedVector2Array([Vector2(-w * 0.5, cy + h * 0.12), Vector2(w * 0.5, cy + h * 0.12)]), 3.0, 1.0, 0.0, I.RED, 1, 0.02, 0.98, w + 3.0, 1.0)


func _storey(y0: float, w: float, h: float, pillars: int, b: InkBatch, s: InkBatch, door: bool) -> void:
	b.tint_poly(_rect(-w * 0.45, y0 - h, w * 0.45, y0), I.WHITE, 0.0, 2.4)
	b.fill(_rect(-w * 0.45, y0 - h, w * 0.45, y0 - h + 8), I.OCHRE, 1.0, 0.5)
	for k in pillars:
		var x := lerpf(-w * 0.42, w * 0.42, float(k) / (pillars - 1))
		s.toon_stroke(PackedVector2Array([Vector2(x, y0), Vector2(x, y0 - h)]), 7.0, I.RED, 1.6, k * 3.0, 0.99, 1.0)
	# lattice windows between pillars
	for k in pillars - 1:
		var x0 := lerpf(-w * 0.42, w * 0.42, float(k) / (pillars - 1)) + 10.0
		var x1 := lerpf(-w * 0.42, w * 0.42, float(k + 1) / (pillars - 1)) - 10.0
		var mid := (x0 + x1) * 0.5
		if door and absf(mid) < w * 0.15:
			b.fill(_rect(x0, y0 - h * 0.78, x1, y0), I.INK, 0.95)
			b.fill(_rect(x0 + 3, y0 - h * 0.74, mid - 1, y0), I.OCHRE, 1.0, 0.9)
			b.fill(_rect(mid + 1, y0 - h * 0.74, x1 - 3, y0), I.OCHRE, 1.0, 0.9)
			continue
		var wy0 := y0 - h * 0.75
		var wy1 := y0 - h * 0.3
		b.tint_poly(_rect(x0, wy0, x1, wy1), I.OCHRE, 0.45, 1.8)
		for g in 3:
			var gx := lerpf(x0, x1, (g + 1) / 4.0)
			s.stroke(PackedVector2Array([Vector2(gx, wy0), Vector2(gx, wy1)]), 1.4, 0.9, 0.0, I.INK, 1, 0.0, 1.0, gx)
		s.stroke(PackedVector2Array([Vector2(x0, (wy0 + wy1) * 0.5), Vector2(x1, (wy0 + wy1) * 0.5)]), 1.4, 0.9, 0.0, I.INK, 1, 0.0, 1.0, wy0)


func _plaque(y: float, w: float, s: InkBatch, b: InkBatch) -> void:
	b.tint_poly(_rect(-w * 0.5, y - 16, w * 0.5, y + 16), I.INK, 0.95, 3.0)
	s.stroke(PackedVector2Array([Vector2(-w * 0.5 + 4, y - 12), Vector2(w * 0.5 - 4, y - 12)]), 2.0, 1.0, 0.0, I.OCHRE, 1, 0.0, 1.0, y, 1.0)


func _lantern(p: Vector2, s: InkBatch, b: InkBatch) -> void:
	var sw := sin(t * 2.0 + p.x) * 2.0
	s.stroke(PackedVector2Array([p, p + Vector2(sw, 14)]), 1.5, 1.0, 0.0, I.INK, 1, 0.0, 1.0, p.x, 1.0)
	b.toon_blob(p + Vector2(sw, 26), 10, 12, I.RED, p.x, 0.02, 2.2, 1.0, 16)
	b.fill(InkBatch.blob_rim(p + Vector2(sw - 3, 22), 3, 4, 1.0, 0.0, 8), I.WHITE, 1.0, 0.5)
	s.stroke(PackedVector2Array([p + Vector2(sw, 38), p + Vector2(sw, 48)]), 2.0, 1.0, 0.0, I.OCHRE, 1, 0.0, 1.0, p.x + 1.0, 1.0)


## y of the signboard plaque (town.gd places the name label there)
var plaque_y := -100.0


func _paint() -> void:
	var w := width
	# stone platform + steps
	wash.fill(InkBatch.blob_rim(Vector2(0, 6), w * 0.62, 18, 3.0, 0.03, 24), I.INDIGO, 1.0, 0.3)
	wash.tint_poly(_rect(-w * 0.52, -16, w * 0.52, 4), I.INDIGO, 0.3, 2.4)
	wash.tint_poly(_rect(-w * 0.16, -6, w * 0.16, 10), I.INDIGO, 0.2, 2.0)
	match kind:
		"treasure_pavilion":
			_storey(-16, w, 120, 5, wash, strokes, true)
			_roof(-136, w * 1.02, 44, I.INDIGO, wash2, strokes2)
			_storey(-170, w * 0.78, 90, 4, wash2, strokes2, false)
			_roof(-260, w * 0.86, 52, I.INDIGO, wash3, strokes3)
			# golden finial
			wash3.toon_blob(Vector2(0, -322), 10, 10, I.OCHRE, 2.0, 0.02, 2.2)
			_plaque(-108, 190, strokes2, wash2)
			plaque_y = -108
		"pill_tower":
			_storey(-16, w, 110, 4, wash, strokes, true)
			_roof(-126, w * 1.05, 40, I.CELADON, wash2, strokes2)
			_storey(-156, w * 0.72, 80, 3, wash2, strokes2, false)
			_roof(-236, w * 0.8, 36, I.CELADON, wash3, strokes3)
			_storey(-262, w * 0.48, 60, 2, wash3, strokes3, false)
			_roof(-322, w * 0.58, 34, I.CELADON, wash3, strokes3)
			wash3.toon_blob(Vector2(0, -360), 8, 8, I.RED, 4.0, 0.02, 2.0)
			_plaque(-98, 160, strokes2, wash2)
			plaque_y = -98
			# alchemy cauldron (丹炉) in front with rising smoke
			var cx := w * 0.62
			wash2.tint_blob(Vector2(cx, -34), 30, 26, I.OCHRE, 0.75, 5.0, 0.03, 2.8)
			for lg in [-1.0, 1.0]:
				strokes2.stroke(PackedVector2Array([Vector2(cx + lg * 18, -14), Vector2(cx + lg * 22, 4)]), 5.0, 1.0, 0.0, I.INK, 1, 0.1, 0.95, lg, 1.0)
			strokes2.stroke(PackedVector2Array([Vector2(cx - 32, -58), Vector2(cx + 32, -58)]), 6.0, 1.0, 0.0, I.INK, 1, 0.05, 0.95, 9.0, 1.0)
			wash2.fill(InkBatch.blob_rim(Vector2(cx, -34), 9, 7, 1.0, 0.0, 12), I.RED, 1.0, 0.9)
			for k in 3:
				var ph := fposmod(t * 0.35 + k / 3.0, 1.0)
				var sp := Vector2(cx + sin(ph * 6.0 + k) * 10.0, -64 - ph * 110.0)
				wash3.toon_blob(sp, 10 + ph * 14, 8 + ph * 10, I.WHITE, k * 7.0, 0.15, 1.8 * (1.0 - ph), 1.0, 14)
		"inn":
			_storey(-16, w, 110, 4, wash, strokes, true)
			_roof(-126, w * 1.05, 46, I.INDIGO, wash2, strokes2)
			_plaque(-100, 120, strokes2, wash2)
			plaque_y = -100
			for lx in [-w * 0.42, w * 0.42]:
				_lantern(Vector2(lx, -126), strokes3, wash3)
			# wine flag (酒旗) on a pole
			var px := -w * 0.62
			strokes2.stroke(PackedVector2Array([Vector2(px, 0), Vector2(px, -200)]), 5.0, 1.0, 0.0, I.OCHRE, 1, 0.02, 0.98, 2.0, 1.0)
			var fl := PackedVector2Array()
			for k in 6:
				fl.push_back(Vector2(px + 4 + k * 9, -196 + sin(t * 3.0 + k * 0.8) * 3.0 * k / 5.0))
			for k in 6:
				fl.push_back(Vector2(px + 4 + (5 - k) * 9, -136 + sin(t * 3.0 + (5 - k) * 0.8) * 3.0 * (5 - k) / 5.0))
			wash3.tint_poly(fl, I.WHITE, 0.0, 2.2)
			wash3.fill(InkBatch.blob_rim(Vector2(px + 26, -166), 12, 12, 1.0, 0.0, 16), I.RED, 1.0, 0.9)
		"herb_shop":
			_storey(-16, w, 90, 3, wash, strokes, true)
			# thatched roof
			var th := PackedVector2Array([Vector2(-w * 0.62, -100), Vector2(-w * 0.2, -170), Vector2(w * 0.2, -170), Vector2(w * 0.62, -100), Vector2(w * 0.5, -92), Vector2(-w * 0.5, -92)])
			wash2.tint_poly(th, I.OCHRE, 0.85, 3.0)
			for k in 14:
				var x := lerpf(-w * 0.5, w * 0.5, k / 13.0)
				strokes2.stroke(PackedVector2Array([Vector2(x * 0.4, -166), Vector2(x, -96)]), 1.8, 0.7, 0.0, I.INK, 1, 0.1, 0.8, k)
			_plaque(-80, 120, strokes2, wash2)
			plaque_y = -80
			# herb baskets
			for k in 2:
				var bx := w * (0.55 + k * 0.16)
				wash2.tint_poly(PackedVector2Array([Vector2(bx - 16, -26), Vector2(bx + 16, -26), Vector2(bx + 12, 0), Vector2(bx - 12, 0)]), I.OCHRE, 0.6, 2.0)
				for j in 4:
					strokes2.toon_stroke(PackedVector2Array([Vector2(bx - 8 + j * 5, -26), Vector2(bx - 10 + j * 7, -40)]), 3.0, I.CELADON, 1.0, j + k * 5.0, 0.5)
