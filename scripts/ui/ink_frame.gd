## A painted paper panel: paper fill, brush border, corner cloud curls, optional title plaque.
class_name InkFrame
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")

var size := Vector2(400, 300)
var plaque := 0.0     # width of the red title plaque (0 = none)
var dim := false      # paint a translucent ink veil over the whole screen first


func _paint() -> void:
	var w := size.x
	var h := size.y
	if dim:
		wash.fill(PackedVector2Array([Vector2(-2000, -2000), Vector2(4000, -2000), Vector2(4000, 4000), Vector2(-2000, 4000)]), I.INK, 1.0, 0.35)
	var rect := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	wash.fill(PackedVector2Array([Vector2(8, 10), Vector2(w + 8, 10), Vector2(w + 8, h + 10), Vector2(8, h + 10)]), I.INK, 1.0, 0.25)
	wash.fill(rect, I.WHITE, 1.0)
	wash.fill(rect, I.OCHRE, 1.0, 0.08)
	# brush border, each side a separate stroke that overshoots a little
	var sides := [[Vector2(-6, 0), Vector2(w + 6, 0)], [Vector2(w, -6), Vector2(w, h + 6)],
		[Vector2(w + 6, h), Vector2(-6, h)], [Vector2(0, h + 6), Vector2(0, -6)]]
	var k := 0
	for sd in sides:
		strokes.stroke(PackedVector2Array([sd[0], (sd[0] as Vector2).lerp(sd[1], 0.5) + Vector2(0.5, 0.5), sd[1]]), 4.5, 0.95, 0.25, I.INK, 1.0, 0.05, 0.9, 10.0 + k * 31.0, 0.8)
		k += 1
	# inner thin line
	var m := 10.0
	var cs := [Vector2(m, m), Vector2(w - m, m), Vector2(w - m, h - m), Vector2(m, h - m)]
	for i in 4:
		strokes.stroke(PackedVector2Array([cs[i], cs[(i + 1) % 4]]), 1.4, 0.5, 0.0, I.INK, 1.0, 0.0, 1.0, 3.0 + i, 1.0)
	# corner curls
	for c in [Vector2(m, m), Vector2(w - m, m), Vector2(w - m, h - m), Vector2(m, h - m)]:
		var dir := Vector2(signf(w * 0.5 - c.x), signf(h * 0.5 - c.y))
		var curl := PackedVector2Array()
		for i in 10:
			var a := i * 0.6
			curl.push_back(c + dir * 14.0 + Vector2(cos(a), sin(a)) * (9.0 - i * 0.8))
		strokes.stroke(curl, 2.2, 0.85, 0.0, I.RED, 1.0, 0.1, 0.8, 7.0, 1.0)
	if plaque > 0.0:
		var px := (w - plaque) * 0.5
		var pr := PackedVector2Array([Vector2(px, -22), Vector2(px + plaque, -22), Vector2(px + plaque, 22), Vector2(px, 22)])
		wash.tint_poly(pr, I.RED, 1.0, 3.0)
