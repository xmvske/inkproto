## Combat-resource marks painted over the battlefield:
## 血印 cinnabar drops above marked beasts, 势 ink pips over the hero's head, 护体 a brushed ring at the hero's feet.
class_name StatusMarks
extends Node2D

const CINNABAR := Color(0.74, 0.11, 0.09)
const INK := Color(0.1, 0.1, 0.13)
const JADE := Color(0.24, 0.42, 0.40)

var game: Node
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _drop(c: Vector2, r: float, col: Color) -> void:
	# a falling ink drop: round belly with a pointed top
	var pts := PackedVector2Array()
	pts.push_back(c + Vector2(0, -r * 2.1))
	for i in 14:
		var a := -PI * 0.5 + 0.6 + i / 13.0 * (TAU - 1.2)
		pts.push_back(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)


func _draw() -> void:
	if game == null:
		return
	for e in game.enemies:
		if not is_instance_valid(e) or e.blood <= 0:
			continue
		var top: Vector2 = e.position + Vector2(0, -52.0 * e.size - 16.0)
		var fade: float = clampf(e.blood_t / 1.0, 0.25, 1.0)
		for i in e.blood:
			var x: float = (i - (e.blood - 1) * 0.5) * 15.0
			var bob := sin(t * 4.0 + i) * 1.5
			_drop(top + Vector2(x + 1.5, bob + 1.5), 5.2, Color(INK, 0.25 * fade))
			_drop(top + Vector2(x, bob), 5.0, Color(CINNABAR, 0.92 * fade))
	var p: Player = game.player
	if p == null:
		return
	# 护盾: a jade ring at the feet whose arc length shows how full the shield is
	if p.shield > 0.0:
		var c := p.position + Vector2(0, -4)
		var frac := clampf(p.shield / maxf(1.0, p.shield_cap()), 0.0, 1.0)
		var pts := PackedVector2Array()
		var a0 := -PI * 0.5 + t * 0.8
		for k in 41:
			var a := a0 + TAU * frac * k / 40.0
			pts.push_back(c + Vector2(cos(a) * 50.0, sin(a) * 20.0))
		draw_polyline(pts, Color(JADE, 0.9), 5.0, true)
		# faint full-circle guide
		var guide := PackedVector2Array()
		for k in 41:
			var a := TAU * k / 40.0
			guide.push_back(c + Vector2(cos(a) * 50.0, sin(a) * 20.0))
		draw_polyline(guide, Color(JADE, 0.2), 2.0, true)
	# 势: ink pips arched over the head, turning cinnabar as they build up
	if p.momentum > 0:
		var head := p.position + Vector2(0, -150)
		var n := p.momentum
		var full := n >= p.MOMENTUM_MAX
		for i in n:
			var a := PI + PI * (i + 0.5) / p.MOMENTUM_MAX
			var q := head + Vector2(cos(a) * 52.0, sin(a) * 22.0 + 22.0)
			var col := INK.lerp(CINNABAR, float(i) / p.MOMENTUM_MAX)
			var r := 4.4 + (0.8 * sin(t * 12.0 + i) if full else 0.0)
			draw_circle(q, r, Color(col, 0.9))
