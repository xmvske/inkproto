## Town / village interior: a walkable plaza with buildings you can enter.
extends Node2D

const PLAZA_TOP := 420.0
const PLAZA_BOTTOM := 640.0

var loc: Dictionary
var width := 1600.0
var avatar: Player
var cam: Camera2D
var prompt: Label
var hud_card: UIKit.HudCard
var menu: PlayerMenu
var shop: ShopUI
var doors: Array = []   # [x, building id]
var npcs: Array = []
var board_x := 0.0
var ai_t := 0.0


func _ready() -> void:
	loc = GS.location(GS.current_place)
	if loc.is_empty():
		loc = GameData.LOCATIONS[0]
	var is_town: bool = loc.type == "city"
	var blds: Array = GameData.CITY_BUILDINGS if is_town else GameData.VILLAGE_BUILDINGS
	width = 500.0 + blds.size() * 380.0
	var bg := TownBackdrop.new()
	bg.width = width
	bg.is_town = is_town
	add_child(bg)
	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	var x := 380.0
	for id in blds:
		var b := Building.new()
		b.kind = id
		b.width = {"treasure_pavilion": 300.0, "pill_tower": 220.0, "inn": 250.0, "herb_shop": 200.0}[id]
		b.position = Vector2(x, PLAZA_TOP)
		world.add_child(b)
		var l := UIKit.world_label(b, GameData.BUILDINGS[id].name, Vector2(-100, b.plaque_y - 20), 26)
		l.add_theme_color_override("font_color", Color(0.99, 0.95, 0.8))
		l.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.14))
		l.size = Vector2(200, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.z_index = 2
		doors.append([x, id])
		x += 380.0
	# 悬赏榜 notice board near the far end of the street
	board_x = width - 170.0
	var nb := NoticeBoard.new()
	nb.position = Vector2(board_x, PLAZA_TOP + 30.0)
	world.add_child(nb)
	var bl := UIKit.world_label(nb, "悬赏榜", Vector2(-60, -178), 22)
	bl.size = Vector2(120, 24)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.add_theme_color_override("font_color", Color(0.99, 0.95, 0.8))
	bl.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.14))
	bl.z_index = 2
	doors.append([board_x, "bounty"])
	# props: trees and a stall or two
	var rng := RandomNumberGenerator.new()
	rng.seed = loc.id.hash()
	for k in 5:
		var pr := InkProp.new()
		pr.kind = "plum" if k % 2 == 0 else "pine"
		pr.seed_i = rng.randi()
		pr.position = Vector2(rng.randf_range(120, width - 80), PLAZA_TOP - rng.randf_range(0, 6))
		pr.scale = Vector2(0.8, 0.8)
		if _clear_of_doors(pr.position.x, 150.0):
			world.add_child(pr)
	for k in 8:
		var gr := InkProp.new()
		gr.kind = "grass"
		gr.seed_i = rng.randi()
		gr.position = Vector2(rng.randf_range(60, width - 60), rng.randf_range(PLAZA_TOP + 40, PLAZA_BOTTOM + 40))
		world.add_child(gr)
	# townsfolk: the wandering NPCs from GS.town_npcs (shop keepers stay inside their buildings)
	for prof in GS.town_npcs(loc.id).filter(func(q): return q.keeper == ""):
		var n := Player.new()
		n.display = true
		n.armed = prof.armed
		n.base_scale = 1.35
		n.hat = prof.hat
		n.robe_hue = prof.robe
		n.sash_hue = prof.sash
		n.position = Vector2(rng.randf_range(200, width - 200), rng.randf_range(PLAZA_TOP + 40, PLAZA_BOTTOM))
		world.add_child(n)
		npcs.append({"n": n, "target": n.position, "wait": rng.randf_range(0, 3)})
	avatar = Player.new()
	avatar.display = true
	avatar.base_scale = 1.45
	avatar.martial = GS.martial
	avatar.position = Vector2(140, 540)
	world.add_child(avatar)
	cam = Camera2D.new()
	cam.position = Vector2(640, 360)
	add_child(cam)
	cam.make_current()

	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	hud_card = UIKit.HudCard.new(false)
	hud.add_child(hud_card)
	var title := UIKit.world_label(hud, loc.name, Vector2(1000, 8), 52)
	title.size = Vector2(260, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_color_override("font_color", UIKit.RED_COL)
	var sub := UIKit.world_label(hud, "江州 · %s · %s境地界" % ["城池" if is_town else "村落", GameData.REALMS[loc.tier].name], Vector2(1000, 70), 15, false)
	sub.size = Vector2(260, 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt = UIKit.prompt(hud, 610)
	UIKit.world_label(hud, "WASD 移动    E 进入 / 离开    C 角色    Tab 画风", Vector2(20, 684), 15, false)
	# 城中人物 strip (top centre) + expand / detail popups
	var npc_panel := NpcPanel.new()
	npc_panel.place_id = loc.id
	hud.add_child(npc_panel)
	menu = PlayerMenu.new()
	add_child(menu)
	shop = ShopUI.new()
	add_child(shop)
	GS.add_post(self)


func _clear_of_doors(x: float, margin: float) -> bool:
	for d in doors:
		if absf(x - d[0]) < margin:
			return false
	return true


func _process(delta: float) -> void:
	var mv := Input.get_vector("left", "right", "up", "down")
	if GS.autoplay:
		mv = _bot(delta)
	if get_tree().paused:
		mv = Vector2.ZERO
	avatar.vel = mv * 230.0
	avatar.position += avatar.vel * delta
	avatar.position.x = clampf(avatar.position.x, 40, width - 40)
	avatar.position.y = clampf(avatar.position.y, PLAZA_TOP + 25, PLAZA_BOTTOM)
	cam.position.x = lerpf(cam.position.x, clampf(avatar.position.x, 640, maxf(640, width - 640)), 1.0 - exp(-5.0 * delta))
	for npc in npcs:
		var n: Player = npc.n
		npc.wait -= delta
		var d: Vector2 = npc.target - n.position
		if d.length() < 6.0:
			n.vel = Vector2.ZERO
			if npc.wait <= 0.0:
				npc.target = Vector2(randf_range(80, width - 80), randf_range(PLAZA_TOP + 40, PLAZA_BOTTOM))
				npc.wait = randf_range(2, 5)
		elif npc.wait <= 0.0 or n.vel != Vector2.ZERO:
			n.vel = d.normalized() * 70.0
			n.position += n.vel * delta
	# what can we interact with?
	var action := ""
	var target := ""
	if avatar.position.x < 110:
		action = "E  离开，返回江州地图"
		target = "__exit"
	else:
		for dd in doors:
			if absf(avatar.position.x - dd[0]) < 70 and avatar.position.y < PLAZA_TOP + 90:
				action = "E  查看悬赏榜" if dd[1] == "bounty" else "E  进入 " + GameData.BUILDINGS[dd[1]].name
				target = dd[1]
	UIKit.set_prompt(prompt, action)
	if target != "" and Input.is_action_just_pressed("interact") and not get_tree().paused:
		if target == "__exit":
			GS.go_map()
		else:
			shop.open(target, loc.tier)
	hud_card.refresh()
	hud_card.info.text = "走到门前按 E 进入建筑"


func _bot(delta: float) -> Vector2:
	ai_t += delta
	var tx: float = doors[0][0]
	var d := Vector2(tx, PLAZA_TOP + 60) - avatar.position
	return d.normalized() * 0.8 if d.length() > 10 else Vector2.ZERO


## 悬赏榜: a small roofed board on two posts with pinned notices.
class NoticeBoard extends InkNode:
	const J := preload("res://scripts/ink/ink_batch.gd")

	func _paint() -> void:
		for sx in [-52.0, 52.0]:
			strokes.toon_stroke(PackedVector2Array([Vector2(sx, 0), Vector2(sx, -150)]), 7.0, J.OCHRE, 2.0, sx, 0.99, 1.0)
		# roof
		wash.tint_poly(PackedVector2Array([Vector2(-80, -150), Vector2(80, -150), Vector2(60, -172), Vector2(-60, -172)]), J.INDIGO, 0.85, 2.5)
		strokes2.toon_stroke(PackedVector2Array([Vector2(-84, -150), Vector2(84, -150)]), 4.0, J.INK, 1.0, 3.0, 0.99, 1.0)
		# board
		wash.tint_poly(PackedVector2Array([Vector2(-62, -142), Vector2(62, -142), Vector2(62, -60), Vector2(-62, -60)]), J.OCHRE, 0.45, 2.5)
		# three pinned notices, each with a cinnabar seal
		var notes := [[Vector2(-40, -132), 0.06], [Vector2(-6, -128), -0.05], [Vector2(28, -134), 0.04]]
		for k in notes.size():
			var o: Vector2 = notes[k][0]
			var rot: float = notes[k][1]
			var poly := PackedVector2Array()
			for q in [Vector2(-14, 0), Vector2(14, 0), Vector2(14, 56), Vector2(-14, 56)]:
				poly.push_back(o + Vector2(14, 0) + (q as Vector2).rotated(rot))
			wash2.tint_poly(poly, J.WHITE, 0.0, 1.5)
			for r in 3:
				var ly := o.y + 12.0 + r * 9.0
				strokes2.stroke(PackedVector2Array([Vector2(o.x + 6, ly), Vector2(o.x + 22, ly + 0.5)]), 1.6, 1.0, 0.0, J.INK, 0.8, 0.1, 0.8, k * 10.0 + r, 1.0)
			wash2.toon_blob(o + Vector2(20, 46), 3.5, 3.5, J.RED, k, 0.05, 0.8, 1.0, 10)
			wash2.toon_blob(o + Vector2(14, 2), 2.2, 2.2, J.INK, k + 5.0, 0.0, 0.0, 1.0, 8)


## Back wall, distant roofs, paving, and a gate (town) or fence (village).
class TownBackdrop extends InkNode:
	const J := preload("res://scripts/ink/ink_batch.gd")
	var width := 1600.0
	var is_town := true

	func _paint() -> void:
		var top := 420.0
		# distant hills
		var ridge := PackedVector2Array()
		var bottom := PackedVector2Array()
		var x := -200.0
		while x <= width + 200:
			var h := 90.0 + 50.0 * sin(x * 0.004 + 1.0) + 30.0 * sin(x * 0.011)
			ridge.push_back(Vector2(x, 260 - h))
			bottom.push_back(Vector2(x, 330))
			x += 20
		wash.wash_strip(ridge, bottom, Color(0.5, 0, J.INDIGO, 1.0), Color(0.5, 0, J.INDIGO, 0.0))
		strokes.stroke(ridge, 3.0, 0.5, 0.0, J.INK, 1, 0.02, 0.98, 1.0, 1.0)
		# back wall
		var wall_top := 300.0
		wash.tint_poly(PackedVector2Array([Vector2(-100, wall_top), Vector2(width + 100, wall_top), Vector2(width + 100, top), Vector2(-100, top)]),
			J.OCHRE if is_town else J.CELADON, 0.25 if is_town else 0.2, 2.5)
		if is_town:
			strokes.stroke(PackedVector2Array([Vector2(-100, wall_top - 6), Vector2(width + 100, wall_top - 6)]), 14.0, 1.0, 0.0, J.INDIGO, 1, 0.0, 1.0, 2.0, 1.0)
			strokes.stroke(PackedVector2Array([Vector2(-100, wall_top - 14), Vector2(width + 100, wall_top - 14)]), 3.0, 1.0, 0.0, J.INK, 1, 0.0, 1.0, 3.0, 1.0)
		else:
			for k in int(width / 30.0) + 6:
				var fx := -100.0 + k * 30.0
				strokes.stroke(PackedVector2Array([Vector2(fx, top), Vector2(fx, wall_top - 10)]), 5.0, 1.0, 0.0, J.OCHRE, 1, 0.05, 0.95, k, 1.0)
		# paving
		for r in 6:
			var y := top + 40.0 + r * 45.0
			var off := 40.0 * (r % 2)
			var xx := -60.0 + off
			while xx < width + 60:
				strokes.stroke(PackedVector2Array([Vector2(xx, y), Vector2(xx + 60, y + 1)]), 4.0, 1.0, 0.0, J.INDIGO, 0.22, 0.2, 0.7, xx + y)
				xx += 120
		# gate at the left (exit)
		var gx := 50.0
		for side in [-1.0, 1.0]:
			strokes2.toon_stroke(PackedVector2Array([Vector2(gx + side * 40, top + 120), Vector2(gx + side * 40, top - 110)]), 10.0, J.RED, 2.0, side, 0.99, 1.0)
		strokes2.toon_stroke(PackedVector2Array([Vector2(gx - 70, top - 108), Vector2(gx + 70, top - 108)]), 10.0, J.INK, 1.0, 5.0, 0.95, 1.0)
		strokes2.toon_stroke(PackedVector2Array([Vector2(gx - 55, top - 80), Vector2(gx + 55, top - 80)]), 7.0, J.RED, 1.5, 6.0, 0.95, 1.0)
