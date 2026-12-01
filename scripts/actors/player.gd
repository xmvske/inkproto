## The cultivator: a procedural brush-stroke rig animated in code.
class_name Player
extends InkNode

const SPEED := 245.0
const I := preload("res://scripts/ink/ink_batch.gd")

var game: Node
var vel := Vector2.ZERO
var move := Vector2.ZERO
var aim := Vector2.RIGHT
var facing := 1.0
var hp := 50.0
var max_hp := 50.0
var atk := 5.0
var move_speed := 240.0
var realm := 0
var exp_pts := 0
var martial := "sword_art"
var ultimate := "ink_burst"
var movement := ""
var dash_cd_max := 0.45
var fdash_hits: Array = []
var fdash_fx = null
var attack_cd := 0.0
## display mode (map / town / portrait): no combat logic, caller moves us and sets vel
var display := false
var robe_hue := 1.0 / 7.0
var sash_hue := 1.0
var armed := true
var hat := false
var base_scale := 1.7
var qi := 100.0
var max_qi := 100.0
var t := 0.0
var walk := 0.0
var state := "idle"
var state_t := 0.0
var state_dur := 0.0
var combo := 0
var combo_timer := 0.0
var attack_dir := Vector2.RIGHT
var swing_a0 := 0.0
var swing_a1 := 0.0
var hit_done := false
var dash_dir := Vector2.RIGHT
var dash_from := Vector2.ZERO
var invuln := 0.0
var hurt_flash := 0.0
var cd_dash := 0.0
var cd_qi := 0.0
var radius := 20.0
# 战斗资源 combat resources
const MOMENTUM_MAX := 20
const SHIELD_CAP := 0.6     # 护盾 can hold at most 60% of max hp
var momentum := 0        # 势: chain-fist hits; released by the ultimate
var momentum_t := 0.0    # seconds since last gain
var shield := 0.0        # 护盾 points (heavy fist): soaks damage 1:1 before hp
var shield_t := 0.0
var last_hit_dmg := 0.0
var last_hit_shielded := false
var last_hit_absorbed := 0.0
var _decay := 0.0


var rig: AnimeRig


func _setup() -> void:
	animated = true
	scale = Vector2(1.7, 1.7)
	# people are always painted in the minimalist ink style (beasts keep the cartoon style).
	# The vector AnimeRig (scripts/actors/anime_rig.gd) is kept in the project but no longer attached.
	style_lock = 0


func _update(delta: float) -> void:
	t += delta
	if display or game == null:
		walk += vel.length() * delta * 0.075 / maxf(0.5, base_scale / 1.7)
		if absf(vel.x) > 1.0:
			facing = signf(vel.x)
		var sq0 := sin(walk * 2.0) * 0.05 * clampf(vel.length() / 120.0, 0.0, 1.0)
		scale = Vector2(base_scale * (1.0 + sq0), base_scale * (1.0 - sq0))
		return
	state_t += delta
	invuln = maxf(0.0, invuln - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	combo_timer = maxf(0.0, combo_timer - delta)
	cd_dash = maxf(0.0, cd_dash - delta)
	cd_qi = maxf(0.0, cd_qi - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	qi = minf(max_qi, qi + 9.0 * delta)
	_tick_resources(delta)
	var k := 1.0 - exp(-14.0 * delta)
	match state:
		"idle":
			vel = vel.lerp(move * move_speed, k)
			if move.length() > 0.1:
				aim = move.normalized()
		"attack":
			var fwd := 90.0 if state_t < 0.1 else 0.0
			vel = vel.lerp(attack_dir * fwd + move * 50.0, k)
			if not hit_done and state_t > 0.07:
				hit_done = true
				match martial_type():
					"fist":
						game.on_player_fist(combo)
					"blade":
						game.on_player_blade(combo)
			if state_t >= state_dur:
				state = "idle"
		"dash":
			vel = dash_dir * 950.0
			if state_t >= 0.15:
				state = "idle"
				vel *= 0.25
				game.fx.add_dash(dash_from, position)
		"fdash":
			# 惊雷拳影: the body becomes a fist shadow rushing toward the mouse
			var mv: Dictionary = GameData.MOVEMENT[movement]
			vel = dash_dir * (mv.dist / mv.time)
			invuln = maxf(invuln, 0.12)
			if mv.get("type", "fist") == "fist":
				game.on_player_fdash()
			if fdash_fx != null:
				fdash_fx.b = position + Vector2(0, -44)
			if state_t >= mv.time:
				state = "idle"
				vel *= 0.2
				if fdash_fx != null:
					fdash_fx.live = false
				game.on_player_fdash_end(String(mv.get("type", "fist")))
		"cast":
			vel = vel.lerp(Vector2.ZERO, k)
			if not hit_done and state_t > 0.14:
				hit_done = true
				game.on_player_burst()
			if state_t >= 0.42:
				state = "idle"
		"hurt":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * delta))
			if state_t >= 0.25:
				state = "idle"
	if absf(aim.x) > 0.15:
		facing = signf(aim.x)
	position = game.resolve_position(position + vel * delta, radius)
	walk += vel.length() * delta * 0.075
	modulate.a = 0.45 if state == "dash" else (0.12 if state == "fdash" and GameData.MOVEMENT.get(movement, {}).get("type", "fist") == "fist" else 1.0)
	# squash & stretch (cartoon only)
	var sq := 0.0
	if toon():
		var mv := clampf(vel.length() / move_speed, 0.0, 1.0)
		sq = sin(walk * 2.0) * 0.05 * mv
		if state == "attack":
			sq += -0.12 * exp(-state_t * 18.0) + 0.06 * exp(-pow((state_t - 0.12) * 12.0, 2.0))
		elif state == "cast":
			sq += -0.15 * sin(clampf(state_t / 0.42, 0.0, 1.0) * PI)
		elif state == "hurt":
			sq += 0.14 * exp(-state_t * 10.0)
		elif state == "dash":
			sq += 0.12
	if rig != null:
		sq *= 0.45   # the vector rig animates its own limbs; keep squash subtle so it stays "anime"
	scale = Vector2(base_scale * (1.0 + sq), base_scale * (1.0 - sq))


func can_act() -> bool:
	return state == "idle" or (state == "attack" and state_t > state_dur * 0.55)


func apply_realm(full_heal: bool = true) -> void:
	var r: Dictionary = GameData.REALMS[realm]
	# minor stages (初期/中期/后期) add to the realm's base stats
	max_hp = GS.max_hp() if realm == GS.realm else r.hp
	atk = GS.atk() if realm == GS.realm else r.atk
	move_speed = r.speed
	if full_heal:
		hp = max_hp


func martial_info() -> Dictionary:
	return GameData.MARTIAL[martial]


func martial_type() -> String:
	return String(GameData.MARTIAL.get(martial, {}).get("type", "sword"))


func try_attack() -> void:
	if attack_cd > 0.0 or state == "dash" or state == "fdash" or state == "cast" or state == "hurt":
		return
	var m := martial_info()
	attack_cd = m.interval
	combo = (combo % 3) + 1 if combo_timer > 0.0 else 1
	attack_dir = aim
	state = "attack"
	state_t = 0.0
	hit_done = false
	combo_timer = m.interval + 0.4
	var base := aim.angle()
	match martial_type():
		"sword":
			# 流云剑法: a deliberate thrust; one heavy flying sword pierces the whole line
			swing_a0 = base - 1.1 if combo % 2 == 1 else base + 1.1
			swing_a1 = base
			state_dur = 0.26
			hit_done = true
			game.fx.add_fsword(position + Vector2(0, -50) + aim * 30.0, aim, atk * m.dmg, m.proj_speed, m.range, m.pierce, m.size)
			GS.sfx("sword_fly", 0.0, 0.04, 0.85)
		"swift":
			# 惊鸿快剑: light swords in quick succession, each leaving with a little spread
			var d := aim.rotated(randf_range(-m.spread, m.spread))
			swing_a0 = base - 0.5 if combo % 2 == 1 else base + 0.5
			swing_a1 = base
			state_dur = 0.12
			hit_done = true
			game.fx.add_fsword(position + Vector2(0, -50) + d * 26.0, d, atk * m.dmg, m.proj_speed, m.range, m.pierce, m.size)
			GS.sfx("sword_fly", -5.0, 0.08, 1.25)
		"blade":
			# 断岳刀法: a wide horizontal cut; damage lands mid-swing (see _update)
			swing_a0 = base - m.arc * 0.62 if combo % 2 == 1 else base + m.arc * 0.62
			swing_a1 = base + (m.arc * 0.5 if combo % 2 == 1 else -m.arc * 0.5)
			state_dur = 0.3
			GS.sfx("sword_swing", 2.0, 0.06, 0.7)
		_:
			state_dur = minf(0.3, m.interval * 0.95)
			for d in fist_dirs():
				game.fx.add_fist(position + Vector2(0, -40), d, m.reach, combo)
			GS.sfx("fist_swing", 0.0, 0.08)


## Directions of this attack's fist shadows: one straight ahead, or a fan (疾风连拳 throws two at once).
func fist_dirs() -> Array:
	var m := martial_info()
	var n := int(m.get("shadows", 1))
	if n <= 1:
		return [attack_dir]
	var fan: float = m.get("fan", 0.3)
	var out := []
	for i in n:
		out.append(attack_dir.rotated(lerpf(-fan, fan, float(i) / (n - 1))))
	return out


func add_momentum(n: int) -> void:
	momentum = mini(MOMENTUM_MAX, momentum + n)
	momentum_t = 0.0


func shield_cap() -> float:
	return max_hp * SHIELD_CAP


func add_shield(points: float) -> void:
	shield = minf(shield_cap(), shield + points)
	shield_t = 0.0


## 势 fades after 3 s without landing a chain-fist hit; 护体 fades after 5 s without a heavy-fist hit.
func _tick_resources(delta: float) -> void:
	momentum_t += delta
	shield_t += delta
	_decay += delta
	if _decay >= 0.5:
		_decay = 0.0
		if momentum > 0 and momentum_t > 3.0:
			momentum -= 1
		if shield > 0.0 and shield_t > 5.0:
			shield = maxf(0.0, shield - shield_cap() * 0.05)   # fades 10% of the cap per second


## 身法 on Space. `toward` = direction to the mouse (used by movement arts that dash at the cursor).
func try_dash(toward: Vector2 = Vector2.ZERO) -> void:
	# no default movement: without an equipped 身法, Space does nothing
	if movement == "" or not GameData.MOVEMENT.has(movement):
		return
	if cd_dash > 0.0 or state == "dash" or state == "fdash" or state == "cast":
		return
	var mv: Dictionary = GameData.MOVEMENT[movement]
	dash_dir = toward.normalized() if toward.length() > 0.1 else (move.normalized() if move.length() > 0.1 else aim)
	aim = dash_dir
	dash_from = position
	state = "fdash"
	state_t = 0.0
	invuln = mv.time + 0.1
	cd_dash = mv.cd
	dash_cd_max = mv.cd
	fdash_hits.clear()
	fdash_fx = game.fx.add_fdash(position + Vector2(0, -44), dash_dir, String(mv.get("type", "fist")))
	if mv.get("type", "fist") == "sword":
		GS.sfx("sword_fly", 0.0, 0.05, 0.7)
		GS.sfx("dash", -2.0, 0.05, 1.2)
	else:
		GS.sfx("dash", 2.0, 0.05, 0.8)
		GS.sfx("fist_swing", 0.0, 0.05, 0.7)


func try_qi() -> void:
	if not can_act() or cd_qi > 0.0 or qi < 18.0:
		return
	qi -= 18.0
	cd_qi = 0.35
	attack_dir = aim
	swing_a0 = aim.angle() - 1.2
	swing_a1 = aim.angle() + 0.4
	state = "attack"
	state_t = 0.0
	state_dur = 0.22
	hit_done = true
	game.fx.add_qi(position + Vector2(0, -50) + aim * 40.0, aim)


func try_burst() -> void:
	var u: Dictionary = GameData.ULTIMATES[ultimate]
	if not can_act() or qi < u.cost:
		return
	qi -= u.cost
	state = "cast"
	state_t = 0.0
	hit_done = false


func take_hit(dmg: float, dir: Vector2) -> bool:
	if invuln > 0.0:
		return false
	# 护盾 is spent first, one point of shield per point of damage
	last_hit_absorbed = minf(shield, dmg)
	last_hit_shielded = last_hit_absorbed > 0.0
	shield -= last_hit_absorbed
	dmg -= last_hit_absorbed
	last_hit_dmg = dmg
	hp -= dmg
	invuln = 0.6
	hurt_flash = 0.3
	state = "hurt"
	state_t = 0.0
	vel = dir * 380.0
	return true


# --- painting ---------------------------------------------------------------

func fp(x: float, y: float) -> Vector2:
	return Vector2(x * facing, y)


func fpa(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in arr:
		out.push_back(Vector2(v.x * facing, v.y))
	return out


func punch_ext() -> float:
	if martial_type() != "fist" or state != "attack":
		return 0.0
	var x := state_t / state_dur
	return sin(clampf(x * 1.6, 0.0, 1.0) * PI) if x < 0.62 else 0.0


func sword_angle() -> float:
	if martial_type() == "fist":
		return -PI * 0.5 - 0.7 * facing   # sheathed on the back
	if state == "attack":
		var span := 0.6 if martial_type() == "blade" else 0.45
		var pr := clampf(state_t / (state_dur * span), 0.0, 1.0)
		pr = 1.0 - pow(1.0 - pr, 3.0)
		return lerpf(swing_a0, swing_a1, pr)
	if state == "cast":
		return -PI * 0.5 + sin(state_t * 30.0) * 0.1
	if toon():
		# anime rig: blade held low and forward, ready stance
		var ac := PI * 0.3 if facing > 0.0 else PI * 0.7
		return ac + sin(t * 2.0) * 0.04
	var a := PI * 0.78 if facing > 0.0 else PI * 0.22
	return a + sin(t * 2.0) * 0.04


func _paint() -> void:
	if toon():
		_paint_toon()
		return
	var speed := vel.length()
	var moving := clampf(speed / move_speed, 0.0, 1.0)
	var bob := sin(t * 2.6) * 0.8 * (1.0 - moving) - absf(sin(walk)) * 2.0 * moving
	var sway := clampf(-vel.x * 0.025, -9.0, 9.0) * facing  # in facing space
	var jit := Vector2(randf_range(-2, 2), 0) if hurt_flash > 0.15 else Vector2.ZERO
	var lean := clampf(vel.x * 0.012, -4.0, 4.0) * facing
	var cast_lift := 0.0
	if state == "cast":
		cast_lift = -6.0 * sin(clampf(state_t / 0.42, 0, 1) * PI)

	var o := jit + Vector2(0, cast_lift)
	# shadow
	wash.blob(Vector2(0, 1), 17, 5, 0.6, 0.45, 0.0, 2.0, 0.1)

	# legs
	var sw := sin(walk) * 8.0 * moving
	var lift_l := maxf(0.0, -cos(walk)) * 3.0 * moving
	var lift_r := maxf(0.0, cos(walk)) * 3.0 * moving
	strokes.stroke(fpa([Vector2(-4 + sw * 0.3, -13), Vector2(-4 + sw * 0.7, -6), Vector2(-4 + sw, -lift_l)]), 3.6, 0.9, 0.3, 0, 1, 0.1, 0.85, 11.0)
	strokes.stroke(fpa([Vector2(4 - sw * 0.3, -13), Vector2(4 - sw * 0.7, -6), Vector2(4 - sw, -lift_r)]), 3.6, 0.9, 0.3, 0, 1, 0.1, 0.85, 23.0)
	# shoes
	strokes.stroke(fpa([Vector2(-6 + sw, -lift_l), Vector2(-1 + sw, -lift_l)]), 3.0, 1.0, 0.1, 0, 1, 0.2, 0.7, 31.0)
	strokes.stroke(fpa([Vector2(2 - sw, -lift_r), Vector2(7 - sw, -lift_r)]), 3.0, 1.0, 0.1, 0, 1, 0.2, 0.7, 37.0)

	# robe wash (white robe: very pale ink) + outlines
	var y0 := -47.0 + bob
	var sh_l := Vector2(-8 + lean, y0) + o
	var sh_r := Vector2(8 + lean, y0) + o
	var hem_l := Vector2(-18 + sway, -12)
	var hem_m := Vector2(sway, -9)
	var hem_r := Vector2(17 + sway, -13)
	var robe := fpa([sh_l, sh_r, Vector2(10 + lean, -32 + bob) + o, Vector2(13 + sway * 0.6, -22), hem_r, Vector2(8 + sway, -10), hem_m, Vector2(-9 + sway, -10), hem_l, Vector2(-13 + sway * 0.6, -22), Vector2(-10 + lean, -32 + bob) + o])
	var flash := 0.25 if hurt_flash > 0.0 else 0.0
	# the hero's robe is pale ink; villagers get a light colour wash of their robe hue
	var rh := flash * 2.0 if armed else robe_hue
	var rd := 0.0 if armed else 0.22
	wash.wash_fan(fp(lean, -30), robe, Color(0.12 + flash + rd, 0, rh, 0.55), Color(0.28 + flash + rd, 0, rh, 0.75), Vector2(40, 0))
	strokes.stroke(fpa([sh_l, Vector2(-11 + lean, -30 + bob) + o, hem_l]), 3.8, 0.9, 0.35, 0, 1, 0.1, 0.8, 41.0)
	strokes.stroke(fpa([sh_r, Vector2(11 + lean, -31 + bob) + o, hem_r]), 3.2, 0.85, 0.4, 0, 1, 0.1, 0.8, 53.0)
	strokes.stroke(fpa([hem_l, hem_m, hem_r]), 2.6, 0.8, 0.5, 0, 1, 0.1, 0.7, 61.0)
	strokes.stroke(fpa([Vector2(1 + lean, -40 + bob) + o, Vector2(2 + sway * 0.5, -14)]), 1.8, 0.45, 0.6, 0, 1, 0.1, 0.6, 67.0)

	# cinnabar sash with fluttering ends
	var sash_y := -31.0 + bob
	strokes.stroke(fpa([Vector2(-9 + lean, sash_y) + o, Vector2(9 + lean, sash_y) + o]), 4.0, 0.95, 0.2, 1.0, 1, 0.1, 0.85, 71.0, 0.8)
	var trail := 10.0 + 14.0 * moving
	for kk in 2:
		var st := Vector2(-8 + lean, sash_y + kk * 2) + o
		var w1 := sin(t * 9.0 + kk * 1.3) * 3.0
		var w2 := sin(t * 9.0 + kk * 1.3 + 1.5) * 4.0
		strokes.stroke(fpa([st, st + Vector2(-trail * 0.5, 4 + w1), st + Vector2(-trail, 9 + w2 + kk * 3)]), 2.6, 0.85, 0.3, 1.0, 1, 0.1, 0.5, 79.0 + kk)

	# off-hand sleeve
	strokes.stroke(fpa([sh_l + Vector2(2, 2), Vector2(-12 + lean, -38 + bob) + o, Vector2(-10 + lean + sway * 0.3, -28 + bob) + o]), 6.5, 0.7, 0.45, 0, 1, 0.1, 0.7, 83.0)

	# head: dark hair mass, face line, topknot, streaming hair ribbon
	var hc := fp(1 + lean, -56 + bob) + o
	wash.blob(hc + fp(-2.5, -2), 5.2, 5.4, 0.95, 0.9, 0.95, 7.0, 0.08, 0.0, 18)
	var face := PackedVector2Array()
	for i in 7:
		var a := lerpf(-1.3, 1.2, i / 6.0)
		face.push_back(hc + Vector2(cos(a) * 6.0 * facing, sin(a) * 6.5))
	strokes.stroke(face, 2.0, 0.9, 0.2, 0, 1, 0.1, 0.8, 89.0)
	wash.blob(hc + fp(-2, -8), 3.2, 3.0, 1.0, 1.0, 1.0, 3.0, 0.1, 0.0, 12)
	var hb := hc + fp(-3, -8)
	var hw := sin(t * 7.0) * 2.0
	strokes.stroke(PackedVector2Array([hb, hb + fp(-7 - trail * 0.3, 2 + hw), hb + fp(-13 - trail * 0.6, 7 - hw)]), 2.2, 0.95, 0.3, 0, 1, 0.1, 0.4, 97.0)

	# hat (villagers): a straw 斗笠 in a few strokes
	if hat:
		var hb2 := hc + fp(0, -5)
		strokes.stroke(PackedVector2Array([hb2 + Vector2(-17, 3), hb2 + Vector2(0, -9), hb2 + Vector2(17, 3)]), 3.4, 0.9, 0.35, 0, 1, 0.1, 0.8, 115.0)
		wash.blob(hb2 + Vector2(0, -1), 14.0, 4.0, 0.5, 0.35, 0.1, 117.0, 0.15, 0.0, 16)

	# arm + weapon (angle is in world space)
	var a_sw := sword_angle()
	var d := Vector2(cos(a_sw), sin(a_sw) * 0.8)
	var shoulder := sh_r + Vector2(0, 2)
	shoulder = Vector2(shoulder.x * facing, shoulder.y)
	var mt := martial_type()
	if not armed:
		var h0 := shoulder + Vector2(1.5 * facing, 14.0)
		strokes.stroke(PackedVector2Array([shoulder, shoulder.lerp(h0, 0.5) + Vector2(facing * 1.5, 0), h0]), 6.0, 0.7, 0.45, 0, 1, 0.1, 0.7, 101.0)
		return
	if mt == "fist":
		# sword sheathed across the back; the arm throws a punch along the aim
		var sb := fp(-8, -50) + o
		strokes.stroke(PackedVector2Array([sb, sb + fp(16, 30)]), 3.0, 0.95, 0.25, 0, 1, 0.1, 0.8, 119.0)
		var pe := punch_ext()
		var ad := Vector2(attack_dir.x, attack_dir.y * 0.8).normalized() if pe > 0.0 else fp(0.8, 0.6).normalized()
		var fist := shoulder + Vector2(0, 4) + ad * (11.0 + 16.0 * pe)
		strokes.stroke(PackedVector2Array([shoulder, shoulder.lerp(fist, 0.5) + Vector2(0, 2), fist]), 6.0, 0.7, 0.45, 0, 1, 0.1, 0.7, 101.0)
		wash.blob(fist, 3.4, 3.2, 1.0, 0.95, 0.9, 121.0, 0.12, 0.0, 12)
		return
	var hand := shoulder + Vector2(0, 6) + d * 13.0
	strokes.stroke(PackedVector2Array([shoulder, shoulder.lerp(hand, 0.5) + Vector2(0, 3), hand]), 6.0, 0.7, 0.45, 0, 1, 0.1, 0.7, 101.0)
	var g := d.orthogonal() * 5.0
	if mt == "blade":
		# 刀: broad single-edged blade with a slight curve, ring pommel
		var tip_b := hand + d * 44.0
		var curve := d.orthogonal() * (-3.5 * facing)
		strokes.stroke(PackedVector2Array([hand + d * 3.0, hand + d * 24.0 + curve, tip_b]), 6.5, 1.0, 0.12, 0, 1, 0.05, 0.92, 107.0, 0.9)
		strokes.stroke(PackedVector2Array([hand + d * 5.0 - g * 0.5, hand + d * 30.0 + curve - g * 0.5]), 1.2, 0.5, 0.5, 0, 1, 0.1, 0.6, 108.0)
		strokes.stroke(PackedVector2Array([hand + d * 3.0 - g * 1.1, hand + d * 3.0 + g * 1.1]), 3.0, 1.0, 0.1, 0, 1, 0.2, 0.8, 109.0)
		strokes.stroke(InkBatch.arc(hand - d * 5.0, 2.6, 0.0, TAU * 0.9, 10, 1.0), 1.6, 1.0, 0.2, 0, 1, 0.1, 0.8, 111.0)
		strokes.stroke(PackedVector2Array([hand - d * 7.0, hand - d * 10.0 + Vector2(0, 6), hand - d * 8.0 + Vector2(-2 * facing, 12)]), 2.0, 0.9, 0.3, 1.0, 1, 0.1, 0.5, 113.0)
		return
	# 剑: straight double-edged blade, red tassel. The swift sword is lighter and shorter.
	var blen := 38.0 if mt == "swift" else 46.0
	var tip := hand + d * blen
	strokes.stroke(PackedVector2Array([hand + d * 3.0, tip]), 2.0 if mt == "swift" else 2.6, 1.0, 0.1, 0, 1, 0.05, 0.75, 107.0, 1.0)
	strokes.stroke(PackedVector2Array([hand + d * 3.0 - g, hand + d * 3.0 + g]), 2.4, 1.0, 0.1, 0, 1, 0.2, 0.8, 109.0)
	strokes.stroke(PackedVector2Array([hand - d * 2.0, hand - d * 6.0 + Vector2(0, 6), hand - d * 4.0 + Vector2(-2 * facing, 12)]), 2.0, 0.9, 0.3, 1.0, 1, 0.1, 0.5, 113.0)


# --- cartoon rig: anime-leaning 少年剑修 (young sword cultivator) -----------------------
# About 1 : 5.5 head-to-body. Slim fitted robe with a high collar, an open over-robe whose long
# tails stream behind, dark trousers and boots. Anime face: V-shaped jaw, large eyes with an indigo
# iris and highlights, sharp brows, spiky layered bangs and a long high ponytail with a jade crown.
# Thin, tapered ink outlines instead of the chunky chibi outline.

const OL := 1.1   # outline width for this rig


func _outlined(w: InkBatch, poly: PackedVector2Array, hue: float, ow: float = OL, alpha := 1.0) -> void:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= maxf(1.0, poly.size())
	var outer := PackedVector2Array()
	for q in poly:
		outer.push_back(q + (q - c).normalized() * ow)
	w.fill(outer, I.INK, 0.92)
	w.fill(poly, hue, 1.0, alpha)


## local (facing-right) offsets around a point -> world polygon
func _rel(o: Vector2, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.push_back(o + Vector2(v.x * facing, v.y))
	return out


func _paint_toon() -> void:
	if rig != null:
		return   # the AnimeRig child draws the character in cartoon style
	_paint_toon_brush()


## Brush-painted anime figure (previous version), kept as a fallback when no rig is attached.
func _paint_toon_brush() -> void:
	var speed := vel.length()
	var moving := clampf(speed / move_speed, 0.0, 1.0)
	var bob := sin(t * 2.6) * 0.5 * (1.0 - moving) - absf(sin(walk)) * 2.2 * moving
	var sway := clampf(-vel.x * 0.025, -7.0, 7.0) * facing
	var jit := Vector2(randf_range(-1.5, 1.5), 0) if hurt_flash > 0.15 else Vector2.ZERO
	var o := jit + Vector2(0, bob)
	var trail := 6.0 + 16.0 * moving
	var flap := sin(t * 8.0) * (1.0 + 2.0 * moving)
	var hurt := hurt_flash > 0.15
	var coat_hue := I.RED if hurt else robe_hue

	wash.fill(InkBatch.blob_rim(Vector2(0, 1), 14, 4.0, 2.0, 0.05, 20), I.INDIGO, 1.0, 0.4)

	var hc := fp(1.5, -67) + o          # head centre
	var crown := hc + fp(-1.5, -8.5)
	var hw := sin(t * 6.0) * 1.5 + flap * 0.5

	# --- back layer: ponytail, over-robe tails, back arm -------------------------------------
	var tail_pts := PackedVector2Array([crown + fp(-1, 0), crown + fp(-7 - trail * 0.3, 1 + hw), crown + fp(-13 - trail * 0.6, 8 - hw),
		crown + fp(-17 - trail * 0.85, 18 + hw * 0.6), crown + fp(-18 - trail, 27 - hw * 0.4)])
	strokes.stroke(tail_pts, 4.4 + OL * 2.0, 0.92, 0.0, I.INK, 1.0, 0.1, 0.98, 41.0, 0.8)
	strokes.stroke(tail_pts, 4.4, 1.0, 0.0, I.INK, 1.0, 0.1, 0.98, 41.0, 0.8)
	strokes.stroke(PackedVector2Array([tail_pts[1], tail_pts[2], tail_pts[3]]), 1.0, 1.0, 0.0, I.INDIGO, 0.8, 0.2, 0.6, 42.0, 0.6)
	# long coat tails (split back panel), flutter when running
	var ct := fpa([Vector2(-5, -54) + o, Vector2(-7, -38) + o * 0.6, Vector2(-14 + sway - trail * 0.5, -12 + flap * 0.5),
		Vector2(-20 + sway - trail, -5 + flap), Vector2(-9 + sway - trail * 0.3, -6), Vector2(-2, -36) + o * 0.6])
	_outlined(wash, ct, coat_hue, OL, 0.9)
	strokes.stroke(fpa([Vector2(-6, -38) + o * 0.6, Vector2(-15 + sway - trail * 0.7, -8 + flap * 0.7)]), 0.8, 0.8, 0.0, I.INK, 0.7, 0.1, 0.6, 45.0, 1.0)
	# back arm (slim sleeve) hanging slightly behind
	var bsh := fp(-5, -54) + o
	var belb := bsh + fp(-3 - sway * 0.2, 9)
	var bhand := belb + fp(-1 - trail * 0.15, 9)
	strokes.toon_stroke(PackedVector2Array([bsh, belb, bhand]), 4.2, I.WHITE, OL, 43.0, 0.95, 1.0)
	strokes.stroke(PackedVector2Array([belb.lerp(bhand, 0.55), bhand]), 4.4, 1.0, 0.0, coat_hue, 1.0, 0.1, 0.95, 44.0, 1.0)
	wash.toon_blob(bhand + fp(0, 1.5), 1.5, 1.7, I.SKIN, 4.5, 0.0, 0.9, 1.0, 10)

	# --- legs: long dark trousers + boots ------------------------------------------------------
	var sw := sin(walk) * 8.0 * moving
	var ll := maxf(0.0, -cos(walk)) * 4.0 * moving
	var lr := maxf(0.0, cos(walk)) * 4.0 * moving
	for side in [-1.0, 1.0]:
		var swing: float = sw * side * -1.0
		var lift: float = ll if side < 0.0 else lr
		var hip := fp(2.5 * side, -36) + o * 0.5
		var knee := fp(2.5 * side + swing * 0.55, -18 - lift * 0.5)
		var foot := fp(2.5 * side + swing, -1.5 - lift)
		strokes2.stroke(PackedVector2Array([hip, knee, foot]), 4.0 + OL * 2.0, 0.92, 0.0, I.INK, 1, 0.1, 0.95, 11.0 + side, 1.0)
		strokes2.stroke(PackedVector2Array([hip, knee, foot]), 4.0, 1.0, 0.0, I.INDIGO, 1, 0.1, 0.95, 12.0 + side, 1.0)
		# boot: dark shaft from mid-shin + toe pointing forward
		var shin := knee.lerp(foot, 0.4)
		strokes2.stroke(PackedVector2Array([shin, foot]), 4.6, 1.0, 0.0, I.INK, 1, 0.05, 0.95, 13.0 + side, 1.0)
		strokes2.stroke(PackedVector2Array([foot + fp(-1.5, 0.5), foot + fp(3.5, 1.0)]), 3.4, 1.0, 0.0, I.INK, 1, 0.1, 0.9, 14.0 + side, 1.0)

	# --- torso: fitted white inner robe, over-robe front panels, sash -------------------------
	var torso := fpa([Vector2(-6.5, -54.5) + o, Vector2(-3.5, -57) + o, Vector2(3.5, -57) + o, Vector2(6.5, -54.5) + o, Vector2(5.5, -46) + o * 0.8, Vector2(4.5, -39) + o * 0.6,
		Vector2(6.5, -31) + o * 0.5, Vector2(-6.5, -31) + o * 0.5, Vector2(-4.5, -39) + o * 0.6, Vector2(-5.5, -46) + o * 0.8])
	_outlined(wash2, torso, I.WHITE if not hurt else I.RED, OL, 1.0)
	# front skirt panel of the robe (knee length, split at the side so the legs show)
	var skirt := fpa([Vector2(-1, -33) + o * 0.5, Vector2(6.5, -33) + o * 0.5, Vector2(10 + sway * 0.6, -16 + flap * 0.2), Vector2(3 + sway * 0.6, -14)])
	_outlined(wash2, skirt, coat_hue, OL, 0.92)
	# over-robe: open front edges + shoulders
	var ob := fpa([Vector2(-6.5, -54.5) + o, Vector2(-3.5, -57) + o, Vector2(-1.5, -56.5) + o, Vector2(-1.0, -40) + o * 0.6, Vector2(-5, -33) + o * 0.5, Vector2(-6.5, -45) + o * 0.8])
	wash2.fill(ob, coat_hue, 1.0, 0.9)
	var of := fpa([Vector2(3.5, -56.5) + o, Vector2(4.5, -56.6) + o, Vector2(6.5, -54.5) + o, Vector2(5.5, -46) + o * 0.8, Vector2(5.0, -38) + o * 0.6, Vector2(3.2, -40) + o * 0.6])
	wash2.fill(of, coat_hue, 1.0, 0.9)
	strokes2.stroke(fpa([Vector2(3.5, -56) + o, Vector2(3.2, -40) + o * 0.6]), 0.8, 0.9, 0.0, I.INK, 1, 0.1, 0.9, 5.0, 1.0)
	strokes2.stroke(fpa([Vector2(-1.5, -56) + o, Vector2(-1.0, -40) + o * 0.6]), 0.8, 0.9, 0.0, I.INK, 1, 0.1, 0.9, 5.5, 1.0)
	# high collar + cross fold
	strokes2.toon_stroke(fpa([Vector2(-1.5, -57.5) + o, Vector2(1.5, -53) + o, Vector2(3.0, -49) + o]), 1.4, I.WHITE, 0.7, 6.0, 0.95, 1.0)
	strokes2.stroke(fpa([Vector2(3.5, -57.5) + o, Vector2(2.2, -53) + o]), 0.9, 0.9, 0.0, I.INK, 1, 0.1, 0.9, 6.5, 1.0)
	# sash at the waist (narrow, anime waist) with tails + jade pendant
	var by := -39.0
	strokes2.stroke(fpa([Vector2(-5.2, by) + o * 0.6, Vector2(5.2, by) + o * 0.6]), 3.6, 0.95, 0.0, I.INK, 1, 0.05, 0.95, 7.0, 1.0)
	strokes2.stroke(fpa([Vector2(-4.8, by - 0.3) + o * 0.6, Vector2(4.8, by - 0.3) + o * 0.6]), 2.0, 1.0, 0.0, sash_hue, 1, 0.05, 0.95, 7.5, 1.0)
	for kk in 2:
		var st := Vector2(-4.5, by + kk * 1.2) + o * 0.6
		var w1 := sin(t * 9.0 + kk * 1.3) * 2.0
		var w2 := sin(t * 9.0 + kk * 1.3 + 1.5) * 3.0
		strokes2.toon_stroke(fpa([st, st + Vector2(-trail * 0.5, 4 + w1), st + Vector2(-trail, 10 + w2 + kk * 3)]), 1.6, sash_hue, 0.6, 9.0 + kk, 0.5)
	var jp := fp(4.0, -32) + o * 0.5 + Vector2(sway * 0.15, 0)
	strokes2.stroke(PackedVector2Array([fp(4.0, by + 1) + o * 0.6, jp]), 0.7, 0.9, 0.0, sash_hue, 1, 0.1, 0.9, 8.0, 1.0)
	wash2.toon_blob(jp, 1.4, 1.8, I.CELADON, 8.5, 0.02, 0.7, 1.0, 12)
	strokes2.stroke(PackedVector2Array([jp + Vector2(0, 2), jp + Vector2(sway * 0.2, 6)]), 0.9, 1.0, 0.0, I.RED, 1, 0.1, 0.5, 8.7, 1.0)

	# --- head (layer 3) ----------------------------------------------------------------------------
	strokes3.toon_stroke(PackedVector2Array([fp(1.2, -56.5) + o, fp(1.6, -60.5) + o]), 2.6, I.SKIN, 0.7, 29.0, 0.95, 1.0)
	# face: round cranium at the back, V-shaped jaw to a small chin in front
	var face := _rel(hc, [Vector2(-5.6, 1.5), Vector2(-6.2, -2.5), Vector2(-5.0, -6.0), Vector2(-1.5, -7.6), Vector2(2.5, -7.2),
		Vector2(5.4, -4.6), Vector2(6.3, -1.0), Vector2(6.0, 2.4), Vector2(4.9, 5.4), Vector2(3.2, 7.6), Vector2(1.2, 7.0), Vector2(-2.0, 4.8)])
	_outlined(wash3, face, I.SKIN, OL * 0.9, 1.0)
	# back hair mass (behind the ear) + crown mass
	var back_hair := _rel(hc, [Vector2(-6.8, 4.5), Vector2(-7.6, -1.5), Vector2(-6.6, -6.6), Vector2(-2.6, -9.4), Vector2(2.6, -9.2),
		Vector2(5.6, -6.6), Vector2(4.6, -4.4), Vector2(0.8, -3.6), Vector2(-1.4, -0.6), Vector2(-1.2, 3.6), Vector2(-3.4, 6.4)])
	wash3.fill(back_hair, I.INK, 1.0)
	# spiky layered bangs over the forehead (anime fringe), each a sharp wedge
	var bangs := [
		[Vector2(-0.5, -8.5), Vector2(3.2, -8.8), Vector2(1.6, -3.4)],
		[Vector2(1.8, -8.8), Vector2(5.4, -7.0), Vector2(4.2, -3.0)],
		[Vector2(3.8, -7.8), Vector2(6.8, -4.8), Vector2(6.9, -1.2)],
		[Vector2(-1.6, -7.6), Vector2(1.0, -7.0), Vector2(-0.6, -2.4)],
	]
	for b in bangs:
		wash3.fill(_rel(hc, b), I.INK, 1.0)
	# side lock hanging along the cheek to the jaw
	strokes3.stroke(_rel(hc, [Vector2(0.4, -5.5), Vector2(0.0, 0.0), Vector2(0.8, 6.0)]), 2.2, 1.0, 0.0, I.INK, 1, 0.1, 0.4, 17.0, 1.0)
	# back spikes
	for k in 3:
		var base := Vector2(-6.0 + k * 0.4, -4.0 + k * 3.2)
		wash3.fill(_rel(hc, [base + Vector2(0, -2.2), base + Vector2(-3.4 - k * 0.6 - trail * 0.08, 1.0 + k), base + Vector2(0.4, 1.8)]), I.INK, 1.0)
	# hair sheen (indigo highlight band)
	strokes3.stroke(_rel(hc, [Vector2(-4.6, -5.0), Vector2(-1.5, -7.0), Vector2(1.8, -7.2)]), 0.9, 1.0, 0.0, I.INDIGO, 0.85, 0.3, 0.5, 18.0, 1.0)
	if hat:
		var hcc := hc + Vector2(0, -6)
		var hp := PackedVector2Array([hcc + Vector2(-16, 1), hcc + Vector2(0, -11), hcc + Vector2(16, 1), hcc + Vector2(0, 3.5)])
		wash3.tint_poly(hp, I.OCHRE, 0.8, 1.6)
		strokes3.stroke(PackedVector2Array([hcc + Vector2(-7, -3), hcc + Vector2(0, -9.5), hcc + Vector2(7, -3)]), 1.0, 0.8, 0.0, I.INK, 1, 0.1, 0.9, 40.0, 1.0)
	else:
		# topknot + gold/jade crown + hairpin, thin ribbon streaming back
		wash3.toon_blob(crown + fp(0, 0.8), 2.8, 2.2, I.INK, 2.0, 0.02, 0.6, 1.0, 14)
		var cr := _rel(crown, [Vector2(-2.4, 0.2), Vector2(-1.8, -2.6), Vector2(0, -3.6), Vector2(1.8, -2.6), Vector2(2.4, 0.2)])
		_outlined(wash3, cr, I.OCHRE, 0.7, 1.0)
		strokes3.toon_stroke(PackedVector2Array([crown + fp(-5, -1.2), crown + fp(5, -2.0)]), 1.0, I.WHITE, 0.6, 20.0, 0.95, 1.0)
		var rb := crown + fp(-2.0, 0)
		strokes3.stroke(PackedVector2Array([rb, rb + fp(-4 - trail * 0.3, 3 + hw), rb + fp(-7 - trail * 0.45, 7 - hw)]), 0.8, 1.0, 0.0, sash_hue, 1, 0.1, 0.4, 15.0, 1.0)

	# face details: sharp brows, large anime eyes (near eye big, far eye narrower), tiny nose + mouth
	var e_near := hc + fp(3.9, -0.2)
	var e_far := hc + fp(0.3, -0.4)
	if hurt_flash > 0.0:
		for e in [e_near, e_far]:
			strokes3.stroke(PackedVector2Array([e + fp(-1.3, -1.3), e + fp(0.9, 0), e + fp(-1.3, 1.3)]), 0.9, 1.0, 0.0, I.INK, 1, 0.1, 0.9, 19.0, 1.0)
	else:
		var blink := 0.12 if fposmod(t, 3.3) < 0.12 else 1.0
		var focus := 0.85 if state == "attack" or state == "cast" else 1.0   # narrowed eyes when striking
		for k in 2:
			var e: Vector2 = e_near if k == 0 else e_far
			var ew := 1.55 if k == 0 else 1.0
			var eh := 2.3 * blink * focus
			if blink > 0.5:
				wash3.fill(_rel(e, [Vector2(-ew, -eh * 0.6), Vector2(ew, -eh * 0.7), Vector2(ew * 0.9, eh * 0.55), Vector2(-ew, eh * 0.5)]), I.WHITE, 1.0)
				wash3.fill(InkBatch.blob_rim(e + fp(0.3, 0.2), ew * 0.78, eh * 0.6, 0.0, 0.0, 12), I.INK, 1.0)
				wash3.fill(InkBatch.blob_rim(e + fp(0.3, 0.6), ew * 0.6, eh * 0.38, 0.0, 0.0, 10), I.RED if hurt else I.INDIGO, 1.0)
				wash3.fill(InkBatch.blob_rim(e + fp(0.6, -0.7), 0.45, 0.5, 0.0, 0.0, 8), I.WHITE, 1.0)
			# heavy upper lash line with a flick at the outer corner
			strokes3.stroke(_rel(e, [Vector2(-ew - 0.3, -eh * 0.45), Vector2(0, -eh * 0.72), Vector2(ew + 0.5, -eh * 0.62), Vector2(ew + 1.1, -eh * 0.3)]), 1.1, 1.0, 0.0, I.INK, 1, 0.1, 0.7, 19.5 + k, 1.0)
		# sharp brows, angled up toward the temple
		strokes3.stroke(_rel(e_near, [Vector2(-1.6, -3.4), Vector2(0.4, -4.2), Vector2(2.4, -4.4)]), 0.9, 1.0, 0.0, I.INK, 1, 0.05, 0.6, 20.5, 1.0)
		strokes3.stroke(_rel(e_far, [Vector2(-1.0, -3.3), Vector2(0.8, -3.9)]), 0.8, 1.0, 0.0, I.INK, 1, 0.05, 0.6, 20.7, 1.0)
	strokes3.stroke(_rel(hc, [Vector2(5.6, 2.2), Vector2(5.9, 3.0)]), 0.6, 0.8, 0.0, I.INK, 0.7, 0.1, 0.9, 21.5, 1.0)
	if state == "attack" or state == "cast" or state == "hurt":
		wash3.fill(_rel(hc, [Vector2(3.4, 5.0), Vector2(5.0, 4.8), Vector2(4.3, 6.0)]), I.RED, 1.0)
	else:
		strokes3.stroke(_rel(hc, [Vector2(3.6, 5.2), Vector2(4.8, 5.0)]), 0.6, 0.9, 0.0, I.INK, 1, 0.1, 0.9, 21.0, 1.0)

	# --- front arm: sword / fist / empty ---------------------------------------------------------
	var a_sw := sword_angle()
	var d := Vector2(cos(a_sw), sin(a_sw) * 0.8)
	var shoulder := fp(5.5, -54) + o
	var hand := shoulder + Vector2(0, 4) + d * 13.0
	if not armed:
		var hd := fp(0.3, 1.0).normalized()
		var h2 := shoulder + Vector2(0, 3) + hd * 14.0
		strokes3.toon_stroke(PackedVector2Array([shoulder, shoulder.lerp(h2, 0.5), h2]), 4.2, I.WHITE, OL, 25.0, 0.95, 1.0)
		strokes3.stroke(PackedVector2Array([shoulder.lerp(h2, 0.6), h2]), 4.4, 1.0, 0.0, coat_hue, 1, 0.1, 0.95, 26.0, 1.0)
		wash3.toon_blob(h2 + Vector2(0, 1.2), 1.5, 1.7, I.SKIN, 4.0, 0.0, 0.9, 1.0, 10)
		return
	if martial_type() == "fist":
		# sword sheathed across the back, a fist punching along the aim
		var sb := fp(-6, -60) + o
		var se := sb + fp(13, 34)
		strokes2.toon_stroke(PackedVector2Array([sb, se]), 2.4, I.OCHRE, 0.8, 33.0, 0.95, 1.0)
		var pe := punch_ext()
		var ad := Vector2(attack_dir.x, attack_dir.y * 0.8).normalized() if pe > 0.0 else fp(1, 0.6).normalized()
		var fist := shoulder + Vector2(0, 3) + ad * (11.0 + 16.0 * pe)
		strokes3.toon_stroke(PackedVector2Array([shoulder, shoulder.lerp(fist, 0.5) + Vector2(0, 1), fist]), 4.2, I.WHITE, OL, 25.0, 0.95, 1.0)
		strokes3.stroke(PackedVector2Array([fist - ad * 4.0, fist - ad * 1.0]), 4.6, 1.0, 0.0, coat_hue, 1, 0.1, 0.95, 34.0, 1.0)
		wash3.toon_blob(fist, 2.2, 2.0, I.SKIN, 4.0, 0.0, 0.9, 1.0, 10)
		return
	strokes3.toon_stroke(PackedVector2Array([shoulder, shoulder.lerp(hand, 0.5) + Vector2(0, 2), hand]), 4.2, I.WHITE, OL, 25.0, 0.95, 1.0)
	strokes3.stroke(PackedVector2Array([hand - d * 4.5, hand - d * 1.5]), 4.4, 1.0, 0.0, coat_hue, 1, 0.1, 0.95, 26.0, 1.0)
	wash3.toon_blob(hand, 1.7, 1.7, I.SKIN, 4.0, 0.0, 0.9, 1.0, 10)
	# slim jian: long blade, small guard, red tassel
	var tip := hand + d * 52.0
	strokes3.stroke(PackedVector2Array([hand + d * 2.5, tip]), 2.2 + OL * 2.0, 0.92, 0.0, I.INK, 1, 0.05, 0.92, 27.0, 1.0)
	strokes3.stroke(PackedVector2Array([hand + d * 2.5, tip]), 2.2, 1.0, 0.0, I.WHITE, 1, 0.05, 0.92, 27.5, 1.0)
	strokes3.stroke(PackedVector2Array([hand + d * 5.0, hand + d * 40.0]), 0.5, 0.6, 0.0, I.INDIGO, 0.8, 0.1, 0.8, 27.8, 1.0)
	var g := d.orthogonal() * 3.6
	strokes3.stroke(PackedVector2Array([hand + d * 2.5 - g, hand + d * 2.5 + g]), 2.0, 1.0, 0.0, I.OCHRE, 1, 0.2, 0.95, 29.0, 1.0)
	strokes3.stroke(PackedVector2Array([hand - d * 2.0, hand - d * 5.0 + Vector2(0, 5), hand - d * 3.0 + Vector2(-2 * facing, 11)]), 1.3, 1.0, 0.0, I.RED, 1, 0.1, 0.5, 31.0, 1.0)
