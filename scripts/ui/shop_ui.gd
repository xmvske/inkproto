## 店铺界面: buy list, sell list and services (客栈 rest). Pauses the game while open.
class_name ShopUI
extends CanvasLayer

const W := 1000.0
const H := 580.0

var root: Control
var content: Control
var building := ""
var tier := 0
var msg := ""
var title_label: Label
var desc_label: Label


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
	title_label = UIKit.label(box, "", Vector2(30, 10), 44, UIKit.RED_COL, true)
	desc_label = UIKit.label(box, "", Vector2(200, 30), 16, UIKit.SUB_COL)
	UIKit.button(box, "离开  Esc", Vector2(W - 140, 22), close, Vector2(110, 42))
	content = Control.new()
	content.position = Vector2(30, 90)
	content.size = Vector2(W - 60, H - 110)
	box.add_child(content)
	GS.changed.connect(_rebuild)
	visible = false


func open(id: String, place_tier: int = 0) -> void:
	GS.sfx("ui_open")
	building = id
	tier = place_tier
	msg = ""
	visible = true
	get_tree().paused = true
	_rebuild()


func close() -> void:
	visible = false
	get_tree().paused = false


func _process(_d: float) -> void:
	if visible and Input.is_action_just_pressed("back"):
		close()


func _icon(icon: String, pos: Vector2) -> void:
	var n := Node2D.new()
	n.position = pos
	content.add_child(n)
	var ic := ItemIcon.new()
	ic.icon = icon
	ic.scale = Vector2(0.85, 0.85)
	n.add_child(ic)


func _rebuild() -> void:
	if not visible:
		return
	for c in content.get_children():
		c.queue_free()
	if building == "bounty":
		_bounty_page()
		return
	var b: Dictionary = GameData.BUILDINGS[building]
	title_label.text = b.name
	desc_label.text = b.desc
	desc_label.position.x = 40 + title_label.get_minimum_size().x
	# wallet line
	_icon("stone", Vector2(14, 14))
	UIKit.label(content, "灵石  %d" % GS.stones, Vector2(36, 0), 20)
	UIKit.bar(content, Vector2(180, 4), Vector2(240, 20), GS.hp / GS.max_hp(), "HPBar", "气血 %d / %d" % [ceili(GS.hp), int(GS.max_hp())])
	var y := 50.0
	if b.has("rest"):
		UIKit.card(content, Vector2(0, y), Vector2(440, 150))
		UIKit.label(content, "上房一间", Vector2(24, y + 16), 28, UIKit.INK_COL, true)
		UIKit.label(content, "歇息一晚，气血尽复。", Vector2(24, y + 62), 17)
		UIKit.button(content, "住店  %d 灵石" % b.rest, Vector2(24, y + 94), _rest.bind(b.rest), Vector2(180, 44), "Primary")
		_seclusion_room(Vector2(480, y))
	var list := GS.shop_list(building, tier)
	if list.size() > 0:
		UIKit.card(content, Vector2(0, y), Vector2(460, 410))
		UIKit.label(content, "出售", Vector2(20, y + 12), 22, UIKit.RED_COL, true)
		y += 54
		for id in list:
			var it: Dictionary = GameData.ITEMS[id]
			_icon(it.icon, Vector2(36, y + 20))
			UIKit.label(content, it.name, Vector2(64, y + 6), 18)
			UIKit.label(content, "%d 灵石" % it.price, Vector2(250, y + 8), 16, UIKit.SUB_COL)
			var bb := UIKit.button(content, "购买", Vector2(352, y + 2), _buy.bind(id), Vector2(86, 38), "Primary")
			bb.disabled = GS.stones < it.price
			y += 50
	if b.buys:
		var sx := 480.0
		var sy := 50.0
		UIKit.card(content, Vector2(sx, sy), Vector2(460, 410))
		UIKit.label(content, "收购", Vector2(sx + 20, sy + 12), 22, UIKit.RED_COL, true)
		if GS.count("beast_hide") + GS.count("beast_bone") + GS.count("spirit_herb") > 0:
			UIKit.button(content, "一键出售", Vector2(sx + 330, sy + 10), _sell_all, Vector2(110, 36))
		sy += 54
		var any := false
		for id in GS.inventory.keys():
			var it: Dictionary = GameData.ITEMS[id]
			if it.kind != "材料":
				continue
			any = true
			_icon(it.icon, Vector2(sx + 36, sy + 20))
			UIKit.label(content, "%s  ×%d" % [it.name, GS.count(id)], Vector2(sx + 64, sy + 6), 18)
			UIKit.button(content, "卖 %d" % max(1, it.price / 2), Vector2(sx + 340, sy + 2), _sell.bind(id), Vector2(100, 38))
			sy += 50
		if not any:
			UIKit.label(content, "没有可出售的材料。\n郊野与荒野的妖兽会掉落兽皮、兽骨与妖核。", Vector2(sx + 20, sy), 16, UIKit.SUB_COL)
	UIKit.label(content, msg, Vector2(0, 466), 18, UIKit.RED_COL)


## 闭关静室: the only place to seclude. Rent is paid per day actually spent.
func _seclusion_room(o: Vector2) -> void:
	UIKit.card(content, o, Vector2(460, 410))
	var x := o.x + 24.0
	var y := o.y + 14.0
	UIKit.label(content, "闭关静室", Vector2(x, y), 28, UIKit.INK_COL, true)
	UIKit.label(content, "每日 %d 灵石" % GS.room_price(), Vector2(x + 300, y + 10), 17, UIKit.RED_COL)
	y += 50.0
	UIKit.label(content, GS.realm_title(), Vector2(x, y), 22, UIKit.RED_COL, true)
	y += 36.0
	var need := GS.exp_needed()
	if need <= 0:
		UIKit.label(content, "已至巅峰，无需闭关。", Vector2(x, y), 17)
		return
	UIKit.bar(content, Vector2(x, y), Vector2(412, 22), float(GS.exp_pts) / need, "ExpBar", "修为  %d / %d" % [GS.exp_pts, need])
	y += 34.0
	var info := "每日修为 +%d" % GS.exp_per_day()
	if GS.cultivation_full():
		info = "修为已圆满，需先突破（C · 修炼）"
	else:
		info += "  ·  约 %d 日圆满（共需 %d 灵石）" % [GS.days_to_full(), GS.days_to_full() * GS.room_price()]
	UIKit.para(content, info, Vector2(x, y), 412.0, 15, UIKit.SUB_COL)
	y += 52.0
	var opts := [[1, "1 日"], [7, "7 日"], [30, "30 日"], [9999, "至圆满"]]
	for i in opts.size():
		var days: int = opts[i][0]
		var real := mini(days, GS.days_to_full())
		var bx := x + (i % 2) * 208.0
		var by := y + (i / 2) * 56.0
		var btn := UIKit.button(content, "闭关 %s · %d 灵石" % [opts[i][1], maxi(1, real) * GS.room_price()], Vector2(bx, by), _seclude.bind(days), Vector2(200, 46), "Primary" if i == 3 else "")
		btn.disabled = GS.cultivation_full() or GS.stones < GS.room_price()
	y += 120.0
	UIKit.para(content, "灵石不够时会提前出关。闭关期间江湖历照常流逝，悬赏榜每 %d 日更新。" % GS.BOUNTY_PERIOD, Vector2(x, y), 412.0, 13, UIKit.SUB_COL)


func _seclude(days: int) -> void:
	var r := GS.seclude_at_inn(days)
	if r.get("broke", false) and r.days <= 0:
		msg = "灵石不足，租不起静室。"
	elif r.days <= 0:
		msg = "修为已满，需先突破。"
	else:
		msg = "闭关 %d 日，修为 +%d，房钱 %d 灵石。" % [r.days, r.gain, r.cost]
		if r.stage != "":
			msg += r.stage
		elif r.full:
			msg += "修为圆满，出关！"
		elif r.broke:
			msg += "灵石用尽，只得出关。"
	_rebuild()


## 悬赏榜: material-submission bounties posted in this town.
func _bounty_page() -> void:
	var place := GS.current_place
	title_label.text = "悬赏榜"
	desc_label.text = "张榜求物，交付材料即领赏银。每 %d 日换榜（还剩 %d 日）。" % [GS.BOUNTY_PERIOD, GS.days_to_new_bounties()]
	desc_label.position.x = 40 + title_label.get_minimum_size().x
	_icon("stone", Vector2(14, 14))
	UIKit.label(content, "灵石  %d" % GS.stones, Vector2(36, 0), 20)
	var list := GS.bounties(place)
	for i in list.size():
		var q: Dictionary = list[i]
		var it: Dictionary = GameData.ITEMS[q.item]
		var cx := i * 312.0
		var cy := 50.0
		UIKit.card(content, Vector2(cx, cy), Vector2(300, 390))
		# a pinned notice: red seal + calligraphy title
		var seal := UIKit.label(content, "赏", Vector2(cx + 238, cy + 14), 30, Color(1, 0.97, 0.92), true)
		var sb := ColorRect.new()
		sb.color = UIKit.RED_COL if not q.done else Color(UIKit.SUB_COL, 0.6)
		sb.position = Vector2(cx + 232, cy + 14)
		sb.size = Vector2(44, 44)
		content.add_child(sb)
		content.move_child(sb, seal.get_index())
		UIKit.label(content, "求 · " + it.name, Vector2(cx + 22, cy + 16), 30, UIKit.INK_COL, true)
		_icon(it.icon, Vector2(cx + 150, cy + 130))
		var big := content.get_child(content.get_child_count() - 1)
		big.scale = Vector2(2.0, 2.0)
		var have := GS.count(q.item)
		UIKit.label(content, "需交付  %d 件" % q.n, Vector2(cx + 22, cy + 200), 20)
		UIKit.label(content, "现有 %d / %d" % [have, q.n], Vector2(cx + 22, cy + 232), 16, UIKit.JADE if have >= q.n else UIKit.SUB_COL)
		UIKit.label(content, "赏银  %d 灵石" % q.reward, Vector2(cx + 22, cy + 266), 22, UIKit.RED_COL, true)
		if q.done:
			UIKit.label(content, "已揭榜", Vector2(cx + 22, cy + 322), 24, UIKit.SUB_COL, true)
		elif have < q.n:
			UIKit.label(content, "材料不足 · 还差 %d 件" % (q.n - have), Vector2(cx + 22, cy + 328), 16, UIKit.SUB_COL)
		else:
			UIKit.button(content, "交付", Vector2(cx + 22, cy + 318), _submit.bind(i), Vector2(256, 48), "Primary")
	UIKit.label(content, msg if msg != "" else "妖兽材料在郊野、荒野打怪掉落。", Vector2(0, 456), 18, UIKit.RED_COL if msg != "" else UIKit.SUB_COL)


func _submit(i: int) -> void:
	msg = GS.submit_bounty(GS.current_place, i)
	_rebuild()


func _buy(id: String) -> void:
	msg = GS.buy(id)
	GS.sfx("coin")
	_rebuild()


func _sell(id: String) -> void:
	msg = GS.sell(id)
	GS.sfx("coin")
	_rebuild()


func _sell_all() -> void:
	var total := 0
	for id in GS.inventory.keys():
		if id in ["beast_hide", "beast_bone", "spirit_herb"]:
			while GS.count(id) > 0:
				total += max(1, GameData.ITEMS[id].price / 2)
				GS.sell(id)
	msg = "一键出售，共得灵石 %d。" % total
	_rebuild()


func _rest(cost: int) -> void:
	if GS.stones < cost:
		msg = "灵石不足。"
	elif GS.hp >= GS.max_hp():
		msg = "你精神饱满，无需歇息。"
	else:
		GS.stones -= cost
		GS.hp = GS.max_hp()
		msg = "一夜好眠，气血尽复。"
	GS.changed.emit()
	_rebuild()
