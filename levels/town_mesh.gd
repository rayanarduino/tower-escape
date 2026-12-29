class_name TownMesh
extends RefCounted
## Buildings and street furniture made in code. One vertex-coloured mesh each, drawn many times over.

var st := SurfaceTool.new()
var facts := {}                      ## what the last house turned out like, for whoever has to match its outline
func _init() -> void: st.begin(Mesh.PRIMITIVE_TRIANGLES)
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out := Vector3.ZERO) -> void:
	var n := (c - a).cross(b - a).normalized()
	if out != Vector3.ZERO and n.dot(out) < 0: var t := b; b = c; c = t; n = -n
	for v in [a, b, c]: st.set_color(col); st.set_normal(n); st.add_vertex(v)
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out := Vector3.ZERO) -> void: tri(a, b, c, col, out); tri(a, c, d, col, out)
func box(c: Vector3, s: Vector3, col: Color, b := Basis(), faces := 63) -> void:
	var h := s / 2; var k := 0
	for ax in 3:
		for sg in [-1.0, 1.0]:
			k += 1
			if faces & (1 << (k - 1)) == 0: continue
			var n := Vector3.ZERO; n[ax] = sg; var u := Vector3.ZERO; u[(ax + 1) % 3] = 1.0; var v := Vector3.ZERO; v[(ax + 2) % 3] = 1.0; var o := n * h[ax]
			var p := func(x: float, y: float) -> Vector3: return c + b * (o + u * h * x + v * h * y)
			quad(p.call(-1, -1), p.call(1, -1), p.call(1, 1), p.call(-1, 1), col.darkened(.06) if ax == 0 else col, b * n)
## Straight or tapering column with n sides.
func cone(c: Vector3, r0: float, r1: float, h: float, col: Color, n := 8, cap := true, turn := 0.0) -> void:
	for i in n:
		var a := TAU * i / n + turn; var d := TAU * (i + 1) / n + turn; var p := Vector3(cos(a), 0, sin(a)); var q := Vector3(cos(d), 0, sin(d)); var out := (p + q).normalized() + Vector3(0, .2, 0)
		quad(c + p * r0, c + q * r0, c + q * r1 + Vector3(0, h, 0), c + p * r1 + Vector3(0, h, 0), col, out)
		if cap and r1 > .01: tri(c + Vector3(0, h, 0), c + p * r1 + Vector3(0, h, 0), c + q * r1 + Vector3(0, h, 0), col, Vector3.UP)
## A smooth egg, for small living things.
func ball(c: Vector3, r: Vector3, col: Color, seg := 9, rings := 6) -> void:
	for i in rings:
		var a := PI * i / rings - PI / 2; var a2 := PI * (i + 1) / rings - PI / 2
		for k in seg: var b := TAU * k / seg; var b2 := TAU * (k + 1) / seg; var p := c + Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b)) * r; var q := c + Vector3(cos(a) * cos(b2), sin(a), cos(a) * sin(b2)) * r; var p2 := c + Vector3(cos(a2) * cos(b), sin(a2), cos(a2) * sin(b)) * r; var q2 := c + Vector3(cos(a2) * cos(b2), sin(a2), cos(a2) * sin(b2)) * r; quad(p, q, q2, p2, col, (p + q2) / 2 - c)
func blob(c: Vector3, r: float, col: Color, seg := 7) -> void:
	for j in 4:
		var b0 := -PI / 2 + PI * j / 4; var b1 := -PI / 2 + PI * (j + 1) / 4
		for i in seg:
			var f := func(ii: int, b: float) -> Vector3: var a := TAU * ii / seg; return Vector3(cos(a) * cos(b), sin(b) * .85, sin(a) * cos(b)) * r
			var p: Vector3 = f.call(i, b0); var q: Vector3 = f.call(i + 1, b0); var s: Vector3 = f.call(i + 1, b1); var t: Vector3 = f.call(i, b1); var cc := col.lightened(.10 * j) if j > 1 else col.darkened(.12)
			quad(c + p, c + q, c + s, c + t, cc, (p + q + s + t))
func done() -> ArrayMesh: st.set_material(mat()); return st.commit()

static var _m: ShaderMaterial
## One paint for the whole city. Its settings follow the hour and the weather, see levels/hours.gd.
static func mat() -> ShaderMaterial:
	if _m == null: _m = ShaderMaterial.new(); _m.shader = preload("res://assets/town.gdshader")
	return _m
## A pane or a lamp: alpha says when it lights up after dark. 0 is a street lamp, anything above is somebody's window.
static func lit(c: Color, id: float) -> Color: return Color(c, .1 + clampf(id, 0.0, 1.0) * .8)

const WOOD := Color("7a4f35")
const DARK := Color("5a3a2a")
const PANE := Color("6f9cc4")
const TRIM := Color("f3ead8")

func window(c: Vector3, n: Vector3, w := .9, h := 1.3, box_ := false) -> void:
	var yaw := atan2(n.x, n.z); var b := Basis(Vector3.UP, yaw); var p := c + n * .05
	box(p, Vector3(w + .24, h + .24, .10), TRIM, b, 63 - 16); box(p + n * .055, Vector3(w, h, .03), lit(PANE, .04 + absf(fmod(sin(c.x * 12.99 + c.y * 78.2 + c.z * 37.7) * 437.5, 1.0)) * .96), b, 32); box(p + n * .075, Vector3(.07, h, .03), TRIM, b, 32 + 3); box(p + n * .075, Vector3(w, .07, .03), TRIM, b, 32 + 12)
	if box_: box(p + n * .22 + Vector3(0, -h / 2 - .12, 0), Vector3(w + .2, .22, .28), WOOD, b); for i in 4: blob(p + n * .24 + b * Vector3(-w / 2 + .15 + i * w / 4, -h / 2 + .06, 0), .13, [Color("e2607a"), Color("f2c14e"), Color("f7f3ea"), Color("d94f4f")][i], 5)

## A town house facing +Z, standing on the origin.
## The roof as a solid: every face from the eaves up, chimneys and dormers included.
static func roof_shape(m: Mesh, eave: float, tall: float) -> ConcavePolygonShape3D:
	var f := m.get_faces(); var o := PackedVector3Array()
	for i in range(0, f.size(), 3):
		if maxf(f[i].y, maxf(f[i + 1].y, f[i + 2].y)) < eave: continue
		for k in 3: o.append(Vector3(f[i + k].x, f[i + k].y * tall, f[i + k].z))
	var s := ConcavePolygonShape3D.new(); s.set_faces(o); s.backface_collision = true; return s
static func house(w: float, d: float, floors: int, roof: Color, wall: Color, near: bool, seed_: int, base := 0.0) -> ArrayMesh:
	var t := TownMesh.new(); t.raise_house(w, d, floors, roof, wall, near, seed_, base); return t.done()
## `base` lifts the house onto a shop: no door, every storey is an upper one.
func raise_house(w: float, d: float, floors: int, roof: Color, wall: Color, near: bool, seed_: int, base := 0.0) -> void:
	var t := self; var r := RandomNumberGenerator.new(); r.seed = seed_; var fh := 3.0; var timber := r.randf() < .62; var y := base; var ww := w; var dd := d; var stone := Color("cfc8ba")
	for f0 in floors:
		var f := f0 + (1 if base > 0 else 0)
		var col := stone if f == 0 and timber else wall
		t.box(Vector3(0, y + fh / 2, 0), Vector3(ww, fh, dd), col, Basis(), 63 - 12)
		if near:
			if f == 0:
				t.box(Vector3(0, .2, 0), Vector3(ww + .16, .4, dd + .16), stone.darkened(.15)); var dx := (-.5 + r.randf()) * ww * .4
				t.box(Vector3(dx, 1.15, dd / 2 + .04), Vector3(1.5, 2.5, .14), DARK); t.box(Vector3(dx, 1.1, dd / 2 + .12), Vector3(1.1, 2.2, .06), [Color("3f6a5a"), Color("8a3b34"), Color("3c5480"), WOOD][r.randi() % 4]); t.box(Vector3(dx, .1, dd / 2 + .5), Vector3(1.7, .2, .9), stone)
				for s in [-1.0, 1.0]: var wx: float = s * ww * .33; if absf(wx - dx) > 1.5: t.window(Vector3(wx, 1.6, dd / 2), Vector3.BACK, 1.1, 1.2)
			else:
				var nw := maxi(2, int(ww / 2.4))
				for i in nw: t.window(Vector3(lerpf(-ww / 2 + 1.1, ww / 2 - 1.1, float(i) / (nw - 1)), y + 1.6, dd / 2), Vector3.BACK, .9, 1.3, r.randf() < .3)
				for s in [-1.0, 1.0]: t.window(Vector3(s * ww / 2, y + 1.6, 0), Vector3(s, 0, 0)); t.window(Vector3(s * ww * .25, y + 1.6, -dd / 2), Vector3.FORWARD)
				if timber:
					t.box(Vector3(0, y + .1, 0), Vector3(ww + .2, .26, dd + .2), WOOD)
					for s in [-1.0, 1.0]:
						for q in [-1.0, 1.0]: t.box(Vector3(s * (ww / 2 - .06), y + fh / 2, q * (dd / 2 - .06)), Vector3(.28, fh, .28), WOOD)
						t.box(Vector3(s * (ww / 2 - .75), y + .75, dd / 2 + .03), Vector3(.18, 1.5, .1), WOOD, Basis(Vector3.BACK, s * .75))
		else:
			for i in 2: t.quad(Vector3(-ww * .3 + i * ww * .42, y + 1, dd / 2 + .03), Vector3(-ww * .3 + i * ww * .42 + 1, y + 1, dd / 2 + .03), Vector3(-ww * .3 + i * ww * .42 + 1, y + 2.2, dd / 2 + .03), Vector3(-ww * .3 + i * ww * .42, y + 2.2, dd / 2 + .03), PANE.darkened(.1), Vector3.BACK)
		y += fh
		if timber and near: ww += .3; dd += .3
	# steep roof, ridge across or along
	var along := r.randf() < .6; var hw := (ww if along else dd) / 2; var hl := (dd if along else ww) / 2; var rh := hw * r.randf_range(1.05, 1.45); var o := .42; var b := Basis() if along else Basis(Vector3.UP, PI / 2)
	facts = {"timber": timber, "eave": y, "w": ww, "d": dd, "along": along, "rise": rh, "over": o}
	for s in [-1.0, 1.0]:
		var p := func(x: float, yy: float, z: float) -> Vector3: return b * Vector3(x * s, 0, z) + Vector3(0, y + yy, 0)
		var drop := o * rh / hw; var a: Vector3 = p.call(hw + o, -drop, -hl - o); var c: Vector3 = p.call(hw + o, -drop, hl + o); var e: Vector3 = p.call(0, rh, hl + o); var g: Vector3 = p.call(0, rh, -hl - o); var th := Vector3(0, .22, 0)
		t.quad(a + th, c + th, e + th, g + th, roof if s > 0 else roof.darkened(.07), b * Vector3(s, .6, 0)); t.quad(a, c, e, g, roof.darkened(.35), b * Vector3(-s, -.6, 0)); t.quad(a, c, c + th, a + th, roof.darkened(.22), b * Vector3(s, 0, 0))
		for z in [-1.0, 1.0]: t.quad(p.call(hw + o, -drop, z * (hl + o)), p.call(0, rh, z * (hl + o)), p.call(0, rh, z * (hl + o)) + th, p.call(hw + o, -drop, z * (hl + o)) + th, TRIM if near else roof.darkened(.2), b * Vector3(0, 0, z))
		if near: for k in range(1, 6): var f := k / 6.0; var m0 := a.lerp(g, f) + th * 1.12; var m1 := c.lerp(e, f) + th * 1.12; var lift := Vector3(0, .05, 0); t.quad(m0, m1, m1 + lift, m0 + lift, roof.darkened(.25), b * Vector3(s, .2, 0))
	for z in [-1.0, 1.0]:
		t.tri(b * Vector3(-hw, 0, z * hl) + Vector3(0, y, 0), b * Vector3(hw, 0, z * hl) + Vector3(0, y, 0), b * Vector3(0, 0, z * hl) + Vector3(0, y + rh, 0), wall, b * Vector3(0, 0, z))
		if near and along and z > 0: t.window(Vector3(0, y + rh * .32, hl), Vector3.BACK, .9, 1.2); if timber: t.box(Vector3(0, y + .1, hl + .02), Vector3(hw * 2, .24, .14), WOOD)
	var cx := hw * .5
	t.box(b * Vector3(cx, 0, hl * .4) + Vector3(0, y + rh * .75, 0), Vector3(.8, rh * .9, .8), Color("a9705a")); if near: t.box(b * Vector3(cx, 0, hl * .4) + Vector3(0, y + rh * 1.2, 0), Vector3(1.0, .2, 1.0), stone)
	if near and not along and hw > 2.6: # dormer
		t.box(Vector3(0, y + rh * .34, hw * .72), Vector3(1.6, 1.6, 1.8), wall); t.window(Vector3(0, y + rh * .34, hw * .72 + .9), Vector3.BACK, .8, 1.0)
		for s in [-1.0, 1.0]: t.quad(Vector3(s * 1.05, y + rh * .34 + .7, hw * .72 + 1.1), Vector3(0, y + rh * .34 + 1.75, hw * .72 + 1.1), Vector3(0, y + rh * .34 + 1.75, hw * .72 - 1.3), Vector3(s * 1.05, y + rh * .34 + .7, hw * .72 - 1.3), roof, Vector3(s, 1, 0))
		t.tri(Vector3(-1.05, y + rh * .34 + .7, hw * .72 + 1.05), Vector3(1.05, y + rh * .34 + .7, hw * .72 + 1.05), Vector3(0, y + rh * .34 + 1.75, hw * .72 + 1.05), wall, Vector3.BACK)

## Square tower with a tall copper-green spire.
static func spire(h: float, w: float, roof: Color) -> ArrayMesh:
	var t := TownMesh.new(); var s := Color("ece6da"); t.box(Vector3(0, h / 2, 0), Vector3(w, h, w), s, Basis(), 63 - 12)
	for k in [.45, .72, .98]: t.box(Vector3(0, h * k, 0), Vector3(w + .7, .6, w + .7), Color("d9b765") if k > .9 else s.darkened(.12))
	for i in 4:
		var b := Basis(Vector3.UP, PI / 2 * i); var n := b * Vector3.BACK
		for q in [-.24, .24]: t.box(b * Vector3(q * w, h * .85, w / 2 + .02), Vector3(w * .2, h * .16, .12), PANE.darkened(.25), b); t.cone(b * Vector3(q * w, h * .93, w / 2 - .02), w * .1, .01, w * .16, PANE.darkened(.25), 6)
		t.box(b * Vector3(0, h * .58, w / 2 + .02), Vector3(w * .26, h * .12, .12), PANE.darkened(.25), b); t.cone(b * Vector3(w / 2, 0, w / 2) + Vector3(0, h, 0), w * .13, .02, w * .9, roof, 4, false, PI / 4); if n == n: pass
	t.cone(Vector3(0, h, 0), w * .74, .05, w * 2.7, roof, 8, false, PI / 8); t.cone(Vector3(0, h + w * 2.65, 0), .09, .02, w * .8, Color("d9b765"), 5, false)
	return t.done()

static func tree(col: Color) -> ArrayMesh:
	var t := TownMesh.new(); t.cone(Vector3.ZERO, .24, .14, 2.4, WOOD, 6, false)
	for q in [[0, 3.1, 0, 1.35], [.8, 2.7, .3, .95], [-.7, 2.8, -.3, 1.0], [.1, 2.7, -.8, .9], [0, 4.1, .1, .9]]: t.blob(Vector3(q[0], q[1], q[2]), q[3], col)
	return t.done()
static func lamp() -> ArrayMesh:
	var t := TownMesh.new(); var m := Color("39404f"); t.cone(Vector3.ZERO, .22, .16, .5, m, 8); t.cone(Vector3(0, .5, 0), .07, .06, 2.7, m, 6); t.box(Vector3(0, 3.45, 0), Vector3(.34, .5, .34), lit(Color("fff2c4"), 0.0)); t.cone(Vector3(0, 3.7, 0), .34, .03, .34, m, 4, false, PI / 4); t.box(Vector3(0, 3.18, 0), Vector3(.44, .06, .44), m); return t.done()
static func stall(a: Color) -> ArrayMesh:
	var t := TownMesh.new()
	for x in [-1.5, 1.5]: for z in [-1.0, 1.0]: t.box(Vector3(x, 1.2 if z > 0 else 1.35, z), Vector3(.12, 2.4 if z > 0 else 2.7, .12), WOOD)
	t.box(Vector3(0, .45, .55), Vector3(3.0, .9, .9), WOOD.lightened(.12)); t.box(Vector3(0, .93, .55), Vector3(3.2, .08, 1.1), WOOD)
	for i in 8: var x0 := -1.8 + i * .45; var c := a if i % 2 == 0 else Color("fbf6ea"); t.quad(Vector3(x0, 2.35, 1.5), Vector3(x0 + .45, 2.35, 1.5), Vector3(x0 + .45, 2.85, -1.2), Vector3(x0, 2.85, -1.2), c, Vector3.UP); t.quad(Vector3(x0, 2.34, 1.5), Vector3(x0 + .45, 2.34, 1.5), Vector3(x0 + .45, 2.84, -1.2), Vector3(x0, 2.84, -1.2), c.darkened(.25), Vector3.DOWN); t.tri(Vector3(x0, 2.35, 1.5), Vector3(x0 + .45, 2.35, 1.5), Vector3(x0 + .225, 2.1, 1.52), c, Vector3.BACK)
	var cols := [Color("d9493f"), Color("f0a83c"), Color("7bb04f"), Color("f2dc6a"), Color("b05a8c")]
	for i in 3: t.box(Vector3(-1.0 + i, 1.05, .55), Vector3(.85, .16, .7), WOOD.lightened(.2)); for k in 6: t.blob(Vector3(-1.28 + i + (k % 3) * .28, 1.2, .40 + int(k / 3.0) * .3), .14, cols[(i * 2) % 5], 5)
	return t.done()
static func cart() -> ArrayMesh:
	var t := TownMesh.new(); t.box(Vector3(0, .9, 0), Vector3(1.5, .14, 2.6), WOOD); for s in [-1.0, 1.0]: t.box(Vector3(s * .72, 1.2, 0), Vector3(.08, .5, 2.6), WOOD.lightened(.1)); t.cone(Vector3(s * .82, .62, .1), .0, .0, 0, WOOD); for k in 10: var a := TAU * k / 10; t.box(Vector3(s * .86, .62 + sin(a) * .55, .1 + cos(a) * .55), Vector3(.1, .38, .1), DARK, Basis(Vector3.RIGHT, -a)); t.box(Vector3(s * .86, .62 + sin(a) * .28, .1 + cos(a) * .28), Vector3(.05, .05, .52), WOOD, Basis(Vector3.RIGHT, -a))
	for k in 5: t.blob(Vector3(-.4 + (k % 3) * .4, 1.2, -.8 + k * .4), .36, Color("d8b36a"), 6)
	return t.done()
## One bay of the round arcade: two half piers and an arch, 1 unit wide along X, scaled into place.
static func bay(w: float, h: float) -> ArrayMesh:
	var t := TownMesh.new(); var s := Color("f4efe4"); var g := Color("dcb75c"); var d := 1.5; var pw := .9; var R := (w - pw) / 2; var sp := h - R - 1.0
	for q in [-1.0, 1.0]: t.box(Vector3(q * (w / 2 - pw / 4), sp / 2, 0), Vector3(pw / 2, sp, d), s); t.box(Vector3(q * (w / 2 - pw / 4), sp, 0), Vector3(pw / 2 + .12, .3, d + .2), g); t.box(Vector3(q * (w / 2 - pw / 4), .25, 0), Vector3(pw / 2 + .1, .5, d + .2), s.darkened(.12))
	var n := 10
	for i in n:
		var a := PI * i / n; var b := PI * (i + 1) / n; var x0 := cos(a) * R; var x1 := cos(b) * R; var y0 := sp + sin(a) * R; var y1 := sp + sin(b) * R
		for z in [-1.0, 1.0]: t.quad(Vector3(x0, y0, z * d / 2), Vector3(x1, y1, z * d / 2), Vector3(x1, h, z * d / 2), Vector3(x0, h, z * d / 2), s, Vector3(0, 0, z)); t.quad(Vector3(x0, y0, z * (d / 2 + .06)), Vector3(x1, y1, z * (d / 2 + .06)), Vector3(cos(b) * (R + .25), sp + sin(b) * (R + .25), z * (d / 2 + .06)), Vector3(cos(a) * (R + .25), sp + sin(a) * (R + .25), z * (d / 2 + .06)), g, Vector3(0, 0, z))
		t.quad(Vector3(x0, y0, -d / 2), Vector3(x1, y1, -d / 2), Vector3(x1, y1, d / 2), Vector3(x0, y0, d / 2), s.darkened(.15), Vector3(0, -1, 0))
	for q in [-1.0, 1.0]: for z in [-1.0, 1.0]: t.quad(Vector3(q * R, sp, z * d / 2), Vector3(q * w / 2, sp, z * d / 2), Vector3(q * w / 2, h, z * d / 2), Vector3(q * R, h, z * d / 2), s, Vector3(0, 0, z))
	t.box(Vector3(0, h + .2, 0), Vector3(w + .02, .4, d + .5), g); t.box(Vector3(0, h + .75, 0), Vector3(w + .02, .7, d + .1), s); t.box(Vector3(0, h + 1.2, 0), Vector3(w + .02, .2, d + .4), s.darkened(.08))
	t.cone(Vector3(w / 2, h + 1.3, 0), .3, .02, 1.6, g, 6, false); return t.done()

func ring_wall(r0: float, r1: float, y0: float, y1: float, col: Color, n := 20) -> void:
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := Vector3(sin(a), 0, cos(a)); var q := Vector3(sin(b), 0, cos(b)); var u := Vector3(0, y0, 0); var v := Vector3(0, y1, 0)
		quad(p * r1 + u, q * r1 + u, q * r1 + v, p * r1 + v, col, p + q); quad(p * r0 + u, q * r0 + u, q * r0 + v, p * r0 + v, col.darkened(.1), -(p + q)); quad(p * r0 + v, q * r0 + v, q * r1 + v, p * r1 + v, col, Vector3.UP)
## A round fortress tower: body, corbelled crown, merlons and a tall cap.
static func keep_tower(h: float, r: float, roof: Color, cap := true) -> ArrayMesh:
	var t := TownMesh.new(); var s := Color("e7e0d2"); t.cone(Vector3.ZERO, r * 1.12, r, h * .16, s.darkened(.08), 18, false); t.cone(Vector3(0, h * .16, 0), r, r * .96, h * .74, s, 18, false); t.cone(Vector3(0, h * .90, 0), r * .96, r * 1.2, h * .05, s.darkened(.12), 18, false); t.cone(Vector3(0, h * .95, 0), r * 1.2, r * 1.2, h * .05, s, 18)
	for i in 12: var a := TAU * i / 12; t.box(Vector3(sin(a) * r * 1.13, h + .45, cos(a) * r * 1.13), Vector3(r * .34, .9, .4), s, Basis(Vector3.UP, a))
	for k in [.34, .62]: for i in 5: var a: float = TAU * (i + k) / 5; t.box(Vector3(sin(a) * r * .99, h * k + 1, cos(a) * r * .99), Vector3(.34, 1.5, .2), PANE.darkened(.45), Basis(Vector3.UP, a))
	t.cone(Vector3(0, h * .78, 0), r * 1.0, r * 1.02, .4, Color("dcb75c"), 18)
	if cap: t.cone(Vector3(0, h, 0), r * .98, r * .92, 1.9, s, 16); t.cone(Vector3(0, h + 1.8, 0), r * 1.22, .05, r * 2.5, roof, 16, false); t.cone(Vector3(0, h + 1.7 + r * 2.45, 0), .10, .02, 2.2, Color("dcb75c"), 5, false); t.tri(Vector3(0, h + 3.6 + r * 2.45, 0), Vector3(0, h + 2.7 + r * 2.45, 0), Vector3(1.6, h + 3.1 + r * 2.45, 0), Color("2f55b8"), Vector3.BACK); t.tri(Vector3(0, h + 3.6 + r * 2.45, 0), Vector3(0, h + 2.7 + r * 2.45, 0), Vector3(1.6, h + 3.1 + r * 2.45, 0), Color("2f55b8"), Vector3.FORWARD)
	return t.done()
static func bench() -> ArrayMesh:
	var t := TownMesh.new(); for x in [-.7, .7]: t.box(Vector3(x, .22, 0), Vector3(.12, .44, .42), Color("9a958a")); t.box(Vector3(x, .68, -.20), Vector3(.10, .52, .08), Color("9a958a"))
	for i in 3: t.box(Vector3(0, .47, -.14 + i * .14), Vector3(1.8, .05, .12), WOOD.lightened(.08)); 
	for i in 2: t.box(Vector3(0, .70 + i * .16, -.18), Vector3(1.8, .12, .05), WOOD.lightened(.08))
	return t.done()
static func well() -> ArrayMesh:
	var t := TownMesh.new(); t.ring_wall(.85, 1.15, 0, .95, Color("cfc8ba"), 14); t.cone(Vector3(0, .35, 0), .85, .85, .01, Color("4f9ad0"), 14)
	for s in [-1.0, 1.0]: t.box(Vector3(s * 1.0, 1.5, 0), Vector3(.16, 3.0, .16), WOOD); t.quad(Vector3(-1.5, 2.8, s * 1.3), Vector3(1.5, 2.8, s * 1.3), Vector3(1.5, 3.9, 0), Vector3(-1.5, 3.9, 0), Color("b5544a"), Vector3(0, 1, s)); t.quad(Vector3(-1.5, 2.78, s * 1.3), Vector3(1.5, 2.78, s * 1.3), Vector3(1.5, 3.88, 0), Vector3(-1.5, 3.88, 0), Color("6b3a30"), Vector3(0, -1, -s))
	t.box(Vector3(0, 2.3, 0), Vector3(2.2, .14, .14), WOOD); t.cone(Vector3(0, 1.45, 0), .16, .20, .34, WOOD, 9); t.box(Vector3(0, 2.0, 0), Vector3(.03, .6, .03), Color("d8c49a")); return t.done()
static func fountain() -> ArrayMesh:
	var t := TownMesh.new(); var s := Color("efe9dc"); t.ring_wall(3.3, 3.8, 0, .75, s, 24); t.cone(Vector3(0, .5, 0), 3.3, 3.3, .02, Color("58aee6"), 24); t.cone(Vector3.ZERO, .55, .38, 1.9, s, 12); t.cone(Vector3(0, 1.8, 0), .4, 1.5, .4, s, 16); t.cone(Vector3(0, 2.18, 0), 1.35, 1.35, .02, Color("7cc6f2"), 16); t.cone(Vector3(0, 2.1, 0), .24, .16, 1.0, s, 10); t.cone(Vector3(0, 3.1, 0), .2, .7, .25, s, 14)
	for i in 4:
		var a := TAU * i / 4
		for k in 6: t.box(Vector3(sin(a) * (1.35 + k * .16), 2.1 - k * k * .062, cos(a) * (1.35 + k * .16)), Vector3(.10, .34, .10), Color("bfe6ff"))
	t.blob(Vector3(0, 3.65, 0), .3, Color("dcb75c")); return t.done()
static func hay() -> ArrayMesh:
	var t := TownMesh.new(); t.box(Vector3(0, .4, 0), Vector3(1.3, .8, .8), Color("e2c065"))
	for x in [-.35, .35]: t.box(Vector3(x, .4, 0), Vector3(.05, .84, .84), Color("a8803c"))
	return t.done()
## A horse built from the same simple shapes as the rest of the town.
static func horse(c: Color) -> ArrayMesh:
	var t := TownMesh.new(); var m := c.darkened(.45); t.box(Vector3(0, 1.15, 0), Vector3(.52, .62, 1.5), c); t.box(Vector3(0, 1.42, .1), Vector3(.40, .14, 1.1), c.lightened(.05)); t.box(Vector3(0, 1.62, .92), Vector3(.28, .95, .36), c, Basis(Vector3.RIGHT, .55)); t.box(Vector3(0, 1.98, 1.30), Vector3(.24, .30, .62), c, Basis(Vector3.RIGHT, .35)); t.box(Vector3(0, 1.88, 1.56), Vector3(.20, .22, .16), c.lightened(.2), Basis(Vector3.RIGHT, .35)); t.box(Vector3(0, 1.78, .72), Vector3(.10, .95, .16), m, Basis(Vector3.RIGHT, .55)); t.box(Vector3(0, 1.0, -.82), Vector3(.14, .8, .14), m, Basis(Vector3.RIGHT, .18))
	for x in [-.17, .17]: for z in [-.58, .58]: t.box(Vector3(x, .46, z), Vector3(.15, .92, .17), c.darkened(.06)); t.box(Vector3(x, .06, z), Vector3(.18, .14, .21), Color("2c2523"))
	for x in [-.08, .08]: t.box(Vector3(x, 2.20, 1.10), Vector3(.05, .16, .06), c)
	return t.done()
