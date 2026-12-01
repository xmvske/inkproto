## 妖王 Demon king: far stronger than a 首领, fights alone (never summons) and has a deeper skill set.
##   冲撞 / 墨雨 / 震地   inherited from the 狰 boss
##   三连扑 fury       three short charges in a row, each re-aimed at the player with a quick red lane
##   墨环 ring         two concentric rings of ink blobs around itself — stand in the gap between them
## Enrages at 50% HP (earlier than a boss) and then chains skills almost back to back.
class_name InkDemonKing
extends InkBoss

const FURY_STEP := 0.82     # per pounce: 0.42 s telegraph + 0.30 s rush + 0.10 s settle
var fury_i := -1


func _setup() -> void:
	super._setup()
	skill_order = ["fury", "rain", "ring", "quake", "charge", "fury", "ring"]
	summoned = true        # a demon king fights alone
	skill_cd = 2.0


func _update(delta: float) -> void:
	if not intro and not enraged and hp < max_hp * 0.5:
		enraged = true
		speed *= 1.25
		game.on_boss_enrage(self)
	super._update(delta)


func _start_skill() -> void:
	var pl: Vector2 = game.player.position
	match skill:
		"fury":
			state = "windup"
			fury_i = -1
			game.popup_skill(self, "三 连 扑")
			GS.sfx("boss_roar", -8.0, 0.0, 1.4)
		"ring":
			state = "windup"
			rain.clear()
			var radii := [150.0, 300.0] if not enraged else [130.0, 250.0, 370.0]
			for w in radii.size():
				var r: float = radii[w]
				var n := int(r / 26.0)
				var off := randf() * TAU
				for i in n:
					var a := off + TAU * i / n
					var p: Vector2 = game.resolve_position(position + Vector2(cos(a) * r, sin(a) * r * 0.62), 0.0)
					var land := 1.0 + w * 0.55
					rain.append([p, land, false])
					game.fx.add_tele_circle(p, 50.0, land)
			GS.sfx("rain_warn", 0.0, 0.0, 0.8)
			game.popup_skill(self, "墨 环")
			skill = "rain"       # landing is handled by the 墨雨 logic
		_:
			super._start_skill()


func _run_skill(delta: float) -> void:
	if skill != "fury":
		super._run_skill(delta)
		return
	sk_t += delta
	var pl: Player = game.player
	var i := int(sk_t / FURY_STEP)
	var lt := sk_t - i * FURY_STEP
	if i >= 3:
		state = "recover"
		vel = vel.lerp(Vector2.ZERO, 0.2)
		if sk_t > 3.0 * FURY_STEP + 0.6:
			_end_skill()
		return
	if i != fury_i:
		# new pounce: re-aim, flash a short lane
		fury_i = i
		charge_dir = (pl.position - position).normalized()
		charge_hit = false
		state = "windup"
		game.fx.add_tele_line(position, charge_dir, 420.0, 80.0, 0.42)
		GS.sfx("boss_charge_warn", -4.0, 0.0, 1.2 + i * 0.1)
	if lt < 0.42:
		vel = vel.lerp(Vector2.ZERO, 0.3)
		facing = signf(charge_dir.x) if absf(charge_dir.x) > 0.1 else facing
	elif lt < 0.72:
		if state != "lunge":
			GS.sfx("boss_rush", -2.0, 0.05, 1.1)
		state = "lunge"
		vel = charge_dir * 1150.0
		game.shake = maxf(game.shake, 3.0)
		if not charge_hit and game.iso_dist(position, pl.position) < radius + 34.0:
			charge_hit = true
			game.on_boss_hits_player(self, 1.2, charge_dir)
	else:
		state = "recover"
		vel = vel.lerp(Vector2.ZERO, 0.35)


func _end_skill() -> void:
	super._end_skill()
	skill_cd = 1.6 if enraged else 2.6


func _paint_toon() -> void:
	var s := size
	var pulse := 0.5 + 0.5 * sin(t * 2.4)
	# royal aura: wide ink pool ringed with gold, a second cinnabar ring when enraged
	wash.fill(InkBatch.blob_rim(Vector2(0, 3), 52 * s + pulse * 5.0, 14 * s + pulse * 2.0, seed_f + t * 0.7, 0.18, 32), I.INK, 1.0, 0.3)
	strokes.stroke(InkBatch.arc(Vector2(0, 3), 44 * s + pulse * 4.0, 0.0, TAU, 40, 0.3), 3.0, 0.9, 0.0, I.OCHRE, 0.9, 0.0, 1.0, seed_f + 3.0, 1.0)
	# a second, larger mane sweeping back like a cloak
	for k in 9:
		var bx := -24.0 + k * 5.5
		var sway := sin(t * 3.0 + k * 0.7) * 4.0
		var base := Vector2(bx, -20) * s
		var tip := base + Vector2(-16 + sway, -12 - (k % 3) * 7) * s
		strokes.stroke(fpa_raw([base, base.lerp(tip, 0.5) + Vector2(3, -2) * s, tip]), 8.0 * s, 1.0, 0.0, I.RED if k % 3 == 1 else I.INK, 1, 0.05, 0.45, seed_f + 120.0 + k, 1.0)
	super._paint_toon()
	# crown: three golden horns rising from the brow, cinnabar gem in the middle
	var hc := fp(20, -19) + Vector2(0, sin(t * 3.0) * 0.8 * size)
	for k in 3:
		var hb := hc + fp(-6 + k * 5, -8)
		var tipv := hb + fp(-3 + k * 2, -14 - (6 if k == 1 else 0))
		strokes3.toon_stroke(PackedVector2Array([hb, hb.lerp(tipv, 0.5) + fp(-1, 0), tipv]), 3.6 * size, I.OCHRE, 1.4, seed_f + 130.0 + k, 0.5, 1.0)
	wash3.toon_blob(hc + fp(-1, -9), 2.4 * size, 2.4 * size, I.RED, seed_f + 140.0, 0.0, 1.2, 1.0, 12)
	# twin gold eye glints
	for e in 2:
		var ep := hc + fp(1 + e * 6, -2 - e * 0.5)
		strokes3.stroke(PackedVector2Array([ep + fp(-2, -1), ep + fp(3, 0)]), 1.6 * size, 1.0, 0.0, I.OCHRE, 0.9, 0.05, 0.9, seed_f + 150.0 + e, 1.0)
