class_name LevelKit
extends Node3D
## Assembles castle rooms from masonry, props and authored lights.

var body: StaticBody3D
var room: Node3D
var rooms: Array[Node3D] = []
var flames: Array = []
var centre := Vector2.ZERO            ## middle of the last floor laid
var surge := 1.0                     ## every fire leans up when the Warden turns desperate
var flame := Color(1, .66, .36)      ## colour of every torch and brazier light
var witch := false                   ## burns in the flame colour instead of orange

func begin(n: String) -> Node3D:
	room = Node3D.new(); room.name = n; add_child(room); rooms.append(room)
	body = StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; room.add_child(body); _fine = null; _plan = null; _view = null
	return room

## Things a body can climb on, lean against or knock into are solid in exactly the shape they are drawn.
## `plan` is the simple block that everyone who plans a route sees instead.
const FINE := 32
const PLAN := 64
var map_rects: Array = []             ## every floor laid, for the map
var _fine: StaticBody3D; var _plan: StaticBody3D
static var _shapes := {}
static func shape_of(m: Mesh) -> ConcavePolygonShape3D:
	if not _shapes.has(m): var s := ConcavePolygonShape3D.new(); s.set_faces(m.get_faces()); s.backface_collision = true; _shapes[m] = s
	return _shapes[m]
func fine(m: Mesh, xf: Transform3D) -> void:
	if _fine == null: _fine = StaticBody3D.new(); _fine.collision_layer = FINE; _fine.collision_mask = 0; room.add_child(_fine)
	var sc := xf.basis.get_scale(); var cs := CollisionShape3D.new()
	if sc.is_equal_approx(Vector3.ONE): cs.shape = shape_of(m)
	else: # physics wants true sizes, so the scale is worked into the points
		var s := ConcavePolygonShape3D.new(); var pts := m.get_faces(); for i in pts.size(): pts[i] *= sc
		s.set_faces(pts); s.backface_collision = true; cs.shape = s
	cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin); _fine.add_child(cs)
func fine_shape(sh: Shape3D, p: Vector3, yaw := 0.0) -> void:
	if _fine == null: _fine = StaticBody3D.new(); _fine.collision_layer = FINE; _fine.collision_mask = 0; room.add_child(_fine)
	var cs := CollisionShape3D.new(); cs.shape = sh; cs.position = p; cs.rotation.y = yaw; _fine.add_child(cs)
## Large roofed things also stop the camera, which passes through everything smaller.
const VIEW := 128
var _view: StaticBody3D
func view(m: Mesh, xf: Transform3D) -> void:
	if _view == null: _view = StaticBody3D.new(); _view.collision_layer = VIEW; _view.collision_mask = 0; room.add_child(_view)
	var cs := CollisionShape3D.new(); cs.shape = shape_of(m); cs.transform = xf.orthonormalized(); _view.add_child(cs)
func plan(c: Vector3, s: Vector3, rot := Vector3.ZERO) -> void:
	if _plan == null: _plan = StaticBody3D.new(); _plan.collision_layer = PLAN; _plan.collision_mask = 0; room.add_child(_plan)
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; cs.rotation = rot; _plan.add_child(cs)

func col_box(c: Vector3, s: Vector3, rot := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; cs.rotation = rot; body.add_child(cs); return cs

func box(m: String, c: Vector3, s: Vector3, solid := true, rot := Vector3.ZERO, bevel := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = _bevel_box(s, bevel) if bevel > 0 else _box_mesh(s); mi.material_override = Kit.mat(m); mi.position = c; mi.rotation = rot; room.add_child(mi)
	if solid: col_box(c, s, rot)
	return mi

static var _bm := {}
static func _box_mesh(s: Vector3) -> Mesh:
	if not _bm.has(s): var b := BoxMesh.new(); b.size = s; _bm[s] = b
	return _bm[s]

static func _bevel_box(s: Vector3, b: float) -> Mesh:
	var k := [s, b]
	if _bm.has(k): return _bm[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := s / 2
	var pts := func(sx: float, sy: float, sz: float) -> Array: return [Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)), Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)), Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)]
	var tri := func(p: Vector3, q: Vector3, r: Vector3) -> void:
		var n := (q - p).cross(r - p)
		if n.length() < 1e-9: return
		n = n.normalized()
		if n.dot((p + q + r) / 3.0) < 0: var t := q; q = r; r = t; n = -n
		for v in [p, r, q]: st.set_normal(n); st.add_vertex(v)
	var quad := func(a: Vector3, bb: Vector3, c: Vector3, d: Vector3) -> void: tri.call(a, bb, c); tri.call(a, c, d)
	for e in [-1.0, 1.0]:
		quad.call(pts.call(e, -1, -1)[0], pts.call(e, 1, -1)[0], pts.call(e, 1, 1)[0], pts.call(e, -1, 1)[0])
		quad.call(pts.call(-1, e, -1)[1], pts.call(1, e, -1)[1], pts.call(1, e, 1)[1], pts.call(-1, e, 1)[1])
		quad.call(pts.call(-1, -1, e)[2], pts.call(1, -1, e)[2], pts.call(1, 1, e)[2], pts.call(-1, 1, e)[2])
		for f in [-1.0, 1.0]:
			quad.call(pts.call(e, f, -1)[0], pts.call(e, f, -1)[1], pts.call(e, f, 1)[1], pts.call(e, f, 1)[0])
			quad.call(pts.call(e, -1, f)[0], pts.call(e, -1, f)[2], pts.call(e, 1, f)[2], pts.call(e, 1, f)[0])
			quad.call(pts.call(-1, e, f)[1], pts.call(-1, e, f)[2], pts.call(1, e, f)[2], pts.call(1, e, f)[1])
			for g in [-1.0, 1.0]: var q: Array = pts.call(e, f, g); tri.call(q[0], q[1], q[2])
	_bm[k] = st.commit()
	return _bm[k]

func prop(n: String, p: Vector3, yaw := 0.0, sc := Vector3.ONE, solid := Vector3.ZERO) -> MeshInstance3D:
	var m := Kit.prop(n, p, yaw, sc); room.add_child(m)
	if solid != Vector3.ZERO:
		if solid.y > 2.3: col_box(p + Vector3(0, solid.y / 2, 0), solid, Vector3(0, deg_to_rad(yaw), 0))
		else: plan(p + Vector3(0, solid.y / 2, 0), solid, Vector3(0, deg_to_rad(yaw), 0)); fine(m.mesh, m.transform)
	return m

## Floor split into tiles so light lists stay short on lower-end renderers.
func floor_rect(x0: float, z0: float, x1: float, z1: float, y := 0.0, m := "floor") -> void:
	map_rects.append(Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0)))
	var nx := maxi(1, int(ceil((x1 - x0) / 7.0))); var nz := maxi(1, int(ceil((z1 - z0) / 7.0))); var sx := (x1 - x0) / nx; var sz := (z1 - z0) / nz
	for i in nx: for j in nz: box(m, Vector3(x0 + sx * (i + .5), y - .2, z0 + sz * (j + .5)), Vector3(sx, .4, sz), false)
	centre = Vector2((x0 + x1) / 2, (z0 + z1) / 2); col_box(Vector3((x0 + x1) / 2, y - .5, (z0 + z1) / 2), Vector3(x1 - x0, 1.0, z1 - z0))

const TH := .8
## Wall from a to b (x,z). `inward` picks the dressed side. openings: [distance along, width, spring height, kind]
func wall(a: Vector2, b: Vector2, h: float, openings := [], inward := 1.0, dress := true, y0 := 0.0) -> void:
	var L := a.distance_to(b); var d := (b - a) / L; var yaw := atan2(-d.y, d.x); var x := 0.0
	var seg := func(s0: float, s1: float, yy0: float, yy1: float, solid := true) -> void:
		if s1 - s0 < .02 or yy1 - yy0 < .02: return
		var n := maxi(1, int(round((s1 - s0) / 6.0))) if yy0 <= y0 + .1 else 1
		for i in n:
			var q0 := lerpf(s0, s1, float(i) / n); var q1 := lerpf(s0, s1, float(i + 1) / n); var m := a + d * (q0 + q1) / 2
			box("wall", Vector3(m.x, (yy0 + yy1) / 2, m.y), Vector3(q1 - q0, yy1 - yy0, TH), false, Vector3(0, yaw, 0))
		if solid: var m := a + d * (s0 + s1) / 2; col_box(Vector3(m.x, (yy0 + yy1) / 2, m.y), Vector3(s1 - s0, yy1 - yy0, TH), Vector3(0, yaw, 0))
	var nrm0 := Vector2(-d.y, d.x) * inward
	var sorted := openings.duplicate(); sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var solids := []
	for o in sorted:
		var c: float = o[0]; var w: float = o[1]; var sh: float = o[2]; var kind: String = o[3]
		seg.call(x, c - w / 2, y0, y0 + h); solids.append([x, c - w / 2]); x = c + w / 2
		var base: float = o[4] if o.size() > 4 else 0.0
		if base > 0: seg.call(c - w / 2, x, y0, y0 + base); solids.append([c - w / 2, x])
		var p := a + d * c
		if kind in ["arch", "big", "slit"]:
			_arch_fill(Vector3(p.x, y0 + base, p.y), yaw, w, sh, h - base)
			col_box(Vector3(p.x, y0 + base + sh + w * .28 + (h - base - sh) / 2, p.y), Vector3(w, h - base - sh, TH), Vector3(0, yaw, 0))
			var pn: String = {"arch": "door_arch", "big": "big_arch", "slit": "slit"}[kind]
			prop(pn, Vector3(p.x, y0 + base, p.y), rad_to_deg(yaw))
			if kind == "slit":
				var gl := box("dark", Vector3(p.x, y0 + base + 1.25, p.y) - Vector3(nrm0.x, 0, nrm0.y) * .3, Vector3(w + .1, 2.7, .05), false, Vector3(0, yaw, 0)); gl.material_override = Fx.glow(Color(.80, .92, 1.0), 1.0)
			if kind == "slit": col_box(Vector3(p.x, y0 + base + h / 2, p.y), Vector3(w, h, .2), Vector3(0, yaw, 0))
		else: seg.call(c - w / 2, x, y0 + sh, y0 + h)
	seg.call(x, L, y0, y0 + h); solids.append([x, L])
	if not dress: return
	var nrm := Vector2(-d.y, d.x); if nrm.dot(centre - (a + b) / 2) < 0: nrm = -nrm       # trim always faces the room it belongs to
	for s in solids:
		if s[1] - s[0] < .3: continue
		var m: Vector2 = a + d * (s[0] + s[1]) / 2 + nrm * (TH / 2 + .07)
		box("stone_world", Vector3(m.x, y0 + .28, m.y), Vector3(s[1] - s[0], .56, .2), false, Vector3(0, yaw, 0), .05)
		if s[1] - s[0] > 1.0: var pm: Vector2 = a + d * (s[0] + s[1]) / 2 + nrm * (TH / 2 + .015); box("dado", Vector3(pm.x, y0 + .86, pm.y), Vector3(s[1] - s[0], .62, .05), false, Vector3(0, yaw, 0)); box("trim", Vector3(pm.x, y0 + 1.19, pm.y), Vector3(s[1] - s[0], .05, .09), false, Vector3(0, yaw, 0)); box("trim", Vector3(m.x, y0 + h - .44, m.y), Vector3(s[1] - s[0], .05, .20), false, Vector3(0, yaw, 0))
		box("stone_world", Vector3(m.x, y0 + h - .2, m.y), Vector3(s[1] - s[0], .4, .26), false, Vector3(0, yaw, 0), .07)

func _arch_fill(p: Vector3, yaw: float, w: float, spring: float, h: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 14; var R := w / 2
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		for v in [a, b, c, a, c, d]: st.set_normal(n); st.add_vertex(v)
	for i in N:
		var x0 := -R + w * i / N; var x1 := -R + w * (i + 1) / N; var y0 := spring + sqrt(maxf(0, R * R - x0 * x0)); var y1 := spring + sqrt(maxf(0, R * R - x1 * x1)); var z := TH / 2
		quad.call(Vector3(x0, h, z), Vector3(x1, h, z), Vector3(x1, y1, z), Vector3(x0, y0, z), Vector3(0, 0, 1))
		quad.call(Vector3(x1, h, -z), Vector3(x0, h, -z), Vector3(x0, y0, -z), Vector3(x1, y1, -z), Vector3(0, 0, -1))
		quad.call(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, y1, -z), Vector3(x0, y0, -z), Vector3(-(x0 + x1) / 2, spring - (y0 + y1) / 2, 0).normalized())
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Kit.mat("wall"); mi.position = p; mi.rotation.y = yaw; room.add_child(mi)

## Barrel vault running along z.
func vault(x0: float, x1: float, z0: float, z1: float, spring: float, rise: float, ribs := 5.0, rib := "") -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 22; var R := (x1 - x0) / 2; var cx := (x0 + x1) / 2; var M := maxi(1, int((z1 - z0) / 6))
	for j in M:
		var za := lerpf(z0, z1, float(j) / M); var zb := lerpf(z0, z1, float(j + 1) / M)
		for i in N:
			var a0 := PI * i / N; var a1 := PI * (i + 1) / N
			var p0 := Vector3(cx + cos(a0) * R, spring + sin(a0) * rise, 0); var p1 := Vector3(cx + cos(a1) * R, spring + sin(a1) * rise, 0)
			var n0 := Vector3(-cos(a0) / R, -sin(a0) / rise, 0).normalized(); var n1 := Vector3(-cos(a1) / R, -sin(a1) / rise, 0).normalized()
			var q := [[p0, za, n0], [p1, za, n1], [p1, zb, n1], [p0, za, n0], [p1, zb, n1], [p0, zb, n0]]
			for v in q: st.set_normal(v[2]); st.add_vertex(Vector3(v[0].x, v[0].y, v[1]))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Kit.variant("vault", "ds", func(m: StandardMaterial3D) -> void: m.cull_mode = BaseMaterial3D.CULL_DISABLED); room.add_child(mi)
	var cs := CollisionShape3D.new(); var sh := mi.mesh.create_trimesh_shape(); (sh as ConcavePolygonShape3D).backface_collision = true; cs.shape = sh; body.add_child(cs)
	if rib != "":
		var z := z0 + ribs / 2
		while z < z1: room.add_child(Kit.prop(rib, Vector3(cx, spring, z), 0, Vector3(1, 1, 1))); z += ribs
	# tympanum walls close the ends
	for z in [z0, z1]: _tymp(cx, spring, R, rise, z)

func _tymp(cx: float, y: float, R: float, rise: float, z: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 20
	for i in N:
		var a0 := PI * i / N; var a1 := PI * (i + 1) / N
		for v in [Vector3(cx, y, z), Vector3(cx + cos(a0) * R, y + sin(a0) * rise, z), Vector3(cx + cos(a1) * R, y + sin(a1) * rise, z)]: st.set_normal(Vector3(0, 0, 1)); st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = Kit.variant("wall", "ds", func(m: StandardMaterial3D) -> void: m.cull_mode = BaseMaterial3D.CULL_DISABLED); room.add_child(mi)

func ramp(x0: float, x1: float, za: float, ya: float, zb: float, yb: float, steps := 0) -> void:
	var n := steps if steps > 0 else int(round(absf(yb - ya) / .18)); var dz := (zb - za) / n; var lo := minf(ya, yb)
	for i in n:
		var y := lerpf(ya, yb, float(i + 1) / n); box("stone_world", Vector3((x0 + x1) / 2, (lo - .3 + y) / 2, za + dz * (i + .5)), Vector3(x1 - x0, y - lo + .3, absf(dz) + .04), false, Vector3.ZERO, .03)
	var L := Vector2(zb - za, yb - ya).length(); var ang := atan2(yb - ya, zb - za)
	col_box(Vector3((x0 + x1) / 2, (ya + yb) / 2 - .25 / cos(ang) + .06, (za + zb) / 2), Vector3(x1 - x0, .5, L + .3), Vector3(-ang, 0, 0))

## Flat metal inlay set into the floor.
func arc_band(c: Vector3, r0: float, r1: float, a0: float, a1: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	for i in n:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n)); var b := deg_to_rad(lerpf(a0, a1, float(i + 1) / n))
		var q := [Vector3(sin(a) * r0, 0, cos(a) * r0), Vector3(sin(a) * r1, 0, cos(a) * r1), Vector3(sin(b) * r1, 0, cos(b) * r1), Vector3(sin(b) * r0, 0, cos(b) * r0)]
		for k in [0, 2, 1, 0, 3, 2]: st.set_normal(Vector3.UP); st.add_vertex(q[k])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Kit.variant("gold", "inlay", func(x: StandardMaterial3D) -> void: x.cull_mode = BaseMaterial3D.CULL_DISABLED); m.position = c; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(m)

## A blue carpet with a gold edge down the middle of a room: the way on, without a sign.
func runner(x: float, z0: float, z1: float, w: float) -> void:
	var L := absf(z1 - z0); var c := Vector3(x, .008, (z0 + z1) / 2)
	for q in [["carpet", Vector3(w, .016, L), 0.0], ["trim", Vector3(.10, .022, L), -w / 2 + .10], ["trim", Vector3(.10, .022, L), w / 2 - .10]]:
		var m := box(q[0], c + Vector3(q[2], 0, 0), q[1], false); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## A crystal in a gold cage. Steady, cool light.
func lamp(p: Vector3, shadow := false, e := 1.5) -> void:
	var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .02; cm.bottom_radius = .10; cm.height = .26; cm.radial_segments = 6; cm.rings = 0; c.mesh = cm; c.material_override = Kit.mat("crystal"); c.position = p + Vector3(0, .13, 0); room.add_child(c)
	var d := MeshInstance3D.new(); var dm := CylinderMesh.new(); dm.top_radius = .10; dm.bottom_radius = .02; dm.height = .16; dm.radial_segments = 6; dm.rings = 0; d.mesh = dm; d.material_override = c.material_override; d.position = p + Vector3(0, -.08, 0); room.add_child(d)
	for y in [-.18, .28]: box("trim", p + Vector3(0, y, 0), Vector3(.24, .045, .24), false)
	light(p + Vector3(-signf(p.x) * .25, .05, 0) if p.x != 0 else p, Color(.62, .86, 1.0), e, 6.5, shadow, false)
## A tall arched window full of sky. `p` is the middle of the sill, on the wall face; `yaw` points into the room.
static var _wm: StandardMaterial3D
## What hour it is outside: the sky in the windows, and the colour and strength of the light that falls through them.
var sky: Array = [Color(.93, .97, 1.0), Color(.36, .66, .98)]
var sun := Color(1, .95, .84)
var sun_e := 1.0
func window(p: Vector3, yaw: float, w := 1.5, h := 2.6, glow := 1.1) -> void:
	if _wm == null: _wm = StandardMaterial3D.new(); _wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _wm.vertex_color_use_as_albedo = true; _wm.cull_mode = BaseMaterial3D.CULL_DISABLED; _wm.disable_fog = true
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R := w / 2; var pts: Array = [Vector3(-R, 0, 0), Vector3(R, 0, 0)]
	for i in 13: pts.append(Vector3(cos(PI * i / 12) * R, h - R + sin(PI * i / 12) * R, 0))
	var col := func(y: float) -> Color: return sky[0].lerp(sky[1], smoothstep(0, h, y))
	for i in range(1, pts.size() - 1): for v: Vector3 in [pts[0], pts[i], pts[i + 1]]: st.set_color(col.call(v.y)); st.add_vertex(v)
	var n := Node3D.new(); n.position = p; n.rotation_degrees.y = yaw; room.add_child(n); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _wm; m.position.z = .03; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
	var bars: Array = [[Vector3(0, h / 2, .06), Vector3(.05, h, .05), 0.0], [Vector3(0, h * .34, .06), Vector3(w, .05, .05), 0.0], [Vector3(0, h * .66, .06), Vector3(w, .05, .05), 0.0], [Vector3(-R - .06, (h - R) / 2, .06), Vector3(.14, h - R, .16), 0.0], [Vector3(R + .06, (h - R) / 2, .06), Vector3(.14, h - R, .16), 0.0], [Vector3(0, -.08, .10), Vector3(w + .42, .16, .30), 0.0]]
	for i in 8: var a := PI * (i + .5) / 8; bars.append([Vector3(cos(a) * (R + .06), h - R + sin(a) * (R + .06), .06), Vector3(.14, (R + .13) * PI / 8 + .02, .16), a])
	for i in bars.size(): var b := MeshInstance3D.new(); b.mesh = _box_mesh(bars[i][1]); b.position = bars[i][0]; b.rotation.z = bars[i][2]; b.material_override = Kit.mat("trim" if i < 3 else "stone"); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	if glow > 0: light(p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, h * .5, 1.5), Color(.92, .96, 1), glow, 8.0, false, false)
## A System window standing in the world.
func panel(p: Vector3, yaw: float, t: String, s: Vector2) -> Node3D:
	var n := Node3D.new(); n.position = p; n.rotation_degrees.y = yaw; room.add_child(n); var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = s; q.mesh = qm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.05, .048, .045, .84); m.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(q)
	for e in [[Vector3(0, s.y / 2, 0), Vector3(s.x, .018, .012)], [Vector3(0, -s.y / 2, 0), Vector3(s.x, .018, .012)], [Vector3(-s.x / 2, 0, 0), Vector3(.018, s.y, .012)], [Vector3(s.x / 2, 0, 0), Vector3(.018, s.y, .012)]]:
		var b := MeshInstance3D.new(); b.mesh = _box_mesh(e[1]); b.position = e[0]; b.material_override = Fx.glow(Color(1, .76, .22), 1.0); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
	var l := Label3D.new(); l.text = t; l.font = preload("res://assets/fonts/sys.ttf"); l.font_size = 64; l.pixel_size = s.x / 1000.0; l.modulate = Color(1, .86, .42); l.outline_size = 0; l.width = 960; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position.z = .02; l.line_spacing = 4; l.double_sided = false; n.add_child(l); return n

# ---------------------------------------------------------------- lights
func light(p: Vector3, c: Color, e: float, r: float, shadow := false, flick := true) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.0; l.shadow_enabled = shadow and int(Settings.v.quality) > 0; l.shadow_bias = .06; l.shadow_normal_bias = 1.6; l.light_size = .0
	l.distance_fade_enabled = true; l.distance_fade_begin = 34; l.distance_fade_length = 8; l.distance_fade_shadow = 20; room.add_child(l)
	if flick: flames.append([l, e, randf() * 10])
	return l

func torch(p: Vector3, yaw: float, shadow := false, e := 2.6) -> void:
	prop("torch", p, yaw); var f := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw))) * .02 + Vector3(0, .30, 0)
	fire(p + f, .16); light(p + f + Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw))) * .35 + Vector3(0, .2, 0), flame, e * .62, 9.5, shadow)
	Sfx.loop3d("fire_loop", room.get_child(-1), -16, 9)

func brazier(p: Vector3, shadow := false, e := 3.4) -> void:
	prop("brazier", p, 0, Vector3.ONE, Vector3(.9, 1.1, .9)); fire(p + Vector3(0, 1.08, 0), .34); light(p + Vector3(0, 1.75, 0), flame, e * .62, 12.0, shadow); Sfx.loop3d("fire_loop", room.get_child(-1), -11, 12)

func fire(p: Vector3, s: float) -> void:
	var q := CPUParticles3D.new(); q.amount = 16 if s < .2 else 26; q.lifetime = .62; q.mesh = Fx._quad(Color(1, .42, .10, .75), s * 1.5); q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; q.emission_sphere_radius = s * .5; q.direction = Vector3.UP; q.spread = 10; q.gravity = Vector3(0, 1.6, 0); q.initial_velocity_min = s * 2; q.initial_velocity_max = s * 5.0
	var c := Curve.new(); c.add_point(Vector2(0, .7)); c.add_point(Vector2(.25, 1)); c.add_point(Vector2(1, .05)); q.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color(1, .85, .55)); g.set_color(1, Color(.8, .15, .02, 0)); g.add_point(.4, Color(1, .5, .2)); 
	if witch: g = Gradient.new(); g.set_color(0, flame.lightened(.55)); g.set_color(1, Color(flame.darkened(.5), 0)); g.add_point(.4, flame); q.mesh = Fx._quad(Color(flame, .75), s * 1.5)
	q.color_ramp = g; q.position = p; q.visibility_range_end = 40; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(q)

## Cool daylight falling from a high opening, with a visible shaft.
func shaft(from: Vector3, to: Vector3, col := Color(.62, .74, 1.0), e := 7.0, ang := 16.0) -> void:
	col = col.lerp(sun, .75); e *= .42 * sun_e
	var s := SpotLight3D.new(); s.light_color = col; s.light_energy = e; s.spot_range = from.distance_to(to) + 5; s.spot_angle = ang; s.spot_attenuation = .7; s.light_volumetric_fog_energy = .45; s.spot_angle_attenuation = 1.8; s.shadow_enabled = int(Settings.v.quality) > 0; s.shadow_bias = .04; s.position = from; s.distance_fade_enabled = true; s.distance_fade_begin = 40; s.distance_fade_shadow = 28; room.add_child(s); s.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < .95 else Vector3.RIGHT)
	var L := from.distance_to(to); var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .35; c.bottom_radius = tan(deg_to_rad(ang * .8)) * L; c.height = L; c.radial_segments = 24; c.cap_top = false; c.cap_bottom = false; m.mesh = c
	var sm := ShaderMaterial.new(); sm.shader = preload("res://assets/shaft.gdshader"); sm.set_shader_parameter("tint", col); m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(m)
	m.position = (from + to) / 2; var d := (from - to).normalized(); m.basis = Basis(Quaternion(Vector3.UP, d))
	light(to + Vector3(0, .9, 0), col, e * .13, 6.5, false, false)
	var q := CPUParticles3D.new(); q.amount = 22; q.lifetime = 9.0; q.preprocess = 9.0; q.mesh = Fx._quad(Color(col.lightened(.4), .55), .022, false); q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = Vector3(1.0, L * .42, 1.0); q.gravity = Vector3(0, -.015, 0); q.initial_velocity_min = .02; q.initial_velocity_max = .10; q.spread = 180.0
	var cv := Curve.new(); cv.add_point(Vector2(0, 0)); cv.add_point(Vector2(.3, 1)); cv.add_point(Vector2(.7, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv; q.visibility_range_end = 26; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q)

func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for f in flames:
		var n: float = .10 * sin(t * 7.3 + f[2]) * sin(t * 2.9 + f[2] * 2.1) + .05 * sin(t * 19.0 + f[2] * 3.0) + .05 * sin(t * 3.1 + f[2] * 7.0)
		f[0].light_energy = f[1] * (1.0 + n) * surge

func sign_text(t: String, p: Vector3, yaw: float, size := 40, col := Color(.75, .69, .56), w := 900.0) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = preload("res://assets/fonts/display.ttf"); l.font_size = size; l.pixel_size = .004; l.modulate = col; l.outline_size = 0; l.width = w; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position = p; l.rotation_degrees.y = yaw; l.shaded = true; l.double_sided = false; room.add_child(l); return l
