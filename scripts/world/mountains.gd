## One parallax layer of mountains: wash fading into mist, broken ridge line, texture strokes (皴).
class_name InkMountains
extends InkNode

var seed_i := 1
var base_y := 40.0
var h_min := 60.0
var h_max := 150.0
var dark := 0.3
var fade := 140.0
var ridge_strokes := true
var cun := false
var span := 1500.0
var peaks: Array = []


func _setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var x := -span
	while x < span:
		peaks.append([x + rng.randf_range(-60, 60), rng.randf_range(h_min, h_max), rng.randf_range(90, 220)])
		x += rng.randf_range(160, 340)


func height_at(x: float) -> float:
	var h := 0.0
	for pk in peaks:
		var d: float = absf((x - pk[0]) / pk[2])
		h = maxf(h, pk[1] * exp(-pow(d, 2.0 if cartoon else 1.25)))
	h += 5.0 * sin(x * 0.031 + seed_i) + 3.0 * sin(x * 0.087 + seed_i * 2.0)
	return h


func _paint() -> void:
	if cartoon:
		_paint_toon()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i * 77
	var ridge := PackedVector2Array()
	var bottom := PackedVector2Array()
	var x := -span
	while x <= span:
		var h := height_at(x)
		ridge.push_back(Vector2(x, base_y - h))
		bottom.push_back(Vector2(x, base_y - h + fade + h * 0.5))
		x += 10.0
	var off := Vector2(seed_i * 37.0, seed_i * 11.0)
	wash.wash_strip(ridge, bottom, Color(dark, 0, 0, 0.9), Color(dark, 0, 0, 0.0), off)
	# a second, tighter darker band under the ridge gives the wet-into-wet ridge shading
	var bottom2 := PackedVector2Array()
	for i in ridge.size():
		bottom2.push_back(ridge[i] + Vector2(0, fade * 0.25))
	wash.wash_strip(ridge, bottom2, Color(dark, 0, 0, 0.5), Color(dark, 0, 0, 0.0), off + Vector2(91, 0))

	if ridge_strokes:
		var i := 0
		while i < ridge.size() - 4:
			var seg_len := rng.randi_range(12, 40)
			var seg := PackedVector2Array()
			for k in range(i, mini(i + seg_len, ridge.size())):
				seg.push_back(ridge[k] + Vector2(0, rng.randf_range(-0.6, 0.6)))
			strokes.stroke(seg, rng.randf_range(2.5, 5.0) * (0.6 + dark), minf(1.0, dark * 1.5), 0.22, 0.0, 0.9, 0.1, 0.8)
			i += seg_len + rng.randi_range(0, 4)
	if cun:
		for pk in peaks:
			var px: float = pk[0]
			for k in rng.randi_range(4, 8):
				var sx := px + rng.randf_range(-pk[2] * 0.7, pk[2] * 0.7)
				var top := Vector2(sx, base_y - height_at(sx) + rng.randf_range(4, 20))
				var dir := Vector2(signf(sx - px) * rng.randf_range(0.2, 0.7), 1.0).normalized()
				var l := rng.randf_range(25, 70)
				var pl := PackedVector2Array([top, top + dir * l * 0.5 + Vector2(rng.randf_range(-6, 6), 0), top + dir * l])
				strokes.stroke(pl, rng.randf_range(4, 9), dark * 0.9, 0.7, 0.0, 0.8, 0.1, 0.55)
			# moss dots on the peak
			for k in rng.randi_range(3, 6):
				var sx2 := px + rng.randf_range(-pk[2] * 0.4, pk[2] * 0.4)
				var c := Vector2(sx2, base_y - height_at(sx2) + rng.randf_range(-1, 3))
				wash.blob(c, rng.randf_range(2.5, 4.5), rng.randf_range(1.8, 3.0), 1.0, 0.9, 0.9, rng.randf() * 50.0, 0.25, 0.0, 10)


func _paint_toon() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i * 77
	var hue := InkBatch.CELADON if cun else InkBatch.INDIGO
	var d := clampf(dark * 2.0, 0.35, 0.95)
	var ridge := PackedVector2Array()
	var bottom := PackedVector2Array()
	var x := -span
	while x <= span:
		var h := height_at(x)
		ridge.push_back(Vector2(x, base_y - h))
		bottom.push_back(Vector2(x, base_y - h + fade + h * 0.6))
		x += 10.0
	var off := Vector2(seed_i * 37.0, seed_i * 11.0)
	wash.wash_strip(ridge, bottom, Color(d, 0, hue, 1.0), Color(d, 0, hue, 0.0), off)
	strokes.stroke(ridge, 2.0 + dark * 4.0, minf(1.0, dark * 1.6), 0.0, InkBatch.INK, 1.0, 0.02, 0.98, seed_i * 3.0, 1.0)
	for pk in peaks:
		var px: float = pk[0]
		var w: float = pk[2]
		# light catching the left slope
		var hl := PackedVector2Array()
		for k in 5:
			var sx := px - w * 0.55 + k * w * 0.11
			hl.push_back(Vector2(sx, base_y - height_at(sx) + 7.0))
		strokes.stroke(hl, 4.0, 1.0, 0.0, InkBatch.WHITE, 0.75, 0.2, 0.6, px)
		if cun:
			for k in rng.randi_range(2, 4):
				var sx2 := px + rng.randf_range(-w * 0.6, w * 0.6)
				var c := Vector2(sx2, base_y - height_at(sx2) - 4.0)
				strokes.toon_stroke(PackedVector2Array([c + Vector2(0, 6), c]), 2.0, InkBatch.OCHRE, 1.2)
				wash.toon_blob(c + Vector2(0, -7), 6.0, 8.0, InkBatch.CELADON, rng.randf() * 40.0, 0.1, 1.6)
