## Persistent ink on the ground: faint ground strokes plus blots left by combat.
class_name InkDecals
extends InkNode

var blots: Array = []   # [pos, r, dark, hue, seed, grow(0..1)]
var ground: Array = []
const MAX_BLOTS := 140


func _setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for i in 26:
		var p := Vector2(rng.randf_range(-1150, 1150), rng.randf_range(120, 580))
		ground.append([p, rng.randf_range(80, 260), rng.randf_range(10, 26), rng.randf_range(0.08, 0.18)])


func add_blot(pos: Vector2, r: float, dark: float = 0.9, hue: float = 0.0) -> void:
	blots.append([pos, r, dark, hue, randf() * 100.0, 0.0])
	if blots.size() > MAX_BLOTS:
		blots.pop_front()
	animated = true


func _update(delta: float) -> void:
	if not animated:
		return
	var growing := false
	for b in blots:
		if b[5] < 1.0:
			b[5] = minf(1.0, b[5] + delta * 2.5)
			growing = true
	if not growing:
		animated = false
		repaint()


func _paint() -> void:
	if cartoon:
		_paint_toon()
		return
	for g in ground:
		var p: Vector2 = g[0]
		strokes.stroke(PackedVector2Array([p, p + Vector2(g[1] * 0.5, -2), p + Vector2(g[1], 1)]), g[2], g[3], 0.85, 0, 1, 0.1, 0.6)
	for b in blots:
		var grow: float = 1.0 - pow(1.0 - b[5], 3.0)
		var r: float = b[1] * (0.4 + 0.6 * grow)
		var p: Vector2 = b[0]
		var sd: float = b[4]
		# ink spreading into paper: pale outer halo, dark wet rim, lighter centre
		wash.blob(p, r * 1.35, r * 0.6, b[2] * 0.35, 0.35, 0.0, sd + 3.0, 0.3, b[3])
		if r < 9.0:
			wash.blob(p, r, r * 0.55, b[2], 0.8, 0.35, sd, 0.3, b[3], 12)
			continue
		wash.blob(p, r, r * 0.45, b[2], 0.45, 0.85, sd, 0.25, b[3])
		if r > 10:
			for k in 4:
				var a := sd * 1.7 + k * 1.9
				var q := p + Vector2(cos(a) * r * 1.5, sin(a) * r * 0.6)
				wash.blob(q, r * 0.12, r * 0.08, b[2], 0.9, 0.9, sd + k, 0.3, b[3], 10)


func _paint_toon() -> void:
	for g in ground:
		var p: Vector2 = g[0]
		var hue := InkBatch.CELADON if int(p.x) % 2 == 0 else InkBatch.OCHRE
		strokes.stroke(PackedVector2Array([p, p + Vector2(g[1] * 0.5, -2), p + Vector2(g[1], 1)]), g[2] * 1.1, 1.0, 0.0, hue, 0.14, 0.2, 0.6, 5.0, 0.5)
	for b in blots:
		var grow: float = 1.0 - pow(1.0 - b[5], 3.0)
		var r: float = b[1] * (0.3 + 0.7 * grow)
		var p: Vector2 = b[0]
		var sd: float = b[4]
		var a := 0.32 if b[3] < 0.5 else 0.5
		wash.fill(InkBatch.blob_rim(p, r, r * 0.5, sd, 0.22, 22), b[3], 1.0, a)
		if r > 10:
			for k in 5:
				var ang := sd * 1.7 + k * 1.3
				var q := p + Vector2(cos(ang) * r * 1.35, sin(ang) * r * 0.62)
				wash.fill(InkBatch.blob_rim(q, r * 0.1, r * 0.06, sd + k, 0.0, 10), b[3], 1.0, a)
