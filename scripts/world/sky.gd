## Red sun and a few birds drifting across the sky.
class_name InkSky
extends InkNode

var birds: Array = []
var t := 0.0


func _setup() -> void:
	animated = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 5:
		birds.append([rng.randf_range(-500, 300), rng.randf_range(-110, -40), rng.randf_range(18, 32), rng.randf() * TAU, rng.randf_range(0.7, 1.2)])


func _update(delta: float) -> void:
	t += delta
	for b in birds:
		b[0] += b[2] * delta
		if b[0] > 900:
			b[0] = -900


func _paint() -> void:
	if cartoon:
		_paint_toon()
		return
	# sun: soft cinnabar disc with a slightly darker rim
	wash.blob(Vector2(330, -85), 34, 34, 0.55, 0.55, 0.75, 3.0, 0.03, 1.0, 40)
	for b in birds:
		var p := Vector2(b[0], b[1] + sin(t * 0.8 + b[3]) * 4.0)
		var flap := sin(t * 6.0 * b[4] + b[3]) * 3.0
		var s: float = 5.0 * b[4]
		strokes.stroke(PackedVector2Array([p + Vector2(-s, -1 + flap), p + Vector2(-s * 0.4, -2 + flap * 0.3), p]), 1.8, 0.8, 0.1, 0, 1, 0.05, 0.9)
		strokes.stroke(PackedVector2Array([p, p + Vector2(s * 0.5, -2 + flap * 0.3), p + Vector2(s * 1.1, -1 + flap)]), 1.8, 0.8, 0.1, 0, 1, 0.1, 0.6)


var clouds := [[-420.0, -95.0, 1.0], [80.0, -60.0, 0.75], [620.0, -100.0, 1.2]]


func _paint_toon() -> void:
	wash.toon_blob(Vector2(330, -85), 30, 30, InkBatch.RED, 3.0, 0.0, 2.5, 1.0, 40)
	wash.fill(InkBatch.blob_rim(Vector2(320, -95), 9, 6, 1.0, 0.0, 16), InkBatch.WHITE, 1.0, 0.45)
	for cl in clouds:
		var c := Vector2(cl[0] + fposmod(t * 6.0, 1.0) * 0.0 + sin(t * 0.2 + cl[1]) * 20.0, cl[1])
		var s: float = cl[2]
		var lobes := [[Vector2(-30, 4), 16.0], [Vector2(-8, -6), 22.0], [Vector2(18, -2), 18.0], [Vector2(38, 6), 12.0]]
		for lb in lobes:
			wash2.fill(InkBatch.blob_rim(c + lb[0] * s, (lb[1] + 2.5) * s, (lb[1] * 0.7 + 2.5) * s, 1.0, 0.0, 20), InkBatch.INK, 0.85)
		for lb in lobes:
			wash2.fill(InkBatch.blob_rim(c + lb[0] * s, lb[1] * s, lb[1] * 0.7 * s, 1.0, 0.0, 20), InkBatch.WHITE)
		# 祥云 curl
		var curl := PackedVector2Array()
		for k in 12:
			var a := k * 0.55
			curl.push_back(c + Vector2(-30, 6) * s + Vector2(cos(a), sin(a)) * (10.0 - k * 0.7) * s)
		strokes2.stroke(curl, 2.5, 0.85, 0.0, InkBatch.INK, 1.0, 0.1, 0.8, 9.0, 1.0)
		strokes2.stroke(PackedVector2Array([c + Vector2(-46, 14) * s, c + Vector2(0, 14) * s, c + Vector2(50, 12) * s]), 2.5, 0.85, 0.0, InkBatch.INK, 1.0, 0.1, 0.7, 12.0, 0.6)
	for b in birds:
		var p := Vector2(b[0], b[1] + sin(t * 0.8 + b[3]) * 4.0)
		var flap := sin(t * 6.0 * b[4] + b[3]) * 3.0
		var sz: float = 6.0 * b[4]
		strokes.stroke(PackedVector2Array([p + Vector2(-sz, -1 + flap), p + Vector2(-sz * 0.4, -3 + flap * 0.3), p, p + Vector2(sz * 0.5, -3 + flap * 0.3), p + Vector2(sz * 1.1, -1 + flap)]), 2.2, 0.9, 0.0, 0, 1, 0.1, 0.9, 1.0, 0.6)
