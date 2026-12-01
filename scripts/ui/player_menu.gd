## 角色界面 (C): 人物 / 行囊 / 修炼 / 武学. Pauses the game while open.
class_name PlayerMenu
extends CanvasLayer

const I := preload("res://scripts/ink/ink_batch.gd")
const W := 1060.0
const H := 610.0

var root: Control
var content: Control
var tab := "character"
var tab_buttons := {}
var selected_item := ""
var msg := ""


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var veil := ColorRect.new()
	veil.color = Color(0.08, 0.08, 0.12, 0.45)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(veil)
	var org := Vector2((1280 - W) * 0.5, (720 - H) * 0.5)
	var box := UIKit.panel(root, org, Vector2(W, H))
	var title := UIKit.label(box, "江湖行", Vector2(30, 14), 34, UIKit.RED_COL, true)
	var x := 190.0
	for t in [["character", "人物"], ["inventory", "行囊"], ["cultivation", "修炼"], ["skills", "武学"]]:
		var b := UIKit.button(box, t[1], Vector2(x, 20), _on_tab.bind(t[0]), Vector2(110, 42), "Tab")
		b.add_theme_font_size_override("font_size", 19)
		tab_buttons[t[0]] = b
		x += 118
	UIKit.button(box, "关闭  C", Vector2(W - 130, 20), close, Vector2(100, 42))
	var line := ColorRect.new()
	line.color = Color(UIKit.INK_COL, 0.1)
	line.position = Vector2(24, 74)
	line.size = Vector2(W - 48, 1)
	box.add_child(line)
	content = Control.new()
	content.position = Vector2(30, 96)
	content.size = Vector2(W - 60, H - 120)
	box.add_child(content)
	GS.changed.connect(_rebuild)
	visible = false


func open(t: String = "") -> void:
	GS.sfx("ui_open")
	Cursors.apply("pointer")
	if t != "":
		tab = t
	visible = true
	get_tree().paused = true
	_rebuild()


func close() -> void:
	visible = false
	get_tree().paused = false


func _process(_d: float) -> void:
	if Input.is_action_just_pressed("menu"):
		if visible:
			close()
		elif not get_tree().paused:
			open()
	elif visible and Input.is_action_just_pressed("back"):
		close()


func _on_tab(t: String) -> void:
	tab = t
	msg = ""
	_rebuild()


func _rebuild() -> void:
	if not visible:
		return
	for c in content.get_children():
		c.queue_free()
	for k in tab_buttons:
		tab_buttons[k].theme_type_variation = "TabOn" if k == tab else "Tab"
	match tab:
		"character": _character()
		"inventory": _inventory()
		"cultivation": _cultivation()
		"skills": _skills()


func _painter(parent: Node, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _character() -> void:
	var c := UIKit.card(content, Vector2(0, 0), Vector2(320, 480))
	var holder := _painter(content, Vector2(160, 420))
	var p := Player.new()
	p.display = true
	p.base_scale = 4.4
	p.martial = GS.martial
	holder.add_child(p)
	var r := GS.realm_data()
	var x := 360.0
	UIKit.label(content, "无名散修", Vector2(x, -4), 40, UIKit.INK_COL, true)
	UIKit.label(content, "%s  ·  第 %d 重天（江州之巅为罡气）" % [GS.realm_title(), GS.realm + 1], Vector2(x, 52), 18, UIKit.RED_COL)
	UIKit.bar(content, Vector2(x, 96), Vector2(560, 22), GS.hp / GS.max_hp(), "HPBar", "气血  %d / %d" % [ceili(GS.hp), int(GS.max_hp())])
	var need := GS.exp_needed()
	UIKit.bar(content, Vector2(x, 128), Vector2(560, 22), 1.0 if need <= 0 else float(GS.exp_pts) / need, "ExpBar",
		("修为  %d / %d" % [GS.exp_pts, need]) if need > 0 else "修为圆满")
	var stats := [["攻击", str(int(GS.atk()))], ["身法", str(int(GS.speed()))], ["灵石", str(GS.stones)],
		["武学", GameData.MARTIAL[GS.martial].name], ["绝技", GameData.ULTIMATES[GS.ultimate].name], ["所在", "江州"]]
	for i in stats.size():
		var cx := x + (i % 3) * 190.0
		var cy := 180.0 + (i / 3) * 110.0
		var cc := UIKit.card(content, Vector2(cx, cy), Vector2(176, 96))
		UIKit.label(content, stats[i][0], Vector2(cx + 16, cy + 12), 15, UIKit.SUB_COL)
		UIKit.label(content, stats[i][1], Vector2(cx + 16, cy + 38), 26, UIKit.INK_COL, true)
	UIKit.label(content, "按 C 随时打开此界面 · Tab 切换画风", Vector2(x, 440), 14, UIKit.SUB_COL)


func _inventory() -> void:
	var ids: Array = GS.inventory.keys()
	ids.sort_custom(func(a, b): return GameData.ITEMS[a].kind + a < GameData.ITEMS[b].kind + b)
	var cols := 6
	var slot := 90.0
	for i in 24:
		var pos := Vector2((i % cols) * (slot + 10), (i / cols) * (slot + 10))
		var b := Button.new()
		b.position = pos
		b.custom_minimum_size = Vector2(slot, slot)
		b.size = Vector2(slot, slot)
		b.theme_type_variation = "Slot"
		content.add_child(b)
		if i < ids.size():
			var id: String = ids[i]
			b.pressed.connect(func(): selected_item = id; msg = ""; _rebuild())
			if id == selected_item:
				b.theme_type_variation = "SlotOn"
			var ic := ItemIcon.new()
			ic.icon = GameData.ITEMS[id].icon
			ic.position = Vector2(slot * 0.5, slot * 0.44)
			ic.scale = Vector2(1.25, 1.25)
			b.add_child(ic)
			var cl := UIKit.label(b, "%d" % GS.count(id), Vector2(slot - 30, slot - 26), 14, UIKit.SUB_COL)
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			b.disabled = true
	var si := ItemIcon.new()
	si.icon = "stone"
	si.scale = Vector2(0.8, 0.8)
	_painter(content, Vector2(14, 430)).add_child(si)
	UIKit.label(content, "灵石  %d" % GS.stones, Vector2(36, 416), 20)
	var dx := 620.0
	UIKit.card(content, Vector2(dx, 0), Vector2(380, 480))
	if selected_item != "" and GS.count(selected_item) > 0:
		var it: Dictionary = GameData.ITEMS[selected_item]
		var big := ItemIcon.new()
		big.icon = it.icon
		big.scale = Vector2(2.2, 2.2)
		_painter(content, Vector2(dx + 190, 80)).add_child(big)
		UIKit.label(content, it.name, Vector2(dx + 24, 140), 30, UIKit.INK_COL, true)
		UIKit.label(content, "%s  ·  持有 %d  ·  售价 %d 灵石" % [it.kind, GS.count(selected_item), max(1, it.price / 2)], Vector2(dx + 24, 188), 15, UIKit.RED_COL)
		var d := UIKit.label(content, it.desc, Vector2(dx + 24, 220), 17)
		d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		d.size = Vector2(330, 120)
		if it.kind in ["丹药", "秘籍"]:
			UIKit.button(content, "使用", Vector2(dx + 24, 360), _use.bind(selected_item), Vector2(140, 46), "Primary")
	else:
		UIKit.label(content, "选择一件物品查看详情", Vector2(dx + 24, 28), 18, UIKit.SUB_COL)
	UIKit.label(content, msg, Vector2(dx + 24, 420), 17, UIKit.RED_COL)


func _use(id: String) -> void:
	msg = GS.use_item(id)
	_rebuild()


func _cultivation() -> void:
	var lad := UIKit.card(content, Vector2(0, 0), Vector2(470, 480))
	var lp := RealmLadder.new()
	_painter(content, Vector2(0, 0)).add_child(lp)
	for i in GameData.REALMS.size():
		var y := 432.0 - i * 80.0
		var r: Dictionary = GameData.REALMS[i]
		var locked := i > GameData.REGION_MAX_REALM
		var col := UIKit.RED_COL if i == GS.realm else (UIKit.INK_COL if i < GS.realm else Color(UIKit.INK_COL, 0.4))
		UIKit.label(content, r.name + "境", Vector2(78, y - 22), 30 if i == GS.realm else 26, col, true)
		var sub := "气血 %d · 攻击 %d" % [r.hp, r.atk]
		if locked:
			sub = "江州之外"
		UIKit.label(content, sub, Vector2(220, y - 12), 15, col)
		if i < GS.realm:
			UIKit.label(content, "已突破", Vector2(380, y - 12), 15, UIKit.JADE)
		elif i == GS.realm:
			UIKit.label(content, "当前", Vector2(390, y - 12), 15, UIKit.RED_COL)
	var x := 500.0
	UIKit.card(content, Vector2(x, 0), Vector2(500, 480))
	x += 24
	UIKit.label(content, "当前境界", Vector2(x, 18), 16, UIKit.SUB_COL)
	UIKit.label(content, GS.realm_data().name + "境", Vector2(x, 40), 54, UIKit.RED_COL, true)
	var need := GS.exp_needed()
	# minor stage seal next to the realm name
	var st := GS.stage()
	var stl := UIKit.label(content, GS.stage_name(), Vector2(x + 176, 56), 30, UIKit.INK_COL, true)
	stl.add_theme_color_override("font_color", [UIKit.SUB_COL, UIKit.INK_COL, UIKit.RED_COL][st])
	if need > 0:
		UIKit.bar(content, Vector2(x, 118), Vector2(450, 24), float(GS.exp_pts) / need, "ExpBar", "修为  %d / %d" % [GS.exp_pts, need])
		# thirds = 初期 | 中期 | 后期
		for k in [1, 2]:
			var tick := ColorRect.new()
			tick.color = Color(UIKit.INK_COL, 0.55)
			tick.position = Vector2(x + 450.0 * k / 3.0 - 1.0, 114)
			tick.size = Vector2(2, 32)
			tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(tick)
		var nxt: Dictionary = GameData.REALMS[GS.realm + 1]
		if st < 2:
			UIKit.label(content, "下一小境界：%s（修为 %d · 气血 +%d · 攻击 +%d）" % [GS.stage_name(st + 1), GS.stage_exp(st + 1), int(round(GS.stage_bonus("hp", st + 1) - GS.stage_bonus("hp", st))), int(round(GS.stage_bonus("atk", st + 1) - GS.stage_bonus("atk", st)))], Vector2(x, 148), 16, UIKit.SUB_COL)
		else:
			UIKit.label(content, "下一境界：%s境（气血 %d · 攻击 %d）" % [nxt.name, nxt.hp, nxt.atk], Vector2(x, 148), 16, UIKit.SUB_COL)
		# 闭关 only happens in an inn's 静室 (see ShopUI): here we just show the numbers
		var info := "闭关修炼  ·  每日修为 +%d" % GS.exp_per_day()
		if not GS.cultivation_full():
			info += "  ·  约 %d 日圆满" % GS.days_to_full()
		UIKit.label(content, info, Vector2(x, 180), 18, UIKit.INK_COL, true)
		UIKit.para(content, "闭关须在城镇或村落的「客栈」租下静室，每日 %d 灵石（按境界计价）。" % GS.room_price(), Vector2(x, 214), 450.0, 15, UIKit.SUB_COL)
		var pill := GS.break_pill()
		var have := GS.count(pill)
		var pi := ItemIcon.new()
		pi.icon = "pill_break"
		pi.scale = Vector2(0.8, 0.8)
		_painter(content, Vector2(x + 14, 296)).add_child(pi)
		UIKit.label(content, "突破所需：%s  （持有 %d）" % [GameData.ITEMS[pill].name, have], Vector2(x + 36, 284), 16, UIKit.JADE if have > 0 else UIKit.RED_COL)
		var b := UIKit.button(content, "突  破", Vector2(x, 320), _break, Vector2(200, 52), "Primary")
		b.add_theme_font_override("font", UIKit.title_font())
		b.add_theme_font_size_override("font_size", 28)
		b.disabled = not GS.can_break_through()
		var reason := GS.break_block_reason()
		if reason != "":
			UIKit.para(content, reason, Vector2(x + 214, 322), 240.0, 14, UIKit.SUB_COL)
	else:
		UIKit.label(content, "已至巅峰。", Vector2(x, 130), 20)
	var py := 388.0
	var bx := x
	for id in ["cultivation_pill", "focus_pill"]:
		if GS.count(id) > 0:
			UIKit.button(content, "服用%s ×%d" % [GameData.ITEMS[id].name, GS.count(id)], Vector2(bx, py), _use.bind(id), Vector2(210, 38))
			bx += 222
	UIKit.label(content, msg, Vector2(x, 440), 16, UIKit.RED_COL)


func _seclude_unused(days: int) -> void:
	var r := GS.seclude(days)
	if r.get("stage", "") != "":
		msg = "闭关 %d 日，修为 +%d。%s" % [r.days, r.gain, r.stage]
		_rebuild()
		return
	if r.days <= 0:
		msg = "修为已满，需先突破。"
	elif r.full:
		msg = "闭关 %d 日，修为 +%d。修为圆满，出关！" % [r.days, r.gain]
	else:
		msg = "闭关 %d 日，修为 +%d。" % [r.days, r.gain]
	_rebuild()


func _break() -> void:
	if GS.break_through():
		msg = "突破成功！踏入%s。" % GS.realm_title()
		_rebuild()


func _skills() -> void:
	UIKit.label(content, "已习武学 · 决定普通攻击  ·  按境界分阶，境界不足无法施展", Vector2(0, -6), 22, UIKit.INK_COL, true)
	# only manuals you have actually learned are listed; the rest are found at the 藏宝阁
	var ids: Array = GameData.MARTIAL.keys().filter(func(k): return GS.known_martial.has(k))
	var cw := 328.0
	var ch := 168.0
	var i := 0
	for id in ids:
		var m: Dictionary = GameData.MARTIAL[id]
		var usable := GS.can_use_martial(id)
		var cx := (i % 3) * (cw + 8.0)
		var cy := 34.0 + (i / 3) * (ch + 10.0)
		i += 1
		UIKit.card(content, Vector2(cx, cy), Vector2(cw, ch))
		var col := UIKit.INK_COL if usable else Color(UIKit.INK_COL, 0.45)
		UIKit.label(content, m.name, Vector2(cx + 18, cy + 8), 28, col, true)
		UIKit.label(content, "%s · %s" % [m.kind, GS.martial_tier_name(id)], Vector2(cx + 190, cy + 18), 14, UIKit.RED_COL if usable else UIKit.SUB_COL)
		UIKit.para(content, m.desc, Vector2(cx + 18, cy + 50), cw - 36.0, 14, col)
		UIKit.label(content, "攻击 ×%.2f · 每 %.2f 秒" % [m.dmg, m.interval], Vector2(cx + 18, cy + ch - 34), 14, UIKit.SUB_COL)
		if not usable:
			UIKit.label(content, "%s境可用" % GameData.REALMS[int(m.realm)].name, Vector2(cx + cw - 96, cy + ch - 36), 15, UIKit.SUB_COL)
		elif GS.martial == id:
			UIKit.label(content, "已装备", Vector2(cx + cw - 84, cy + ch - 40), 20, UIKit.RED_COL)
		else:
			UIKit.button(content, "装备", Vector2(cx + cw - 96, cy + ch - 46), _equip.bind(id), Vector2(80, 38), "Primary")
	var y := 34.0 + ceili(ids.size() / 3.0) * (ch + 10.0)
	# bottom row: 绝技 (left) and 身法 (right)
	var u: Dictionary = GameData.ULTIMATES[GS.ultimate]
	UIKit.card(content, Vector2(0, y), Vector2(496, 86))
	UIKit.label(content, "绝技 · " + u.name, Vector2(18, y + 6), 26, UIKit.INK_COL, true)
	UIKit.label(content, "右键 · 攻击 ×%.0f · 真气 %d" % [u.dmg, u.cost], Vector2(270, y + 16), 13, UIKit.RED_COL)
	UIKit.para(content, u.desc, Vector2(18, y + 42), 460.0, 13, UIKit.INK_COL)
	var mv: Dictionary = GS.movement_info()
	UIKit.card(content, Vector2(504, y), Vector2(496, 86))
	UIKit.label(content, "身法 · " + mv.name, Vector2(522, y + 6), 26, UIKit.INK_COL, true)
	UIKit.label(content, ("空格 · %s · 冷却 %.2f 秒" % [mv.kind, mv.cd]) if GS.movement != "" else "空格 · 藏宝阁有售身法秘籍", Vector2(760, y + 16), 13, UIKit.RED_COL)
	UIKit.para(content, mv.desc, Vector2(522, y + 40), 300.0, 13, UIKit.INK_COL)
	# switch between the learned movement arts (there is no default one)
	var opts: Array = GS.known_movement.duplicate()
	var bx := 1000.0 - 14.0
	for oi in range(opts.size() - 1, -1, -1):
		var mid: String = opts[oi]
		var nm: String = GameData.MOVEMENT[mid].name
		var w := 24.0 + nm.length() * 15.0
		bx -= w
		if GS.movement == mid:
			var cur := UIKit.label(content, "使用中", Vector2(bx, y + 48), 15, UIKit.RED_COL)
			cur.size = Vector2(w, 30)
			cur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			var b := UIKit.button(content, nm, Vector2(bx, y + 46), _equip_move.bind(mid), Vector2(w, 32))
			b.add_theme_font_size_override("font_size", 13)
		bx -= 6.0


func _equip_move(id: String) -> void:
	GS.movement = id
	GS.sfx("ui_click", -4.0)
	GS.changed.emit()
	_rebuild()


func _equip(id: String) -> void:
	if not GS.can_use_martial(id):
		return
	GS.martial = id
	GS.changed.emit()


class RealmLadder extends InkNode:
	const J := preload("res://scripts/ink/ink_batch.gd")

	func _paint() -> void:
		var n: int = GameData.REALMS.size()
		strokes.stroke(PackedVector2Array([Vector2(44, 446), Vector2(44, 432 - (n - 1) * 80.0)]), 4.0, 0.9, 0.2, J.INK, 1.0, 0.05, 0.95, 3.0, 1.0)
		for i in n:
			var c := Vector2(44, 432 - i * 80.0)
			if i < GS.realm:
				wash.toon_blob(c, 10, 10, J.CELADON, float(i), 0.05, 2.0)
			elif i == GS.realm:
				wash.toon_blob(c, 15, 15, J.RED, float(i), 0.05, 3.0)
				wash.fill(InkBatch.blob_rim(c + Vector2(-4, -5), 4, 3, 1.0, 0.0, 10), J.WHITE, 1.0, 0.8)
			else:
				wash.tint_blob(c, 9, 9, J.WHITE, 0.0, float(i), 0.05, 2.0)
