## HUD painted in ink: life as a cinnabar stroke, qi as a black stroke, a seal stamp.
class_name InkHud
extends InkNode

var game: Node
var shown_hp := 1.0
var shown_qi := 1.0


func _setup() -> void:
	animated = true


func _update(delta: float) -> void:
	var p: Player = game.player
	shown_hp = lerpf(shown_hp, p.hp / p.max_hp, 1.0 - exp(-8.0 * delta))
	shown_qi = lerpf(shown_qi, p.qi / p.max_qi, 1.0 - exp(-8.0 * delta))


func _bar(y: float, frac: float, w: float, hue: float, seed: float) -> void:
	var x0 := 70.0
	var L := 300.0
	strokes.stroke(PackedVector2Array([Vector2(x0, y), Vector2(x0 + L * 0.5, y - 1.5), Vector2(x0 + L, y)]), w + 4.0, 0.16, 0.55, 0, 1, 0.05, 0.85, seed + 100.0, 0.8)
	if frac > 0.01:
		var e := x0 + L * frac
		strokes.stroke(PackedVector2Array([Vector2(x0, y), Vector2(lerpf(x0, e, 0.5), y - 1.5), Vector2(e, y)]), w, 0.95, 0.3, hue, 1, 0.04, 0.8, seed, 0.9)


func _paint() -> void:
	_bar(40.0, shown_hp, 15.0, 1.0, 11.0)
	_bar(70.0, shown_qi, 10.0, 0.0, 37.0)
	var need: int = GS.exp_needed()
	var frac := 1.0 if need <= 0 else clampf(float(GS.exp_pts) / need, 0.0, 1.0)
	_bar(92.0, frac, 6.0, InkBatch.OCHRE, 53.0)
	# seal stamp (朱文 style: cinnabar lines) in the bottom-right corner
	var c := Vector2(1210, 650)
	var h := 30.0
	var sq := PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h), c + Vector2(-h, -h)])
	for i in 4:
		strokes.stroke(PackedVector2Array([sq[i], sq[i + 1]]), 5.0, 0.95, 0.35, 1.0, 1, 0.05, 0.9, 300.0 + i * 31.0, 1.0)
	var glyph := [
		[Vector2(-18, -16), Vector2(-2, -16)], [Vector2(-10, -22), Vector2(-10, 20)], [Vector2(-20, 2), Vector2(-2, 0)],
		[Vector2(6, -20), Vector2(6, 18)], [Vector2(6, -12), Vector2(20, -14)], [Vector2(14, -14), Vector2(16, 20)],
		[Vector2(6, 4), Vector2(20, 4)], [Vector2(-18, 18), Vector2(-4, 12)],
	]
	var k := 0
	for g in glyph:
		strokes.stroke(PackedVector2Array([c + g[0], c + g[1]]), 3.6, 0.95, 0.3, 1.0, 1, 0.1, 0.85, 500.0 + k * 19.0, 0.9)
		k += 1
