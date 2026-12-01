## Prototype entry point: builds the painted world, runs combat, waves, camera, post-process.
extends Node2D

const ARENA := Rect2(-1100, 125, 2200, 445)
const CAM_Y := 330.0
const CAM_ZOOM := 0.66   # pulled well back: characters read at about 3/4 of the old size

var world: Node2D
var decals: InkDecals
var fx: InkFX
var player: Player
var hud: UIKit.HudCard
var marks: StatusMarks
var combat_bar: CombatBar
var cam: Camera2D
var enemies: Array = []
var props: Array = []
var layers: Array = []
var shake := 0.0
var wave := 0
var kills := 0
var spawn_queue: Array = []
var spawn_timer := 0.0
var autoplay := false
var ai_t := 0.0
var ai_attack_t := 0.0
var info_label: Label
var hint_label: Label
var pm: ShaderMaterial
var popups: Node2D
var zone_waves: Array = []
var zone_name := "青石郊野"
var zone_type := "field"
var zone_tier := 0
var boss_title := ""
var boss_mult := 1.0
var boss: InkBoss = null
var boss_ui: Control
var boss_fill: ColorRect
var boss_chunk: ColorRect
var boss_name_l: Label
var boss_rage_l: Label
var boss_shown := 0.0
var letterbox: Array = []
var intro_active := false
var boss_dying := false
var slowmo := false
var cam_focus := Vector2.INF
var danger := 0.0
const BAR_W := 560.0
const EXP_MULT := [1, 3, 7, 16, 35]
var leaving := false
var last_gs_martial := ""
var told_full := false
var banner: Label
var menu: PlayerMenu


func _exit_tree() -> void:
	Cursors.apply("pointer")


func _ready() -> void:
	autoplay = GS.autoplay
	if autoplay:
		seed(20261130)
	else:
		randomize()
	var zl := GS.location(GS.current_zone)
	if not zl.is_empty():
		zone_name = zl.name
		zone_type = zl.type
		zone_tier = zl.tier
		boss_title = zl.get("boss", "")
		boss_mult = zl.get("boss_mult", 1.0)
	zone_waves = GameData.WILD_WAVES if zone_type == "wild" else GameData.FIELD_WAVES
	if zone_type == "lair":
		zone_waves = GameData.LAIR_WAVES
	if zone_type == "field" and boss_title != "":
		zone_waves = zone_waves + [GameData.FIELD_BOSS_WAVE]

	# backdrop: sky + three mountain layers (parallax handled in _process)
	var sky := InkSky.new()
	_add_layer(sky, 0.05)
	_add_layer(_mountain(11, 30.0, 110.0, 190.0, 0.16, 170.0, false, false), 0.12)
	_add_layer(_mountain(23, 70.0, 70.0, 140.0, 0.32, 120.0, true, false), 0.3)
	_add_layer(_mountain(37, 112.0, 35.0, 85.0, 0.48, 50.0, true, true), 0.55)

	decals = InkDecals.new()
	add_child(decals)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_scatter_props()

	player = Player.new()
	player.game = self
	player.position = Vector2(0, 380)
	player.realm = GS.realm
	player.apply_realm(false)
	player.hp = GS.hp
	player.martial = GS.martial
	player.ultimate = GS.ultimate
	player.movement = GS.movement
	world.add_child(player)

	fx = InkFX.new()
	fx.game = self
	fx.z_index = 10
	add_child(fx)
	marks = StatusMarks.new()
	marks.game = self
	marks.z_index = 11
	add_child(marks)

	cam = Camera2D.new()
	cam.position = Vector2(0, CAM_Y)
	cam.zoom = Vector2(CAM_ZOOM, CAM_ZOOM)
	add_child(cam)
	cam.make_current()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 4
	add_child(hud_layer)
	hud = UIKit.HudCard.new(true)
	hud_layer.add_child(hud)
	hint_label = UIKit.label(hud_layer, "WASD 移动 · 左键 攻击 · 右键 绝技 · 空格 身法 · C 角色 · Esc 撤退", Vector2(0, 692), 12, UIKit.SUB_COL)
	hint_label.size = Vector2(1262, 20)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combat_bar = CombatBar.new()
	combat_bar.game = self
	hud_layer.add_child(combat_bar)
	info_label = hud.info
	_build_boss_ui()
	popups = Node2D.new()
	popups.z_index = 30
	add_child(popups)

	banner = UIKit.world_label(hud_layer, zone_name, Vector2(0, 236), 56)
	var sub_t := "%s · %s境妖兽出没%s" % ["荒野" if zone_type == "wild" else "郊野", GameData.REALMS[zone_tier].name, ("  ·  首领「%s」盘踞" % boss_title) if boss_title != "" else ""]
	if zone_type == "lair":
		sub_t = "妖王巢穴 · %s境妖王「%s」独踞于此" % [GameData.REALMS[zone_tier].name, boss_title]
	var sub := UIKit.label(hud_layer, sub_t, Vector2(0, 312), 18, UIKit.SUB_COL)
	sub.size = Vector2(1280, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tw2 := create_tween()
	tw2.tween_interval(1.8)
	tw2.tween_property(sub, "modulate:a", 0.0, 0.6)
	banner.size = Vector2(1280, 60)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", UIKit.RED_COL)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	menu = PlayerMenu.new()
	add_child(menu)
	GS.add_post(self)

	_next_wave()


func _add_layer(n: Node2D, factor: float) -> void:
	add_child(n)
	layers.append([n, factor])


func _mountain(sd: int, base_y: float, hmin: float, hmax: float, dark: float, fade: float, ridge: bool, cun: bool) -> InkMountains:
	var m := InkMountains.new()
	m.seed_i = sd
	m.base_y = base_y
	m.h_min = hmin
	m.h_max = hmax
	m.dark = dark
	m.fade = fade
	m.ridge_strokes = ridge
	m.cun = cun
	return m


func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots: Array = []
	var plan := [["pine", 5], ["plum", 3], ["rock", 7], ["grass", 26]]
	for entry in plan:
		for i in entry[1]:
			for attempt in 30:
				var p := Vector2(rng.randf_range(ARENA.position.x + 40, ARENA.end.x - 40), rng.randf_range(ARENA.position.y + 10, ARENA.end.y - 10))
				if entry[0] == "pine" or entry[0] == "plum":
					# trees mostly along the back edge and far sides, keeping the fighting ground open
					p.y = rng.randf_range(ARENA.position.y + 5, ARENA.position.y + 60) if rng.randf() < 0.8 else p.y
				if absf(p.x) < 320 and absf(p.y - 380) < 150 and entry[0] != "grass":
					continue
				var ok := true
				for s in spots:
					if p.distance_to(s) < (60.0 if entry[0] != "grass" else 25.0):
						ok = false
						break
				if ok:
					spots.append(p)
					var pr := InkProp.new()
					pr.kind = entry[0]
					pr.seed_i = rng.randi()
					pr.position = p
					pr.radius = {"pine": 14.0, "plum": 12.0, "rock": 40.0, "grass": 0.0}[entry[0]]
					world.add_child(pr)
					if pr.kind != "grass":
						props.append(pr)
					break


# --- world helpers ----------------------------------------------------------

func resolve_position(p: Vector2, r: float) -> Vector2:
	for pr in props:
		var rr: float = pr.radius + r
		if rr <= 0.0:
			continue
		var d: Vector2 = p - pr.position
		d.y *= 2.0  # ground is seen at an angle
		var l := d.length()
		if l < rr and l > 0.001:
			d = d / l * rr
			d.y *= 0.5
			p = pr.position + d
	p.x = clampf(p.x, ARENA.position.x, ARENA.end.x)
	p.y = clampf(p.y, ARENA.position.y, ARENA.end.y)
	return p


func iso_dist(a: Vector2, b: Vector2) -> float:
	var d := b - a
	d.y *= 1.6
	return d.length()


# --- loop -------------------------------------------------------------------

func _process(delta: float) -> void:
	if leaving:
		return
	if Input.is_action_just_pressed("back") and not get_tree().paused:
		_leave("已撤退")
		return
	if Input.is_action_just_pressed("qi_pill"):
		use_qi_pill()
	player.movement = GS.movement
	if GS.martial != last_gs_martial:
		player.martial = GS.martial    # changed from the Skills page
	if not GS.can_use_martial(player.martial) and not GS.usable_martials().is_empty():
		player.martial = GS.usable_martials()[0]   # realm too low for this skill
	GS.martial = player.martial
	last_gs_martial = GS.martial
	GS.hp = player.hp
	if intro_active or boss_dying:
		player.move = Vector2.ZERO
	elif autoplay:
		_ai(delta)
	else:
		_read_input()

	# separation
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a: InkBeast = enemies[i]
			var b: InkBeast = enemies[j]
			var d := b.position - a.position
			var md := a.radius + b.radius + 6.0
			if d.length() < md and d.length() > 0.01:
				var push := d.normalized() * (md - d.length()) * 0.5
				a.position -= push
				b.position += push

	# 血印 fades
	for en in enemies:
		if en.blood > 0:
			en.blood_t -= delta
			if en.blood_t <= 0.0:
				en.blood = 0

	# sword-qi hits
	for e in fx.effects:
		if e.type == "fsword":
			for en in enemies.duplicate():
				if en.state == "spawn" or e.hits.has(en):
					continue
				if (en.position + Vector2(0, -26 * en.size)).distance_to(e.p) < 26.0 * en.size + 10.0 * e.get("size", 1.0):
					e.hits.append(en)
					damage_enemy(en, e.dmg, (e.v as Vector2).normalized(), 200.0 if e.get("pierce", true) else 90.0)
					if not e.get("pierce", true):
						e.t = e.life   # light swords stop at the first enemy
						break
			continue
		if e.type != "qi":
			continue
		for en in enemies.duplicate():
			if en.state == "spawn" or e.hits.has(en):
				continue
			if (en.position + Vector2(0, -26 * en.size)).distance_to(e.p) < 50.0 * en.size + 10.0:
				e.hits.append(en)
				damage_enemy(en, 16.0, (e.v as Vector2).normalized(), 330.0)
				hitstop(0.04)

	# spawning
	if intro_active or boss_dying:
		pass
	elif spawn_queue.size() > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = 0.35
			_spawn(spawn_queue.pop_front())
	elif enemies.is_empty():
		if not zone_waves.is_empty() and wave >= zone_waves.size():
			_leave("%s 已肃清！" % zone_name)
		else:
			_next_wave()

	# camera follow + shake + parallax
	var half_w := 640.0 / cam.zoom.x - 160.0
	var tx := clampf(player.position.x, minf(0.0, ARENA.position.x + half_w), maxf(0.0, ARENA.end.x - half_w))
	var ty := CAM_Y
	var tz := CAM_ZOOM
	if cam_focus != Vector2.INF:
		tx = clampf(cam_focus.x, ARENA.position.x + 480, ARENA.end.x - 480)
		ty = CAM_Y + (cam_focus.y - 380.0) * 0.5
		tz = 0.82
	var k := 1.0 - exp(-4.0 * delta)
	cam.position.x = lerpf(cam.position.x, tx, k)
	cam.position.y = lerpf(cam.position.y, ty, k)
	cam.zoom = cam.zoom.lerp(Vector2(tz, tz), k)
	shake = maxf(0.0, shake - delta * 40.0)
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for l in layers:
		l[0].position.x = cam.position.x * (1.0 - l[1])

	_update_boss_ui(delta)
	# reticle while fighting; brush pointer over the skill bar or when a menu pauses the game
	Cursors.apply("pointer" if combat_bar.hovering() or leaving else "aim")
	hud.refresh(player.qi / player.max_qi)
	if player.shield > 0.0:
		hud.hp_l.text += "  ·  盾 %d" % int(ceil(player.shield))
	var wv := "第 %d / %d 波" % [mini(wave, zone_waves.size()), zone_waves.size()]
	info_label.text = "%s · %s    斩妖 %d" % [zone_name, wv, kills]
	if GS.post_mat:
		GS.post_mat.set_shader_parameter("danger", danger)
	if player.hp <= 0.0:
		_player_down()


func use_qi_pill() -> void:
	if GS.count("qi_pill") <= 0 or player.qi >= player.max_qi:
		return
	GS.add_item("qi_pill", -1)
	player.qi = minf(player.max_qi, player.qi + 60.0)
	GS.sfx("coin", -4.0, 0.05, 1.4)
	popup(player.position + Vector2(-30, -120), "真气 +60", UIKit.QI_COL)


func _read_input() -> void:
	player.move = Input.get_vector("left", "right", "up", "down")
	var mouse_atk := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if Input.is_action_pressed("attack") and not (mouse_atk and combat_bar.hovering()):
		if mouse_atk:
			var m := get_global_mouse_position() - (player.position + Vector2(0, -50))
			if m.length() > 1.0:
				player.aim = m.normalized()
		player.try_attack()
	if Input.is_action_just_pressed("dash"):
		player.try_dash(get_global_mouse_position() - (player.position + Vector2(0, -44)))
	# 1-5: switch between the martial skills you know AND your realm allows
	var usable := GS.usable_martials()
	for k in 5:
		if Input.is_action_just_pressed("martial_%d" % (k + 1)) and k < usable.size():
			player.martial = usable[k]
	if Input.is_action_just_pressed("burst"):
		player.try_burst()


## Simple bot so the prototype can play itself for screenshots / video capture.
func _ai(delta: float) -> void:
	ai_t += delta
	player.hp = maxf(player.hp, player.max_hp * 0.4)
	player.qi = minf(player.max_qi, player.qi + 10.0 * delta)
	# show off every usable martial skill, cycling every 7 s
	var ms := GS.usable_martials()
	if not ms.is_empty():
		player.martial = ms[int(ai_t / 7.0) % ms.size()]
	var target: InkBeast = null
	var best := 1e9
	var near := 0
	for e in enemies:
		var d := iso_dist(player.position, e.position)
		if d < best:
			best = d
			target = e
		if d < 170.0:
			near += 1
	if boss and is_instance_valid(boss) and boss.skill != "":
		var away := player.position - boss.position
		if boss.skill == "charge":
			player.move = boss.charge_dir.orthogonal() * signf(boss.charge_dir.orthogonal().dot(away) + 0.01)
			if boss.sk_t > 0.6 and boss.sk_t < 0.8:
				player.try_dash()
			return
		if boss.skill == "rain":
			player.move = Vector2(signf(sin(ai_t * 0.4)), signf(380.0 - player.position.y) * 0.6).normalized()
			return
	if target == null:
		player.move = (Vector2(sin(ai_t * 0.5) * 200, 360) - player.position).limit_length(1.0) * 0.6
		return
	var to := target.position - player.position
	var mt := player.martial_type()
	var want := 260.0 if mt == "sword" or mt == "swift" else (95.0 if mt == "blade" else 70.0)
	if best > want + 40.0:
		player.move = to.normalized().rotated(sin(ai_t * 1.3) * 0.3)
	elif best < want - 60.0:
		player.move = -to.normalized().rotated(sin(ai_t) * 0.6)
	else:
		player.move = to.normalized().orthogonal() * 0.5 * signf(sin(ai_t * 0.7))
	player.aim = to.normalized()
	if target.state == "windup" and best < 150.0 and randf() < 0.1:
		player.move = -to.normalized().orthogonal()
		player.try_dash()
	elif near >= 3 and player.qi >= 50.0 and fmod(ai_t, 6.0) > 4.0:
		player.try_burst()
	elif ((mt == "sword" or mt == "swift") and best < 480.0) or (mt == "blade" and best < 170.0) or best < 130.0:
		player.try_attack()


# --- combat -----------------------------------------------------------------

## 惊雷拳影: every enemy the rushing fist passes through takes one heavy hit.
func on_player_fdash() -> void:
	var mv: Dictionary = GameData.MOVEMENT[player.movement]
	for e in enemies.duplicate():
		if e.state == "spawn" or player.fdash_hits.has(e):
			continue
		if iso_dist(player.position, e.position) < mv.width + e.radius * 0.5:
			player.fdash_hits.append(e)
			damage_enemy(e, player.atk * mv.dmg, player.dash_dir, 460.0)
			GS.sfx("fist_hit", 2.0, 0.05, 0.8)
			shake = maxf(shake, 9.0)
			hitstop(0.035)


func on_player_fdash_end(kind: String = "fist") -> void:
	if kind == "sword":
		# 御剑掠影: on landing the sword qi splits into a fan of light flying swords
		var mv: Dictionary = GameData.MOVEMENT[player.movement]
		var n := int(mv.swords)
		for i in n:
			var d := player.dash_dir.rotated(lerpf(-mv.spread, mv.spread, float(i) / maxf(1.0, n - 1)))
			fx.add_fsword(player.position + Vector2(0, -50) + d * 26.0, d, player.atk * mv.dmg, 1200.0, 460.0, false, 0.8)
		GS.sfx("sword_fly", -2.0, 0.08, 1.15)
		fx.add_ring(player.position + Vector2(0, -20), 26.0)
		return
	fx.add_ring(player.position + Vector2(0, -44), 30.0)
	fx.add_drops(player.position, player.dash_dir, 8, 0.0, 300.0)
	decals.add_blot(player.position, 26.0, 0.8)


## 断岳刀法: fan-shaped cut in front of the player, damage lands mid-swing.
func on_player_blade(combo: int) -> void:
	var m: Dictionary = GameData.MARTIAL[player.martial]
	var reach: float = m.reach * (1.15 if combo == 3 else 1.0)
	var half: float = m.arc * 0.5
	var dmg: float = player.atk * m.dmg * (1.25 if combo == 3 else 1.0)
	var c := player.position + Vector2(0, -36)
	var ang := player.attack_dir.angle()
	fx.add_slash(c, player.swing_a0, player.swing_a1, combo, reach * 0.95)
	var any := false
	for e in enemies.duplicate():
		if e.state == "spawn":
			continue
		var d: Vector2 = e.position - player.position
		if iso_dist(player.position, e.position) > reach + e.radius * e.size * 0.5:
			continue
		if absf(angle_difference(ang, d.angle())) > half:
			continue
		damage_enemy(e, dmg, d.normalized(), 300.0 if combo < 3 else 460.0)
		any = true
		# 血印: a chance to leave a blood mark (the 3rd cut of a combo doubles the chance)
		if is_instance_valid(e) and e.hp > 0.0 and randf() < m.get("mark_chance", 0.0) * (2.0 if combo == 3 else 1.0):
			e.blood = mini(3, e.blood + 1)
			e.blood_t = 6.0
			popup(e.position + Vector2(-20, -90 * e.size), "血印 ×%d" % e.blood, Color(0.75, 0.1, 0.1), 16)
	if any:
		GS.sfx("hit_slash", 2.0, 0.05, 0.8)
		hitstop(0.06 if combo < 3 else 0.1)
		shake = maxf(shake, 7.0 if combo < 3 else 12.0)


func on_player_fist(combo: int) -> void:
	var m: Dictionary = GameData.MARTIAL[player.martial]
	var centers: Array = []
	for d in player.fist_dirs():
		centers.append(player.position + d * m.reach)
	var dmg: float = player.atk * m.dmg * (1.3 if combo == 3 else 1.0)
	var any := false
	for e in enemies.duplicate():
		if e.state == "spawn":
			continue
		var inside := false
		for c in centers:
			if iso_dist(c, e.position) <= m.radius + e.radius * 0.6:
				inside = true
		if not inside:
			continue
		damage_enemy(e, dmg, (e.position - player.position).normalized(), 380.0 if combo < 3 else 520.0)
		any = true
	if any:
		match String(m.get("faction", "heavy")):
			"chain":
				player.add_momentum(2 if combo == 3 else 1)
			_:
				# 护盾: each landed hit has a chance (certain on the 3rd blow) to add N shield points
				if randf() < float(m.get("shield_chance", 0.5)) or combo == 3:
					var pts := roundf(player.atk * float(m.get("shield_gain", 1.0)))
					player.add_shield(pts)
					popup(player.position + Vector2(-24, -150), "护盾 +%d" % int(pts), UIKit.JADE, 16)
		GS.sfx("fist_hit", 0.0 if combo < 3 else 2.0, 0.06, 1.0 if combo < 3 else 0.85)
		hitstop(0.06 if combo < 3 else 0.1)
		shake = maxf(shake, 6.0 if combo < 3 else 11.0)


func popup(pos: Vector2, text: String, col: Color, size: int = 20) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.98, 0.96, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos + Vector2(randf_range(-14, 4), 0)
	popups.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	tw.tween_callback(l.queue_free)


func gain_exp(n: int) -> void:
	GS.gain_exp(n)
	player.exp_pts = GS.exp_pts
	if GS.last_stage_msg != "":
		player.apply_realm(false)
		popup(player.position + Vector2(-200, -190), GS.last_stage_msg, UIKit.RED_COL, 22)
	if GS.cultivation_full() and not told_full:
		told_full = true
		var msg := "修为圆满！服用%s即可突破（C · 修炼）" % GameData.ITEMS[GS.break_pill()].name if GS.break_pill() != "" else "修为圆满"
		popup(player.position + Vector2(-220, -160), msg, UIKit.RED_COL, 22)


func _drops(e: InkBeast) -> void:
	var d: Dictionary = GameData.DROPS.get(e.kind, {"stones": [1, 1], "items": []})
	var st := randi_range(d.stones[0], d.stones[1]) * (1 + zone_tier * 2)
	GS.stones += st
	GS.sfx("coin", 0.0, 0.05)
	var text := "灵石 +%d" % st
	for it in d.items:
		var id: String = it[0]
		if id == "__break_pill":
			id = ("pill_break_%d" % (zone_tier + 1)) if zone_tier < GameData.REGION_MAX_REALM else "focus_pill"
		if randf() < it[1]:
			GS.add_item(id, 1)
			text += "   " + GameData.ITEMS[id].name
	popup(e.position + Vector2(-40, -90 * e.size), text, Color(0.24, 0.40, 0.36), 22 if e is InkBoss else 16)


func _leave(text: String) -> void:
	if leaving:
		return
	leaving = true
	GS.hp = maxf(1.0, player.hp)
	banner.text = text
	banner.modulate.a = 1.0
	create_tween().tween_property(self, "danger", 0.0, 1.0)
	await get_tree().create_timer(2.0, true, false, true).timeout
	Engine.time_scale = 1.0
	GS.go_map()


func on_player_burst() -> void:
	GS.sfx("burst")
	fx.add_burst(player.position + Vector2(0, -10))
	fx.add_drops(player.position, Vector2.UP, 14, 0.0, 380.0, 1.2)
	decals.add_blot(player.position, 60.0, 0.6)
	shake = 16.0
	hitstop(0.08)
	# 释放: unleash all stored 势 at once
	var u: Dictionary = GameData.ULTIMATES[player.ultimate]
	var stacks := player.momentum
	player.momentum = 0
	var radius: float = u.radius + 6.0 * stacks
	var bonus := player.atk * 0.5 * stacks
	if stacks > 0:
		popup(player.position + Vector2(-60, -170), "释放 · 势 ×%d" % stacks, Color(0.75, 0.12, 0.1), 26)
		fx.add_ring(player.position + Vector2(0, -20), radius * 0.55, 1.0)
		fx.add_ring(player.position + Vector2(0, -20), radius * 0.85, 1.0)
		fx.add_drops(player.position, Vector2.UP, 6 + stacks, 1.0, 420.0, 1.3)
		shake = 16.0 + stacks * 0.5
	for e in enemies.duplicate():
		if e.state == "spawn":
			continue
		if iso_dist(player.position, e.position) < radius:
			damage_enemy(e, player.atk * u.dmg + bonus, (e.position - player.position).normalized(), 520.0 + stacks * 10.0)


func damage_enemy(e: InkBeast, dmg: float, dir: Vector2, kb: float) -> void:
	dmg *= 1.0 + 0.12 * e.blood    # 血印: marked targets take more damage
	e.hp -= dmg
	popup(e.position + Vector2(0, -60 * e.size), str(int(round(dmg))), Color(0.6, 0.08, 0.08) if e.blood > 0 else Color(0.12, 0.12, 0.18), 18 if dmg < 15 else 24)
	if e == boss:
		boss_shown = maxf(boss_shown, 0.0)
	e.hurt(dir * kb / sqrt(e.size))
	GS.sfx("hit_slash", -2.0 if e.size < 1.5 else 0.0, 0.08, 1.15 / sqrt(e.size))
	fx.add_drops(e.position, dir, 7, 0.0, 280.0)
	fx.add_ring(e.position + Vector2(0, -26 * e.size) + Vector2(randf_range(-20, 20), randf_range(-20, 10)) * (e.size - 1.0), minf(22.0 * e.size, 36.0))
	if e.hp <= 0.0:
		_kill(e, dir)


func _kill(e: InkBeast, dir: Vector2) -> void:
	enemies.erase(e)
	if e is InkBoss:
		_boss_death(e)
	kills += 1
	if GameData.KILLS_GIVE_CULTIVATION:
		gain_exp(e.exp_val)
	_drops(e)
	fx.add_dissolve(e.position, e.facing, e.size)
	GS.sfx("enemy_die", 0.0, 0.1, 1.2 / sqrt(e.size))
	fx.add_drops(e.position, dir, 16, 0.0, 380.0, 1.3)
	fx.add_drops(e.position, -dir, 4, 1.0, 160.0)
	decals.add_blot(e.position + dir * 10.0, 30.0 * e.size, 0.95)
	shake = maxf(shake, 8.0)
	e.queue_free()


func on_enemy_hits_player(e: InkBeast) -> void:
	var dir := (player.position - e.position).normalized()
	if player.take_hit(e.atk, dir):
		GS.sfx("player_hurt")
		popup(player.position + Vector2(0, -110), _hurt_text(), Color(0.85, 0.2, 0.15), 20)
		fx.add_drops(player.position, dir, 9, 1.0, 260.0)
		fx.add_ring(player.position + Vector2(0, -50), 24.0, 1.0)
		shake = 12.0
		hitstop(0.07)


func _hurt_text() -> String:
	if player.last_hit_shielded and player.last_hit_dmg <= 0.0:
		return "护盾 -%d" % int(round(player.last_hit_absorbed))
	return "-%d" % int(round(player.last_hit_dmg)) + (("  护盾 -%d" % int(round(player.last_hit_absorbed))) if player.last_hit_shielded else "")


func _player_down() -> void:
	if leaving:
		return
	decals.add_blot(player.position, 70.0, 0.9, 1.0)
	player.hp = GS.max_hp() * 0.3
	_leave("力竭败退……")


func hitstop(dur: float) -> void:
	if slowmo:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(dur, true, false, true).timeout
	if not slowmo:
		Engine.time_scale = 1.0


# --- waves ------------------------------------------------------------------

func _next_wave() -> void:
	wave += 1
	spawn_queue = zone_waves[mini(wave - 1, zone_waves.size() - 1)].duplicate()
	if not spawn_queue.has("boss") and not spawn_queue.has("demon_king"):
		GS.sfx("wave_start")
	spawn_timer = 0.8


func _spawn(kind: String, at: Vector2 = Vector2.INF) -> InkBeast:
	var d: Dictionary = GameData.ENEMIES[kind]
	var is_lord := kind == "boss" or kind == "demon_king"
	var e: InkBeast = (InkDemonKing.new() if kind == "demon_king" else InkBoss.new()) if is_lord else InkBeast.new()
	var m: float = GameData.TIER_MULT[zone_tier]
	e.game = self
	e.kind = kind
	e.look = "elite" if is_lord else d.look
	e.size = d.size
	e.max_hp = d.hp * m
	e.hp = e.max_hp
	e.atk = d.atk * m
	e.speed = d.speed
	e.exp_val = d.exp * EXP_MULT[zone_tier]
	var p := at
	if p == Vector2.INF:
		var a := randf() * TAU
		p = player.position + Vector2(cos(a), sin(a) * 0.6) * randf_range(260, 420)
	if is_lord:
		var side := 1.0 if player.position.x < ARENA.end.x - 600 else -1.0
		p = Vector2(player.position.x + side * 430.0, 330.0)
		var b := e as InkBoss
		b.title = boss_title if boss_title != "" else "狰"
		b.tier = zone_tier
		b.max_hp *= boss_mult
		b.hp = b.max_hp
		b.atk *= lerpf(1.0, boss_mult, 0.6)
		b.exp_val = int(b.exp_val * boss_mult)
		if boss_mult < 1.0:
			b.size *= 0.85
		b.facing = -side
		boss = b
	e.position = resolve_position(p, 20.0)
	world.add_child(e)
	enemies.append(e)
	decals.add_blot(e.position, 26.0 * e.size, 0.85)
	if is_lord:
		_boss_intro(boss)
	return e


# --- boss presentation -------------------------------------------------------

func _build_boss_ui() -> void:
	var top := CanvasLayer.new()
	top.layer = 6
	add_child(top)
	for i in 2:
		var lb := ColorRect.new()
		lb.color = Color(0.06, 0.05, 0.06)
		lb.size = Vector2(1280, 0)
		lb.position = Vector2(0, 0 if i == 0 else 720)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(lb)
		letterbox.append(lb)
	boss_ui = Control.new()
	boss_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_ui.modulate.a = 0.0
	boss_ui.visible = false
	top.add_child(boss_ui)
	var x0 := (1280.0 - BAR_W) * 0.5
	boss_name_l = UIKit.label(boss_ui, "", Vector2(0, 14), 30, Color(0.12, 0.1, 0.1), true)
	boss_name_l.size = Vector2(1280, 44)
	boss_name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_l.add_theme_color_override("font_outline_color", Color(0.98, 0.95, 0.9))
	boss_name_l.add_theme_constant_override("outline_size", 8)
	var frame := ColorRect.new()
	frame.color = Color(0.08, 0.07, 0.08, 0.92)
	frame.position = Vector2(x0 - 4, 56)
	frame.size = Vector2(BAR_W + 8, 26)
	boss_ui.add_child(frame)
	boss_chunk = ColorRect.new()
	boss_chunk.color = Color(0.98, 0.86, 0.62)
	boss_chunk.position = Vector2(x0, 60)
	boss_chunk.size = Vector2(BAR_W, 18)
	boss_ui.add_child(boss_chunk)
	boss_fill = ColorRect.new()
	boss_fill.color = UIKit.RED_COL
	boss_fill.position = Vector2(x0, 60)
	boss_fill.size = Vector2(BAR_W, 18)
	boss_ui.add_child(boss_fill)
	var sheen := ColorRect.new()
	sheen.color = Color(1, 1, 1, 0.14)
	sheen.position = Vector2(x0, 60)
	sheen.size = Vector2(BAR_W, 6)
	boss_ui.add_child(sheen)
	for f in [0.5, 0.4]:
		var mk := ColorRect.new()
		mk.color = Color(0.98, 0.95, 0.9, 0.85)
		mk.position = Vector2(x0 + BAR_W * f - 1, 634)
		mk.size = Vector2(2, 30)
		boss_ui.add_child(mk)
		var ml := UIKit.label(boss_ui, "召" if f == 0.5 else "狂", Vector2(x0 + BAR_W * f - 8, 664), 13, UIKit.SUB_COL)
		ml.size = Vector2(16, 18)
	boss_rage_l = UIKit.label(boss_ui, "狂 暴", Vector2(x0 + BAR_W + 16, 630), 24, UIKit.RED_COL, true)
	boss_rage_l.visible = false


func _update_boss_ui(delta: float) -> void:
	if boss == null or not boss_ui.visible:
		return
	var f := clampf(boss.hp / boss.max_hp, 0.0, 1.0) if is_instance_valid(boss) else 0.0
	boss_fill.size.x = BAR_W * f
	# the pale "recent damage" chunk drains after a short delay
	boss_shown = lerpf(boss_shown, f, 1.0 - exp(-2.2 * delta)) if boss_shown > f else f
	boss_chunk.size.x = BAR_W * boss_shown
	if is_instance_valid(boss) and boss.enraged:
		boss_fill.color = UIKit.RED_COL.lerp(Color(0.55, 0.05, 0.05), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		boss_rage_l.visible = true
		boss_rage_l.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.01)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _title_card(big: String, small: String, hold: float, col := Color(0.97, 0.94, 0.88)) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	var band := ColorRect.new()
	band.color = Color(0.05, 0.04, 0.05, 0.82)
	band.position = Vector2(0, 268)
	band.size = Vector2(1280, 170)
	band.pivot_offset = Vector2(640, 85)
	band.scale = Vector2(1, 0)
	layer.add_child(band)
	var edge := ColorRect.new()
	edge.color = UIKit.RED_COL
	edge.position = Vector2(0, 0)
	edge.size = Vector2(1280, 4)
	band.add_child(edge)
	var edge2 := edge.duplicate()
	edge2.position = Vector2(0, 166)
	band.add_child(edge2)
	var l := UIKit.label(layer, big, Vector2(0, 282), 92, col, true)
	l.size = Vector2(1280, 110)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.pivot_offset = Vector2(640, 55)
	l.scale = Vector2(1.6, 1.6)
	l.modulate.a = 0.0
	var s := UIKit.label(layer, small, Vector2(0, 392), 20, Color(0.85, 0.8, 0.74))
	s.size = Vector2(1280, 30)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.modulate.a = 0.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(band, "scale:y", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): shake = maxf(shake, 16.0))
	tw.tween_property(s, "modulate:a", 1.0, 0.3)
	tw.tween_interval(hold)
	tw.tween_property(band, "modulate:a", 0.0, 0.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_callback(layer.queue_free)


func _boss_intro(b: InkBoss) -> void:
	intro_active = true
	cam_focus = b.position
	GS.sfx("boss_drums")
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(letterbox[0], "size:y", 78.0, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(letterbox[1], "size:y", 78.0, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(letterbox[1], "position:y", 642.0, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(self, "danger", 1.0, 1.4)
	await _wait(0.9)
	# roar: ink shock + splatter
	GS.sfx("boss_roar", 0.0, 0.0, 1.0 if boss_mult >= 1.0 else 1.15)
	shake = 22.0
	fx.add_ring(b.position + Vector2(0, -60), 120.0, 1.0)
	fx.add_ring(b.position + Vector2(0, -60), 70.0)
	fx.add_drops(b.position, Vector2.UP, 22, 0.0, 420.0, 1.4)
	decals.add_blot(b.position, 110.0, 0.9)
	var rank := "妖王" if b is InkDemonKing else ("%s首领" % ("荒野" if zone_type == "wild" else "郊野"))
	_title_card(b.title, "%s境 · %s" % [GameData.REALMS[b.tier].name, rank], 1.5)
	await _wait(2.6)
	var tw2 := create_tween().set_ignore_time_scale(true)
	tw2.tween_property(letterbox[0], "size:y", 0.0, 0.5)
	tw2.parallel().tween_property(letterbox[1], "size:y", 0.0, 0.5)
	tw2.parallel().tween_property(letterbox[1], "position:y", 720.0, 0.5)
	cam_focus = Vector2.INF
	boss_name_l.text = ("妖王 · " if b is InkDemonKing else "") + "%s  ·  %s境" % [b.title, GameData.REALMS[b.tier].name]
	boss_shown = 1.0
	boss_ui.visible = true
	create_tween().tween_property(boss_ui, "modulate:a", 1.0, 0.4)
	b.intro = false
	intro_active = false


func popup_skill(b: InkBoss, text: String) -> void:
	var l := UIKit.label(popups, text, b.position + Vector2(-90, -150 * b.size * 0.5 - 70), 46, UIKit.RED_COL, true)
	l.size = Vector2(180, 56)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.98, 0.95, 0.9))
	l.add_theme_constant_override("outline_size", 10)
	l.pivot_offset = Vector2(90, 28)
	l.scale = Vector2(1.7, 1.7)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	shake = maxf(shake, 6.0)


func on_boss_enrage(b: InkBoss) -> void:
	GS.sfx("enrage")
	popup_skill(b, "狂 暴")
	shake = 18.0
	fx.add_ring(b.position + Vector2(0, -60), 140.0, 1.0)
	fx.add_drops(b.position, Vector2.UP, 18, 1.0, 380.0, 1.3)
	create_tween().tween_property(self, "danger", 1.35, 0.6)


func on_boss_summon(b: InkBoss) -> void:
	GS.sfx("wave_start", 2.0, 0.0, 0.9)
	popup_skill(b, "唤 灵")
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_spawn(["minion_a", "minion_b", "minion_a"][i], b.position + Vector2(cos(a), sin(a) * 0.6) * 160.0)


func on_boss_hits_player(b: InkBoss, mult: float, dir: Vector2) -> void:
	var dmg := b.atk * mult
	if player.take_hit(dmg, dir):
		GS.sfx("player_hurt", 2.0, 0.05, 0.9)
		popup(player.position + Vector2(0, -120), _hurt_text(), Color(0.85, 0.15, 0.1), 28)
		fx.add_drops(player.position, dir, 14, 1.0, 320.0)
		fx.add_ring(player.position + Vector2(0, -50), 34.0, 1.0)
		shake = 18.0
		hitstop(0.09)


func on_boss_rain_land(b: InkBoss, pos: Vector2, r: float) -> void:
	GS.sfx("rain_land", 0.0, 0.12)
	fx.add_drops(pos, Vector2.UP, 10, 0.0, 300.0, 1.2)
	fx.add_ring(pos + Vector2(0, -10), r * 0.8)
	decals.add_blot(pos, r * 0.75, 0.95)
	shake = maxf(shake, 7.0)
	if iso_dist(player.position, pos) < r + 8.0:
		on_boss_hits_player(b, 0.9, (player.position - pos).normalized())


func _boss_death(b: InkBoss) -> void:
	var title := b.title
	boss_dying = true
	GS.sfx("boss_death")
	slowmo = true
	Engine.time_scale = 0.25
	cam_focus = b.position
	shake = 28.0
	fx.add_burst(b.position + Vector2(0, -20))
	for i in 3:
		fx.add_ring(b.position + Vector2(0, -60), 60.0 + i * 60.0, float(i % 2))
	fx.add_drops(b.position, Vector2.UP, 30, 0.0, 520.0, 1.6)
	decals.add_blot(b.position, 150.0, 0.95)
	for e in enemies.duplicate():   # the summoned spawn dissolves with its master
		if e != b:
			_kill(e, (e.position - b.position).normalized())
	await _wait(1.1)
	Engine.time_scale = 1.0
	slowmo = false
	_title_card("斩 杀", "「%s」已伏诛" % title, 1.4, Color(0.98, 0.9, 0.8))
	create_tween().tween_property(boss_ui, "modulate:a", 0.0, 0.6)
	create_tween().tween_property(self, "danger", 0.0, 1.6)
	await _wait(2.4)
	cam_focus = Vector2.INF
	boss_dying = false
