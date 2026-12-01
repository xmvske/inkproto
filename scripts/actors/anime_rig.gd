## Vector "cut-out" character rig (anime style) for the cultivator.
##
## Every part is generated in code: shapes are Catmull-Rom smoothed outlines, hair and cloth are
## tapered ribbons along a centre line. Each part gets
##   - an ink outline (the shape grown with Geometry2D.offset_polygon, drawn behind),
##   - a flat base colour,
##   - a cel-shade crescent (the shape minus a copy shifted toward the light, Geometry2D.clip_polygons),
##   - optional rim / sheen highlights.
## Parts hang on a Node2D bone hierarchy (hips -> knees, waist -> chest -> neck/head, shoulders ->
## elbows) that is posed procedurally every frame from the owner's state: idle breathing, run cycle,
## sword flick, punch, cast, hurt, dash. Ponytail, coat tails and sash tails follow with lag.
##
## The rig is a child of Player and is shown in the cartoon style; the traditional ink style keeps
## the brush-painted figure. Units match the old rig (feet at 0, head top around -75).
class_name AnimeRig
extends Node2D

const LIGHT := Vector2(0.75, -0.66)      # light from the upper front
const OUTLINE := Color(0.09, 0.08, 0.12)
const OL := 0.75                         # outline width (rig units)

const SKIN := Color(0.99, 0.89, 0.80)
const SKIN_SH := Color(0.92, 0.72, 0.65)
const HAIR := Color(0.15, 0.15, 0.23)
const HAIR_SH := Color(0.07, 0.07, 0.12)
const HAIR_HI := Color(0.45, 0.52, 0.72)
const WHITE := Color(0.97, 0.96, 0.93)
const WHITE_SH := Color(0.78, 0.81, 0.90)
const PANTS := Color(0.21, 0.23, 0.33)
const PANTS_SH := Color(0.13, 0.14, 0.22)
const BOOT := Color(0.11, 0.11, 0.14)
const BOOT_HI := Color(0.30, 0.31, 0.38)
const SASH := Color(0.80, 0.22, 0.18)
const SASH_SH := Color(0.56, 0.11, 0.12)
const GOLD := Color(0.88, 0.70, 0.32)
const GOLD_SH := Color(0.66, 0.46, 0.18)
const JADE := Color(0.45, 0.75, 0.62)
const IRIS := Color(0.30, 0.46, 0.78)
const IRIS_DK := Color(0.11, 0.16, 0.36)
const BLADE := Color(0.92, 0.95, 0.99)
const BLADE_SH := Color(0.60, 0.66, 0.78)
const STRAW := Color(0.86, 0.74, 0.50)
const STRAW_SH := Color(0.66, 0.53, 0.32)

## palette index (InkBatch hue) -> coat colour, so villagers keep their robe tints
const COAT_TABLE := [
	[Color(0.24, 0.24, 0.28), Color(0.14, 0.14, 0.18)],   # INK
	[Color(0.33, 0.45, 0.68), Color(0.21, 0.29, 0.49)],   # INDIGO
	[Color(0.40, 0.62, 0.54), Color(0.26, 0.43, 0.38)],   # CELADON
	[Color(0.78, 0.60, 0.36), Color(0.58, 0.42, 0.22)],   # OCHRE
	[Color(0.90, 0.89, 0.86), Color(0.72, 0.74, 0.80)],   # WHITE
	[Color(0.88, 0.70, 0.58), Color(0.70, 0.52, 0.42)],   # SKIN
	[Color(0.86, 0.58, 0.64), Color(0.66, 0.40, 0.47)],   # PINK
	[Color(0.74, 0.22, 0.20), Color(0.52, 0.12, 0.13)],   # RED
]

var owner_p: Node2D   # the Player
var coat := COAT_TABLE[1][0]
var coat_sh := COAT_TABLE[1][1]
var sash := SASH
var sash_sh := SASH_SH

# bones
var hip_b: Node2D
var knee_b: Node2D
var hip_f: Node2D
var knee_f: Node2D
var waist: Node2D
var neck: Node2D
var sh_b: Node2D
var elb_b: Node2D
var sh_f: Node2D
var elb_f: Node2D
var hand_f: Node2D
# layers for parts rebuilt every frame
var back_dyn: Node2D
var mid_dyn: Node2D
var front_dyn: Node2D
var face_dyn: Node2D
var shadow: Polygon2D

var t := 0.0
var built_key := ""


func _ready() -> void:
	owner_p = get_parent()
	_build()


# ============================================================================================
# geometry helpers
# ============================================================================================

static func smooth_closed(pts: Array, sub: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p0: Vector2 = pts[(i - 1 + n) % n]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n]
		for s in sub:
			out.push_back(_cr(p0, p1, p2, p3, float(s) / sub))
	return out


static func smooth_open(pts: Array, sub: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, n - 1)]
		for s in sub:
			out.push_back(_cr(p0, p1, p2, p3, float(s) / sub))
	out.push_back(pts[n - 1])
	return out


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)


## Tapered ribbon around a centre line. w0 = width at the root, w1 at the tip; tip_pointed closes in a point.
static func ribbon(center: Array, w0: float, w1: float, sub: int = 4, bulge: float = 0.0) -> PackedVector2Array:
	var c := smooth_open(center, sub)
	var n := c.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var u := float(i) / maxf(1.0, n - 1)
		var tangent: Vector2
		if i == 0:
			tangent = c[1] - c[0]
		elif i == n - 1:
			tangent = c[n - 1] - c[n - 2]
		else:
			tangent = c[i + 1] - c[i - 1]
		var nrm := tangent.normalized().orthogonal()
		var w := lerpf(w0, w1, u) + bulge * sin(u * PI)
		left.push_back(c[i] + nrm * w * 0.5)
		right.push_back(c[i] - nrm * w * 0.5)
	right.reverse()
	left.append_array(right)
	return left


static func ellipse(c: Vector2, rx: float, ry: float, n: int = 20, rot: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.push_back(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return out


static func capsule(a: Vector2, b: Vector2, wa: float, wb: float) -> PackedVector2Array:
	var d := (b - a)
	var ang := d.angle()
	var out := PackedVector2Array()
	for i in 9:
		var th := ang + PI * 0.5 + PI * i / 8.0
		out.push_back(a + Vector2(cos(th), sin(th)) * wa * 0.5)
	for i in 9:
		var th := ang - PI * 0.5 + PI * i / 8.0
		out.push_back(b + Vector2(cos(th), sin(th)) * wb * 0.5)
	return out


static func shifted(poly: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.push_back(p + off)
	return out


func _poly(parent: Node, pts: PackedVector2Array, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = col
	p.antialiased = true
	parent.add_child(p)
	return p


## A cel-shaded part: outline behind, base, shade crescent, optional highlight crescent.
func part(parent: Node, pts: PackedVector2Array, base: Color, shade: Color, shade_amt: float = 1.6,
		ol: float = OL, hi: Color = Color(0, 0, 0, 0), hi_amt: float = 0.0) -> void:
	if pts.size() < 3:
		return
	if ol > 0.0:
		for o in Geometry2D.offset_polygon(pts, ol, Geometry2D.JOIN_ROUND):
			_poly(parent, o, OUTLINE)
	_poly(parent, pts, base)
	if shade_amt > 0.0:
		for s in Geometry2D.clip_polygons(pts, shifted(pts, LIGHT * shade_amt)):
			_poly(parent, s, shade)
	if hi_amt > 0.0:
		# highlight = the shape minus a copy shifted AWAY from the light, intersected back with the shape
		for s in Geometry2D.clip_polygons(pts, shifted(pts, -LIGHT * hi_amt)):
			_poly(parent, s, hi)


func _bone(parent: Node, pos: Vector2) -> Node2D:
	var b := Node2D.new()
	b.position = pos
	parent.add_child(b)
	return b


func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


# ============================================================================================
# static parts (built once, rebuilt when colours change)
# ============================================================================================

func _style_key() -> String:
	return "%s|%s|%s|%s|%s" % [owner_p.robe_hue, owner_p.sash_hue, owner_p.armed, owner_p.hat, owner_p.martial]


func _build() -> void:
	built_key = _style_key()
	_clear(self)
	var idx := clampi(int(round(owner_p.robe_hue * 7.0)), 0, 7)
	coat = COAT_TABLE[idx][0]
	coat_sh = COAT_TABLE[idx][1]
	var sidx := clampi(int(round(owner_p.sash_hue * 7.0)), 0, 7)
	sash = SASH if sidx == 7 else COAT_TABLE[sidx][0]
	sash_sh = SASH_SH if sidx == 7 else COAT_TABLE[sidx][1]

	shadow = _poly(self, ellipse(Vector2(0, 1), 13.0, 3.6, 24), Color(0.25, 0.27, 0.42, 0.28))
	back_dyn = Node2D.new()
	add_child(back_dyn)

	# --- legs (back leg first) --------------------------------------------------------------
	hip_b = _bone(self, Vector2(-2.2, -36))
	knee_b = _leg(hip_b, true)
	mid_dyn = Node2D.new()
	add_child(mid_dyn)          # front skirt panel goes between the legs
	hip_f = _bone(self, Vector2(2.2, -36))
	knee_f = _leg(hip_f, false)

	# --- upper body ---------------------------------------------------------------------------
	waist = _bone(self, Vector2(0, -38))
	# back arm (behind the torso)
	sh_b = _bone(waist, Vector2(-4.2, -16))
	elb_b = _arm(sh_b, true)
	# torso: narrow anime waist, sloped shoulders
	var torso := smooth_closed([Vector2(-6.4, -15.5), Vector2(-3.4, -18.6), Vector2(0, -19.2), Vector2(3.4, -18.6), Vector2(6.4, -15.5),
		Vector2(5.4, -8.5), Vector2(4.3, -1.5), Vector2(5.6, 4.0), Vector2(0, 4.6), Vector2(-5.6, 4.0), Vector2(-4.3, -1.5), Vector2(-5.4, -8.5)], 4)
	part(waist, torso, WHITE, WHITE_SH, 1.8)
	# over-robe: back panel + narrow front panel, open down the chest
	var ob := smooth_closed([Vector2(-6.4, -15.5), Vector2(-3.4, -18.6), Vector2(-1.2, -18.4), Vector2(-0.6, -8), Vector2(-1.0, 4.2), Vector2(-5.6, 4.0), Vector2(-4.3, -1.5), Vector2(-5.4, -8.5)], 4)
	part(waist, ob, coat, coat_sh, 1.6, 0.0)
	var of := smooth_closed([Vector2(3.0, -18.7), Vector2(4.6, -18.0), Vector2(6.4, -15.5), Vector2(5.4, -8.5), Vector2(4.3, -1.5), Vector2(5.0, 4.0), Vector2(2.6, 4.2), Vector2(2.4, -8.0)], 4)
	part(waist, of, coat, coat_sh, 1.6, 0.0)
	# collar: white inner cross-collar + coat lapels
	part(waist, ribbon([Vector2(-1.6, -19.4), Vector2(0.8, -15.5), Vector2(2.6, -11.0)], 1.5, 1.0), WHITE, WHITE_SH, 0.6, 0.45)
	part(waist, ribbon([Vector2(3.4, -19.2), Vector2(2.5, -14.0), Vector2(2.4, -8.0)], 1.3, 0.8), coat_sh, coat_sh, 0.0, 0.4)
	# scabbard across the back for fist art
	if owner_p.armed and owner_p.martial == "fist_art":
		part(waist, ribbon([Vector2(-6.0, -22.0), Vector2(1.0, -6.0), Vector2(6.0, 6.0)], 2.2, 2.0), Color(0.42, 0.25, 0.16), Color(0.28, 0.16, 0.10), 0.8, 0.5)
		part(waist, ellipse(Vector2(-5.6, -21.3), 1.6, 1.0, 10, 1.1), GOLD, GOLD_SH, 0.4, 0.4)
	# sash: narrow waist band + knot + jade pendant
	part(waist, PackedVector2Array([Vector2(-4.7, -1.8), Vector2(4.7, -2.0), Vector2(5.0, 0.4), Vector2(-5.0, 0.6)]), sash, sash_sh, 0.6, 0.45)
	part(waist, ellipse(Vector2(-4.6, -0.6), 1.1, 1.3, 12), sash, sash_sh, 0.4, 0.4)
	part(waist, ribbon([Vector2(3.6, 1.0), Vector2(3.8, 4.0), Vector2(3.6, 6.4)], 0.5, 0.5), sash, sash, 0.0, 0.0)
	part(waist, ellipse(Vector2(3.6, 7.6), 1.3, 1.6, 12), JADE, JADE.darkened(0.3), 0.6, 0.5, Color(0.85, 1, 0.92), 0.4)
	part(waist, ribbon([Vector2(3.6, 9.0), Vector2(3.8, 11.5), Vector2(3.5, 13.5)], 0.7, 0.2), SASH, SASH, 0.0, 0.0)
	# neck
	part(waist, capsule(Vector2(1.0, -18.0), Vector2(1.4, -22.5), 2.6, 2.4), SKIN, SKIN_SH, 0.8, 0.5)
	# head
	neck = _bone(waist, Vector2(1.2, -21.5))
	_head(neck)
	# front arm
	sh_f = _bone(waist, Vector2(4.8, -16))
	elb_f = _arm(sh_f, false)
	front_dyn = Node2D.new()
	add_child(front_dyn)


func _leg(hip: Node2D, back: bool) -> Node2D:
	var pc := PANTS.darkened(0.15) if back else PANTS
	var ps := PANTS_SH.darkened(0.15) if back else PANTS_SH
	part(hip, capsule(Vector2.ZERO, Vector2(0, 17.5), 5.6, 4.4), pc, ps, 1.4)
	var knee := _bone(hip, Vector2(0, 17.5))
	part(knee, capsule(Vector2.ZERO, Vector2(0, 15.5), 4.4, 3.6), pc, ps, 1.2)
	# boot: shaft from mid-shin + foot with toe forward
	var boot := smooth_closed([Vector2(-2.3, 6.5), Vector2(2.3, 6.5), Vector2(2.2, 15.0), Vector2(5.6, 16.0), Vector2(6.0, 17.6), Vector2(-2.6, 17.8), Vector2(-2.6, 13)], 4)
	part(knee, boot, BOOT.lightened(0.05 if back else 0.0), BOOT, 0.8, OL, BOOT_HI, 0.5)
	return knee


func _arm(shoulder: Node2D, back: bool) -> Node2D:
	var sc := coat.darkened(0.12) if back else coat
	var ss := coat_sh.darkened(0.12) if back else coat_sh
	# upper arm: white inner sleeve, coat outer sleeve over the shoulder
	part(shoulder, capsule(Vector2.ZERO, Vector2(0, 10.5), 4.6, 3.8), WHITE if not back else WHITE_SH, WHITE_SH, 1.2)
	part(shoulder, smooth_closed([Vector2(-2.4, -0.8), Vector2(2.2, -1.0), Vector2(2.5, 4.0), Vector2(-2.5, 4.4)], 3), sc, ss, 1.0, 0.45)
	var elbow := _bone(shoulder, Vector2(0, 10.5))
	part(elbow, capsule(Vector2.ZERO, Vector2(0, 9.5), 3.8, 3.2), WHITE if not back else WHITE_SH, WHITE_SH, 1.0)
	# bracer at the wrist
	part(elbow, capsule(Vector2(0, 5.0), Vector2(0, 9.0), 3.8, 3.6), sc, ss, 0.8, 0.5)
	var hand := _bone(elbow, Vector2(0, 10.6))
	part(hand, ellipse(Vector2.ZERO, 1.8, 2.0, 14), SKIN, SKIN_SH, 0.7, 0.55)
	if not back:
		hand_f = hand
	return elbow


func _head(nb: Node2D) -> void:
	var hc := Vector2(0.3, -7.4)   # head centre relative to the neck bone
	var h := _bone(nb, hc)
	h.name = "head"
	# back hair mass
	part(h, smooth_closed([Vector2(-6.9, 5.2), Vector2(-7.9, -1.4), Vector2(-6.9, -6.9), Vector2(-2.8, -9.8), Vector2(2.6, -9.7),
		Vector2(5.9, -7.0), Vector2(4.8, -4.6), Vector2(0.9, -3.9), Vector2(-1.4, -0.6), Vector2(-1.3, 3.8), Vector2(-3.6, 6.8)], 4), HAIR, HAIR_SH, 1.4)
	# back spikes
	for k in 3:
		var b := Vector2(-6.0 + k * 0.3, -4.5 + k * 3.4)
		part(h, ribbon([b, b + Vector2(-2.2, 0.8 + k * 0.4), b + Vector2(-4.2 - k * 0.5, 1.6 + k * 1.2)], 2.6, 0.1), HAIR, HAIR_SH, 0.6, 0.6)
	# face: round cranium at the back, V jaw to a small chin in front
	var face := smooth_closed([Vector2(-5.6, 1.6), Vector2(-6.3, -2.6), Vector2(-5.2, -6.3), Vector2(-1.6, -7.9), Vector2(2.6, -7.4),
		Vector2(5.5, -4.8), Vector2(6.4, -1.0), Vector2(6.2, 2.2), Vector2(5.2, 5.2), Vector2(3.4, 7.7), Vector2(1.3, 7.2), Vector2(-2.0, 4.9)], 4)
	part(h, face, SKIN, SKIN_SH, 1.1)
	# ear (mostly under the side hair)
	part(h, ellipse(Vector2(-1.6, 0.9), 1.2, 1.8, 12), SKIN, SKIN_SH, 0.6, 0.45)
	# hair cap over the cranium (covers the top/back of the head, leaves the face and ear)
	part(h, smooth_closed([Vector2(-6.7, 3.6), Vector2(-7.5, -1.5), Vector2(-6.7, -6.7), Vector2(-2.8, -9.7), Vector2(2.4, -9.5),
		Vector2(5.7, -6.9), Vector2(6.7, -4.0), Vector2(4.8, -4.6), Vector2(1.8, -4.3), Vector2(-0.4, -3.4), Vector2(-2.3, -1.0),
		Vector2(-3.0, 2.0), Vector2(-4.6, 4.8)], 4), HAIR, HAIR_SH, 1.3, OL, HAIR.lightened(0.12), 0.6)
	# nose tick
	_poly(h, ribbon([Vector2(5.7, 2.0), Vector2(6.1, 3.1)], 0.45, 0.15), SKIN_SH.darkened(0.15))
	face_dyn = _bone(h, Vector2.ZERO)   # eyes + mouth, rebuilt per frame (blink, expressions)
	# bangs: sharp layered strands, then the side lock along the cheek
	var bangs := [
		[[Vector2(-2.6, -8.4), Vector2(-1.2, -4.8), Vector2(-0.6, -1.4)], 2.4],
		[[Vector2(-0.8, -9.3), Vector2(1.4, -5.8), Vector2(1.4, -2.6)], 3.0],
		[[Vector2(1.6, -9.6), Vector2(4.0, -6.4), Vector2(4.2, -3.0)], 3.0],
		[[Vector2(3.6, -8.8), Vector2(6.2, -5.4), Vector2(6.9, -1.2)], 2.4],
	]
	for b in bangs:
		part(h, ribbon(b[0], b[1], 0.05, 4, 0.4), HAIR, HAIR_SH, 0.7, 0.55)
	part(h, ribbon([Vector2(0.2, -6.4), Vector2(-0.2, -0.5), Vector2(0.4, 4.4), Vector2(1.4, 7.6)], 2.4, 0.05, 4), HAIR, HAIR_SH, 0.7, 0.55)
	# hair sheen band (anime "angel ring")
	_poly(h, ribbon([Vector2(-5.6, -4.6), Vector2(-3.0, -7.4), Vector2(0.4, -8.4), Vector2(3.2, -7.8)], 0.5, 0.9, 4, 0.5), HAIR_HI)
	if owner_p.hat:
		var hat := smooth_closed([Vector2(-15.5, -4.0), Vector2(-6.0, -10.0), Vector2(0.0, -17.0), Vector2(6.0, -10.0), Vector2(15.5, -4.0), Vector2(0.0, -2.0)], 3)
		part(h, hat, STRAW, STRAW_SH, 2.0, OL, STRAW.lightened(0.25), 0.8)
		for k in 3:
			_poly(h, ribbon([Vector2(-10.0 + k * 10.0, -5.5 + absf(k - 1) * 1.5), Vector2(0, -16)], 0.35, 0.2), STRAW_SH)
	else:
		# topknot + gold crown + jade pin
		var crown := Vector2(-1.5, -9.3)
		part(h, ellipse(crown + Vector2(0, -0.6), 2.9, 2.3, 16), HAIR, HAIR_SH, 0.8, 0.6)
		part(h, smooth_closed([crown + Vector2(-2.6, 0.0), crown + Vector2(-1.9, -2.9), crown + Vector2(0, -4.0), crown + Vector2(1.9, -2.9), crown + Vector2(2.6, 0.0)], 3), GOLD, GOLD_SH, 0.6, 0.5, GOLD.lightened(0.4), 0.4)
		part(h, ribbon([crown + Vector2(-5.2, -1.2), crown + Vector2(5.0, -2.2)], 0.9, 0.7), JADE.lightened(0.2), JADE.darkened(0.2), 0.3, 0.45)


# ============================================================================================
# per-frame pose
# ============================================================================================

func _process(delta: float) -> void:
	visible = InkNode.cartoon
	if not visible:
		return
	if _style_key() != built_key:
		_build()
	t += delta
	var p = owner_p
	var face_dir: float = p.facing
	scale.x = face_dir
	var v: Vector2 = p.vel
	var speed := v.length()
	var mv := clampf(speed / maxf(1.0, p.move_speed), 0.0, 1.0)
	var ph: float = p.walk
	var st: String = p.state
	var stt: float = p.state_t
	modulate = Color(1, 0.62, 0.62) if p.hurt_flash > 0.15 else Color(1, 1, 1)

	# --- body: breathing, run bob, lean ---------------------------------------------------------
	var breath := sin(t * 2.4) * 0.35 * (1.0 - mv)
	var bob := -absf(sin(ph)) * 1.8 * mv
	var lean := 0.10 * mv
	match st:
		"attack":
			lean += 0.12 * exp(-stt * 10.0)
		"dash":
			lean = 0.35
		"hurt":
			lean = -0.22 * exp(-stt * 6.0)
		"cast":
			lean = -0.10 * sin(clampf(stt / 0.42, 0.0, 1.0) * PI)
	waist.position = Vector2(0, -38 + bob + breath * 0.3)
	waist.rotation = lean
	neck.rotation = -lean * 0.5 + sin(t * 1.3) * 0.02
	hip_b.position = Vector2(-2.2, -36 + bob)
	hip_f.position = Vector2(2.2, -36 + bob)

	# --- legs: run cycle / idle stance / dash tuck ----------------------------------------------
	var swing := sin(ph) * 0.75 * mv
	var kf := (0.15 + 1.0 * maxf(0.0, cos(ph))) * mv
	var kb := (0.15 + 1.0 * maxf(0.0, -cos(ph))) * mv
	if st == "dash":
		hip_f.rotation = -0.7
		knee_f.rotation = 1.0
		hip_b.rotation = 0.5
		knee_b.rotation = 0.9
	else:
		hip_f.rotation = -swing - 0.05 * (1.0 - mv)
		knee_f.rotation = kf + 0.04
		hip_b.rotation = swing + 0.07 * (1.0 - mv)
		knee_b.rotation = kb + 0.04

	# --- arms ---------------------------------------------------------------------------------
	sh_b.rotation = swing * 0.8 + 0.22 + breath * 0.05
	elb_b.rotation = -0.35 - 0.4 * mv
	var a_world: float = p.sword_angle()
	var d := Vector2(cos(a_world), sin(a_world) * 0.8)
	var dl := Vector2(d.x * face_dir, d.y)                 # into rig space (always facing right)
	if not p.armed:
		sh_f.rotation = -swing * 0.8 + 0.05
		elb_f.rotation = -0.3 - 0.3 * mv
	elif p.martial == "fist_art":
		var pe: float = p.punch_ext()
		var ad: Vector2 = p.attack_dir if pe > 0.0 else Vector2(face_dir, 0.5)
		var adl := Vector2(ad.x * face_dir, ad.y * 0.8).normalized()
		var target := adl.angle() - PI * 0.5 - lean
		if pe > 0.0:
			sh_f.rotation = lerpf(0.4, target, clampf(pe * 1.4, 0, 1))
			elb_f.rotation = lerpf(-1.6, 0.0, pe)
		else:
			# guard: fist raised in front of the chest
			sh_f.rotation = -0.55 - swing * 0.3
			elb_f.rotation = -1.7
	else:
		var target := dl.angle() - PI * 0.5 - lean
		sh_f.rotation = target * 0.8
		elb_f.rotation = target * 0.2
	if st == "cast":
		sh_b.rotation = PI * 0.85
		elb_b.rotation = 0.2

	_rebuild_dynamic(p, mv, dl)


func _rebuild_dynamic(p, mv: float, dl: Vector2) -> void:
	_clear(back_dyn)
	_clear(mid_dyn)
	_clear(front_dyn)
	_clear(face_dyn)
	var trail := 4.0 + 14.0 * mv
	var flap := sin(t * 8.0) * (0.6 + 1.6 * mv)
	var wave := sin(t * 5.5)
	# rig-space anchors from the bone transforms
	var head: Node2D = neck.get_node("head")
	var head_xf: Transform2D = waist.transform * neck.transform * head.transform
	var crown := head_xf * Vector2(-2.0, -9.0)
	var waist_xf: Transform2D = waist.transform

	# ponytail: lags behind the motion, swings with a travelling wave
	var pt := [crown]
	# rises a little out of the crown, then falls; running blows it back toward horizontal
	var dir := Vector2(-0.75, -0.45).normalized()
	for i in range(1, 7):
		var u := float(i) / 6.0
		var fall := lerpf(1.25, 0.85, mv)                 # how far it droops
		var w := Vector2(0, sin(t * 5.0 - u * 3.0) * (0.3 + 1.4 * mv) * u)
		pt.append(pt[i - 1] + dir.rotated(-fall * u * 1.6) * 4.4 + Vector2(-trail * 0.12 * u, 0) + w)
	part(back_dyn, ribbon(pt, 4.8, 0.2, 4, 1.4), HAIR, HAIR_SH, 1.2)
	_poly(back_dyn, ribbon([pt[1], pt[2], pt[3]], 0.5, 0.2, 3), HAIR_HI)
	# hair ribbon tails
	var rb := crown + Vector2(-1.0, 0.6)
	part(back_dyn, ribbon([rb, rb + Vector2(-3.0 - trail * 0.25, 2.0 + wave), rb + Vector2(-5.0 - trail * 0.45, 6.0 - wave)], 0.9, 0.5), sash, sash_sh, 0.3, 0.35)

	# coat tails: two long split panels from the back of the waist
	for k in 2:
		var base := waist_xf * Vector2(-4.6 + k * 2.0, 3.0)
		var tip := base + Vector2(-5.0 - trail * (0.9 + k * 0.15), 26.0 - mv * 7.0 + flap * (1.0 + k * 0.5))
		var mid := base.lerp(tip, 0.5) + Vector2(-1.5 - trail * 0.2, flap * 0.5)
		var col := coat.darkened(0.1 * (1 - k))
		part(back_dyn, ribbon([base, mid, tip], 5.6, 4.0 + 1.2 * k, 4), col, coat_sh.darkened(0.1 * (1 - k)), 1.4)
	# sash tails from the knot
	var knot := waist_xf * Vector2(-4.4, -0.6)
	for k in 2:
		var w1 := sin(t * 9.0 + k * 1.3) * 1.8
		part(back_dyn, ribbon([knot, knot + Vector2(-trail * 0.45, 4.0 + w1), knot + Vector2(-trail * 0.9 - 1.0, 9.0 - w1 + k * 2.5)], 1.6, 1.0), sash, sash_sh, 0.6, 0.45)

	# front skirt panel (knee length), swings slightly with the stride
	var s0 := waist_xf * Vector2(-0.6, 4.0)
	var s1 := waist_xf * Vector2(5.2, 4.0)
	var sw := sin(p.walk) * 2.0 * mv
	var skirt := smooth_closed([s0, s1, s1 + Vector2(3.0 + sw, 12.0 + flap * 0.2), s0 + Vector2(3.6 + sw, 13.0)], 3)
	part(mid_dyn, skirt, coat, coat_sh, 1.4)

	# eyes, brows, mouth
	_face(p)

	# sword in the front hand
	if p.armed and p.martial != "fist_art":
		var hp := to_local(hand_f.global_position)
		var ang := dl.angle()
		var blade_dir := Vector2.from_angle(ang)
		var nrm := blade_dir.orthogonal()
		var root := hp + blade_dir * 2.0
		var tip := hp + blade_dir * 52.0
		var blade := PackedVector2Array([root + nrm * 1.1, tip - blade_dir * 3.0 + nrm * 1.0, tip, tip - blade_dir * 3.0 - nrm * 1.0, root - nrm * 1.1])
		part(front_dyn, blade, BLADE, BLADE_SH, 0.9, 0.55)
		_poly(front_dyn, PackedVector2Array([root + nrm * 0.15, tip - blade_dir * 4.0, root - nrm * 0.25]), Color(1, 1, 1, 0.8))
		part(front_dyn, capsule(hp + nrm * 3.0 + blade_dir * 1.5, hp - nrm * 3.0 + blade_dir * 1.5, 1.4, 1.4), GOLD, GOLD_SH, 0.4, 0.45)
		part(front_dyn, capsule(hp - blade_dir * 4.0, hp + blade_dir * 0.5, 1.6, 1.6), Color(0.35, 0.2, 0.14), Color(0.22, 0.12, 0.08), 0.4, 0.45)
		var tas := hp - blade_dir * 4.5
		part(front_dyn, ribbon([tas, tas + Vector2(-1.0 - trail * 0.1, 3.5), tas + Vector2(-2.0 - trail * 0.2, 7.5 + wave)], 1.0, 0.4), SASH, SASH_SH, 0.3, 0.35)
		# hand over the grip
		part(front_dyn, ellipse(hp, 1.9, 2.1, 14), SKIN, SKIN_SH, 0.7, 0.55)


func _face(p) -> void:
	var hurt: bool = p.hurt_flash > 0.0
	var st: String = p.state
	var blink := fposmod(t, 3.4) < 0.11
	var focus := 0.8 if st == "attack" or st == "cast" else 1.0
	for k in 2:
		var near := k == 0
		var c := Vector2(3.9, -0.4) if near else Vector2(0.4, -0.5)
		var w := 1.75 if near else 1.05
		var hgt := 2.6 * focus
		if hurt:
			_poly(face_dyn, ribbon([c + Vector2(-w, -1.3), c + Vector2(w * 0.6, 0), c + Vector2(-w, 1.3)], 0.7, 0.5, 2), OUTLINE)
			continue
		if blink:
			_poly(face_dyn, ribbon([c + Vector2(-w - 0.2, 0.3), c + Vector2(0, 0.8), c + Vector2(w + 0.4, 0.2)], 0.7, 0.4), OUTLINE)
			continue
		var sclera := smooth_closed([c + Vector2(-w, -hgt * 0.35), c + Vector2(0, -hgt * 0.62), c + Vector2(w, -hgt * 0.5),
			c + Vector2(w * 0.85, hgt * 0.45), c + Vector2(-w * 0.2, hgt * 0.55), c + Vector2(-w, hgt * 0.3)], 3)
		_poly(face_dyn, sclera, WHITE)
		var ic := c + Vector2(0.35 * w, 0.15)
		var iris := ellipse(ic, w * 0.66, hgt * 0.5, 18)
		var clipped := Geometry2D.intersect_polygons(iris, sclera)
		for poly in clipped:
			_poly(face_dyn, poly, IRIS)
			# darker upper half of the iris (anime gradient, as a cel step)
			for dk in Geometry2D.clip_polygons(poly, shifted(poly, Vector2(0, hgt * 0.42))):
				_poly(face_dyn, dk, IRIS_DK)
		_poly(face_dyn, ellipse(ic + Vector2(0.1, 0.2), w * 0.26, hgt * 0.24, 12), IRIS_DK.darkened(0.4))
		_poly(face_dyn, ellipse(ic + Vector2(w * 0.22, -hgt * 0.18), w * 0.2, hgt * 0.13, 10), Color(1, 1, 1))
		_poly(face_dyn, ellipse(ic + Vector2(-w * 0.25, hgt * 0.2), w * 0.1, hgt * 0.07, 8), Color(1, 1, 1, 0.85))
		# heavy upper lash line with an outer flick + thin lower lid
		_poly(face_dyn, ribbon([c + Vector2(-w - 0.3, -hgt * 0.3), c + Vector2(0, -hgt * 0.68), c + Vector2(w + 0.2, -hgt * 0.55), c + Vector2(w + 1.1, -hgt * 0.2)], 0.55, 0.9, 4, 0.35), OUTLINE)
		_poly(face_dyn, ribbon([c + Vector2(-w * 0.3, hgt * 0.56), c + Vector2(w * 0.8, hgt * 0.45)], 0.25, 0.15, 2), OUTLINE)
	# brows: thin, angled up toward the temple; furrowed when fighting
	var furrow := 0.5 if st == "attack" or st == "cast" or hurt else 0.0
	_poly(face_dyn, ribbon([Vector2(2.3, -3.6 + furrow * 0.4), Vector2(4.2, -4.4), Vector2(6.2, -4.7)], 0.75, 0.2, 3), HAIR)
	_poly(face_dyn, ribbon([Vector2(-0.6, -3.6), Vector2(1.0, -4.1 + furrow * 0.3)], 0.6, 0.25, 2), HAIR)
	# mouth
	if st == "attack" or st == "cast" or st == "hurt":
		_poly(face_dyn, smooth_closed([Vector2(3.3, 4.9), Vector2(5.0, 4.6), Vector2(4.5, 6.2), Vector2(3.7, 6.0)], 3), Color(0.55, 0.16, 0.18))
	else:
		_poly(face_dyn, ribbon([Vector2(3.5, 5.3), Vector2(4.4, 5.25), Vector2(5.0, 5.0)], 0.35, 0.25, 2), OUTLINE.lightened(0.2))
