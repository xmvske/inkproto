## Battle UI dock (bottom centre): martial-skill slots with cooldown sweeps, dash / ultimate / qi-pill slots,
## a row of stacking-effect chips (势 · 护体 · 血印) and a hover tooltip card for every slot and chip.
## Everything is drawn in code on rice-paper cards so it matches the rest of the UI kit.
class_name CombatBar
extends Control

const INK := UIKit.INK_COL
const SUB := UIKit.SUB_COL
const RED := UIKit.RED_COL
const JADE := UIKit.JADE
const QI := UIKit.QI_COL
const PAPER := UIKit.PAPER
const CRIMSON := Color(0.62, 0.08, 0.1)
const GLYPH := {"sword_art": "剑", "swift_sword": "鸿", "blade_art": "刀", "fist_art": "崩", "chain_fist": "连"}

const SLOT := 62.0
const SMALL := 52.0
const BIG := 72.0
const GAP := 10.0
const DOCK_Y := 704.0      # baseline (bottom edge) of the slots

var game: Node
var slots: Array[Slot] = []
var chips: Array[Chip] = []
var dock: DockBack
var tip: PanelContainer
var tip_box: VBoxContainer
var tip_owner: Control = null
var _sig := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock = DockBack.new()
	add_child(dock)
	tip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, 0.97)
	sb.border_color = Color(INK, 0.18)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	tip.add_theme_stylebox_override("panel", sb)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.modulate.a = 0.0
	tip.z_index = 5
	add_child(tip)
	tip_box = VBoxContainer.new()
	tip_box.add_theme_constant_override("separation", 4)
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.add_child(tip_box)
	_rebuild()


## true while the pointer is over a slot / chip, so a click there does not also swing the weapon
func hovering() -> bool:
	return tip_owner != null


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var sig := ",".join(GS.usable_martials()) + "|" + GS.movement
	if sig != _sig:
		_rebuild()
	for c in chips:
		c.refresh()
	# chip row: only active chips, packed from the left edge of the dock
	var x := dock.position.x + 6.0
	for c in chips:
		var want := 1.0 if c.active else 0.0
		c.show_k = lerpf(c.show_k, want, 1.0 - exp(-14.0 * delta))
		c.visible = c.show_k > 0.02
		if c.visible:
			c.position = Vector2(x, dock.position.y - 52.0 + (1.0 - c.show_k) * 10.0)
			c.modulate.a = c.show_k
			x += (c.size.x + 8.0) * c.show_k
	if tip_owner != null and is_instance_valid(tip_owner):
		_fill_tip(tip_owner)


func _rebuild() -> void:
	_sig = ",".join(GS.usable_martials()) + "|" + GS.movement
	for s in slots:
		s.queue_free()
	for c in chips:
		c.queue_free()
	slots.clear()
	chips.clear()
	var ms: Array = GS.usable_martials()
	var defs: Array = []
	for i in ms.size():
		defs.append({"kind": "martial", "id": ms[i], "key": str(i + 1), "w": SLOT})
	defs.append({"kind": "sep", "w": 14.0})
	defs.append({"kind": "dash", "key": "空格", "w": SMALL})
	defs.append({"kind": "burst", "key": "右键", "w": BIG})
	defs.append({"kind": "pill", "key": "Q", "w": SMALL})
	var total := 0.0
	for d in defs:
		total += d.w + GAP
	total -= GAP
	var x := 640.0 - total * 0.5
	dock.position = Vector2(x - 16.0, DOCK_Y - BIG - 12.0)
	dock.size = Vector2(total + 32.0, BIG + 22.0)
	for d in defs:
		if d.kind != "sep":
			var s := Slot.new()
			s.bar = self
			s.kind = d.kind
			s.id = d.get("id", "")
			s.key = d.key
			s.size = Vector2(d.w, d.w)
			s.position = Vector2(x, DOCK_Y - d.w - 4.0)
			add_child(s)
			slots.append(s)
		x += d.w + GAP
	for k in ["momentum", "shield", "blood"]:
		var c := Chip.new()
		c.bar = self
		c.kind = k
		c.size = Vector2(44, 44)
		c.visible = false
		add_child(c)
		chips.append(c)
	move_child(tip, -1)


func on_slot_pressed(s: Slot) -> void:
	var p: Player = game.player
	match s.kind:
		"martial":
			if p.martial != s.id:
				p.martial = s.id
				GS.martial = s.id
				GS.sfx("ui_click", -4.0)
				s.pop = 1.0
		"burst":
			p.try_burst()
		"dash":
			p.try_dash(game.get_global_mouse_position() - (p.position + Vector2(0, -44)))
		"pill":
			game.use_qi_pill()


func hover(c: Control, on: bool) -> void:
	if on:
		tip_owner = c
		_fill_tip(c)
		var tw := create_tween()
		tw.tween_property(tip, "modulate:a", 1.0, 0.12)
	elif tip_owner == c:
		tip_owner = null
		var tw := create_tween()
		tw.tween_property(tip, "modulate:a", 0.0, 0.1)


# --- tooltip -------------------------------------------------------------------------

func _tip_line(text: String, size: int, col: Color, title := false, width := 300.0) -> void:
	var l := Label.new()
	l.text = UIKit.wrap(text, width, size)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title:
		l.add_theme_font_override("font", UIKit.title_font())
	l.custom_minimum_size = Vector2(width, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.add_child(l)


var _tip_key := ""


func _fill_tip(c: Control) -> void:
	var lines := _tip_lines(c)
	var key := str(lines)
	if key != _tip_key:
		_tip_key = key
		for ch in tip_box.get_children():
			tip_box.remove_child(ch)
			ch.queue_free()
		for ln in lines:
			_tip_line(ln[0], ln[1], ln[2], ln.size() > 3 and ln[3])
		tip.reset_size()
	var sz := tip.get_combined_minimum_size()
	var gp := c.position
	var px := clampf(gp.x + c.size.x * 0.5 - sz.x * 0.5, 12.0, 1268.0 - sz.x)
	var py := gp.y - sz.y - 14.0
	tip.position = tip.position.lerp(Vector2(px, py), 0.5) if tip.modulate.a > 0.3 else Vector2(px, py + 6.0)


func _tip_lines(c: Control) -> Array:
	var p: Player = game.player
	var out: Array = []
	if c is Slot:
		match c.kind:
			"martial":
				var m: Dictionary = GameData.MARTIAL[c.id]
				out.append([m.name, 26, INK, true])
				out.append(["%s · %s · 按 %s 切换%s" % [m.kind, GS.martial_tier_name(c.id), c.key, "（当前）" if p.martial == c.id else ""], 13, RED])
				out.append([m.desc, 14, INK])
				out.append(["单次伤害约 %d · 每 %.2f 秒一击" % [roundi(p.atk * m.dmg), m.interval], 13, SUB])
			"burst":
				var u: Dictionary = GameData.ULTIMATES[p.ultimate]
				out.append(["绝技 · " + u.name, 26, INK, true])
				out.append(["右键施展 · 消耗真气 %d（当前 %d）" % [u.cost, int(p.qi)], 13, RED])
				out.append([u.desc, 14, INK])
				out.append(["伤害约 %d · 范围 %d" % [roundi(p.atk * u.dmg), int(u.radius)], 13, SUB])
				if p.momentum > 0:
					out.append(["释放 · 势 ×%d：每名敌人追加 %d 伤害，范围 +%d" % [p.momentum, roundi(p.atk * 0.5 * p.momentum), 6 * p.momentum], 14, CRIMSON])
			"dash":
				var mv: Dictionary = GS.movement_info()
				out.append(["身法 · " + mv.name, 26, INK, true])
				out.append(["%s · 按空格施展 · 冷却 %.2f 秒" % [mv.kind, mv.cd] if GS.movement != "" else "按空格施展 · 当前无身法", 13, RED])
				out.append([mv.desc, 14, INK])
				if mv.has("dmg"):
					if mv.get("type", "fist") == "sword":
						out.append(["疾掠距离 %d · 每柄轻剑伤害约 %d" % [int(mv.dist), roundi(p.atk * mv.dmg)], 13, SUB])
					else:
						out.append(["路径伤害约 %d · 冲撞距离 %d" % [roundi(p.atk * mv.dmg), int(mv.dist)], 13, SUB])
			"pill":
				out.append(["聚气丹", 26, INK, true])
				out.append(["按 Q 服用 · 持有 %d" % GS.count("qi_pill"), 13, RED])
				out.append(["立即恢复 60 点真气。可在城中丹塔购得。", 14, INK])
	elif c is Chip:
		match c.kind:
			"momentum":
				out.append(["势 ×%d" % p.momentum, 24, CRIMSON, true])
				out.append(["连拳命中积蓄 · 至多 %d 层" % p.MOMENTUM_MAX, 13, RED])
				out.append(["施展绝技时【释放】全部势：每层追加 0.5 倍攻击伤害（当前 +%d），并扩大范围。3 秒不命中开始消散。" % roundi(p.atk * 0.5 * p.momentum), 14, INK])
			"shield":
				out.append(["护盾 %d / %d" % [int(p.shield), int(p.shield_cap())], 24, JADE, true])
				out.append(["重拳命中几率获得 · 至多气血的 60%", 13, RED])
				out.append(["受到伤害时先扣护盾，一点护盾抵消一点伤害。5 秒没有获得新护盾就开始消退。", 14, INK])
			"blood":
				out.append(["血印", 24, CRIMSON, true])
				out.append(["刀法命中几率留下 · 每目标至多 3 层", 13, RED])
				out.append(["场上 %d 只妖兽身负血印，最高 %d 层。每层使其受到的伤害 +12%%，6 秒后消散。" % [c.marked, c.stacks], 14, INK])
	return out


# =====================================================================================

class DockBack extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UIKit.PAPER, 0.82)
		sb.border_color = Color(UIKit.INK_COL, 0.12)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(16)
		sb.shadow_color = Color(0, 0, 0, 0.10)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


class Slot extends Control:
	var bar: CombatBar
	var kind := "martial"
	var id := ""
	var key := ""
	var hover_k := 0.0
	var hovered := false
	var pop := 0.0
	var ready_flash := 0.0
	var _was_ready := true
	var _press := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pivot_offset = size * 0.5
		mouse_entered.connect(func(): hovered = true; bar.hover(self, true))
		mouse_exited.connect(func(): hovered = false; bar.hover(self, false))

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_press = 1.0
				bar.on_slot_pressed(self)
			accept_event()

	## 0 = ready, 1 = just used
	func cooldown() -> float:
		var p: Player = bar.game.player
		match kind:
			"martial":
				if p.martial == id and p.martial_info().interval > 0.0:
					return clampf(p.attack_cd / p.martial_info().interval, 0.0, 1.0)
			"dash":
				return clampf(p.cd_dash / maxf(0.01, p.dash_cd_max), 0.0, 1.0)
		return 0.0

	func usable() -> bool:
		var p: Player = bar.game.player
		match kind:
			"burst":
				return p.qi >= GameData.ULTIMATES[p.ultimate].cost
			"pill":
				return GS.count("qi_pill") > 0
			"dash":
				return GS.movement != ""
		return true

	func _process(delta: float) -> void:
		var p: Player = bar.game.player
		var selected := kind == "martial" and p.martial == id
		hover_k = lerpf(hover_k, 1.0 if hovered else 0.0, 1.0 - exp(-18.0 * delta))
		pop = maxf(0.0, pop - delta * 4.0)
		_press = maxf(0.0, _press - delta * 7.0)
		ready_flash = maxf(0.0, ready_flash - delta * 3.0)
		var r := cooldown() <= 0.0 and usable()
		if r and not _was_ready and (kind != "martial" or not selected or p.martial_info().interval >= 0.5):
			ready_flash = 1.0
		_was_ready = r
		var s := 1.0 + 0.07 * hover_k + 0.12 * sin(pop * PI) - 0.06 * _press + (0.04 if selected else 0.0)
		scale = Vector2(s, s)
		position.y = bar.DOCK_Y - size.y - 4.0 - (6.0 if selected else 0.0) * 1.0 - 3.0 * hover_k
		queue_redraw()

	func _draw() -> void:
		var p: Player = bar.game.player
		var w := size.x
		var rect := Rect2(Vector2.ZERO, size)
		var selected := kind == "martial" and p.martial == id
		var ok := usable()
		var round_ := kind == "burst"
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(w * 0.5) if round_ else 12)
		sb.anti_aliasing = true
		sb.bg_color = UIKit.RED_COL if selected else Color(0.99, 0.975, 0.95)
		if kind == "burst":
			sb.bg_color = UIKit.INK_COL if ok else Color(0.55, 0.54, 0.56)
		sb.border_color = Color(UIKit.INK_COL, 0.55 if hovered else 0.22) if not selected else Color(0.55, 0.12, 0.1)
		sb.set_border_width_all(2 if (hovered or selected) else 1)
		sb.shadow_color = Color(0, 0, 0, 0.16 + 0.1 * hover_k)
		sb.shadow_size = int(3 + 5 * hover_k)
		sb.shadow_offset = Vector2(0, 2)
		draw_style_box(sb, rect)
		var c := size * 0.5
		var font := UIKit.title_font()
		var glyph := ""
		var gcol := UIKit.PAPER if selected or kind == "burst" else UIKit.INK_COL
		match kind:
			"martial":
				glyph = bar.GLYPH.get(id, GameData.MARTIAL[id].name.substr(0, 1))
			"dash":
				glyph = GS.movement_info().glyph
			"burst":
				glyph = "墨"
			"pill":
				glyph = "丹"
				gcol = UIKit.QI_COL if ok else Color(UIKit.INK_COL, 0.35)
		var fs := int(w * (0.56 if kind != "burst" else 0.5))
		var ts := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + fs * 0.36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gcol)
		# qi requirement of the ultimate: a ring that fills with qi, gold when ready
		if kind == "burst":
			var cost: float = GameData.ULTIMATES[p.ultimate].cost
			var f := clampf(p.qi / cost, 0.0, 1.0)
			draw_arc(c, w * 0.5 + 4.0, 0, TAU, 48, Color(UIKit.INK_COL, 0.12), 4.0, true)
			draw_arc(c, w * 0.5 + 4.0, -PI * 0.5, -PI * 0.5 + TAU * f, 48, UIKit.GOLD if ok else UIKit.QI_COL, 4.0, true)
			if p.momentum > 0:
				# stored 势 shows as a cinnabar badge: the ultimate will release it
				var bc := Vector2(w - 6.0, 8.0)
				draw_circle(bc, 13.0, Color(0.62, 0.08, 0.1))
				var t := str(p.momentum)
				var bf := UIKit.bold_font()
				var bs := bf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
				draw_string(bf, bc + Vector2(-bs.x * 0.5, 5.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.PAPER)
		# cooldown sweep (clockwise from 12 o'clock), clipped to the slot shape
		var cd := cooldown()
		if cd > 0.0:
			var pie := PackedVector2Array([c])
			var a0 := -PI * 0.5 + TAU * (1.0 - cd)
			for i in 33:
				var a := lerpf(a0, PI * 1.5, i / 32.0)
				pie.push_back(c + Vector2(cos(a), sin(a)) * w)
			var box := PackedVector2Array([Vector2(2, 2), Vector2(w - 2, 2), Vector2(w - 2, w - 2), Vector2(2, w - 2)])
			for poly in Geometry2D.intersect_polygons(pie, box):
				draw_colored_polygon(poly, Color(0.08, 0.08, 0.1, 0.45))
			draw_arc(c, w * 0.42, a0, -PI * 0.5 + TAU, 24, Color(1, 1, 1, 0.5), 2.0, true)
		if not ok and (kind == "pill" or kind == "dash"):
			draw_style_box(_veil(), rect)
		if ready_flash > 0.0:
			draw_arc(c, w * 0.5 + 2.0 + (1.0 - ready_flash) * 10.0, 0, TAU, 40, Color(UIKit.GOLD, ready_flash), 3.0, true)
		# key badge
		var kf := UIKit.bold_font()
		var kw := maxf(20.0, kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0)
		var kb := Rect2(Vector2(-5, w - 15), Vector2(kw, 20))
		var ks := StyleBoxFlat.new()
		ks.set_corner_radius_all(6)
		ks.bg_color = UIKit.PAPER
		ks.border_color = Color(UIKit.INK_COL, 0.35)
		ks.set_border_width_all(1)
		ks.anti_aliasing = true
		draw_style_box(ks, kb)
		var kts := kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		draw_string(kf, Vector2(kb.position.x + kw * 0.5 - kts.x * 0.5, kb.position.y + 15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UIKit.INK_COL)
		if kind == "pill":
			var n := str(GS.count("qi_pill"))
			var nf := UIKit.bold_font()
			var ns := nf.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string(nf, Vector2(w - ns.x - 5, w - 5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.INK_COL)
		if selected:
			# small cinnabar notch under the equipped skill
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 6, w + 5), Vector2(c.x + 6, w + 5), Vector2(c.x, w + 11)]), UIKit.RED_COL)

	func _veil() -> StyleBoxFlat:
		var v := StyleBoxFlat.new()
		v.bg_color = Color(0.95, 0.94, 0.92, 0.55)
		v.set_corner_radius_all(12)
		return v


## A stacking-effect chip: round seal with a glyph, stack count and a ring that drains before it fades.
class Chip extends Control:
	var bar: CombatBar
	var kind := "momentum"
	var active := false
	var stacks := 0
	var max_stacks := 1
	var timer := 1.0      # 1 = fresh, 0 = about to decay
	var marked := 0
	var show_k := 0.0
	var hovered := false
	var bump := 0.0
	var _last := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		pivot_offset = size * 0.5
		mouse_entered.connect(func(): hovered = true; bar.hover(self, true))
		mouse_exited.connect(func(): hovered = false; bar.hover(self, false))

	func refresh() -> void:
		var p: Player = bar.game.player
		match kind:
			"momentum":
				stacks = p.momentum
				max_stacks = p.MOMENTUM_MAX
				timer = clampf(1.0 - p.momentum_t / 3.0, 0.0, 1.0)
			"shield":
				stacks = int(ceil(p.shield))
				max_stacks = int(p.shield_cap())
				timer = clampf(1.0 - p.shield_t / 5.0, 0.0, 1.0)
			"blood":
				stacks = 0
				marked = 0
				var bt := 0.0
				for e in bar.game.enemies:
					if is_instance_valid(e) and e.blood > 0:
						marked += 1
						stacks = maxi(stacks, e.blood)
						bt = maxf(bt, e.blood_t)
				max_stacks = 3
				timer = clampf(bt / 6.0, 0.0, 1.0)
		active = stacks > 0
		if stacks > _last:
			bump = 1.0
		_last = stacks

	func _process(delta: float) -> void:
		bump = maxf(0.0, bump - delta * 5.0)
		var s := 1.0 + 0.18 * sin(bump * PI) + (0.06 if hovered else 0.0)
		scale = Vector2(s, s)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5 - 3.0
		var col: Color = {"momentum": Color(0.62, 0.08, 0.1), "shield": UIKit.JADE, "blood": Color(0.7, 0.1, 0.1)}[kind]
		var glyph: String = {"momentum": "势", "shield": "盾", "blood": "血"}[kind]
		var full := stacks >= max_stacks
		draw_circle(c + Vector2(0, 2), r + 1.0, Color(0, 0, 0, 0.12))
		draw_circle(c, r, UIKit.PAPER)
		draw_circle(c, r - 4.0, col if full else Color(col, 0.9))
		# draining ring = time left before stacks start to fade
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * timer, 36, col, 3.0, true)
		var font := UIKit.title_font()
		var ts := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + 8.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.PAPER)
		# stack count badge
		var t := str(stacks)
		var bf := UIKit.bold_font()
		var bs := bf.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var bc := Vector2(size.x - 4.0, size.y - 6.0)
		draw_circle(bc, 10.0, UIKit.PAPER)
		draw_arc(bc, 10.0, 0, TAU, 20, Color(col, 0.8), 1.5, true)
		draw_string(bf, bc + Vector2(-bs.x * 0.5, 4.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		if full:
			draw_arc(c, r + 3.0 + 1.5 * sin(Time.get_ticks_msec() * 0.012), 0, TAU, 36, Color(UIKit.GOLD, 0.8), 2.0, true)
