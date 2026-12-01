## Procedurally painted item icon, centred on the node (about 40 px).
class_name ItemIcon
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")

var icon := "pill_red"


func set_icon(id: String) -> void:
	icon = id
	repaint()


func _paint() -> void:
	match icon:
		"pill_red", "pill_indigo", "pill_gold", "pill_white":
			var hue: float = {"pill_red": I.RED, "pill_indigo": I.INDIGO, "pill_gold": I.OCHRE, "pill_white": I.WHITE}[icon]
			wash.fill(InkBatch.blob_rim(Vector2(2, 14), 14, 4, 1.0, 0.0, 16), I.INK, 1.0, 0.2)
			wash.toon_blob(Vector2.ZERO, 13, 13, hue, 1.0, 0.02, 2.4, 1.0, 24)
			wash.fill(InkBatch.blob_rim(Vector2(-4, -5), 4.5, 3, 1.0, 0.0, 12), I.WHITE, 1.0, 0.85)
			strokes.stroke(InkBatch.arc(Vector2.ZERO, 9.0, 0.3, 1.6, 8), 1.6, 0.6, 0.0, I.INK, 1, 0.1, 0.9, 1.0, 1.0)
		"pill_break":
			wash.fill(InkBatch.blob_rim(Vector2(2, 15), 15, 4, 1.0, 0.0, 16), I.INK, 1.0, 0.2)
			wash.toon_blob(Vector2.ZERO, 14, 14, I.RED, 1.0, 0.02, 2.4, 1.0, 24)
			# golden cloud band + glow ring
			strokes.stroke(InkBatch.arc(Vector2.ZERO, 8.0, -0.4, PI + 0.4, 10), 3.0, 1.0, 0.0, I.OCHRE, 1, 0.1, 0.9, 2.0, 1.0)
			strokes.stroke(InkBatch.arc(Vector2.ZERO, 19.0, 0.0, TAU, 24), 1.6, 1.0, 0.0, I.OCHRE, 0.8, 0.0, 1.0, 3.0, 1.0)
			wash.fill(InkBatch.blob_rim(Vector2(-5, -6), 4, 3, 1.0, 0.0, 10), I.WHITE, 1.0, 0.85)
		"hide":
			var hd := PackedVector2Array([Vector2(-16, -10), Vector2(-6, -15), Vector2(8, -13), Vector2(16, -4), Vector2(12, 12), Vector2(-2, 15), Vector2(-15, 9)])
			wash.tint_poly(hd, I.OCHRE, 0.75, 2.2)
			for k in 3:
				strokes.stroke(PackedVector2Array([Vector2(-8 + k * 7, -6), Vector2(-5 + k * 7, 6)]), 2.0, 0.8, 0.0, I.INK, 1, 0.1, 0.8, k, 1.0)
		"bone":
			strokes.toon_stroke(PackedVector2Array([Vector2(-12, 10), Vector2(12, -10)]), 6.0, I.WHITE, 2.0, 1.0, 0.99, 1.0)
			for e in [Vector2(-12, 10), Vector2(12, -10)]:
				wash.toon_blob(e + Vector2(-3, -3), 4.5, 4.5, I.WHITE, 1.0, 0.0, 1.8, 1.0, 12)
				wash.toon_blob(e + Vector2(3, 3), 4.5, 4.5, I.WHITE, 2.0, 0.0, 1.8, 1.0, 12)
		"horn":
			var hn := PackedVector2Array([Vector2(-10, 16), Vector2(6, 16), Vector2(8, 2), Vector2(4, -10), Vector2(-4, -18), Vector2(-2, -6), Vector2(-8, 4)])
			wash.tint_poly(hn, I.RED, 0.75, 2.4)
			for k in 3:
				strokes.stroke(PackedVector2Array([Vector2(-7, 10 - k * 7), Vector2(5, 8 - k * 7)]), 1.8, 0.9, 0.0, I.INK, 1, 0.1, 0.8, k, 1.0)
		"core", "core_red":
			var red := icon == "core_red"
			wash.toon_blob(Vector2.ZERO, 14, 14, I.INK, 2.0, 0.1, 2.0, 1.0, 24)
			var sw := PackedVector2Array()
			for i in 14:
				var a := i * 0.55
				sw.push_back(Vector2(cos(a), sin(a)) * (2.0 + i * 0.7))
			strokes.stroke(sw, 2.5, 1.0, 0.0, I.RED if red else I.INDIGO, 1, 0.1, 0.8, 3.0, 1.0)
			wash.fill(InkBatch.blob_rim(Vector2(-5, -6), 3.5, 2.2, 1.0, 0.0, 10), I.WHITE, 1.0, 0.8)
		"herb":
			strokes.stroke(PackedVector2Array([Vector2(0, 16), Vector2(1, 0), Vector2(-2, -12)]), 2.5, 1.0, 0.0, I.INK, 1, 0.1, 0.9, 1.0, 1.0)
			for k in 3:
				var b := Vector2(0, 8 - k * 9)
				var d := -1.0 if k % 2 == 0 else 1.0
				strokes.toon_stroke(PackedVector2Array([b, b + Vector2(d * 8, -6), b + Vector2(d * 15, -4)]), 6.0, I.CELADON, 1.4, 5.0 + k, 0.6, 0.5)
		"book":
			var r := PackedVector2Array([Vector2(-13, -17), Vector2(13, -17), Vector2(13, 17), Vector2(-13, 17)])
			wash.tint_poly(r, I.INDIGO, 0.85, 2.4)
			wash.fill(PackedVector2Array([Vector2(-4, -12), Vector2(5, -12), Vector2(5, 8), Vector2(-4, 8)]), I.WHITE)
			strokes.stroke(PackedVector2Array([Vector2(-2, -8), Vector2(3, -8)]), 1.4, 1.0, 0.0, I.INK, 1, 0.1, 0.9, 1.0, 1.0)
			strokes.stroke(PackedVector2Array([Vector2(-2, -3), Vector2(3, -3)]), 1.4, 1.0, 0.0, I.INK, 1, 0.1, 0.9, 2.0, 1.0)
			strokes.stroke(PackedVector2Array([Vector2(-9, -17), Vector2(-9, 17)]), 2.0, 1.0, 0.0, I.RED, 1, 0.0, 1.0, 3.0, 1.0)
		"stone":
			var cr := PackedVector2Array([Vector2(0, -16), Vector2(10, -4), Vector2(6, 14), Vector2(-6, 14), Vector2(-10, -4)])
			wash.tint_poly(cr, I.INDIGO, 0.7, 2.2)
			wash.fill(PackedVector2Array([Vector2(0, -12), Vector2(5, -4), Vector2(0, 0), Vector2(-5, -4)]), I.WHITE, 1.0, 0.7)
