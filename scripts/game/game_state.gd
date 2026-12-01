## Autoload "GS": everything that persists between the map, towns and battles.
extends Node

signal changed

var realm := 0
var exp_pts := 0
var hp := 50.0
var stones := 30
var inventory := {"healing_pill": 2}
var known_martial: Array = ["sword_art"]
var day := 1                  # 江湖历: in-game days, advanced by seclusion (闭关)
var martial := "sword_art"
var ultimate := "ink_burst"
var known_movement: Array = []
var movement := ""            # 身法: "" = default 闪避
var map_pos := Vector2(900, 2160)
var current_zone := ""        # location id when in battle
var current_place := ""       # location id when in a town/village
var autoplay := false
var post_mat: ShaderMaterial
var sfx_player: Sfx


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	autoplay = args.has("--autoplay")
	InkNode.cartoon = not args.has("--trad")
	_setup_input()
	sfx_player = Sfx.new()
	add_child(sfx_player)
	# one project-wide theme for every Control: merged into the engine default theme so it also reaches
	# Controls that sit under Node2D / CanvasLayer parents (a Window theme does not propagate through those)
	ThemeDB.get_default_theme().merge_with(UIKit.theme())
	ThemeDB.fallback_font = UIKit.body_font()
	get_tree().root.theme = UIKit.theme()
	apply_style()
	Cursors.apply("pointer")
	for a in args:
		if a.begins_with("--shots="):
			autoplay = true
			_shots.call_deferred(a.substr(8))
	hp = max_hp()
	if autoplay:
		# demo save for screenshots / bot runs
		known_martial = ["sword_art", "fist_art"]
		stones = 140
		inventory = {"healing_pill": 3, "qi_pill": 2, "cultivation_pill": 2, "beast_hide": 6, "beast_core": 2, "elite_core": 1, "spirit_herb": 5, "pill_break_1": 1}
		exp_pts = 40


# --- stats -------------------------------------------------------------------

# --- screenshot tour (--shots=DIR) -------------------------------------------

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	map_pos = Vector2(760, 2000)
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")
	await _frames(90)
	_save(dir, "01_world_map")
	var sc := get_tree().current_scene
	sc.cam.position_smoothing_enabled = false
	sc.cam.position = Vector2(2000, 1400)
	sc.cam.zoom = Vector2(0.457, 0.457)
	await _frames(20)
	_save(dir, "00_world_map_overview")
	sc.cam.zoom = Vector2(1, 1)
	sc.cam.position = map_pos
	await _frames(10)
	sc.menu.open("character")
	await _frames(12)
	_save(dir, "02_menu_character")
	sc.menu.selected_item = "pill_break_1"
	sc.menu.open("inventory")
	await _frames(12)
	_save(dir, "03_menu_inventory")
	sc.menu.open("cultivation")
	await _frames(12)
	_save(dir, "04_menu_cultivation")
	sc.menu.close()
	enter_location(location("qingshi"))
	await _frames(100)
	_save(dir, "06_town_qingshi")
	sc = get_tree().current_scene
	sc.shop.open("pill_tower", 0)
	await _frames(12)
	_save(dir, "07_shop_pill_tower")
	sc.shop.open("herb_shop", 0)
	await _frames(12)
	await _frames(4)
	_save(dir, "08_shop_sell")
	sc.shop.close()
	enter_location(location("liuxi"))
	await _frames(60)
	_save(dir, "10_village_liuxi")
	enter_location(location("black_pine"))
	await _frames(200)
	_save(dir, "11_battle_wild")
	# jump to the boss wave
	sc = get_tree().current_scene
	for e in sc.enemies.duplicate():
		e.queue_free()
	sc.enemies.clear()
	sc.spawn_queue.clear()
	sc.wave = 2
	await _frames(40)
	_save(dir, "12_boss_intro_a")
	await _frames(22)
	_save(dir, "13_boss_intro_title")
	await _frames(100)
	_save(dir, "14_boss_fight")
	for i in 6:
		await _frames(40)
		_save(dir, "15_boss_skill_%d" % i)
	sc.boss.hp = sc.boss.max_hp * 0.38
	await _frames(25)
	_save(dir, "16_boss_enraged")
	for i in 4:
		await _frames(45)
		_save(dir, "17_boss_enraged_%d" % i)
	sc.damage_enemy(sc.boss, sc.boss.hp + 1.0, Vector2.RIGHT, 0.0)
	await _frames(12)
	_save(dir, "18_boss_death")
	await _frames(40)
	_save(dir, "19_boss_slain_card")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(dir: String, name: String) -> void:
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


## Play a combat / UI sound effect (see scripts/game/sfx.gd and tools/sfx_gen.py).
func sfx(n: String, vol := 0.0, pitch_jitter := 0.06, pitch := 1.0) -> void:
	if sfx_player:
		sfx_player.play(n, vol, pitch_jitter, pitch)


func realm_data() -> Dictionary:
	return GameData.REALMS[realm]


# --- minor stages (小境界: 初期 / 中期 / 后期) ---------------------------------------------
## Each realm's cultivation bar is split in thirds. Crossing a third is a minor breakthrough (automatic):
## each minor stage adds STAGE_GAIN of the gap to the next realm's hp / attack. The major breakthrough
## (pill + button) then lifts you to the next realm's base stats.
const STAGE_NAMES := ["初期", "中期", "后期"]
const STAGE_GAIN := 0.2


func stage() -> int:
	var need := exp_needed()
	if need <= 0:
		return 2
	return clampi(int(floor(float(exp_pts) * 3.0 / need)), 0, 2)


func stage_name(s: int = -1) -> String:
	return STAGE_NAMES[stage() if s < 0 else s]


## "铜皮境初期"
func realm_title() -> String:
	return "%s境%s" % [realm_data().name, stage_name()]


## cultivation needed to reach minor stage s (1 = 中期, 2 = 后期)
func stage_exp(s: int) -> int:
	return ceili(exp_needed() * s / 3.0)


func stage_bonus(stat: String, s: int = -1) -> float:
	var st := stage() if s < 0 else s
	var cur: float = realm_data()[stat]
	var nxt: float = GameData.REALMS[realm + 1][stat] if realm + 1 < GameData.REALMS.size() else cur * 1.5
	return (nxt - cur) * STAGE_GAIN * st


func max_hp() -> float:
	return realm_data().hp + stage_bonus("hp")


func atk() -> float:
	return realm_data().atk + stage_bonus("atk")


var _last_stage := -1


## Call after cultivation changes. Returns a message when a minor breakthrough happened ("" otherwise).
func check_stage() -> String:
	var s := stage()
	var before := _last_stage
	_last_stage = s
	if before < 0 or s <= before:
		return ""
	var old_max: float = realm_data().hp + stage_bonus("hp", before)
	hp = minf(max_hp(), hp + max_hp() - old_max)
	sfx("breakthrough", -4.0, 0.0, 1.25)
	return "小境界突破！踏入%s（气血 +%d · 攻击 +%d）" % [realm_title(), int(round(stage_bonus("hp", s) - stage_bonus("hp", before))), int(round(stage_bonus("atk", s) - stage_bonus("atk", before)))]


func speed() -> float:
	return realm_data().speed


func exp_needed() -> int:
	return realm_data().exp


func break_pill() -> String:
	return realm_data().pill


## "" if a breakthrough is possible, otherwise the reason (shown in the UI).
func break_block_reason() -> String:
	if exp_needed() <= 0:
		return "已达此方天地之巅。"
	if exp_pts < exp_needed():
		return "修为不足：去客栈租静室闭关，或服用培元丹。"
	var pill := break_pill()
	if realm >= GameData.REGION_MAX_REALM:
		return "江州灵气稀薄，无人能突破至先天。需离开江州另寻机缘。"
	if count(pill) <= 0:
		return "缺少【%s】：可在丹塔购买，或击败荒野首领获得。" % GameData.ITEMS[pill].name
	return ""


func can_break_through() -> bool:
	return break_block_reason() == ""


func cultivation_full() -> bool:
	return exp_needed() > 0 and exp_pts >= exp_needed()


func break_through() -> bool:
	if not can_break_through():
		return false
	add_item(break_pill(), -1)
	sfx("breakthrough")
	exp_pts -= exp_needed()
	realm += 1
	exp_pts = 0
	_last_stage = 0
	hp = max_hp()
	changed.emit()
	return true


# --- seclusion (闭关) -------------------------------------------------------------
## Cultivation is raised by secluded training, counted in days. Days to fill each realm's bar
## (the last realm in Jiangzhou fills in about 8 months of game time). Pills still add cultivation directly.
const SECLUSION_DAYS := [8, 20, 45, 100, 240, 600]


## 静室 rent per day of seclusion at an inn, by your realm (higher realms need richer qi → dearer rooms).
const ROOM_PRICE := [2, 4, 7, 12, 20, 32]


func room_price() -> int:
	return ROOM_PRICE[realm]


## Seclude at an inn: pays rent for every day actually spent. Returns seclude()'s dict plus "cost".
func seclude_at_inn(days: int) -> Dictionary:
	var afford := stones / room_price()
	if afford <= 0:
		return {"days": 0, "gain": 0, "full": cultivation_full(), "stage": "", "cost": 0, "broke": true}
	var r := seclude(mini(days, afford))
	r.cost = r.days * room_price()
	stones -= r.cost
	r.broke = days > afford and not r.full and r.days >= afford
	changed.emit()
	return r


# --- 悬赏榜 bounty board (material submission) ----------------------------------------
## Each town/village posts 3 bounties; the board is re-posted every BOUNTY_PERIOD days.
const BOUNTY_PERIOD := 7
var bounty_boards := {}     # place id -> {"period": int, "list": [{item, n, reward, done}]}


func bounties(place_id: String) -> Array:
	var period := (day - 1) / BOUNTY_PERIOD
	var b: Dictionary = bounty_boards.get(place_id, {})
	if b.is_empty() or b.period != period:
		var loc := location(place_id)
		var tier: int = loc.get("tier", 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(place_id) + period * 7919
		var pool := ["beast_hide", "beast_bone", "spirit_herb", "beast_core"]
		if loc.get("type", "") == "city" or tier >= 1:
			pool.append("elite_core")
		var list: Array = []
		var used := {}
		while list.size() < 3:
			var id: String = pool[rng.randi() % pool.size()]
			if used.has(id):
				continue
			used[id] = true
			var price: int = GameData.ITEMS[id].price
			var n := clampi(int(round(rng.randf_range(18.0, 40.0) / price)), 1, 9)
			var reward := int(round(price * n * rng.randf_range(1.5, 2.0) * (1.0 + 0.5 * tier))) + 5
			list.append({"item": id, "n": n, "reward": reward, "done": false})
		b = {"period": period, "list": list}
		bounty_boards[place_id] = b
	return b.list


func submit_bounty(place_id: String, i: int) -> String:
	var q: Dictionary = bounties(place_id)[i]
	if q.done:
		return "此悬赏已完成。"
	if count(q.item) < q.n:
		return "%s不足（%d / %d）。" % [GameData.ITEMS[q.item].name, count(q.item), q.n]
	add_item(q.item, -q.n)
	stones += q.reward
	q.done = true
	sfx("coin")
	changed.emit()
	return "交付 %s ×%d，得赏银 %d 灵石。" % [GameData.ITEMS[q.item].name, q.n, q.reward]


func days_to_new_bounties() -> int:
	return BOUNTY_PERIOD - (day - 1) % BOUNTY_PERIOD


func exp_per_day() -> int:
	if exp_needed() <= 0:
		return 0
	return maxi(1, ceili(float(exp_needed()) / SECLUSION_DAYS[realm]))


func days_to_full() -> int:
	if exp_needed() <= 0 or cultivation_full():
		return 0
	return ceili(float(exp_needed() - exp_pts) / exp_per_day())


## Seclude for up to `days` days; leaves early when the bottleneck is reached.
## Returns {"days": days spent, "gain": cultivation gained, "full": bottleneck reached}.
func seclude(days: int) -> Dictionary:
	var spent := 0
	var gain := 0
	while spent < days and not cultivation_full() and exp_needed() > 0:
		var n := mini(exp_per_day(), exp_needed() - exp_pts)
		exp_pts += n
		gain += n
		spent += 1
	day += spent
	var stage_msg := check_stage()
	hp = max_hp()
	if spent > 0 and stage_msg == "":
		sfx("breakthrough", -8.0, 0.0, 0.8)
	changed.emit()
	return {"days": spent, "gain": gain, "full": cultivation_full(), "stage": stage_msg}


# --- martial tiers (武学品阶) ------------------------------------------------------

func can_use_martial(id: String) -> bool:
	return realm >= int(GameData.MARTIAL[id].get("realm", 0))


func martial_tier_name(id: String) -> String:
	return "%s级" % GameData.REALMS[int(GameData.MARTIAL[id].get("realm", 0))].name


func movement_info() -> Dictionary:
	return GameData.MOVEMENT.get(movement, GameData.NO_MOVEMENT)


func usable_martials() -> Array:
	return known_martial.filter(func(m): return can_use_martial(m))


func gain_exp(n: int) -> void:
	# cultivation stops at the bottleneck until you break through
	exp_pts = mini(exp_pts + n, exp_needed()) if exp_needed() > 0 else exp_pts
	last_stage_msg = check_stage()
	changed.emit()


var last_stage_msg := ""


# --- inventory ---------------------------------------------------------------

func count(id: String) -> int:
	return inventory.get(id, 0)


func add_item(id: String, n: int = 1) -> void:
	inventory[id] = count(id) + n
	if inventory[id] <= 0:
		inventory.erase(id)
	changed.emit()


## Use an item from the inventory. Returns a message for the UI.
func use_item(id: String) -> String:
	if count(id) <= 0:
		return ""
	var it: Dictionary = GameData.ITEMS[id]
	var msg := ""
	match id:
		"healing_pill":
			if hp >= max_hp():
				return "气血已满。"
			hp = minf(max_hp(), hp + max_hp() * 0.4)
			msg = "气血恢复。"
		"qi_pill":
			return "聚气丹需在战斗中按 Q 服用。"
		"cultivation_pill", "focus_pill":
			if exp_needed() <= 0 or exp_pts >= exp_needed():
				return "修为已满，需先突破瓶颈。"
			var n := 15 if id == "cultivation_pill" else 50
			exp_pts = mini(exp_pts + n, exp_needed())
			msg = "修为 +%d。" % n
			var sm := check_stage()
			if sm != "":
				msg += sm
		_:
			if it.kind == "秘籍" and it.has("movement"):
				var mv: String = it.movement
				if known_movement.has(mv):
					return "你已习得【%s】。" % GameData.MOVEMENT[mv].name
				known_movement.append(mv)
				msg = "习得身法【%s】！" % GameData.MOVEMENT[mv].name
				if movement == "":
					movement = mv
					msg += "已装备，战斗中按空格施展。"
			elif it.kind == "秘籍":
				var sk: String = it.skill
				if known_martial.has(sk):
					return "你已习得【%s】。" % GameData.MARTIAL[sk].name
				known_martial.append(sk)
				msg = "习得【%s】！" % GameData.MARTIAL[sk].name
				if not can_use_martial(sk):
					msg += "（%s武学，%s境方可施展）" % [martial_tier_name(sk), GameData.REALMS[int(GameData.MARTIAL[sk].realm)].name]
			elif it.kind == "破境丹":
				return "修为圆满后，在「修炼」页点击突破时自动服用。"
			else:
				return "此物无法使用，可到城镇出售。"
	add_item(id, -1)
	changed.emit()
	return msg


## Items a building sells in a place of the given tier.
func shop_list(building: String, tier: int) -> Array:
	var out: Array = []
	for id in GameData.BUILDINGS[building].sells:
		if id == "__break_pills":
			for k in range(1, 6):
				var pid := "pill_break_%d" % k
				if GameData.ITEMS[pid].tier <= tier:
					out.append(pid)
		else:
			out.append(id)
	return out


func buy(id: String) -> String:
	var price: int = GameData.ITEMS[id].price
	if stones < price:
		return "灵石不足。"
	stones -= price
	add_item(id, 1)
	return "购得 %s。" % GameData.ITEMS[id].name


func sell(id: String) -> String:
	if count(id) <= 0:
		return ""
	var price: int = max(1, GameData.ITEMS[id].price / 2)
	stones += price
	add_item(id, -1)
	return "售出 %s，得灵石 %d。" % [GameData.ITEMS[id].name, price]


# --- scenes ------------------------------------------------------------------

func go_map() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	current_zone = ""
	current_place = ""
	get_tree().change_scene_to_file("res://scenes/world_map.tscn")


func enter_location(loc: Dictionary) -> void:
	map_pos = loc.pos + Vector2(0, 70)
	if loc.type in ["field", "wild", "lair"]:
		current_zone = loc.id
		get_tree().change_scene_to_file("res://scenes/battle.tscn")
	else:
		current_place = loc.id
		get_tree().change_scene_to_file("res://scenes/town.tscn")


# --- 城中人物 town NPCs ---------------------------------------------------------------
## Deterministic per place: shop keepers (one per building) plus wandering townsfolk.
const NPC_SURNAMES := ["李", "王", "张", "赵", "陈", "林", "苏", "沈", "顾", "陆", "萧", "温", "柳", "秦", "叶", "孟"]
const NPC_GIVEN := ["青", "远", "明", "若", "云", "安", "晚", "子衡", "清风", "小满", "长歌", "寒", "墨", "知秋", "念", "惊鸿", "伯言", "二丫"]
const NPC_ROLES := {
	"散修": "四处游历的散修，常在城中歇脚打听妖兽的消息。",
	"镖师": "走镖为生，一身横练功夫，对郊野的路熟得很。",
	"猎户": "靠猎妖兽皮毛换钱，说起哪里的墨狼最多头头是道。",
	"书生": "进城赶考的书生，对修行一窍不通，却爱听江湖传闻。",
	"货郎": "挑着担子走街串巷，什么针头线脑都卖。",
	"剑客": "背剑独行的年轻剑客，据说在找一柄传说中的古剑。",
	"药童": "替药铺采药的小童，认得郊野里每一株灵草。",
}
const NPC_KEEPERS := {
	"treasure_pavilion": ["藏宝阁掌柜", "笑眯眯的掌柜，眼光毒辣，一眼就能看出妖核成色。", 2],
	"pill_tower": ["丹塔丹师", "须发皆白的炼丹师，丹炉里常年飘着药香。", 3],
	"inn": ["客栈掌柜", "八面玲珑的掌柜，静室收拾得一尘不染。", 1],
	"herb_shop": ["药铺郎中", "乡间郎中，收药材从不压价。", 1],
}
var _npc_cache := {}


func town_npcs(place_id: String) -> Array:
	if _npc_cache.has(place_id):
		return _npc_cache[place_id]
	var loc := location(place_id)
	var tier: int = loc.get("tier", 0)
	var is_city: bool = loc.get("type", "") == "city"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(place_id) * 31 + 7
	var out: Array = []
	var hues := [InkBatch.OCHRE, InkBatch.CELADON, InkBatch.INDIGO, InkBatch.PINK, InkBatch.WHITE]
	var used_names := {}
	var mk := func(role: String, bio: String, realm_i: int, armed: bool, keeper: String) -> Dictionary:
		var nm := ""
		while nm == "" or used_names.has(nm):
			nm = NPC_SURNAMES[rng.randi() % NPC_SURNAMES.size()] + NPC_GIVEN[rng.randi() % NPC_GIVEN.size()]
		used_names[nm] = true
		return {"name": nm, "role": role, "bio": bio, "realm": clampi(realm_i, 0, GameData.REGION_MAX_REALM),
			"stage": rng.randi() % 3, "robe": hues[rng.randi() % hues.size()], "sash": hues[rng.randi() % hues.size()],
			"hat": rng.randf() < 0.4, "armed": armed, "keeper": keeper}
	for b in (GameData.CITY_BUILDINGS if is_city else GameData.VILLAGE_BUILDINGS):
		var k: Array = NPC_KEEPERS[b]
		out.append(mk.call(k[0], k[1], tier + int(k[2]) - 1 + rng.randi() % 2, false, b))
	var roles := NPC_ROLES.keys()
	for i in (5 if is_city else 3):
		var role: String = roles[rng.randi() % roles.size()]
		var fighter: bool = role in ["散修", "镖师", "剑客", "猎户"]
		out.append(mk.call(role, NPC_ROLES[role], (tier + rng.randi() % 2) if fighter else 0, fighter, ""))
	_npc_cache[place_id] = out
	return out


## Stats an NPC would have at their realm/stage (same rules as the player).
func npc_stats(n: Dictionary) -> Dictionary:
	var r: Dictionary = GameData.REALMS[n.realm]
	var nx: Dictionary = GameData.REALMS[mini(n.realm + 1, GameData.REALMS.size() - 1)]
	var k: float = STAGE_GAIN * n.stage
	return {"hp": int(r.hp + (nx.hp - r.hp) * k), "atk": int(r.atk + (nx.atk - r.atk) * k)}


func npc_title(n: Dictionary) -> String:
	return "%s境%s" % [GameData.REALMS[n.realm].name, STAGE_NAMES[n.stage]]


func location(id: String) -> Dictionary:
	for l in GameData.LOCATIONS:
		if l.id == id:
			return l
	return {}


# --- style + shared screen pass ---------------------------------------------

func add_post(root: Node) -> void:
	var post_layer := CanvasLayer.new()
	post_layer.layer = 20
	root.add_child(post_layer)
	var post := ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post.material = post_mat
	post_layer.add_child(post)
	apply_style()


func apply_style() -> void:
	InkNode.apply_style()
	if post_mat:
		post_mat.set_shader_parameter("cartoon", 0.6 if InkNode.cartoon else 0.0)
	RenderingServer.set_default_clear_color(Color(0.955, 0.93, 0.87) if InkNode.cartoon else Color(0.925, 0.894, 0.827))


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fullscreen"):
		# F11: full screen <-> window (the game starts full screen, see project.godot)
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Input.is_action_just_pressed("style"):
		InkNode.cartoon = not InkNode.cartoon
		apply_style()
		for n in get_tree().get_nodes_in_group("ink"):
			n.repaint()


func _setup_input() -> void:
	var map := {
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
		"attack": [KEY_J], "dash": [KEY_SPACE, KEY_K], "burst": [KEY_I, KEY_U], "martial_1": [KEY_1], "martial_2": [KEY_2], "martial_3": [KEY_3], "martial_4": [KEY_4], "martial_5": [KEY_5],
		"restart": [KEY_R], "style": [KEY_TAB], "fullscreen": [KEY_F11], "interact": [KEY_E, KEY_ENTER], "menu": [KEY_C], "back": [KEY_ESCAPE],
		"qi_pill": [KEY_Q],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	var rb := InputEventMouseButton.new()
	rb.button_index = MOUSE_BUTTON_RIGHT     # right click = 绝技
	InputMap.action_add_event("burst", rb)
