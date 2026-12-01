## 江州 world map: walk the painted map, enter cities, villages, countryside and wilderness.
extends Node2D

const SPEED := 260.0
const TYPE_TAG := {"city": "城", "village": "村", "field": "郊野", "wild": "荒野", "lair": "妖王巢穴"}

var avatar: Player
var cam: Camera2D
var prompt: Label
var hud_card: UIKit.HudCard
var menu: PlayerMenu
var near: Dictionary = {}
var ai_t := 0.0


func _ready() -> void:
	var painter := MapPainter.new()
	add_child(painter)
	for loc in GameData.LOCATIONS:
		var big: bool = loc.type == "city"
		var l := UIKit.world_label(self, loc.name, loc.pos + Vector2(-120, 26 if big else 18), 34 if big else 26)
		l.size = Vector2(240, 40)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if loc.type in ["field", "wild", "lair"]:
			var realm: String = GameData.REALMS[loc.tier].name
			var tag := "%s · %s境" % [TYPE_TAG[loc.type], realm]
			if loc.has("boss"):
				tag += (" · 妖王「%s」" if loc.type == "lair" else " · 首领「%s」") % loc.boss
			var t2 := UIKit.world_label(self, tag, loc.pos + Vector2(-120, 58), 15, false)
			t2.size = Vector2(240, 20)
			t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t2.add_theme_color_override("font_color", UIKit.JADE if loc.type == "field" else UIKit.RED_COL)
			var seal := UIKit.world_label(self, {"wild": "荒", "field": "郊", "lair": "王"}[loc.type], loc.pos + Vector2(-20, -62), 30)
			seal.size = Vector2(40, 40)
			seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			seal.add_theme_color_override("font_color", Color(1, 0.97, 0.92))
			seal.add_theme_constant_override("outline_size", 0)
	var deco := MapClouds.new()
	add_child(deco)
	avatar = Player.new()
	avatar.display = true
	avatar.base_scale = 1.0
	avatar.martial = GS.martial
	avatar.position = GS.map_pos
	add_child(avatar)
	avatar.z_index = 5
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(MapPainter.SIZE.x)
	cam.limit_bottom = int(MapPainter.SIZE.y)
	cam.position_smoothing_enabled = true
	avatar.add_child(cam)
	cam.make_current()

	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	hud_card = UIKit.HudCard.new(false)
	hud.add_child(hud_card)
	var title := UIKit.world_label(hud, "江 州", Vector2(1110, 10), 56)
	title.add_theme_color_override("font_color", UIKit.RED_COL)
	UIKit.world_label(hud, "最高境界 · 罡气", Vector2(1118, 76), 15, false)
	prompt = UIKit.prompt(hud, 610)
	var hint := UIKit.world_label(hud, "WASD 移动    E 进入    C 角色 / 行囊 / 修炼    Tab 画风", Vector2(20, 684), 15, false)
	hint.add_theme_constant_override("outline_size", 6)
	menu = PlayerMenu.new()
	add_child(menu)
	GS.add_post(self)


func _process(delta: float) -> void:
	var mv := Input.get_vector("left", "right", "up", "down")
	if GS.autoplay:
		mv = _bot(delta)
	if get_tree().paused:
		mv = Vector2.ZERO
	avatar.vel = mv * SPEED
	avatar.position += avatar.vel * delta
	avatar.position = avatar.position.clamp(Vector2(40, 60), MapPainter.SIZE - Vector2(40, 30))
	GS.map_pos = avatar.position
	near = {}
	var best := 100.0
	for loc in GameData.LOCATIONS:
		var d: float = avatar.position.distance_to(loc.pos + Vector2(0, 40))
		if d < best:
			best = d
			near = loc
	if near.is_empty():
		UIKit.set_prompt(prompt, "")
	else:
		var text := "E  进入 %s" % near.name
		if near.type in ["field", "wild", "lair"]:
			text = "E  前往 %s（%s境%s）" % [near.name, GameData.REALMS[near.tier].name, {"wild": "·有首领", "lair": "·妖王独踞，无小妖"}.get(near.type, "")]
		UIKit.set_prompt(prompt, text)
		if Input.is_action_just_pressed("interact") and not get_tree().paused:
			GS.enter_location(near)
	hud_card.refresh()
	hud_card.info.text = "身处江州 · 按 C 打开角色界面"


## autoplay: stroll toward 青石城 for screenshots
func _bot(delta: float) -> Vector2:
	ai_t += delta
	var target: Vector2 = GS.location("qingshi").pos + Vector2(0, 40)
	var d := target - avatar.position
	return d.normalized() * 0.8 if d.length() > 20 else Vector2.ZERO


class MapClouds extends InkNode:
	const J := preload("res://scripts/ink/ink_batch.gd")
	var t := 0.0
	var cl := [[300.0, 300.0, 1.4], [1300.0, 600.0, 1.1], [2000.0, 220.0, 1.6], [900.0, 1650.0, 1.2], [2800.0, 1300.0, 1.0], [3400.0, 2400.0, 1.3], [2400.0, 2600.0, 1.1]]

	func _setup() -> void:
		animated = true
		z_index = 8

	func _update(delta: float) -> void:
		t += delta

	func _paint() -> void:
		if not cartoon:
			return
		for c in cl:
			var p := Vector2(fposmod(c[0] + t * 10.0, 4200.0) - 100.0, c[1])
			var s: float = c[2]
			var lobes := [[Vector2(-30, 4), 16.0], [Vector2(-8, -6), 22.0], [Vector2(18, -2), 18.0], [Vector2(38, 6), 12.0]]
			for lb in lobes:
				wash.fill(InkBatch.blob_rim(p + lb[0] * s, (lb[1] + 2.5) * s, (lb[1] * 0.7 + 2.5) * s, 1.0, 0.0, 20), J.INK, 0.6, 0.5)
			for lb in lobes:
				wash.fill(InkBatch.blob_rim(p + lb[0] * s, lb[1] * s, lb[1] * 0.7 * s, 1.0, 0.0, 20), J.WHITE, 1.0, 0.85)
