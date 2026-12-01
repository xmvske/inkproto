## Base node for anything painted procedurally in ink.
## Three layers, each = a wash canvas item then a stroke canvas item, drawn in order:
##   wash/strokes  ->  wash2/strokes2  ->  wash3/strokes3
class_name InkNode
extends Node2D

## Global style switch: true = cartoon (写意卡通) preset, false = traditional ink.
static var cartoon := true
static var _wash_mat: ShaderMaterial
static var _stroke_mat: ShaderMaterial
static var _locked_mats := {}   # style_lock -> [wash, stroke] with a fixed "cartoon" value

var animated := false
## Per-node style: -1 follows the global switch (Tab), 0 = always traditional ink, 1 = always cartoon.
## People and combat effects are locked to ink; beasts and the world follow the global style.
var style_lock := -1
var wash := InkBatch.new()
var strokes := InkBatch.new()
var wash2 := InkBatch.new()
var strokes2 := InkBatch.new()
var wash3 := InkBatch.new()
var strokes3 := InkBatch.new()
var _batches: Array = []
var _items: Array = []
var _dirty := true


static func materials() -> Array:
	if _wash_mat == null:
		_wash_mat = ShaderMaterial.new()
		_wash_mat.shader = load("res://shaders/ink_wash.gdshader")
		_stroke_mat = ShaderMaterial.new()
		_stroke_mat.shader = load("res://shaders/ink_stroke.gdshader")
		apply_style()
	return [_wash_mat, _stroke_mat]


static func apply_style() -> void:
	if _wash_mat == null:
		return
	# cartoon is blended with a little of the traditional texture so it stays "ink", not flat vector
	_wash_mat.set_shader_parameter("cartoon", 0.72 if cartoon else 0.0)
	_stroke_mat.set_shader_parameter("cartoon", 0.7 if cartoon else 0.0)


static func locked_materials(lock: int) -> Array:
	if not _locked_mats.has(lock):
		var w := ShaderMaterial.new()
		w.shader = load("res://shaders/ink_wash.gdshader")
		w.set_shader_parameter("cartoon", 0.72 if lock == 1 else 0.0)
		var st := ShaderMaterial.new()
		st.shader = load("res://shaders/ink_stroke.gdshader")
		st.set_shader_parameter("cartoon", 0.7 if lock == 1 else 0.0)
		_locked_mats[lock] = [w, st]
	return _locked_mats[lock]


## Style this node paints in (use instead of the static `cartoon` inside _paint).
func toon() -> bool:
	return cartoon if style_lock < 0 else style_lock == 1


func _ready() -> void:
	add_to_group("ink")
	_batches = [wash, strokes, wash2, strokes2, wash3, strokes3]
	for i in _batches.size():
		var it := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(it, get_canvas_item())
		RenderingServer.canvas_item_set_draw_index(it, i)
		_items.append(it)
	_setup()   # may set style_lock
	var mats := materials() if style_lock < 0 else locked_materials(style_lock)
	for i in _items.size():
		RenderingServer.canvas_item_set_material(_items[i], (mats[i % 2] as ShaderMaterial).get_rid())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for it in _items:
			RenderingServer.free_rid(it)


func _process(delta: float) -> void:
	_update(delta)
	if animated or _dirty:
		_dirty = false
		for b in _batches:
			b.clear()
		_paint()
		for i in _batches.size():
			_batches[i].submit(_items[i])


func repaint() -> void:
	_dirty = true


## Override: one-time setup.
func _setup() -> void:
	pass


## Override: per-frame logic.
func _update(_delta: float) -> void:
	pass


## Override: fill the batches.
func _paint() -> void:
	pass
