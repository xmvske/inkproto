## Project-wide UI theme (modern, flat, rounded) + helpers.
## GS assigns theme() to the root window, so every Control in every scene uses it.
## Fonts: Noto Sans SC (body, OFL) and Ma Shan Zheng (calligraphy titles, OFL) in assets/fonts.
class_name UIKit
extends RefCounted

const INK_COL := Color(0.13, 0.13, 0.18)
const SUB_COL := Color(0.42, 0.41, 0.42)
const PAPER := Color(0.985, 0.97, 0.94)
const RED_COL := Color(0.78, 0.22, 0.17)
const JADE := Color(0.31, 0.54, 0.46)
const GOLD := Color(0.79, 0.62, 0.3)
const QI_COL := Color(0.35, 0.47, 0.66)

static var _theme: Theme
static var _body: FontVariation
static var _bold: FontVariation
static var _title: FontFile


static func body_font() -> Font:
	if _body == null:
		var base: FontFile = load("res://assets/fonts/NotoSansSC.ttf")
		_body = FontVariation.new()
		_body.base_font = base
		_body.variation_opentype = {"wght": 450}
		_bold = FontVariation.new()
		_bold.base_font = base
		_bold.variation_opentype = {"wght": 700}
	return _body


static func bold_font() -> Font:
	body_font()
	return _bold


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	return _title


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 17
	for cls in ["Label", "Button", "RichTextLabel", "LineEdit"]:
		t.set_color("font_color", cls, INK_COL)
	t.set_color("default_color", "RichTextLabel", INK_COL)
	# panels: paper card, soft shadow, hairline border
	var panel := _box(Color(PAPER, 0.97), Color(INK_COL, 0.12), 1, 16)
	panel.shadow_color = Color(0, 0, 0, 0.28)
	panel.shadow_size = 22
	panel.shadow_offset = Vector2(0, 6)
	panel.set_content_margin_all(24)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)
	# card (inner sections)
	t.add_type("Card")
	t.set_type_variation("Card", "PanelContainer")
	var card := _box(Color(1, 1, 1, 0.65), Color(INK_COL, 0.08), 1, 12)
	card.set_content_margin_all(16)
	t.set_stylebox("panel", "Card", card)
	# HUD card
	t.add_type("HUDCard")
	t.set_type_variation("HUDCard", "PanelContainer")
	var hud := _box(Color(PAPER, 0.86), Color(INK_COL, 0.1), 1, 14)
	hud.shadow_color = Color(0, 0, 0, 0.15)
	hud.shadow_size = 10
	hud.set_content_margin_all(14)
	t.set_stylebox("panel", "HUDCard", hud)
	# prompt pill (dark)
	t.add_type("Prompt")
	t.set_type_variation("Prompt", "PanelContainer")
	var pr := _box(Color(INK_COL, 0.82), Color(1, 1, 1, 0.15), 1, 22)
	pr.content_margin_left = 22
	pr.content_margin_right = 22
	pr.content_margin_top = 8
	pr.content_margin_bottom = 8
	t.set_stylebox("panel", "Prompt", pr)
	# buttons
	t.set_stylebox("normal", "Button", _box(Color(1, 1, 1, 0.8), Color(INK_COL, 0.18), 1, 10))
	t.set_stylebox("hover", "Button", _box(Color(1, 1, 1, 1), RED_COL, 1, 10))
	t.set_stylebox("pressed", "Button", _box(Color(RED_COL, 0.12), RED_COL, 1, 10))
	t.set_stylebox("disabled", "Button", _box(Color(INK_COL, 0.04), Color(INK_COL, 0.08), 1, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_hover_color", "Button", RED_COL)
	t.set_color("font_pressed_color", "Button", RED_COL)
	t.set_color("font_disabled_color", "Button", Color(INK_COL, 0.35))
	t.set_color("font_focus_color", "Button", INK_COL)
	# primary button (cinnabar)
	t.add_type("Primary")
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", _box(RED_COL, RED_COL, 0, 10))
	t.set_stylebox("hover", "Primary", _box(RED_COL.lightened(0.1), RED_COL, 0, 10))
	t.set_stylebox("pressed", "Primary", _box(RED_COL.darkened(0.15), RED_COL, 0, 10))
	t.set_stylebox("disabled", "Primary", _box(Color(INK_COL, 0.12), Color(INK_COL, 0.0), 0, 10))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Primary", Color(1, 0.98, 0.95))
	t.set_color("font_disabled_color", "Primary", Color(1, 1, 1, 0.7))
	# tab buttons
	t.add_type("Tab")
	t.set_type_variation("Tab", "Button")
	t.set_stylebox("normal", "Tab", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8))
	t.set_stylebox("hover", "Tab", _box(Color(INK_COL, 0.05), Color(0, 0, 0, 0), 0, 8))
	t.set_stylebox("pressed", "Tab", _box(Color(INK_COL, 0.08), Color(0, 0, 0, 0), 0, 8))
	t.add_type("TabOn")
	t.set_type_variation("TabOn", "Button")
	var on := _box(Color(RED_COL, 0.1), RED_COL, 0, 8)
	on.border_width_bottom = 3
	t.set_stylebox("normal", "TabOn", on)
	t.set_stylebox("hover", "TabOn", on)
	t.set_stylebox("pressed", "TabOn", on)
	t.set_color("font_color", "TabOn", RED_COL)
	t.set_color("font_hover_color", "TabOn", RED_COL)
	# slot button (inventory)
	t.add_type("Slot")
	t.set_type_variation("Slot", "Button")
	t.set_stylebox("normal", "Slot", _box(Color(1, 1, 1, 0.7), Color(INK_COL, 0.1), 1, 12))
	t.set_stylebox("hover", "Slot", _box(Color(1, 1, 1, 1), Color(RED_COL, 0.6), 1, 12))
	t.set_stylebox("pressed", "Slot", _box(Color(RED_COL, 0.08), RED_COL, 2, 12))
	t.set_stylebox("disabled", "Slot", _box(Color(INK_COL, 0.03), Color(INK_COL, 0.05), 1, 12))
	t.add_type("SlotOn")
	t.set_type_variation("SlotOn", "Button")
	t.set_stylebox("normal", "SlotOn", _box(Color(RED_COL, 0.08), RED_COL, 2, 12))
	t.set_stylebox("hover", "SlotOn", _box(Color(RED_COL, 0.1), RED_COL, 2, 12))
	# progress bars
	# bars: no content margins, otherwise their minimum height grows past the size we ask for
	var pb_bg := _box(Color(INK_COL, 0.12), Color(0, 0, 0, 0), 0, 6)
	pb_bg.set_content_margin_all(0)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	var pb_fill := _box(RED_COL, Color(0, 0, 0, 0), 0, 6)
	pb_fill.set_content_margin_all(0)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_font_size("font_size", "ProgressBar", 12)
	t.set_color("font_color", "ProgressBar", Color(1, 1, 1))
	for v in [["HPBar", RED_COL], ["QiBar", QI_COL], ["ExpBar", GOLD], ["JadeBar", JADE]]:
		t.add_type(v[0])
		t.set_type_variation(v[0], "ProgressBar")
		var vf := _box(v[1], Color(0, 0, 0, 0), 0, 6)
		vf.set_content_margin_all(0)
		t.set_stylebox("fill", v[0], vf)
		t.set_stylebox("background", v[0], pb_bg)
	_theme = t
	return t


static func _box(bg: Color, border: Color, w: int, radius: int = 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(w)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	b.anti_aliasing = true
	return b


static func label(parent: Node, text: String, pos: Vector2, size: int = 17, col: Color = INK_COL, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title:
		l.add_theme_font_override("font", title_font())
	parent.add_child(l)
	return l


## Wrapped paragraph of a fixed width.
static func wrap(text: String, width: float, size: int) -> String:
	# 手动按字宽断行（中文字符约等于字号宽），避免自动换行在非容器父节点中失效
	var per := maxi(4, int(width / (size * 1.02)))
	var lines: PackedStringArray = []
	var cur := ""
	var w := 0.0
	for ch in text:
		var cw := 0.55 if ch.unicode_at(0) < 128 else 1.0
		# simple 禁则: closing marks never start a line, opening marks never end one
		var in_word := cw < 1.0 and cur != "" and cur.unicode_at(cur.length() - 1) < 128 and ch != " "
		if w + cw > per and not ("】），。、；：！？%".contains(ch)) and not (in_word and w + cw < per + 2.0):
			var carry := ""
			while cur.length() > 1 and "【（".contains(cur[cur.length() - 1]):
				carry = cur[cur.length() - 1] + carry
				cur = cur.substr(0, cur.length() - 1)
			lines.append(cur); cur = carry; w = float(carry.length())
		cur += ch; w += cw
	if cur != "": lines.append(cur)
	return "\n".join(lines)


static func para(parent: Node, text: String, pos: Vector2, width: float, size: int = 15, col: Color = INK_COL) -> Label:
	var l := Label.new()
	l.text = UIKit.wrap(text, width, size)
	l.position = pos
	l.custom_minimum_size = Vector2(width, 0)
	l.size = Vector2(width, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, pos: Vector2, cb: Callable, size := Vector2.ZERO, variation := "") -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	if variation != "":
		b.theme_type_variation = variation
	if size != Vector2.ZERO:
		b.custom_minimum_size = size
		b.size = size
	b.pressed.connect(func(): GS.sfx("ui_click", 0.0, 0.04))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func bar(parent: Node, pos: Vector2, size: Vector2, value: float, variation := "HPBar", text := "") -> ProgressBar:
	var p := ProgressBar.new()
	p.theme_type_variation = variation
	p.position = pos
	p.size = size
	p.custom_minimum_size = size
	p.max_value = 1.0
	p.step = 0.0001
	p.value = value
	p.show_percentage = false
	parent.add_child(p)
	if text != "":
		var l := label(p, text, Vector2(0, -1), int(size.y * 0.72), Color(1, 1, 1))
		l.size = size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
		l.add_theme_constant_override("outline_size", 3)
	return p


static func panel(parent: Node, pos: Vector2, size: Vector2, variation := "") -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	if variation != "":
		p.theme_type_variation = variation
	parent.add_child(p)
	return p


static func card(parent: Node, pos: Vector2, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "Card"
	p.position = pos
	p.size = size
	parent.add_child(p)
	return p


## Floating name label used on the map / in towns (ink text with a paper halo).
static func world_label(parent: Node, text: String, pos: Vector2, size: int = 20, title := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK_COL)
	l.add_theme_color_override("font_outline_color", PAPER)
	l.add_theme_constant_override("outline_size", 8)
	if title:
		l.add_theme_font_override("font", title_font())
	l.position = pos
	parent.add_child(l)
	return l


## Dark rounded prompt ("[E] 进入 青石城") centred near the bottom of the screen.
static func prompt(parent: Node, y: float = 612.0) -> Label:
	var pc := PanelContainer.new()
	pc.theme_type_variation = "Prompt"
	parent.add_child(pc)
	var l := Label.new()
	l.add_theme_color_override("font_color", Color(1, 0.98, 0.94))
	l.add_theme_font_size_override("font_size", 20)
	pc.add_child(l)
	pc.set_meta("y", y)
	l.resized.connect(func(): pc.reset_size(); pc.position = Vector2((1280 - pc.size.x) * 0.5, y); pc.visible = l.text != "")
	l.set_meta("box", pc)
	return l


static func set_prompt(l: Label, text: String) -> void:
	if l.text == text:
		return
	l.text = text
	var pc: PanelContainer = l.get_meta("box")
	pc.visible = text != ""
	pc.reset_size()
	pc.position = Vector2((1280 - pc.size.x) * 0.5, pc.get_meta("y"))


## Standard HUD card (top-left): name/realm line, HP/Qi/cultivation bars, one info line.
class HudCard extends PanelContainer:
	var title: Label
	var info: Label
	var hp: ProgressBar
	var qi: ProgressBar
	var ex: ProgressBar
	var hp_l: Label
	var ex_l: Label
	var status: Label

	func _init(with_qi: bool) -> void:
		theme_type_variation = "HUDCard"
		position = Vector2(16, 14)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		add_child(v)
		title = Label.new()
		title.add_theme_font_override("font", UIKit.title_font())
		title.add_theme_font_size_override("font_size", 26)
		v.add_child(title)
		hp = _row(v, "气血", "HPBar")
		hp_l = hp.get_child(0)
		if with_qi:
			qi = _row(v, "真气", "QiBar")
		ex = _row(v, "修为", "ExpBar")
		ex_l = ex.get_child(0)
		info = Label.new()
		info.add_theme_font_size_override("font_size", 14)
		info.add_theme_color_override("font_color", UIKit.SUB_COL)
		v.add_child(info)
		status = Label.new()
		status.add_theme_font_size_override("font_size", 16)
		status.add_theme_color_override("font_color", UIKit.RED_COL)
		status.visible = false
		v.add_child(status)

	func set_status(text: String) -> void:
		status.text = text
		status.visible = text != ""
		if not status.visible:
			reset_size()

	func _row(v: VBoxContainer, cap: String, variation: String) -> ProgressBar:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		var l := Label.new()
		l.text = cap
		l.add_theme_font_size_override("font_size", 14)
		l.custom_minimum_size = Vector2(32, 0)
		h.add_child(l)
		var p := ProgressBar.new()
		p.theme_type_variation = variation
		p.custom_minimum_size = Vector2(250, 16)
		p.max_value = 1.0
		p.step = 0.0001
		p.show_percentage = false
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(p)
		var t := Label.new()
		t.add_theme_font_size_override("font_size", 11)
		t.add_theme_color_override("font_color", Color(1, 1, 1))
		t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		t.add_theme_constant_override("outline_size", 4)
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(t)
		return p

	func refresh(qi_frac: float = -1.0) -> void:
		title.text = "%s  ·  灵石 %d  ·  第 %d 日" % [GS.realm_title(), GS.stones, GS.day]
		hp.value = GS.hp / GS.max_hp()
		hp_l.text = "%d / %d" % [ceili(GS.hp), int(GS.max_hp())]
		var need := GS.exp_needed()
		ex.value = 1.0 if need <= 0 else float(GS.exp_pts) / need
		ex_l.text = ("%d / %d" % [GS.exp_pts, need]) if need > 0 else "圆满"
		if qi and qi_frac >= 0.0:
			qi.value = qi_frac
		if GS.cultivation_full():
			ex_l.text += "  瓶颈·待突破"
