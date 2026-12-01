## 城中人物: a one-row strip of NPC cards (portrait, realm, name) at the top of town scenes.
## When the town has more people than fit, the strip collapses to the first few plus a "全部" card that
## opens a large grid popup. Clicking any card opens that person's detail card.
class_name NpcPanel
extends Control

const CARD := Vector2(78, 104)
const GAP := 8.0
const STRIP_X0 := 400.0
const STRIP_W := 500.0

var place_id := ""
var npcs: Array = []
var strip: Control
var popup_all: Control = null
var popup_info: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	npcs = GS.town_npcs(place_id)
	strip = Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	_build_strip()


func _build_strip() -> void:
	var fit := int((STRIP_W + GAP) / (CARD.x + GAP))
	var collapsed := npcs.size() > fit
	var shown := (fit - 1) if collapsed else npcs.size()
	var n_cards := shown + (1 if collapsed else 0)
	var total := n_cards * (CARD.x + GAP) - GAP
	var x0 := STRIP_X0 + (STRIP_W - total) * 0.5
	# paper backing with a small caption
	var back := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UIKit.PAPER, 0.85)
	sb.border_color = Color(UIKit.INK_COL, 0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.08)
	sb.shadow_size = 6
	back.add_theme_stylebox_override("panel", sb)
	back.position = Vector2(x0 - 12, 8)
	back.size = Vector2(total + 24, CARD.y + 36)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(back)
	var cap := UIKit.label(strip, "城中人物 · %d" % npcs.size(), Vector2(x0, 12), 13, UIKit.SUB_COL)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in shown:
		var c := NpcCard.new()
		c.npc = npcs[i]
		c.panel = self
		c.position = Vector2(x0 + i * (CARD.x + GAP), 34)
		c.size = CARD
		strip.add_child(c)
	if collapsed:
		var more := NpcCard.new()
		more.panel = self
		more.more_count = npcs.size() - shown
		more.position = Vector2(x0 + shown * (CARD.x + GAP), 34)
		more.size = CARD
		strip.add_child(more)


func _modal(sz: Vector2, title: String) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var veil := ColorRect.new()
	veil.color = Color(0.08, 0.08, 0.12, 0.45)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _close(root))
	root.add_child(veil)
	var box := UIKit.panel(root, (Vector2(1280, 720) - sz) * 0.5, sz)
	UIKit.label(box, title, Vector2(28, 12), 36, UIKit.RED_COL, true)
	UIKit.button(box, "关闭  Esc", Vector2(sz.x - 136, 18), func(): _close(root), Vector2(110, 40))
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.12)
	get_tree().paused = true
	GS.sfx("ui_open")
	return box


func _close(root: Control) -> void:
	if root == popup_all:
		popup_all = null
	if root == popup_info:
		popup_info = null
	root.queue_free()
	if popup_all == null and popup_info == null:
		get_tree().paused = false


func _process(_d: float) -> void:
	if Input.is_action_just_pressed("back"):
		if popup_info != null:
			_close(popup_info)
		elif popup_all != null:
			_close(popup_all)


func open_all() -> void:
	var rows := ceili(npcs.size() / 9.0)
	var box := _modal(Vector2(900, 120.0 + rows * (CARD.y + 20.0) + 20.0), "城中人物")
	popup_all = box.get_parent()
	UIKit.label(box, "%s · 共 %d 人 · 点击查看详情" % [GS.location(place_id).name, npcs.size()], Vector2(180, 30), 15, UIKit.SUB_COL)
	var cols := 9
	for i in npcs.size():
		var c := NpcCard.new()
		c.npc = npcs[i]
		c.panel = self
		c.position = Vector2(34 + (i % cols) * (CARD.x + 16), 96 + (i / cols) * (CARD.y + 20))
		c.size = CARD
		box.add_child(c)


func open_info(n: Dictionary) -> void:
	var box := _modal(Vector2(640, 380), n.name)
	popup_info = box.get_parent()
	# big portrait
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.93, 0.87)
	sb.border_color = Color(UIKit.INK_COL, 0.2)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	frame.add_theme_stylebox_override("panel", sb)
	frame.position = Vector2(28, 76)
	frame.size = Vector2(200, 270)
	frame.clip_contents = true
	box.add_child(frame)
	var holder := Node2D.new()
	holder.position = Vector2(100, 262)
	frame.add_child(holder)
	holder.add_child(NpcPanel.portrait_body(n, 3.6))
	var x := 256.0
	var stats := GS.npc_stats(n)
	UIKit.label(box, n.role, Vector2(x, 80), 18, UIKit.SUB_COL)
	UIKit.label(box, GS.npc_title(n), Vector2(x, 106), 30, UIKit.RED_COL, true)
	var rows := [["气血", str(stats.hp)], ["攻击", str(stats.atk)], ["所在", GS.location(place_id).name]]
	for i in rows.size():
		var cx := x + i * 120.0
		UIKit.card(box, Vector2(cx, 156), Vector2(110, 70))
		UIKit.label(box, rows[i][0], Vector2(cx + 12, 162), 13, UIKit.SUB_COL)
		UIKit.label(box, rows[i][1], Vector2(cx + 12, 184), 22, UIKit.INK_COL, true)
	UIKit.para(box, n.bio, Vector2(x, 246), 350.0, 15, UIKit.INK_COL)
	var rel := "比你强出一筹" if n.realm > GS.realm else ("与你同境" if n.realm == GS.realm else "修为不及你")
	UIKit.label(box, "印象：" + rel, Vector2(x, 316), 14, UIKit.JADE)


## A display-only Player painted with this NPC's look.
static func portrait_body(n: Dictionary, s: float) -> Player:
	var p := Player.new()
	p.display = true
	p.armed = n.armed
	p.hat = n.hat
	p.robe_hue = n.robe
	p.sash_hue = n.sash
	p.base_scale = s
	return p


# =====================================================================================

class NpcCard extends Control:
	var npc: Dictionary = {}
	var panel: NpcPanel
	var more_count := 0
	var hover_k := 0.0
	var hovered := false
	var shade: Panel

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pivot_offset = size * 0.5
		mouse_entered.connect(func(): hovered = true)
		mouse_exited.connect(func(): hovered = false)
		shade = Panel.new()
		shade.size = size
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		if more_count > 0:
			var big := UIKit.label(self, "+%d" % more_count, Vector2(0, 22), 30, UIKit.RED_COL, true)
			big.size = Vector2(size.x, 36)
			big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			big.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var t := UIKit.label(self, "展开全部", Vector2(0, 66), 13, UIKit.INK_COL)
			t.size = Vector2(size.x, 20)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return
		# portrait window (clipped head-and-shoulders)
		var win := Control.new()
		win.position = Vector2(9, 6)
		win.size = Vector2(size.x - 18, 56)
		win.clip_contents = true
		win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(win)
		var bgc := ColorRect.new()
		bgc.color = Color(0.95, 0.92, 0.86)
		bgc.size = win.size
		bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.add_child(bgc)
		var holder := Node2D.new()
		holder.position = Vector2(win.size.x * 0.5, 146)
		win.add_child(holder)
		holder.add_child(NpcPanel.portrait_body(npc, 2.1))
		var rl := UIKit.label(self, GS.npc_title(npc), Vector2(0, 64), 11, UIKit.RED_COL)
		rl.size = Vector2(size.x, 16)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nl := UIKit.label(self, npc.name, Vector2(0, 80), 15, UIKit.INK_COL, true)
		nl.size = Vector2(size.x, 20)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			GS.sfx("ui_click", -4.0)
			if more_count > 0:
				panel.open_all()
			else:
				panel.open_info(npc)
			accept_event()

	func _process(delta: float) -> void:
		hover_k = lerpf(hover_k, 1.0 if hovered else 0.0, 1.0 - exp(-16.0 * delta))
		var s := 1.0 + 0.05 * hover_k
		scale = Vector2(s, s)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.995, 0.985, 0.96)
		sb.border_color = Color(UIKit.RED_COL, 0.3 + 0.6 * hover_k) if more_count > 0 or hovered else Color(UIKit.INK_COL, 0.18)
		sb.set_border_width_all(2 if hovered else 1)
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(0, 0, 0, 0.08 + 0.1 * hover_k)
		sb.shadow_size = int(2 + 5 * hover_k)
		sb.shadow_offset = Vector2(0, 2)
		shade.add_theme_stylebox_override("panel", sb)
