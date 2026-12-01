## Procedurally drawn mouse cursors (no image assets): a bold ink brush pointer for menus and a
## cinnabar aiming reticle for battle. Both carry a white halo so they stay visible on paper and ink.
class_name Cursors
extends RefCounted

const SS := 4   # supersampling per axis

static var _cache := {}


static var current := ""


static func apply(mode: String) -> void:
	if mode == current:
		return
	current = mode
	match mode:
		"aim":
			Input.set_custom_mouse_cursor(reticle(), Input.CURSOR_ARROW, Vector2(24, 24))
		_:
			Input.set_custom_mouse_cursor(pointer(), Input.CURSOR_ARROW, Vector2(3, 2))
	Input.set_custom_mouse_cursor(pointer(), Input.CURSOR_POINTING_HAND, Vector2(3, 2))


static func _img(w: int, h: int, cov: Callable) -> ImageTexture:
	# cov(p) -> Color (premultiplied by coverage); sampled SS×SS per pixel
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var acc := Color(0, 0, 0, 0)
			for sy in SS:
				for sx in SS:
					var p := Vector2(x + (sx + 0.5) / SS, y + (sy + 0.5) / SS)
					var c: Color = cov.call(p)
					acc.r += c.r * c.a
					acc.g += c.g * c.a
					acc.b += c.b * c.a
					acc.a += c.a
			var n := float(SS * SS)
			if acc.a > 0.0:
				img.set_pixel(x, y, Color(acc.r / acc.a, acc.g / acc.a, acc.b / acc.a, acc.a / n))
	return ImageTexture.create_from_image(img)


## Brush-tip arrow: ink body, white halo, cinnabar dot at the tip.
static func pointer() -> ImageTexture:
	if _cache.has("pointer"):
		return _cache.pointer
	var body := PackedVector2Array([Vector2(3, 2), Vector2(3, 27), Vector2(9.5, 21), Vector2(14, 31), Vector2(18.5, 29), Vector2(14, 19.5), Vector2(22.5, 19.5)])
	var halo := Geometry2D.offset_polygon(body, 2.2, Geometry2D.JOIN_ROUND)[0]
	var hi := PackedVector2Array([Vector2(5, 7), Vector2(5, 20), Vector2(8.5, 16.5)])
	var tex := _img(34, 36, func(p: Vector2) -> Color:
		if p.distance_to(Vector2(4.2, 4.2)) < 2.6:
			return UIKit.RED_COL
		if Geometry2D.is_point_in_polygon(p, hi):
			return Color(0.36, 0.36, 0.42)
		if Geometry2D.is_point_in_polygon(p, body):
			return Color(0.08, 0.08, 0.11)
		if Geometry2D.is_point_in_polygon(p, halo):
			return Color(1, 0.99, 0.96)
		return Color(0, 0, 0, 0))
	_cache.pointer = tex
	return tex


## Aiming reticle: cinnabar ring with four brush ticks and a centre dot, all with a white halo.
static func reticle() -> ImageTexture:
	if _cache.has("reticle"):
		return _cache.reticle
	var c := Vector2(24, 24)
	var tex := _img(48, 48, func(p: Vector2) -> Color:
		var d := p.distance_to(c)
		var v := p - c
		# ticks: four short bars outside the ring
		var tick := false
		var tick_halo := false
		for k in 4:
			var dir := Vector2.RIGHT.rotated(k * PI * 0.5)
			var along := v.dot(dir)
			var across := absf(v.dot(dir.orthogonal()))
			if along > 14.0 and along < 21.5 and across < 1.8:
				tick = true
			if along > 12.5 and along < 23.0 and across < 3.6:
				tick_halo = true
		if d < 2.6:
			return UIKit.RED_COL
		if d < 4.4:
			return Color(1, 0.99, 0.96)
		if tick or absf(d - 12.0) < 2.1:
			return UIKit.RED_COL
		if tick_halo or absf(d - 12.0) < 3.6:
			return Color(1, 0.99, 0.96, 0.95)
		if absf(d - 12.0) < 4.8:
			return Color(0.08, 0.08, 0.11, 0.55)   # thin ink rim so the halo reads on light paper too
		return Color(0, 0, 0, 0))
	_cache.reticle = tex
	return tex
