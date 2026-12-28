class_name SliceKit
extends RefCounted
## The realistic building set. Pieces are modelled in metres straight into one mesh per building, one surface for each material.
## A folder of scanned materials with the same names (<set>_diff, _nor_gl, _arm) can replace assets/slice/textures without touching this file.

const TEX := "res://assets/slice/textures/%s_%s.webp"
## name: [texture set, repeats per metre, tint, bump, hide-the-repeat]
const DEFS := {
	"plaster_white": ["plaster_white", .40, Color(1, 1, 1), .8, .6], "plaster_ochre": ["plaster_ochre", .40, Color(1, 1, 1), .8, .6], "plaster_rose": ["plaster_rose", .40, Color(1, 1, 1), .8, .6],
	"plaster_sage": ["plaster_white", .40, Color(.80, .86, .72), .8, .6], "plaster_sky": ["plaster_white", .40, Color(.78, .86, .92), .8, .6], "plaster_in": ["plaster_ochre", .40, Color(.80, .74, .66), .6, .4],
	"ashlar": ["ashlar", .417, Color(1, 1, 1), 1.0, .5], "ashlar_big": ["ashlar", .16, Color(1.06, 1.03, .98), 1.2, .6], "rubble": ["rubble", .417, Color(1, 1, 1), 1.1, .5], "trim": ["slab", .333, Color(1.10, 1.07, 1.0), .5, .4],
	"paving": ["paving", .333, Color(1, 1, 1), 1.0, .55], "slab": ["slab", .333, Color(.98, .96, .92), .9, .5], "roof_red": ["roof_tile", .5, Color(1, 1, 1), 1.2, .5], "roof_slate": ["roof_tile", .5, Color(.52, .70, .92), 1.2, .5], "roof_green": ["roof_tile", .5, Color(.52, .86, .74), 1.2, .5], "roof_plum": ["roof_tile", .5, Color(.74, .62, .92), 1.2, .5],
	"timber": ["timber", .833, Color(1, 1, 1), 1.0, .3], "planks": ["planks", .625, Color(1, 1, 1), 1.0, .3], "door": ["door", .714, Color(1, 1, 1), 1.0, 0.0], "door_green": ["door", .714, Color(.75, 1.35, .95), 1.0, 0.0], "door_blue": ["door", .714, Color(.62, 1.05, 1.75), 1.0, 0.0],
	"iron": ["iron", 1.5, Color(.62, .62, .64), 1.0, 0.0], "brass": ["brass", 2.0, Color(1, 1, 1), 1.0, 0.0], "sack": ["sack", 5.0, Color(1, 1, 1), 1.0, 0.0],
	"cloth_blue": ["cloth", 4.0, Color(.12, .24, .60), .8, 0.0], "cloth_red": ["cloth", 4.0, Color(.68, .13, .10), .8, 0.0], "cloth_cream": ["cloth", 4.0, Color(1.0, .95, .82), .8, 0.0], "cloth_gold": ["cloth", 4.0, Color(.95, .66, .16), .8, 0.0], "cloth_green": ["cloth", 4.0, Color(.18, .44, .28), .8, 0.0],
}
static var _mats := {}; static var _grain: Texture2D
static func mat(n: String) -> Material:
	if _mats.has(n): return _mats[n]
	var out: Material
	if n in ["glass", "dark", "glow", "lampglass"]:
		var s := StandardMaterial3D.new()
		match n:
			"glass": s.albedo_color = Color(.10, .13, .16); s.metallic = .0; s.metallic_specular = 1.0; s.roughness = .06; s.normal_enabled = true; s.normal_texture = load(TEX % ["plaster_white", "nor_gl"]); s.normal_scale = .10; s.uv1_scale = Vector3.ONE * .5
			"dark": s.albedo_color = Color(.035, .028, .022); s.roughness = 1.0
			"glow": s.albedo_color = Color(.9, .6, .3); s.emission_enabled = true; s.emission = Color(1, .58, .24); s.emission_energy_multiplier = 1.6
			"lampglass": s.albedo_color = Color(.95, .90, .78, .55); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = .1
		out = s
	elif n in ["leaves", "flowers", "leaves_dark"]:
		var f := ShaderMaterial.new(); f.shader = load("res://assets/slice/foliage.gdshader"); f.set_shader_parameter("diff", load("res://assets/slice/textures/%s_diff.png" % n.trim_suffix("_dark"))); f.set_shader_parameter("tint", Color(1.0, 1.1, .95) if n == "leaves_dark" else Color(1.45, 1.5, 1.3)); f.set_shader_parameter("sway", .05 if n != "flowers" else .012); out = f
	else:
		var d: Array = DEFS[n]; var m := ShaderMaterial.new(); m.shader = load("res://assets/slice/surface.gdshader")
		if _grain == null: var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.generate_mipmaps = true; var fn := FastNoiseLite.new(); fn.frequency = .012; fn.fractal_octaves = 5; nt.noise = fn; _grain = nt
		for q in [["diff", "diff"], ["nor", "nor_gl"], ["arm", "arm"]]: m.set_shader_parameter(q[0], load(TEX % [d[0], q[1]]))
		m.set_shader_parameter("grain", _grain); m.set_shader_parameter("scale", d[1]); m.set_shader_parameter("tint", d[2]); m.set_shader_parameter("bump", d[3]); m.set_shader_parameter("blend", d[4]); m.set_shader_parameter("damp", 1.0 if n == "paving" else 0.0); out = m
	_mats[n] = out; return out

var _st := {}                       ## material: SurfaceTool
var xf := Transform3D()             ## everything added goes through this
func st(m: String) -> SurfaceTool:
	if not _st.has(m): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); _st[m] = s
	return _st[m]
var clean := func(p: Vector3) -> float: return smoothstep(-.05, .95, p.y)     ## splash and dust near the ground
func vert(s: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, ao := 1.0, cl := -1.0, sw := 0.0) -> void:
	var q := xf * p; s.set_color(Color(ao, clean.call(q) if cl < 0 else cl, sw)); s.set_uv(uv); s.set_normal((xf.basis * n).normalized()); s.add_vertex(q)
## Four corners in order round the face. uv in metres, laid along the face unless given.
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ao := [1.0, 1.0, 1.0, 1.0], n := Vector3.ZERO, uvs := []) -> void:
	var s := st(m); if n == Vector3.ZERO: n = (d - a).cross(b - a).normalized()
	if uvs.is_empty(): uvs = [face_uv(a, n), face_uv(b, n), face_uv(c, n), face_uv(d, n)]
	var f := (b - a).cross(c - a).dot(n) < 0.0; var p := [a, b, c, d]
	for i: int in ([0, 1, 2, 0, 2, 3] if f else [0, 2, 1, 0, 3, 2]): vert(s, p[i], n, uvs[i], ao[i])
static func face_uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y > a.x and a.y > a.z: return Vector2(p.x, p.z)
	if a.x > a.z: return Vector2(-p.z * signf(n.x), -p.y)
	return Vector2(p.x * signf(n.z), -p.y)
## A block with softened edges, so every corner catches the light. grain: which way the wood runs (0 x, 1 y, 2 z, -1 plain).
func box(m: String, c: Vector3, s: Vector3, bev := .012, grain := -1, rot := Basis(), ao := 1.0) -> void:
	var h := s / 2; bev = minf(bev, minf(h.x, minf(h.y, h.z)) * .45); var t := st(m); var off := Vector2(fposmod(c.x * 3.7 + c.y * 1.3, 5.0), fposmod(c.z * 2.9 + c.y * 2.1, 5.0)) if grain >= 0 else Vector2.ZERO
	var V := func(sx: float, sy: float, sz: float, k: int) -> Vector3: # corner pulled in on every axis but k
		return Vector3(sx * (h.x - (0.0 if k == 0 else bev)), sy * (h.y - (0.0 if k == 1 else bev)), sz * (h.z - (0.0 if k == 2 else bev)))
	var U := func(p: Vector3, n: Vector3) -> Vector2:
		if grain < 0: return face_uv(p + c, n)
		var a := n.abs(); var k := 0 if a.x > a.y and a.x > a.z else (1 if a.y > a.z else 2); var o := [0, 1, 2]; o.erase(k); if o[0] == grain: o.reverse()
		return Vector2(p[o[0]], p[o[1]]) + off if o[1] == grain else Vector2(p[o[0]], p[o[1]]) + off
	var emit := func(ps: Array, n: Vector3) -> void:
		n = n.normalized(); var f: bool = (ps[1] - ps[0]).cross(ps[2] - ps[0]).dot(n) < 0.0
		for i in range(1, ps.size() - 1): for q: int in ([0, i, i + 1] if f else [0, i + 1, i]): vert(t, c + rot * ps[q], rot * n, U.call(ps[q], n), ao)
	for k in 3:
		var u := (k + 1) % 3; var w := (k + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[k] = sg; var ps := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: var g := Vector3.ZERO; g[k] = sg; g[u] = q[0]; g[w] = q[1]; ps.append(V.call(g.x, g.y, g.z, k))
			emit.call(ps, n)
			for sg2: float in [-1.0, 1.0]: # the bevel between this face and the next axis
				var n2 := Vector3.ZERO; n2[k] = sg; n2[u] = sg2; var e := []
				for q in [[-1, k], [1, k], [1, u], [-1, u]]: var g := Vector3.ZERO; g[k] = sg; g[u] = sg2; g[w] = q[0]; e.append(V.call(g.x, g.y, g.z, q[1]))
				emit.call(e, n2)
	for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: emit.call([V.call(x, y, z, 0), V.call(x, y, z, 1), V.call(x, y, z, 2)], Vector3(x, y, z))
## A turned shape: prof is [radius, height] from the bottom up.
func lathe(m: String, c: Vector3, prof: Array, seg := 20, rot := Basis(), wood := false, ao := 1.0) -> void:
	var t := st(m); var L := 0.0
	for i in prof.size() - 1:
		var a: Vector2 = Vector2(prof[i][0], prof[i][1]); var b: Vector2 = Vector2(prof[i + 1][0], prof[i + 1][1]); var d := b - a; if d.length() < .0001: continue
		var nn := Vector2(d.y, -d.x).normalized(); var L2 := L + d.length(); var R := maxf(a.x, b.x)
		for k in seg:
			var p0 := TAU * k / seg; var p1 := TAU * (k + 1) / seg; var q := [[a, p0, L], [a, p1, L], [b, p1, L2], [b, p0, L2]]
			for j: int in [0, 1, 2, 0, 2, 3]: var o: Array = q[j]; var ca := cos(o[1]); var sa := sin(o[1]); vert(t, c + rot * Vector3(o[0].x * ca, o[0].y, o[0].x * sa), rot * Vector3(nn.x * ca, nn.y, nn.x * sa), Vector2(o[1] * R, o[2] if wood else -o[2]), ao)
		L = L2
func tube(m: String, pts: PackedVector3Array, r: float, seg := 7) -> void:
	var t := st(m); var L := 0.0
	for i in pts.size() - 1:
		var d := (pts[i + 1] - pts[i]); var u := d.cross(Vector3.UP if absf(d.normalized().y) < .9 else Vector3.RIGHT).normalized(); var w := d.normalized().cross(u); var L2 := L + d.length()
		for k in seg:
			var a := TAU * k / seg; var b := TAU * (k + 1) / seg; var na := u * cos(a) + w * sin(a); var nb := u * cos(b) + w * sin(b)
			for q in [[pts[i] + na * r, na, a, L], [pts[i + 1] + nb * r, nb, b, L2], [pts[i] + nb * r, nb, b, L], [pts[i] + na * r, na, a, L], [pts[i + 1] + na * r, na, a, L2], [pts[i + 1] + nb * r, nb, b, L2]]: vert(t, q[0], q[1], Vector2(q[2] * r, q[3]))
		L = L2
func done(far := 0.0, shadow := true) -> MeshInstance3D:
	var im := ImporterMesh.new()
	for m in _st: var s: SurfaceTool = _st[m]; s.index(); s.generate_tangents(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, s.commit_to_arrays(), [], {}, mat(m), m)
	im.generate_lods(40.0, 0.0, []); var mi := MeshInstance3D.new(); mi.mesh = im.get_mesh(); mi.visibility_range_end = far
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_st = {}; return mi

# ================================================================ pieces. Each stands on the wall plane z = 0, facing +z
## A flat stretch of wall with rectangular holes, each [x0, y0, x1, y1]. Shade gathers under the eaves and at the foot.
func wall(m: String, x0: float, y0: float, x1: float, y1: float, z: float, holes: Array, thick := .30, eave := true) -> void:
	holes = holes.map(func(h: Array) -> Array: return [maxf(h[0], x0), maxf(h[1], y0), minf(h[2], x1), minf(h[3], y1)])
	var xs := [x0, x1]; var ys := [y0, y1]
	for h in holes: xs.append_array([h[0], h[2]]); ys.append_array([h[1], h[3]])
	if eave: ys.append(maxf(y0 + .1, y1 - .55))
	xs.sort(); ys.sort()
	for i in xs.size() - 1: for j in ys.size() - 1:
		var a := Vector2(xs[i], ys[j]); var b := Vector2(xs[i + 1], ys[j + 1]); if b.x - a.x < .002 or b.y - a.y < .002: continue
		var mid := (a + b) / 2; if holes.any(func(h: Array) -> bool: return mid.x > h[0] and mid.x < h[2] and mid.y > h[1] and mid.y < h[3]): continue
		var k := func(y: float) -> float: return .55 if eave and y > y1 - .01 else 1.0
		quad(m, Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), Vector3(b.x, b.y, z), Vector3(a.x, b.y, z), [k.call(a.y), k.call(a.y), k.call(b.y), k.call(b.y)], Vector3.BACK)
	for h in holes: # the depth of the wall shows in every opening
		var p := [Vector3(h[0], h[1], z), Vector3(h[2], h[1], z), Vector3(h[2], h[3], z), Vector3(h[0], h[3], z)]
		for i in 4: var q: Vector3 = p[i]; var r: Vector3 = p[(i + 1) % 4]; var n := Vector3(0, 0, 1).cross(r - q).normalized(); quad(m, q, r, r - Vector3(0, 0, thick), q - Vector3(0, 0, thick), [1.0, 1.0, .5, .5], n)
## A casement of small panes with shutters, sill and lintel.
func window(cx: float, y0: float, w: float, h: float, z: float, frame := "timber", shutters := "", flowers := false, r: RandomNumberGenerator = null) -> void:
	var c := Vector3(cx, y0 + h / 2, z - .17); quad("glass", c + Vector3(-w / 2, -h / 2, -.02), c + Vector3(w / 2, -h / 2, -.02), c + Vector3(w / 2, h / 2, -.02), c + Vector3(-w / 2, h / 2, -.02), [1, 1, 1, 1], Vector3.BACK)
	for s: float in [-1.0, 1.0]: box(frame, c + Vector3(s * (w / 2 - .035), 0, .02), Vector3(.07, h, .10), .008, 1); box(frame, c + Vector3(0, s * (h / 2 - .035), .02), Vector3(w - .14, .07, .10), .008, 0)
	box(frame, c + Vector3(0, 0, .02), Vector3(.06, h - .14, .08), .008, 1); var rows := maxi(2, roundi(h / .38))
	for i in range(1, rows): box(frame, c + Vector3(0, -h / 2 + h * i / rows, .01), Vector3(w - .14, .026, .035), .004, 0)
	for s: float in [-1.0, 1.0]: box(frame, c + Vector3(s * w * .25, 0, .01), Vector3(.026, h - .14, .035), .004, 1)
	box("trim", Vector3(cx, y0 - .06, z + .03), Vector3(w + .30, .12, .30), .015); box(frame, Vector3(cx, y0 + h + .09, z + .025), Vector3(w + .34, .18, .11), .015, 0)
	if shutters != "":
		for s: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, -s * (.16 if r == null else r.randf_range(.05, .30))); var o := Vector3(cx + s * (w / 2 + .02), y0 + h / 2, z + .035); box(shutters, o + b * Vector3(s * w * .25, 0, .02), Vector3(w * .5, h, .045), .008, 1, b)
			for k: float in [-.32, .32]: box(shutters, o + b * Vector3(s * w * .25, h * k, .052), Vector3(w * .44, .09, .03), .008, 0, b); box("iron", o + b * Vector3(s * .09, h * k, .070), Vector3(.18, .03, .008), .003, -1, b)
	if flowers:
		box("planks", Vector3(cx, y0 - .03, z + .27), Vector3(w * .96, .20, .22), .012, 0); box("dark", Vector3(cx, y0 + .065, z + .27), Vector3(w * .9, .02, .17), .002); for s: float in [-1.0, 1.0]: box("iron", Vector3(cx + s * w * .36, y0 - .16, z + .20), Vector3(.03, .03, .34), .004)
		bush("flowers", Vector3(cx, y0 + .10, z + .30), Vector3(w * .50, .17, .15), 13, .34, r if r else RandomNumberGenerator.new())
## Crossed leaf cards with normals rounded outward, so a clump shades like one soft shape.
func bush(m: String, c: Vector3, rad: Vector3, n: int, size: float, r: RandomNumberGenerator, sway := .25) -> void:
	var t := st(m)
	for i in n:
		var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(); var p := c + d * rad * pow(r.randf(), .4); var b := Basis(Quaternion(Vector3.UP, (d + Vector3(0, .5, 0)).normalized())) * Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-.8, .8)); var s := size * r.randf_range(.75, 1.2); var ao := clampf(.42 + .58 * ((p - c) / rad).length() * (.70 + .30 * d.y), .25, 1.0)
		for q: int in [0, 1, 2, 0, 2, 3]: var u := Vector2([0, 1, 1, 0][q], [1, 1, 0, 0][q]); var v := b * Vector3((u.x - .5) * s, (1.0 - u.y - .35) * s, 0); vert(t, p + v, (d * .8 + v.normalized() * .5 + Vector3(0, .3, 0)).normalized(), u, ao, 1.0, sway)
## A plank door on iron straps, set back in a stone or timber frame, under a small step.
func door(cx: float, w: float, h: float, z: float, m := "door", ajar := 0.0, frame := "timber") -> void:
	for s: float in [-1.0, 1.0]: box(frame, Vector3(cx + s * (w / 2 + .10), h / 2 + .05, z + .02), Vector3(.22, h + .10, .24), .02, 1)
	box(frame, Vector3(cx, h + .14, z + .03), Vector3(w + .62, .26, .28), .025, 0); box("trim", Vector3(cx, .06, z + .25), Vector3(w + .5, .13, .62), .02); quad("dark", Vector3(cx - w / 2, .1, z - .28), Vector3(cx + w / 2, .1, z - .28), Vector3(cx + w / 2, h, z - .28), Vector3(cx - w / 2, h, z - .28), [1, 1, 1, 1], Vector3.BACK)
	var b := Basis(Vector3.UP, ajar); var o := Vector3(cx - w / 2, .12, z - .13); box(m, o + b * Vector3(w / 2, (h - .12) / 2, 0), Vector3(w - .02, h - .14, .06), .008, 1, b)
	for y: float in [.42, h - .60]:
		box("iron", o + b * Vector3(w * .40, y, .036), Vector3(w * .78, .065, .012), .004, -1, b); for k in 4: lathe("iron", o + b * Vector3(.10 + k * w * .20, y, .040), [[0.0, .010], [.012, .006], [.015, 0.0]], 8, b * Basis(Vector3.RIGHT, PI / 2))
	var ring := PackedVector3Array(); for k in 13: ring.append(o + b * Vector3(w - .14 + sin(TAU * k / 12) * .055, 1.02 - cos(TAU * k / 12) * .055, .055))
	tube("iron", ring, .008); box("iron", o + b * Vector3(w - .14, 1.08, .036), Vector3(.07, .10, .012), .004, -1, b)
## The wide shop window: a deep sill, stout mullions, and a dim room with something warm in it.
func shopfront(x0: float, x1: float, y0: float, y1: float, z: float, r: RandomNumberGenerator, goods: Callable) -> void:
	var w := x1 - x0; var cx := (x0 + x1) / 2; var n := maxi(3, roundi(w / .62)); box("timber", Vector3(cx, y0 - .07, z + .06), Vector3(w + .36, .16, .52), .02, 0); box("timber", Vector3(cx, y1 + .12, z + .04), Vector3(w + .50, .26, .30), .025, 0)
	for i in n + 1: box("timber", Vector3(lerpf(x0, x1, float(i) / n), (y0 + y1) / 2, z - .10), Vector3(.085 if i in [0, n] else .06, y1 - y0, .11), .010, 1)
	box("timber", Vector3(cx, lerpf(y0, y1, .70), z - .10), Vector3(w, .055, .10), .008, 0)
	for i in n: if (i + int(x0)) % 3 != 1: for k in range(1, 3): box("timber", Vector3(lerpf(x0, x1, (i + .5) / n), lerpf(y0, y1, .70) * k / 3.0 + y0 * (3 - k) / 3.0, z - .10), Vector3(w / n, .022, .03), .004, 0)
	var d := 1.7; for q in [[Vector3(x0, y0 - .2, z - .3), Vector3(x0, y0 - .2, z - d), Vector3.RIGHT], [Vector3(x1, y0 - .2, z - .3), Vector3(x1, y0 - .2, z - d), Vector3.LEFT], [Vector3(x0, y0 - .2, z - d), Vector3(x1, y0 - .2, z - d), Vector3.BACK]]: var up := Vector3(0, y1 - y0 + .3, 0); quad("plaster_in", q[0], q[1], q[1] + up, q[0] + up, [.5, .35, .30, .4], q[2])
	quad("planks", Vector3(x0, y0 - .02, z - .3), Vector3(x1, y0 - .02, z - .3), Vector3(x1, y0 - .02, z - d), Vector3(x0, y0 - .02, z - d), [.8, .8, .4, .4], Vector3.UP); quad("timber", Vector3(x0, y1 + .1, z - .3), Vector3(x1, y1 + .1, z - .3), Vector3(x1, y1 + .1, z - d), Vector3(x0, y1 + .1, z - d), [.4, .4, .2, .2], Vector3.DOWN)
	for y: float in [.55, 1.05]: box("planks", Vector3(cx, y0 + y, z - d + .16), Vector3(w * .92, .035, .26), .006, 0, Basis(), .5)
	goods.call(self, x0, x1, y0, z, d, r)
## Two slopes of tile with real overlapping courses at the edge, ridge to the side (along x), verge boards and rafters.
func roof(w: float, d: float, y: float, rise: float, m: String, over := .55, side := .38) -> void:
	var L := Vector2(d / 2 + over, rise * (d / 2 + over) / (d / 2)).length(); var X := w / 2 + side; var top := Vector3(0, y + rise, 0); var n := int(L / .34)
	for s: float in [-1.0, 1.0]:
		var dn := Vector3(0, -rise, s * d / 2).normalized(); var nn := Vector3(0, d / 2, s * rise).normalized()
		for i in n: # each course lifts a finger's width over the one below
			var a := top + dn * L * i / n + nn * .02; var b := top + dn * (L * (i + 1) / n + .012) + nn * .062; var va := L * i / n; var vb := L * (i + 1) / n; var ao := .62 if i == n - 1 else 1.0
			var u := func(x: float, v: float) -> Vector2: return Vector2(x * s, v)
			var N := (nn + dn * .10).normalized(); quad(m, a + Vector3(-X, 0, 0), a + Vector3(X, 0, 0), b + Vector3(X, 0, 0), b + Vector3(-X, 0, 0), [.92, .92, ao + .0, ao], N, [u.call(-X, va), u.call(X, va), u.call(X, vb), u.call(-X, vb)])
			quad(m, b + Vector3(-X, 0, 0), b + Vector3(X, 0, 0), b + Vector3(X, 0, 0) - nn * .045, b + Vector3(-X, 0, 0) - nn * .045, [.5, .5, .4, .4], dn)
		quad("planks", top + Vector3(-X, -.10, 0), top + Vector3(X, -.10, 0), top + dn * L + Vector3(X, 0, 0) - nn * .07, top + dn * L + Vector3(-X, 0, 0) - nn * .07, [.3, .3, .55, .55], -nn)
		var e := top + dn * (L - .06) - nn * .09; box("timber", e, Vector3(X * 2, .14, .05), .01, 0, Basis(Vector3.RIGHT, atan2(rise, d / 2) * s)); var gut := PackedVector3Array([e + dn * .10 + Vector3(-X, .01, 0), e + dn * .10 + Vector3(X, -.03, 0)]); tube("iron", gut, .052, 8)
		for k in int(w / .62): var x := -w / 2 + (k + .5) * w / int(w / .62); box("timber", top + dn * (L - .34) - nn * .16 + Vector3(x, 0, 0), Vector3(.09, .12, .72), .01, 2, Basis(Vector3.RIGHT, atan2(rise, d / 2) * s), .6)
		for q: float in [-1.0, 1.0]: var c := top + dn * L * .5 + Vector3(q * X, -.0, 0) - nn * .06; box("timber", c, Vector3(.06, .24, L), .012, 2, Basis(Vector3.RIGHT, atan2(rise, d / 2) * s))
	for i in int(X * 2 / .42) + 1: var x := -X + i * .42; if x + .40 < X + .1: var seg := PackedVector3Array([top + Vector3(x, .035, 0), top + Vector3(minf(x + .45, X), .055, 0)]); tube(m, seg, .105, 10)
	for q: float in [-1.0, 1.0]: # gable ends
		var a := Vector3(q * w / 2, y, d / 2); var b := Vector3(q * w / 2, y, -d / 2); var t := top + Vector3(q * w / 2, -.05, 0); var s2 := st("plaster_white"); var n3 := Vector3(q, 0, 0)
		for v in ([a, t, b] if q < 0 else [a, b, t]): vert(s2, v, n3, face_uv(v, n3), 1.0 if v.y < y + .1 else .6)
func chimney(p: Vector3, h: float) -> void:
	box("rubble", p + Vector3(0, h / 2, 0), Vector3(.82, h, .62), .02); box("trim", p + Vector3(0, h + .05, 0), Vector3(.98, .14, .78), .025); box("trim", p + Vector3(0, h * .30, 0), Vector3(.92, .08, .72), .02)
	for s: float in [-.2, .2]: lathe("roof_red", p + Vector3(s, h + .12, 0), [[.12, 0.0], [.095, .30], [.125, .33], [.125, .38], [.09, .38], [.085, .10]], 12)
## Squared timbers on the plaster: posts, rails and braces.
func frame(x0: float, x1: float, y0: float, y1: float, z: float, posts: Array, braces := true) -> void:
	var t := .06; for y: float in [y0 + .10, y1 - .10]: box("timber", Vector3((x0 + x1) / 2, y, z + t / 2), Vector3(x1 - x0 + .06, .21, t + .05), .014, 0)
	for x in posts: box("timber", Vector3(x, (y0 + y1) / 2, z + t / 2), Vector3(.17, y1 - y0 - .40, t + .035), .014, 1)
	if braces:
		for q in [[posts[0], posts[1]], [posts[-1], posts[-2]]]: var a := Vector3(q[0] + signf(q[1] - q[0]) * .06, y0 + .22, z + t / 2 - .006); var b := Vector3(lerpf(q[0], q[1], .86), lerpf(y0, y1, .62), z + t / 2 - .006); var d := b - a; box("timber", (a + b) / 2, Vector3(.13, d.length(), t), .012, 1, Basis(Vector3.BACK, -atan2(d.x, d.y)))
func awning(x0: float, x1: float, y: float, z: float, a: String, b: String) -> void:
	var n := int((x1 - x0) / .34)
	var P := func(x: float, v: float) -> Vector3: var sag := sin((x - x0) / (x1 - x0) * PI * 3.0) * .012 * v; return Vector3(x, y - .52 * v - .10 * sin(v * PI) * .6 + sag, z + 1.25 * v)
	for i in n:
		var m := a if i % 2 == 0 else b; var xa := lerpf(x0, x1, float(i) / n); var xb := lerpf(x0, x1, float(i + 1) / n)
		for j in 5: var v0 := j / 5.0; var v1 := (j + 1) / 5.0; for s: float in [1.0, -1.0]: var o := Vector3(0, .004 * s, 0); quad(m, P.call(xa, v0) + o, P.call(xb, v0) + o, P.call(xb, v1) + o, P.call(xa, v1) + o, [.8, .8, 1, 1] if s > 0 else [.5, .5, .7, .7], Vector3(0, .92 * s, .38 * s))
		var e: Vector3 = P.call(xa, 1.0); var f: Vector3 = P.call(xb, 1.0); var K := 6
		for k in K: var ua := float(k) / K; var ub := float(k + 1) / K; for s: float in [1.0, -1.0]: var o := Vector3(0, 0, .003 * s); quad(m, e.lerp(f, ua) + o, e.lerp(f, ub) + o, e.lerp(f, ub) + o + Vector3(0, -.12 - .07 * sin(ub * PI), 0), e.lerp(f, ua) + o + Vector3(0, -.12 - .07 * sin(ua * PI), 0), [1, 1, .95, .95], Vector3(0, 0, s))
	for x: float in [x0 + .04, x1 - .04]: tube("iron", PackedVector3Array([Vector3(x, y - .78, z + .02), Vector3(x, y - .58, z + 1.22)]), .013); tube("iron", PackedVector3Array([Vector3(x, y - .02, z + .02), Vector3(x, y - .54, z + 1.24)]), .013)
	tube("iron", PackedVector3Array([Vector3(x0, y - .535, z + 1.24), Vector3(x1, y - .535, z + 1.24)]), .014)

# ================================================================ things in the street
func barrel(p: Vector3, s := 1.0) -> void:
	var pr := []; for i in 11: var u := i / 10.0; pr.append([(.265 + .085 * sin(u * PI)) * s, u * .92 * s])
	lathe("planks", p, pr, 26, Basis(), true); lathe("planks", p + Vector3(0, .88 * s, 0), [[.262 * s, 0.0], [.255 * s, .0], [0.0, .004]], 26, Basis(), true, .7)
	for y: float in [.10, .28, .64, .82]: var u: float = y / .92; var r := (.268 + .085 * sin(u * PI)) * s; lathe("iron", p + Vector3(0, y * s - .025, 0), [[r, 0.0], [r + .006, .002], [r + .006, .046], [r, .048]], 26)
func crate(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	var o := xf; xf = xf * Transform3D(Basis(Vector3.UP, yaw), p); box("planks", Vector3(0, s.y / 2, 0), s - Vector3.ONE * .03, .004, 0)
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: box("planks", Vector3(x * (s.x / 2 - .035), s.y / 2, z * (s.z / 2 - .005)), Vector3(.09, s.y, .03), .006, 1); box("planks", Vector3(x * (s.x / 2 - .005), s.y / 2, z * (s.z / 2 - .035)), Vector3(.03, s.y, .09), .006, 1)
	for y: float in [.045, s.y - .045]: for z: float in [-1.0, 1.0]: box("planks", Vector3(0, y, z * (s.z / 2 - .002)), Vector3(s.x - .15, .09, .03), .006, 0); box("planks", Vector3(z * (s.x / 2 - .002), y, 0), Vector3(.03, .09, s.z - .15), .006, 2)
	xf = o
func sack(p: Vector3, r: RandomNumberGenerator, s := 1.0) -> void:
	var pr := [[.02, 0.0], [.20, .01], [.27, .09], [.28, .22], [.24, .38], [.15, .47], [.07, .50], [.055, .53], [.10, .58], [.085, .60], [.02, .57]]; for q in pr: q[0] *= s; q[1] *= s
	lathe("sack", p, pr, 14, Basis(Vector3.UP, r.randf() * 6) * Basis(Vector3.RIGHT, r.randf_range(-.10, .10)).scaled(Vector3(1.0, 1.0, .82)))
func planter(p: Vector3, r: RandomNumberGenerator, shrub := false) -> void:
	lathe("trim", p, [[.30, 0.0], [.32, .03], [.26, .10], [.29, .16], [.40, .44], [.44, .48], [.44, .54], [.37, .54], [.35, .46]], 24); lathe("dark", p + Vector3(0, .47, 0), [[.36, 0.0], [0.0, .03]], 16)
	if shrub: bush("leaves", p + Vector3(0, .95, 0), Vector3(.34, .42, .34), 60, .34, r, .15); bush("leaves_dark", p + Vector3(0, .85, 0), Vector3(.2, .3, .2), 14, .34, r, .1)
	else: bush("flowers", p + Vector3(0, .62, 0), Vector3(.34, .15, .34), 26, .36, r)
func lamp(p: Vector3) -> void:
	lathe("trim", p, [[.24, 0.0], [.24, .16], [.19, .20], [.17, .26]], 8); lathe("iron", p + Vector3(0, .25, 0), [[.10, 0.0], [.10, .05], [.065, .12], [.052, .5], [.070, .54], [.050, .60], [.040, 2.55], [.06, 2.58], [.045, 2.64], [.03, 2.72]], 12)
	var c := p + Vector3(0, 3.02, 0); for k in 4: var a := TAU * k / 4 + PI / 4; var d := Vector3(cos(a), 0, sin(a)); tube("iron", PackedVector3Array([c + d * .10, c + d * .165 + Vector3(0, .42, 0)]), .010, 5); var e := Vector3(cos(a + PI / 2), 0, sin(a + PI / 2)); quad("lampglass", c + d * .10, c + e * .10, c + e * .165 + Vector3(0, .42, 0), c + d * .165 + Vector3(0, .42, 0), [1, 1, 1, 1], (d + e).normalized())
	lathe("iron", c, [[.11, -.03], [.11, 0.0], [0.0, .005]], 4); lathe("iron", c + Vector3(0, .42, 0), [[.20, 0.0], [.19, .03], [.05, .17], [.03, .20], [.035, .24], [0.0, .27]], 4, Basis(Vector3.UP, 0)); lathe("cloth_cream", c, [[.025, .0], [.025, .16], [0.0, .165]], 8)
func sign_(p: Vector3, m := "timber") -> void:
	tube("iron", PackedVector3Array([p + Vector3(0, .55, -.02), p + Vector3(0, .55, 1.15)]), .018); var c := PackedVector3Array(); for k in 9: var u := k / 8.0; c.append(p + Vector3(0, .05 + .5 * u - .10 * sin(u * PI), .02 + .62 * u * u)); 
	tube("iron", c, .012); for z: float in [.42, .98]: tube("iron", PackedVector3Array([p + Vector3(0, .55, z), p + Vector3(0, .33, z)]), .006, 5)
	box(m, p + Vector3(0, .02, .70), Vector3(.05, .62, .78), .014, 2); for q in [[0, .33, .78], [0, -.29, .78]]: box("iron", p + Vector3(0, q[1], .70), Vector3(.062, .035, .80), .006)
func tree(p: Vector3, h: float, r: RandomNumberGenerator) -> void:
	var grow: Array = [[p, Vector3(0, 1, 0), h * .42, h * .034, 0]]; var tips := []
	while not grow.is_empty():
		var g: Array = grow.pop_back(); var pts := PackedVector3Array([g[0]]); var d: Vector3 = g[1]; var N := 5
		for i in N: d = (d + Vector3(r.randfn(), r.randfn() * .4 + .12, r.randfn()) * .10).normalized(); pts.append(pts[-1] + d * float(g[2]) / N)
		for i in N: var s := st("timber"); var a := pts[i]; var b := pts[i + 1]; var ra := lerpf(g[3], g[3] * .62, float(i) / N); var rb := lerpf(g[3], g[3] * .62, float(i + 1) / N); lathe("timber", a, [[ra, 0.0], [rb, a.distance_to(b)]], 9 if g[4] < 2 else 5, Basis(Quaternion(Vector3.UP, (b - a).normalized())), true, .8); if s == null: pass
		if g[4] >= 3: tips.append(pts[-1]); continue
		for k in (4 if g[4] == 0 else 3): var a := TAU * (k + r.randf() * .6) / (4 if g[4] == 0 else 3); var o := (d + Vector3(cos(a), r.randf_range(-.1, .5), sin(a)) * .95).normalized(); grow.append([pts[-1] if k else pts[-2], o, float(g[2]) * r.randf_range(.56, .74), float(g[3]) * .60, g[4] + 1])
	for t in tips: bush("leaves", t, Vector3(.10, .075, .10) * h, 9, h * .125, r, 1.0)
	var c := p + Vector3(0, h * .84, 0); bush("leaves_dark", c, Vector3(.24, .18, .24) * h, 34, h * .15, r, .5)
## A market stall: trestle, baskets of fruit and a striped cover.
func stall(p: Vector3, yaw: float, a: String, b: String, r: RandomNumberGenerator) -> void:
	var o := xf; xf = xf * Transform3D(Basis(Vector3.UP, yaw), p); for x: float in [-1.35, 1.35]: for z: float in [-.55, .55]: box("timber", Vector3(x, 1.2 if z < 0 else 1.02, z), Vector3(.09, 2.4 if z < 0 else 2.04, .09), .012, 1)
	box("planks", Vector3(0, .86, 0), Vector3(2.9, .05, 1.2), .008, 0); box("planks", Vector3(0, .70, .58), Vector3(2.9, .26, .035), .008, 0); box("planks", Vector3(0, .28, 0), Vector3(2.7, .04, 1.0), .008, 0); for z: float in [-.55, .55]: box("timber", Vector3(0, 2.36 if z < 0 else 2.0, z), Vector3(2.9, .08, .08), .01, 0)
	awning(-1.5, 1.5, 2.46, -.62, a, b)
	for i in 5: # shallow crates tipped toward the street
		var c := Vector3(-1.13 + i * .565, .98, .10); var t := Basis(Vector3.RIGHT, .22); box("planks", c + Vector3(0, -.05, 0), Vector3(.52, .04, .82), .006, 0, t); for q in [[Vector3(0, .02, .40), Vector3(.52, .15, .03)], [Vector3(0, .02, -.40), Vector3(.52, .15, .03)], [Vector3(.25, .02, 0), Vector3(.03, .15, .82)], [Vector3(-.25, .02, 0), Vector3(.03, .15, .82)]]: box("planks", c + t * q[0], q[1], .006, 0 if q[1].x > .1 else 2, t)
		var m: String = ["cloth_red", "leaves_fruit", "cloth_gold", "cloth_red", "roof_red"][i]; if m == "leaves_fruit": m = "cloth_green"
		for k in 22: var s := r.randf_range(.050, .064); var u := c + t * Vector3(r.randf_range(-.19, .19), .035 + r.randf() * .05, r.randf_range(-.34, .34)); lathe(m, u, [[.004, -s], [s * .72, -s * .7], [s, 0.0], [s * .74, s * .72], [s * .2, s * .92], [.004, s * .80]], 9, Basis(Vector3(r.randfn(), 0, r.randfn()).normalized(), r.randf() * .8), false, r.randf_range(.7, 1.0))
	xf = o
## A two-wheeled hand cart, resting on its handles.
func cart(p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var o := xf; xf = xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, .16), p + Vector3(0, .62, 0)); box("planks", Vector3(0, .06, 0), Vector3(1.15, .05, 1.9), .008, 2); for x: float in [-.56, .56]: box("planks", Vector3(x, .26, 0), Vector3(.04, .36, 1.9), .008, 2); box("timber", Vector3(x * .92, 0, .55), Vector3(.075, .085, 3.1), .012, 2); for z: float in [-.9, 0.0, .9]: box("timber", Vector3(x * 1.05, .24, z), Vector3(.05, .46, .06), .008, 1)
	box("planks", Vector3(0, .26, -.94), Vector3(1.12, .36, .04), .008, 0); box("timber", Vector3(0, -.05, -.1), Vector3(1.5, .08, .08), .01, 0)
	for x: float in [-.72, .72]:
		var c := Vector3(x, -.05, -.1); var R := Basis(Vector3.BACK, PI / 2); lathe("timber", c, [[.47, -.035], [.54, -.035], [.54, .035], [.47, .035], [.47, -.035]], 28, R, true); lathe("iron", c, [[.542, -.036], [.550, -.03], [.550, .03], [.542, .036]], 28, R); lathe("timber", c, [[.02, -.10], [.075, -.09], [.09, 0.0], [.075, .09], [.02, .10]], 14, R, true); for k in 8: var a := TAU * k / 8; var d := Vector3(0, cos(a), sin(a)); box("timber", c + d * .28, Vector3(.045, .42, .055), .008, 1, Basis(Vector3.RIGHT, a))
	for i in 5: sack(Vector3(r.randf_range(-.28, .28), .09, -.62 + i * .31), r, .92)
	xf = o
