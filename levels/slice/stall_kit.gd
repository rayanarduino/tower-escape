class_name StallKit
extends RefCounted
## The market stall and the hand cart of the realistic street, modelled in metres into one mesh, one surface for each material.

const TEX := "res://assets/slice/textures/%s_%s.webp"
## name: [texture set, repeats per metre, tint, bump, hide-the-repeat]
const DEFS := {
	"timber": ["timber", .833, Color(1, 1, 1), 1.0, .3], "planks": ["planks", .625, Color(1, 1, 1), 1.0, .3], "iron": ["iron", 1.5, Color(.62, .62, .64), 1.0, 0.0], "sack": ["sack", 5.0, Color(1, 1, 1), 1.0, 0.0], "flour": ["cloth", 5.0, Color(1.0, .93, .78), .55, 0.0],
	"cloth_red": ["cloth", 4.0, Color(.68, .13, .10), .8, 0.0], "cloth_cream": ["cloth", 4.0, Color(1.0, .95, .82), .8, 0.0], "cloth_gold": ["cloth", 4.0, Color(.95, .66, .16), .8, 0.0], "cloth_green": ["cloth", 4.0, Color(.18, .44, .28), .8, 0.0]}
static var _mats := {}; static var _grain: Texture2D
static func mat(n: String) -> Material:
	if _mats.has(n): return _mats[n]
	var d: Array = DEFS[n]; var m := ShaderMaterial.new(); m.shader = load("res://assets/slice/surface.gdshader")
	if _grain == null: var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.generate_mipmaps = true; var fn := FastNoiseLite.new(); fn.frequency = .012; fn.fractal_octaves = 5; nt.noise = fn; _grain = nt
	for q in [["diff", "diff"], ["nor", "nor_gl"], ["arm", "arm"]]: m.set_shader_parameter(q[0], load(TEX % [d[0], q[1]]))
	m.set_shader_parameter("grain", _grain); m.set_shader_parameter("scale", d[1]); m.set_shader_parameter("tint", d[2]); m.set_shader_parameter("bump", d[3]); m.set_shader_parameter("blend", d[4]); m.set_shader_parameter("damp", 0.0)
	_mats[n] = m; return m

var _st := {}                       ## material: SurfaceTool
var xf := Transform3D()             ## everything added goes through this
var clean := func(p: Vector3) -> float: return smoothstep(-.05, .95, p.y)     ## splash and dust near the ground
func st(m: String) -> SurfaceTool:
	if not _st.has(m): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); _st[m] = s
	return _st[m]
func vert(s: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, ao := 1.0, cl := -1.0, sw := 0.0) -> void:
	var q := xf * p; s.set_color(Color(ao, clean.call(q) if cl < 0 else cl, sw)); s.set_uv(uv); s.set_normal((xf.basis * n).normalized()); s.add_vertex(q)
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
var sacking := "sack"               ## what sacks are made of
func sack(p: Vector3, r: RandomNumberGenerator, s := 1.0) -> void:
	var pr := [[.02, 0.0], [.20, .01], [.27, .09], [.28, .22], [.24, .38], [.15, .47], [.07, .50], [.055, .53], [.10, .58], [.085, .60], [.02, .57]]; if sacking == "flour": pr = [[.02, 0.0], [.25, .005], [.32, .07], [.325, .17], [.28, .27], [.17, .35], [.06, .385], [.04, .40], [.085, .44], [.05, .455], [.01, .45]]      # full, slumped and tied at the top
	for q in pr: q[0] *= s; q[1] *= s
	lathe(sacking, p, pr, 14, Basis(Vector3.UP, r.randf() * 6) * Basis(Vector3.RIGHT, r.randf_range(-.10, .10)).scaled(Vector3(1.0, 1.0, .82)))
func stall(p: Vector3, yaw: float, a: String, b: String, r: RandomNumberGenerator) -> void:
	var o := xf; xf = xf * Transform3D(Basis(Vector3.UP, yaw), p); for x: float in [-1.35, 1.35]: for z: float in [-.55, .55]: box("timber", Vector3(x, 1.2 if z < 0 else 1.02, z), Vector3(.09, 2.4 if z < 0 else 2.04, .09), .012, 1)
	box("planks", Vector3(0, .86, 0), Vector3(2.9, .05, 1.2), .008, 0); box("planks", Vector3(0, .70, .58), Vector3(2.9, .26, .035), .008, 0); box("planks", Vector3(0, .28, 0), Vector3(2.7, .04, 1.0), .008, 0); for z: float in [-.55, .55]: box("timber", Vector3(0, 2.36 if z < 0 else 2.0, z), Vector3(2.9, .08, .08), .01, 0)
	awning(-1.5, 1.5, 2.46, -.62, a, b)
	for i in 5: # shallow crates tipped toward the street
		var c := Vector3(-1.13 + i * .565, .98, .10); var t := Basis(Vector3.RIGHT, .22); box("planks", c + Vector3(0, -.05, 0), Vector3(.52, .04, .82), .006, 0, t); for q in [[Vector3(0, .02, .40), Vector3(.52, .15, .03)], [Vector3(0, .02, -.40), Vector3(.52, .15, .03)], [Vector3(.25, .02, 0), Vector3(.03, .15, .82)], [Vector3(-.25, .02, 0), Vector3(.03, .15, .82)]]: box("planks", c + t * q[0], q[1], .006, 0 if q[1].x > .1 else 2, t)
		var m: String = ["cloth_red", "leaves_fruit", "cloth_gold", "cloth_red", "cloth_red"][i]; if m == "leaves_fruit": m = "cloth_green"
		for k in 22: var s := r.randf_range(.050, .064); var u := c + t * Vector3(r.randf_range(-.19, .19), .035 + r.randf() * .05, r.randf_range(-.34, .34)); lathe(m, u, [[.004, -s], [s * .72, -s * .7], [s, 0.0], [s * .74, s * .72], [s * .2, s * .92], [.004, s * .80]], 9, Basis(Vector3(r.randfn(), 0, r.randfn()).normalized(), r.randf() * .8), false, r.randf_range(.7, 1.0))
	xf = o
func cart(p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var o := xf; xf = xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, .16), p + Vector3(0, .62, 0)); box("planks", Vector3(0, .06, 0), Vector3(1.15, .05, 1.9), .008, 2); for x: float in [-.56, .56]: box("planks", Vector3(x, .26, 0), Vector3(.04, .36, 1.9), .008, 2); box("timber", Vector3(x * .92, 0, .55), Vector3(.075, .085, 3.1), .012, 2); for z: float in [-.9, 0.0, .9]: box("timber", Vector3(x * 1.05, .24, z), Vector3(.05, .46, .06), .008, 1)
	box("planks", Vector3(0, .26, -.94), Vector3(1.12, .36, .04), .008, 0); box("timber", Vector3(0, -.05, -.1), Vector3(1.5, .08, .08), .01, 0)
	for x: float in [-.72, .72]:
		var c := Vector3(x, -.05, -.1); var R := Basis(Vector3.BACK, PI / 2); lathe("timber", c, [[.47, -.035], [.54, -.035], [.54, .035], [.47, .035], [.47, -.035]], 28, R, true); lathe("iron", c, [[.542, -.036], [.550, -.03], [.550, .03], [.542, .036]], 28, R); lathe("timber", c, [[.02, -.10], [.075, -.09], [.09, 0.0], [.075, .09], [.02, .10]], 14, R, true); for k in 8: var a := TAU * k / 8; var d := Vector3(0, cos(a), sin(a)); box("timber", c + d * .28, Vector3(.045, .42, .055), .008, 1, Basis(Vector3.RIGHT, a))
	for i in 5: sack(Vector3(r.randf_range(-.28, .28), .09, -.62 + i * .31), r, .92)
	xf = o
