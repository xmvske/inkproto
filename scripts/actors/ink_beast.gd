## Ink beast (墨兽): a wobbling wash body with a calligraphic spine, red eyes and dripping ink.
class_name InkBeast
extends InkNode

const I := preload("res://scripts/ink/ink_batch.gd")

var game: Node
var kind := "minion_b"
var is_boss := false
var look := "wolf"
var atk := 4.0
var exp_val := 3
var size := 1.0
var hp := 30.0
var max_hp := 30.0
var speed := 120.0
var vel := Vector2.ZERO
var state := "spawn"
var state_t := 0.0
var facing := 1.0
var gait := 0.0
var t := 0.0
var seed_f := 0.0
var lunge_dir := Vector2.RIGHT
var lunge_hit := false
var hurt_flash := 0.0
var attack_cd := 1.0
var radius := 18.0
var blood := 0          # 血印 stacks: +12% damage taken each
var blood_t := 0.0


func _setup() -> void:
	animated = true
	scale = Vector2(1.6, 1.6)
	seed_f = randf() * 50.0
	radius = 26.0 * size
	t = randf() * 10.0


func _set_state(s: String) -> void:
	state = s
	state_t = 0.0


func _update(delta: float) -> void:
	t += delta
	state_t += delta
	hurt_flash = maxf(0.0, hurt_flash - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	var pl: Node2D = game.player
	var to := pl.position - position
	var dist := to.length()
	var k := 1.0 - exp(-8.0 * delta)
	match state:
		"spawn":
			if state_t > 0.7:
				_set_state("chase")
		"chase":
			var dir := to.normalized()
			# approach with a slight circling offset so packs spread out
			dir = dir.rotated(sin(t * 0.7 + seed_f) * 0.5)
			vel = vel.lerp(dir * speed, k)
			if dist < 160.0 * (0.8 + size * 0.2) and attack_cd <= 0.0:
				_set_state("windup")
		"windup":
			vel = vel.lerp(Vector2.ZERO, k)
			lunge_dir = to.normalized()
			if state_t > 0.5:
				_set_state("lunge")
				lunge_hit = false
		"lunge":
			vel = lunge_dir * 540.0
			if not lunge_hit and dist < 40.0 + radius:
				lunge_hit = true
				game.on_enemy_hits_player(self)
			if state_t > 0.22:
				_set_state("recover")
				attack_cd = randf_range(1.0, 1.8)
		"recover":
			vel = vel.lerp(Vector2.ZERO, k)
			if state_t > 0.55:
				_set_state("chase")
		"hurt":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
			if state_t > 0.28:
				_set_state("chase")
	if state != "lunge" and absf(to.x) > 4.0:
		facing = signf(to.x)
	position = game.resolve_position(position + vel * delta, radius)
	if cartoon:
		var sq := sin(gait * 2.0) * 0.06 * clampf(vel.length() / speed, 0.0, 1.0)
		if state == "windup":
			sq = -0.14 * clampf(state_t / 0.5, 0.0, 1.0)
		elif state == "lunge":
			sq = 0.16
		elif state == "hurt":
			sq = 0.18 * exp(-state_t * 12.0)
		scale = Vector2(1.6 * (1.0 + sq), 1.6 * (1.0 - sq))
	gait += vel.length() * delta * 0.09


func hurt(kb: Vector2) -> void:
	hurt_flash = 0.18
	vel = kb
	_set_state("hurt")


func fp(x: float, y: float) -> Vector2:
	return Vector2(x * facing * size, y * size)


func fpa(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in arr:
		out.push_back(Vector2(v.x * facing * size, v.y * size))
	return out


func _paint() -> void:
	if cartoon:
		_paint_toon()
		return
	var grow := 1.0
	if state == "spawn":
		grow = clampf(state_t / 0.7, 0.05, 1.0)
		grow = 1.0 - pow(1.0 - grow, 2.0)
	var s := size
	var shake := Vector2.ZERO
	var dark := 0.78
	if state == "windup":
		shake = Vector2(randf_range(-1.5, 1.5), 0)
		dark = 0.8
	if hurt_flash > 0.0:
		shake = Vector2(randf_range(-3, 3), randf_range(-1, 1))
		dark = 0.35
	var moving := clampf(vel.length() / speed, 0.0, 1.0)
	var breathe := sin(t * 3.0) * 1.0

	wash.blob(Vector2(0, 1), 26 * s * grow, 6 * s * grow, 0.6, 0.45, 0.0, seed_f, 0.1)
	if grow < 1.0:
		# rising out of a pool of ink
		var g := grow
		wash.blob(Vector2(0, -14 * s * g), 22 * s * g, 12 * s * g, dark, 0.5 * g, 0.9 * g, seed_f + t * 2.0, 0.35)
		strokes.stroke(fpa([Vector2(-26 * g, -14 * g), Vector2(-6, -26 * g), Vector2(16 * g, -24 * g)]), 9 * s * g, 0.95, 0.4 + (1.0 - g) * 0.5, 0, g, 0.1, 0.7, seed_f)
		return

	var body_c := fp(0, -16 + breathe) + shake
	wash.blob(body_c, 24 * s, 12 * s, dark, 0.6, 0.95, seed_f + t * 1.6, 0.22)

	# legs
	for i in 4:
		var hx: float = [-16.0, -10.0, 10.0, 16.0][i]
		var ph := gait + float(i) * PI * 0.5 + (PI if i % 2 == 0 else 0.0)
		var hip := Vector2(hx, -10)
		var foot := Vector2(hx + sin(ph) * 7.0 * moving, -minf(0.0, cos(ph)) * -3.0 * moving)
		strokes.stroke(fpa([hip, hip.lerp(foot, 0.5) + Vector2(2, 0), foot]), 4.2 * s, 0.9, 0.35, 0, 1, 0.1, 0.8, seed_f + i * 7.0)

	# tail with dry wisps
	var tw := sin(t * 4.0 + seed_f) * 4.0
	strokes.stroke(fpa([Vector2(-24, -15 + breathe), Vector2(-34, -22 + tw), Vector2(-42, -32 + tw * 0.5), Vector2(-37, -40)]), 6.0 * s, 0.9, 0.55, 0, 1, 0.1, 0.6, seed_f + 3.0)
	strokes.stroke(fpa([Vector2(-34, -22 + tw), Vector2(-44, -24 + tw), Vector2(-50, -20 + tw * 1.3)]), 3.0 * s, 0.7, 0.75, 0, 1, 0.1, 0.5, seed_f + 5.0)

	# calligraphic spine — the defining stroke
	strokes.stroke(fpa([Vector2(-26, -14 + breathe), Vector2(-10, -27 + breathe), Vector2(8, -27 + breathe), Vector2(20, -22 + breathe)]) , 12.0 * s, 1.0, 0.35, 0, 1, 0.08, 0.75, seed_f + 11.0, 0.8)
	strokes.stroke(fpa([Vector2(-18, -7), Vector2(0, -6), Vector2(14, -8)]), 4.0 * s, 0.5, 0.65, 0, 1, 0.1, 0.7, seed_f + 13.0)

	# head, jaw, red eye
	var hc := fp(25, -18 + breathe) + shake
	wash.blob(hc, 8.5 * s, 6.5 * s, 0.95, 0.9, 0.95, seed_f + 2.0, 0.15, 0.0, 16)
	var jaw_open := 0.0
	if state == "windup" or state == "lunge":
		jaw_open = 4.0
	strokes.stroke(PackedVector2Array([hc + fp(-2, 3), hc + fp(6, 4 + jaw_open), hc + fp(11, 2 + jaw_open * 0.6)]), 2.5 * s, 1.0, 0.2, 0, 1, 0.1, 0.6, seed_f + 17.0)
	for e in 2:
		var ep := hc + fp(4 - e * 5, -2 - e)
		var er := (1.6 if state != "windup" else 2.8) * s
		wash.blob(ep, er, er * 0.8, 1.0, 1.0, 1.0, seed_f + e, 0.1, 1.0, 10)
	# ears / horns
	strokes.stroke(PackedVector2Array([hc + fp(-4, -5), hc + fp(-7, -13), hc + fp(-3, -16)]), 3.2 * s, 0.95, 0.3, 0, 1, 0.1, 0.5, seed_f + 19.0)

	# ink drips
	for i in 2:
		var ph := fposmod(t * 0.9 + i * 0.5 + seed_f, 1.0)
		var dp := fp(-6 + i * 12, -6 + ph * 7)
		wash.blob(dp, 1.6 * s * (1.0 - ph * 0.6), 2.4 * s * (1.0 - ph * 0.5), 0.95, 0.9, 0.9, seed_f + i, 0.1, 0.0, 8)

	# windup telegraph: a faint cinnabar arc on the ground toward the player
	if state == "windup":
		var la := lunge_dir.angle()
		var pr := state_t / 0.5
		strokes.stroke(InkBatch.arc(Vector2.ZERO, 70.0 + 30.0 * pr, la - 0.35, la + 0.35, 8, 0.6), 4.0, 0.5 * pr, 0.6, 1.0, 1, 0.1, 0.7, seed_f + 23.0)
	if grow >= 1.0:
		_hp_bar(false)


# --- cartoon: round ink-blob beast -------------------------------------------

func _paint_toon() -> void:
	var grow := 1.0
	if state == "spawn":
		grow = 1.0 - pow(1.0 - clampf(state_t / 0.7, 0.05, 1.0), 2.0)
	var s := size * grow
	var shake := Vector2.ZERO
	if state == "windup":
		shake = Vector2(randf_range(-1.2, 1.2), 0)
	var white := hurt_flash > 0.08
	var moving := clampf(vel.length() / speed, 0.0, 1.0)
	var breathe := sin(t * 3.0) * 0.8
	var body_hue := I.WHITE if white else I.INK
	if look == "elite" and grow >= 1.0:
		# menacing aura ring on the ground
		strokes.stroke(InkBatch.arc(Vector2(0, 2), 30 * s + sin(t * 4.0) * 2.0, 0.0, TAU, 28, 0.3), 3.0, 0.8, 0.0, I.RED, 0.8, 0.0, 1.0, seed_f, 1.0)

	wash.fill(InkBatch.blob_rim(Vector2(0, 1), 22 * s, 5 * s, seed_f, 0.05, 18), I.INDIGO, 1.0, 0.4)
	# stubby legs
	for i in 4:
		var hx: float = [-13.0, -7.0, 7.0, 13.0][i]
		var ph := gait + float(i) * PI * 0.5 + (PI if i % 2 == 0 else 0.0)
		var hip := Vector2(hx, -8) * s
		var foot := Vector2(hx + sin(ph) * 5.0 * moving, -maxf(0.0, cos(ph)) * 3.0 * moving) * s
		strokes.stroke(fpa_raw([hip, foot]), 5.5 * s, 1.0, 0.0, I.INK, 1, 0.1, 0.95, seed_f + i, 1.0)
	# curly tail
	var tw := sin(t * 5.0 + seed_f) * 3.0
	var tail := PackedVector2Array()
	for k in 10:
		var a := k * 0.6
		tail.push_back(Vector2(-20 - k * 1.8, -14 - k * 1.2 + tw * k / 9.0) * s + Vector2(cos(a), sin(a)) * k * 0.4 * s)
	strokes.stroke(fpa_raw(tail), 6.0 * s, 1.0, 0.0, I.INK, 1, 0.1, 0.7, seed_f + 5.0, 1.0)

	# body: ink outline + body colour, belly tint, glossy highlight
	var bc := Vector2(0, -15 + breathe) * s + shake
	var rim := InkBatch.blob_rim(Vector2.ZERO, 22 * s, 13 * s, seed_f + t * 1.2, 0.07, 26)
	var body := PackedVector2Array()
	for q in rim:
		body.push_back(bc + q)
	if white:
		wash2.tint_poly(body, I.WHITE, 0.0, 2.5)
	elif look == "stone":
		wash2.tint_poly(body, I.INDIGO, 0.75, 2.8)
		for k in 3:
			var cp := bc + Vector2(-10 + k * 9, -6 + (k % 2) * 6) * s
			strokes2.stroke(PackedVector2Array([cp, cp + Vector2(3, 4) * s, cp + Vector2(1, 8) * s]), 1.8, 1.0, 0.0, I.INK, 1, 0.1, 0.8, seed_f + 40.0 + k, 1.0)
	else:
		wash2.fill(body, I.INK, 1.0)
	if look == "elite" and not white:
		for k in 3:
			var sp := bc + Vector2(-10 + k * 8, -11) * s
			strokes2.stroke(PackedVector2Array([fpa_raw([sp - bc])[0] + bc, fpa_raw([sp - bc + Vector2(3, 7) * s])[0] + bc]), 3.0 * size, 1.0, 0.0, I.RED, 1, 0.1, 0.7, seed_f + 50.0 + k, 1.0)
	wash2.fill(InkBatch.blob_rim(bc + Vector2(2, 6) * s, 14 * s, 5 * s, seed_f, 0.05, 16), I.INDIGO, 1.0, 0.55)
	strokes2.stroke(fpa_raw([Vector2(-12, -23 + breathe) * s, Vector2(-2, -26 + breathe) * s, Vector2(6, -25 + breathe) * s]), 3.0 * s, 1.0, 0.0, I.WHITE, 0.55, 0.2, 0.7, seed_f + 9.0, 1.0)
	if grow < 1.0:
		return

	# head
	var hc := fp(20, -19 + breathe) + shake
	var hrim := InkBatch.blob_rim(hc, 10 * s, 8.5 * s, seed_f + 2.0, 0.05, 20)
	if white:
		wash3.tint_poly(hrim, I.WHITE, 0.0, 2.2)
	else:
		wash3.fill(hrim, I.INK, 1.0)
	if look == "elite":
		for e in 2:
			var hb := hc + fp(-4 + e * 7, -6)
			strokes3.toon_stroke(PackedVector2Array([hb, hb + fp(-3 + e, -7), hb + fp(-6 + e * 2, -11)]), 3.0 * size, I.RED, 1.2, seed_f + 60.0 + e, 0.5)
	# ears
	for e in 2:
		var eb := hc + fp(-5 + e * 6, -6)
		strokes3.stroke(PackedVector2Array([eb, eb + fp(-1 + e, -8), eb + fp(2, -5)]), 4.0 * s, 1.0, 0.0, body_hue, 1, 0.1, 0.6, seed_f + 7.0 + e, 1.0)
	# eyes: white with red pupils and an angry brow
	var big := 1.35 if state == "windup" else 1.0
	if look == "imp":
		big *= 1.6
	for e in (1 if look == "imp" else 2):
		var ep := hc + fp(1 + e * 6, -2 - e * 0.5)
		wash3.fill(InkBatch.blob_rim(ep, 2.6 * size * big, 2.8 * size * big, 0.0, 0.0, 12), I.WHITE, 1.0)
		wash3.fill(InkBatch.blob_rim(ep + fp(0.8, 0.4), 1.3 * size * big, 1.5 * size * big, 0.0, 0.0, 10), I.RED, 1.0)
		strokes3.stroke(PackedVector2Array([ep + fp(-3, -4.5 + e), ep + fp(3, -2.5)]), 1.8 * size, 1.0, 0.0, I.WHITE if not white else I.INK, 1, 0.1, 0.9, seed_f + 11.0 + e, 1.0)
	# mouth / fangs
	if state == "windup" or state == "lunge":
		strokes3.stroke(PackedVector2Array([hc + fp(2, 5), hc + fp(4, 7.5), hc + fp(6, 5), hc + fp(8, 7.5), hc + fp(10, 4.5)]), 1.8 * size, 1.0, 0.0, I.WHITE, 1, 0.05, 0.95, seed_f + 13.0, 1.0)
	# ink drips
	for i in 2:
		var ph := fposmod(t * 0.9 + i * 0.5 + seed_f, 1.0)
		var dp := fp(-6 + i * 12, -4 + ph * 6)
		wash2.fill(InkBatch.blob_rim(dp, 1.5 * size * (1.0 - ph * 0.5), 2.2 * size * (1.0 - ph * 0.4), 0.0, 0.0, 8), I.INK, 1.0)
	if state == "windup":
		var la := lunge_dir.angle()
		var pr := state_t / 0.5
		strokes.stroke(InkBatch.arc(Vector2.ZERO, 70.0 + 30.0 * pr, la - 0.35, la + 0.35, 8, 0.6), 4.0, 0.7 * pr, 0.0, I.RED, 1, 0.1, 0.7, seed_f + 23.0, 1.0)
	_hp_bar(true)


func _hp_bar(toon: bool) -> void:
	if is_boss:
		return
	if hp >= max_hp and look != "elite":
		return
	var w := 34.0 * size
	var y := -44.0 * size
	var frac := clampf(hp / max_hp, 0.0, 1.0)
	var a := PackedVector2Array([Vector2(-w * 0.5, y), Vector2(w * 0.5, y)])
	strokes3.stroke(a, 6.0, 0.9 if toon else 0.5, 0.0 if toon else 0.4, I.INK, 1.0, 0.02, 0.98, seed_f + 70.0, 1.0)
	if frac > 0.0:
		strokes3.stroke(PackedVector2Array([Vector2(-w * 0.5, y), Vector2(-w * 0.5 + w * frac, y)]), 3.5, 1.0, 0.0 if toon else 0.3, I.RED, 1.0, 0.02, 0.98, seed_f + 71.0, 1.0)


func fpa_raw(arr) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in arr:
		out.push_back(Vector2(v.x * facing, v.y))
	return out
