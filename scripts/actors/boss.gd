## 荒野首领「狰」: super-armoured ink beast with three skills and an enrage phase.
##   冲撞 charge  (red lane telegraph, then a fast charge)
##   墨雨 ink rain (red circles on the ground, ink blobs land after a delay)
##   震地 quake   (roar, then expanding shock rings — dash through them)
## At 50% HP it summons minions; below 40% it is enraged (faster, shorter cooldowns, red aura).
class_name InkBoss
extends InkBeast

var title := "墨角狰"
var tier := 0
var intro := true
var skill := ""
var sk_t := 0.0
var skill_cd := 2.5
var skill_order := ["charge", "rain", "quake"]
var skill_i := 0
var charge_dir := Vector2.RIGHT
var charge_hit := false
var rain: Array = []      # [pos, land_time, landed]
var rings: Array = []     # [start_time, hit]
var enraged := false
var summoned := false


func _setup() -> void:
	super._setup()
	is_boss = true


func hurt(kb: Vector2) -> void:
	# super armour: flash only, tiny knockback, skills are not interrupted
	hurt_flash = 0.12
	if skill == "":
		vel += kb * 0.15


func _update(delta: float) -> void:
	if intro:
		t += delta
		state = "windup" if fmod(t, 1.2) < 0.6 else "chase"
		vel = Vector2.ZERO
		hurt_flash = maxf(0.0, hurt_flash - delta)
		return
	if not enraged and hp < max_hp * 0.4:
		enraged = true
		speed *= 1.3
		game.on_boss_enrage(self)
	if not summoned and hp < max_hp * 0.5:
		summoned = true
		game.on_boss_summon(self)
	if skill != "":
		t += delta
		hurt_flash = maxf(0.0, hurt_flash - delta)
		_run_skill(delta)
		position = game.resolve_position(position + vel * delta, radius)
		gait += vel.length() * delta * 0.09
		return
	skill_cd -= delta * (1.5 if enraged else 1.0)
	if skill_cd <= 0.0 and (state == "chase" or state == "recover"):
		skill = skill_order[skill_i % skill_order.size()]
		skill_i += 1
		sk_t = 0.0
		_start_skill()
		return
	super._update(delta)


func _start_skill() -> void:
	var pl: Vector2 = game.player.position
	match skill:
		"charge":
			state = "windup"
			charge_dir = (pl - position).normalized()
			charge_hit = false
			game.fx.add_tele_line(position, charge_dir, 820.0, 90.0, 0.9)
			GS.sfx("boss_charge_warn")
			game.popup_skill(self, "冲 撞")
		"rain":
			state = "windup"
			rain.clear()
			var n := 7 if enraged else 5
			for i in n:
				var p := pl if i == 0 else pl + Vector2(randf_range(-190, 190), randf_range(-110, 110))
				p = game.resolve_position(p, 0.0)
				var land := 1.0 + i * 0.16
				rain.append([p, land, false])
				game.fx.add_tele_circle(p, 62.0, land)
			game.popup_skill(self, "墨 雨")
			for i in rain.size():
				# a warning tick per circle, then the splat is played by game.on_boss_rain_land
				get_tree().create_timer(i * 0.08).timeout.connect(func(): GS.sfx("rain_warn", 0.0, 0.0, 1.0 + i * 0.06))
		"quake":
			state = "windup"
			rings = [[0.7, false], [1.1, false], [1.5, false]]
			if enraged:
				rings.append([1.9, false])
			for r in rings:
				game.fx.add_quake(position, r[0], 1.3)
				get_tree().create_timer(r[0]).timeout.connect(_quake_sfx)
			GS.sfx("boss_roar", -6.0, 0.0, 1.3)
			game.popup_skill(self, "震 地")


func _run_skill(delta: float) -> void:
	sk_t += delta
	var pl: Player = game.player
	match skill:
		"charge":
			if sk_t < 0.9:
				vel = vel.lerp(Vector2.ZERO, 0.2)
				facing = signf(charge_dir.x) if absf(charge_dir.x) > 0.1 else facing
			elif sk_t < 1.5:
				if state != "lunge":
					GS.sfx("boss_rush")
				state = "lunge"
				vel = charge_dir * 980.0
				game.shake = maxf(game.shake, 4.0)
				if not charge_hit and game.iso_dist(position, pl.position) < radius + 34.0:
					charge_hit = true
					game.on_boss_hits_player(self, 1.6, charge_dir)
			elif sk_t < 2.1:
				state = "recover"
				vel = vel.lerp(Vector2.ZERO, 0.15)
			else:
				_end_skill()
		"rain":
			vel = Vector2.ZERO
			var all_done := true
			for r in rain:
				if not r[2]:
					all_done = false
					if sk_t >= r[1]:
						r[2] = true
						game.on_boss_rain_land(self, r[0], 62.0)
			if all_done and sk_t > rain[-1][1] + 0.4:
				_end_skill()
		"quake":
			vel = Vector2.ZERO
			if sk_t > 0.55 and sk_t < 0.75:
				state = "lunge"
				game.shake = maxf(game.shake, 10.0)
			for r in rings:
				var age: float = sk_t - r[0]
				if age < 0.0 or age > 1.3 or r[1]:
					continue
				var rad := age * 420.0
				var d: float = game.iso_dist(position, pl.position)
				if absf(d - rad) < 24.0:
					r[1] = true
					game.on_boss_hits_player(self, 1.0, (pl.position - position).normalized())
			if sk_t > rings[-1][0] + 1.3:
				_end_skill()


func _quake_sfx() -> void:
	if hp > 0.0 and is_inside_tree():
		GS.sfx("quake", -2.0, 0.08)


func _end_skill() -> void:
	skill = ""
	state = "chase"
	skill_cd = 3.6


func _paint_toon() -> void:
	var s := size
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	# oppressive aura: dark pool + (enraged) red ring
	wash.fill(InkBatch.blob_rim(Vector2(0, 2), 40 * s + pulse * 4.0, 10 * s + pulse, seed_f + t, 0.15, 28), I.INK, 1.0, 0.35)
	if enraged:
		strokes.stroke(InkBatch.arc(Vector2(0, 2), 36 * s + pulse * 6.0, 0.0, TAU, 32, 0.28), 4.0, 1.0, 0.0, I.RED, 0.9, 0.0, 1.0, seed_f, 1.0)
	# mane: flame-like brush strokes behind the head and along the back
	for k in 7:
		var bx := -14.0 + k * 6.0
		var sway := sin(t * 4.0 + k) * 3.0
		var base := Vector2(bx, -24) * s
		var tip := base + Vector2(-8 + sway, -18 - (k % 3) * 6) * s
		strokes.stroke(fpa_raw([base, base.lerp(tip, 0.5) + Vector2(4, 0) * s, tip]), 7.0 * s, 1.0, 0.0, I.RED if (enraged and k % 2 == 0) else I.INK, 1, 0.05, 0.5, seed_f + 80.0 + k, 1.0)
	super._paint_toon()
	# the single great horn of the 狰
	var hc := fp(20, -19) + Vector2(0, sin(t * 3.0) * 0.8 * size)
	strokes3.toon_stroke(PackedVector2Array([hc + fp(2, -6), hc + fp(6, -16), hc + fp(2, -28), hc + fp(-6, -32)]), 4.5 * size, I.OCHRE, 1.6, seed_f + 90.0, 0.55, 1.0)
	# glowing eyes trail when enraged
	if enraged:
		for e in 2:
			var ep := hc + fp(1 + e * 6, -2 - e * 0.5)
			strokes3.stroke(PackedVector2Array([ep, ep + fp(-10, -2 + sin(t * 6.0 + e) * 2.0)]), 2.5 * size, 1.0, 0.0, I.RED, 0.8, 0.05, 0.4, seed_f + 95.0 + e, 1.0)
