class_name Outfit
extends RefCounted
## Everything worn over the base body: plate, fur, capes, quivers, hair and beards.
## Pieces are modelled where they sit on the standing T-pose (front +Z, left +X) and hang from one bone each.

static var _cache := {}
static var _mat: StandardMaterial3D
static func mat() -> StandardMaterial3D:
	if _mat == null: _mat = StandardMaterial3D.new(); _mat.vertex_color_use_as_albedo = true; _mat.vertex_color_is_srgb = true; _mat.roughness = .85; _mat.cull_mode = BaseMaterial3D.CULL_DISABLED; Kit.toon(_mat); _mat.next_pass = Kit.ink()
	return _mat

static var _flat: StandardMaterial3D
static func plain() -> StandardMaterial3D:
	if _flat == null: _flat = mat().duplicate(); _flat.next_pass = null
	return _flat

class Shape extends TownMesh:
	func ball(c: Vector3, r: Vector3, col: Color, seg := 12, rows := 7, y0 := -1.0) -> void:
		for j in rows:
			var b0 := maxf(asin(y0), -PI / 2 + PI * j / rows); var b1 := maxf(asin(y0), -PI / 2 + PI * (j + 1) / rows)
			if b1 - b0 < .01: continue
			for i in seg:
				var f := func(ii: int, b: float) -> Vector3: var a := TAU * ii / seg; return Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
				var v: Array = [f.call(i, b0), f.call(i + 1, b0), f.call(i + 1, b1), f.call(i, b1)]
				for k: int in [0, 1, 2, 0, 2, 3]: st.set_color(col); st.set_normal((v[k] / r).normalized()); st.add_vertex(c + v[k] * r)
	## A tube from a to b.
	func tube(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, seg := 12) -> void:
		var d := (b - a).normalized(); var u := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var w := d.cross(u)
		for i in seg:
			var p := u * cos(TAU * i / seg) + w * sin(TAU * i / seg); var q := u * cos(TAU * (i + 1) / seg) + w * sin(TAU * (i + 1) / seg)
			for v in [[a + p * r0, p], [b + q * r1, q], [a + q * r0, q], [a + p * r0, p], [b + p * r1, p], [b + q * r1, q]]: st.set_color(col); st.set_normal(v[1]); st.add_vertex(v[0])
	func spike(a: Vector3, d: Vector3, r: float, col: Color, seg := 7) -> void: tube(a, a + d, r, .002, col, seg)
	## Ragged tufts around a ring: fur collars and cuffs.
	func fur(c: Vector3, rx: float, rz: float, n: int, size: float, col: Color, drop := .6) -> void:
		for i in n:
			var a := TAU * i / n; var o := Vector3(cos(a), 0, sin(a)); var p := c + Vector3(o.x * rx, 0, o.z * rz); spike(p, (o * (1.0 - drop) + Vector3(0, -drop, 0)).normalized() * size * (1.0 if i % 2 else .8), size * .42, col if i % 3 else col.darkened(.15), 5); spike(p + Vector3(0, size * .15, 0), (o * .8 + Vector3(0, .5, 0)).normalized() * size * .6, size * .4, col.lightened(.08), 5)

const GOLD := Color("e0b64e")
const STEEL := Color("c3cbd8")
const DARK := Color("4a4c58")
const HIDE := Color("6b4630")
const BONE := Color("e9dfc8")

static func _shape(key: String, fn: Callable) -> Mesh:
	if not _cache.has(key): var s := Shape.new(); fn.call(s); s.st.set_material(mat()); _cache[key] = s.st.commit()
	return _cache[key]
static func _put(r: Rig, bone: String, key: String, fn: Callable) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = _shape(key, fn); m.transform = r.skel.get_bone_global_rest(r.skel.find_bone(bone)).affine_inverse(); r.attach(bone, m); r.worn.append(m); return m
## Shoulder armour on both arms, or one.
static func _pauldrons(r: Rig, key: String, col: Color, trim: Color, size: float, lames := 3, sides := [1.0, -1.0], spikes := 0) -> void:
	for s: float in sides:
		_put(r, "LeftUpperArm" if s > 0 else "RightUpperArm", "%s%.0f" % [key, s], func(t: Shape) -> void:
			var c := Vector3(s * .205, 1.455, -.06); t.ball(c, Vector3(size * 1.0, size * .95, size * 1.02), col)
			for i in lames: var x := .205 + size * .55 + i * .040; t.tube(Vector3(s * x, 1.44, -.066), Vector3(s * (x + .046), 1.44, -.066), size * (.86 - i * .07), size * (.90 - i * .07), col.darkened(.06 * i)); t.tube(Vector3(s * (x + .040), 1.44, -.066), Vector3(s * (x + .050), 1.44, -.066), size * (.915 - i * .07), size * (.915 - i * .07), trim)
			for i in spikes: var a := -.6 + i * .6; t.spike(c + Vector3(s * size * .25, size * .75, a * size), Vector3(s * .035, .11, a * .05), .024, BONE))
## Cloth that hangs from a point and trails behind movement.
static func _cape(r: Rig, key: String, at: Vector3, w0: float, w1: float, L: float, col: Color, trim: Color, bone := "UpperChest", front := false, slit := 0) -> void:
	var n := Node3D.new(); var m := MeshInstance3D.new(); n.add_child(m); r.attach(bone, n); n.transform = r.skel.get_bone_global_rest(r.skel.find_bone(bone)).affine_inverse() * Transform3D(Basis(), at)
	m.mesh = _shape(key, func(t: Shape) -> void:
		var N := 10; var R := 8; var edge := .022; var sg := 1.0 if front else -1.0
		var p := func(i: int, j: int) -> Vector3:
			var u := -1.0 if i == 0 else (1.0 if i == N else lerpf(-1.0 + edge * 2.0 / w1, 1.0 - edge * 2.0 / w1, float(i - 1) / (N - 2))); var v := 1.0 if j == R else (1.0 - edge / L if j == R - 1 else (1.0 - edge / L) * j / (R - 1)); var fold := sin(u * 9.0) * .014 * v; var rag := (.17 * absf(sin(i * 2.4)) if slit > 0 and j == R else 0.0)
			return Vector3(u * lerpf(w0, w1, v) / 2, -L * v + rag, sg * (.030 + .10 * v * (0.0 if front else 1.0) + fold - absf(u) * absf(u) * (.07 if slit == 0 else .16) * (1.0 - v * .4)))
		for i in N: for j in R:
			var c := trim if (i == 0 or i == N - 1 or j == R - 1) and slit == 0 else col.darkened(.08 * absf(sin(i * 1.7)) + (.0 if slit == 0 else .20 * absf(sin(i * 5.3 + j * 3.1))))
			t.quad(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), c, Vector3(0, 0, sg))
			if slit > 1 and j < R - 1: for k in 2: t.spike((p.call(i, j) as Vector3).lerp(p.call(i + 1, j), .25 + k * .5) + Vector3(0, .02, 0), Vector3(sin(i * 3.0 + j + k) * .02, -.15, sg * .045), .040, col.lightened(.10) if (i + j + k) % 3 else col.darkened(.22), 4))
	r.worn.append(m); r.drapes.append([n, front, L])

# ---------------------------------------------------------------- the six callings
## [skin, hair, iris] for men and women, so no two classes share a face.
const FACE := {
	"Knight": [[Color(.96, .87, .80), Color(.52, .34, .15), Color(.20, .36, .58)], [Color(.97, .89, .83), Color(.80, .60, .28), Color(.22, .42, .60)]],
	"Vanguard": [[Color(.86, .70, .58), Color(.36, .33, .31), Color(.30, .24, .16)], [Color(.84, .66, .54), Color(.30, .16, .09), Color(.24, .30, .20)]],
	"Reaver": [[Color(.92, .78, .68), Color(.46, .11, .06), Color(.50, .30, .08)], [Color(.93, .80, .72), Color(.56, .14, .07), Color(.42, .34, .10)]],
	"Sentinel": [[Color(.58, .42, .32), Color(.05, .05, .06), Color(.18, .12, .08)], [Color(.60, .44, .34), Color(.07, .06, .07), Color(.20, .14, .08)]],
	"Ranger": [[Color(.88, .74, .62), Color(.60, .44, .22), Color(.16, .40, .22)], [Color(.90, .78, .68), Color(.40, .22, .10), Color(.18, .44, .26)]],
	"Mage": [[Color(.95, .88, .86), Color(.86, .86, .92), Color(.42, .24, .62)], [Color(.96, .90, .88), Color(.20, .13, .30), Color(.46, .26, .66)]]}
## Width, height and depth against the base body.
const BUILD := {"Knight": Vector3(1.05, 1.02, 1.05), "Vanguard": Vector3(1.17, 1.01, 1.16), "Reaver": Vector3(1.19, 1.08, 1.17), "Sentinel": Vector3(.98, 1.045, .98), "Ranger": Vector3(.92, .99, .92), "Mage": Vector3(.91, .985, .91)}
const CLOTH := {
	"Knight": {"tunic": Color(.20, .34, .72), "tunic_mat": "cloth_blue", "pants": Color(.44, .46, .54), "boots": Color(.40, .42, .50), "armor": true, "armor_tint": Color(.92, .94, 1.0)},
	"Vanguard": {"tunic": Color(.66, .47, .22), "tunic_mat": "leather_brown", "pants": Color(.34, .26, .20), "boots": Color(.24, .20, .19), "skirt": Color(.38, .28, .20), "bald": true},
	"Reaver": {"tunic": Color(.62, .14, .10), "tunic_mat": "cloth_red", "pants": Color(.26, .20, .20), "boots": Color(.24, .16, .13), "skirt": Color(.32, .20, .16)},
	"Sentinel": {"tunic": Color(.16, .50, .50), "tunic_mat": "cloth_green", "pants": Color(.86, .82, .70), "boots": Color(.60, .44, .28), "skirt": Color(.88, .84, .74)},
	"Ranger": {"tunic": Color(.42, .30, .18), "tunic_mat": "leather_brown", "pants": Color(.36, .36, .24), "boots": Color(.34, .24, .16), "skirt": Color(.26, .42, .20), "hood": true, "hood_mat": "cloth_green", "hood_col": Color(.24, .44, .20)},
	"Mage": {"tunic": Color(.36, .22, .58), "tunic_mat": "cloth_black", "pants": Color(.22, .16, .30), "boots": Color(.28, .20, .34), "skirt": Color(.30, .17, .50), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(.27, .16, .44)}}

static func look(cls: String, female: bool) -> Dictionary:
	var d: Dictionary = CLOTH.get(cls, CLOTH.Knight).duplicate(); var f: Array = FACE.get(cls, FACE.Knight)[1 if female else 0]; d.skin = f[0]; d.hair = f[1]; d.iris = f[2]; d["bald"] = d.get("bald", false) and not female; return d

static func dress(r: Rig, cls: String, female: bool) -> void:
	r.scale = BUILD.get(cls, Vector3.ONE); var hair: Color = FACE.get(cls, FACE.Knight)[1 if female else 0][1]; var fx := "f" if female else "m"
	match cls:
		"Knight":
			_pauldrons(r, "kp", STEEL, GOLD, .118); _cape(r, "kc", Vector3(0, 1.475, -.135), .34, .62, .80, Color("2f55b8"), GOLD); _cape(r, "kt", Vector3(0, .990, .172), .20, .24, .44, Color("2f55b8"), GOLD, "Hips", true)
			_put(r, "UpperChest", "kg", func(t: Shape) -> void: t.tube(Vector3(0, 1.455, .0), Vector3(0, 1.525, .0), .105, .088, STEEL, 16); t.tube(Vector3(0, 1.518, .0), Vector3(0, 1.530, .0), .092, .092, GOLD, 16); for s in [-1.0, 1.0]: t.ball(Vector3(s * .125, 1.465, .045), Vector3(.026, .026, .020), GOLD, 8, 5))
			if female: _tail(r, "kh", hair, .24)
		"Vanguard":
			_pauldrons(r, "vp", DARK, Color("b9783e"), .158, 3); _cape(r, "vt", Vector3(0, .990, .176), .30, .34, .40, Color("4c3526"), Color("b9783e"), "Hips", true)
			_put(r, "UpperChest", "vf", func(t: Shape) -> void: t.fur(Vector3(0, 1.485, -.02), .165, .135, 22, .105, Color("8a7460")); t.ball(Vector3(0, 1.285, .142), Vector3(.075, .075, .022), Color("b9783e")); for s in [-1.0, 1.0]: t.tube(Vector3(s * .15, 1.43, .100), Vector3(s * .03, 1.29, .150), .017, .017, HIDE, 6); t.tube(Vector3(s * .03, 1.27, .150), Vector3(s * .15, 1.10, .122), .017, .017, HIDE, 6))
			if female: _tail(r, "vh", hair, .30); _band(r, "vb", Color("b9783e"))
			else: _beard(r, "vd", hair, .15)
			for s in ["Left", "Right"]: _put(r, s + "LowerArm", "vg" + s, func(t: Shape) -> void: var q := 1.0 if s == "Left" else -1.0; t.tube(Vector3(q * .53, 1.44, -.07), Vector3(q * .69, 1.44, -.07), .066, .056, DARK, 12); for k in 2: t.tube(Vector3(q * (.55 + k * .11), 1.44, -.07), Vector3(q * (.565 + k * .11), 1.44, -.07), .069, .069, Color("b9783e"), 12))
		"Reaver":
			_pauldrons(r, "rp", Color("54382c"), BONE, .148, 2, [1.0], 3); _cape(r, "rc", Vector3(0, 1.45, -.16), .46, .50, .66, Color("5a3a2a"), Color("5a3a2a"), "UpperChest", false, 2)
			_put(r, "UpperChest", "rf", func(t: Shape) -> void: t.fur(Vector3(0, 1.475, -.03), .185, .145, 26, .135, Color("4a332a"), .5); t.fur(Vector3(0, 1.50, -.04), .15, .12, 18, .10, Color("7a5946"), .3); t.tube(Vector3(.17, 1.42, .105), Vector3(-.13, 1.09, .145), .020, .020, HIDE, 6); for k in 4: t.spike(Vector3(.10 - k * .055, 1.345 - k * .06, .152), Vector3(0, -.045, .012), .010, BONE, 5))
			_put(r, "Hips", "rb", func(t: Shape) -> void: for s in [-1.0, 1.0]: t.ball(Vector3(s * .13, .955, .135), Vector3(.034, .040, .034), BONE, 8, 6); t.box(Vector3(s * .13, .918, .150), Vector3(.034, .024, .030), BONE.darkened(.1)); for q in [-1.0, 1.0]: t.ball(Vector3(s * .13 + q * .012, .958, .166), Vector3(.008, .009, .006), Color("241a18"), 6, 4))
			_put(r, "Head", "rh" + fx, func(t: Shape) -> void: for i in 15: var a := -PI * .10 - PI * .80 * i / 14; t.spike(Vector3(cos(a) * .085, 1.70 - .02 * absf(cos(a)), sin(a) * .10 + .005), Vector3(cos(a) * .05, -.20 - (.10 if female else .02) * (i % 3), sin(a) * .06), .036, hair if i % 2 else hair.lightened(.10), 5))
			if not female: _beard(r, "rd", hair, .075)
			_put(r, "Head", "rw", func(t: Shape) -> void: for s in [-1.0, 1.0]: t.box(Vector3(s * .045, 1.632, .0905), Vector3(.022, .007, .004), Color("a81d18")); t.box(Vector3(s * .046, 1.617, .0885), Vector3(.018, .006, .004), Color("a81d18")))
		"Sentinel":
			_pauldrons(r, "sp", Color("5fae9f"), Color("d8dde2"), .105, 4); _cape(r, "sc", Vector3(-.05, 1.50, -.125), .10, .17, .95, Color("efe6d0"), Color("d9574a")); _cape(r, "st", Vector3(0, .990, .172), .16, .20, .48, Color("2a8583"), Color("d8dde2"), "Hips", true)
			_put(r, "UpperChest", "ss", func(t: Shape) -> void: for i in 5: t.tube(Vector3(0, 1.12 + i * .058, .01), Vector3(0, 1.185 + i * .058, .008), .150 + i * .005, .142 + i * .006, Color("5fae9f") if i % 2 else Color("7cc4b4"), 16); t.tube(Vector3(0, 1.44, -.005), Vector3(0, 1.515, -.005), .125, .085, Color("efe6d0"), 14))
			_put(r, "Head", "sh", func(t: Shape) -> void: t.tube(Vector3(0, 1.690, .000), Vector3(0, 1.722, -.004), .108, .110, Color("d8dde2"), 18); t.ball(Vector3(0, 1.708, .108), Vector3(.016, .020, .010), Color("d9574a"), 8, 5); for s in [-1.0, 1.0]: t.spike(Vector3(s * .105, 1.705, -.01), Vector3(s * .02, .12, -.10), .020, Color("d8dde2"), 5))
			if female: _tail(r, "sq", hair, .40)
			else: _put(r, "Head", "sk", func(t: Shape) -> void: t.ball(Vector3(0, 1.80, -.055), Vector3(.045, .045, .045), hair, 10, 6); t.tube(Vector3(0, 1.765, -.05), Vector3(0, 1.78, -.052), .032, .032, Color("d9574a"), 8))
		"Ranger":
			_cape(r, "nc", Vector3(0, 1.47, -.14), .32, .50, .56, Color("35632b"), Color("294d22"), "UpperChest", false, 1)
			_put(r, "UpperChest", "nq", func(t: Shape) -> void:
				var a := Vector3(.11, 1.12, -.21); var b := Vector3(-.13, 1.50, -.215); t.tube(a, b, .046, .056, Color("7a4a28"), 10); t.tube(b, b + (b - a).normalized() * .014, .060, .060, GOLD, 10); var d := (b - a).normalized()
				for i in 6: var o := Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * .028; t.tube(b + o, b + o + d * .11, .005, .005, Color("d8c49a"), 5); for q in 2: t.box(b + o + d * .115, Vector3(.004, .055, .026) if q else Vector3(.026, .055, .004), Color("f3efe2") if i % 2 else Color("c8463c"), Basis(Quaternion(Vector3.UP, d)))
				t.tube(Vector3(-.15, 1.45, .09), Vector3(.12, 1.10, .145), .017, .017, HIDE, 6); for k in 3: t.box(Vector3(-.075 + k * .07, 1.352 - k * .092, .152), Vector3(.045, .040, .026), Color("8a5a34")))
			_put(r, "LeftLowerArm", "ng", func(t: Shape) -> void: t.tube(Vector3(.52, 1.44, -.07), Vector3(.69, 1.44, -.07), .054, .046, Color("8a5a34"), 10); for k in 3: t.tube(Vector3(.545 + k * .055, 1.44, -.07), Vector3(.555 + k * .055, 1.44, -.07), .057, .057, Color("d8c49a"), 10))
			_put(r, "Hips", "nk", func(t: Shape) -> void: t.box(Vector3(-.19, .90, .02), Vector3(.035, .19, .05), Color("7a4a28"), Basis(Vector3.BACK, -.15)); t.tube(Vector3(-.205, 1.0, .02), Vector3(-.215, 1.075, .02), .013, .015, BONE, 6))
			if female: _tail(r, "nh", hair, .22, Vector3(.07, 1.55, .06), Vector3(.03, -.20, .05))
		"Mage":
			_cape(r, "mc", Vector3(0, 1.46, -.14), .30, .60, 1.05, Color("4a2c86"), GOLD); _cape(r, "mt", Vector3(0, .990, .172), .17, .22, .62, Color("efe3c0"), GOLD, "Hips", true)
			_put(r, "UpperChest", "ms", func(t: Shape) -> void: t.tube(Vector3(0, 1.415, .0), Vector3(0, 1.505, -.005), .175, .098, GOLD.darkened(.05), 16); for s in [-1.0, 1.0]: t.box(Vector3(s * .062, 1.24, .146), Vector3(.050, .36, .012), Color("efe3c0"), Basis(Vector3.BACK, s * -.05)); for k in 3: t.ball(Vector3(s * .062, 1.36 - k * .11, .155), Vector3(.012, .012, .006), Color("6fd0ff"), 6, 4))
			_put(r, "Hips", "mb", func(t: Shape) -> void: t.box(Vector3(.185, .90, .03), Vector3(.045, .16, .13), Color("7a2f3c"), Basis(Vector3.BACK, .12)); t.box(Vector3(.187, .90, .03), Vector3(.036, .148, .137), Color("f3ead2"), Basis(Vector3.BACK, .12)))
			if female: _tail(r, "mh", hair, .34, Vector3(-.075, 1.56, .05), Vector3(-.03, -.32, .05))
			else: _beard(r, "md", hair, .06)
			r.orbit = _put(r, "Hips", "mo", func(t: Shape) -> void: t.tube(Vector3(0, -.075, 0), Vector3(0, 0, 0), .002, .036, Color("8fe0ff"), 6); t.tube(Vector3.ZERO, Vector3(0, .055, 0), .036, .002, Color("c8f2ff"), 6)); r.orbit.top_level = false

static func _tail(r: Rig, key: String, col: Color, L: float, at := Vector3(0, 1.735, -.125), d := Vector3(0, -1, -.25)) -> void:
	_put(r, "Head", key, func(t: Shape) -> void: var v := d.normalized() * L if d.length() > .5 else d; t.ball(at, Vector3(.040, .040, .040), col, 8, 5); t.tube(at, at + v * .5, .036, .044, col, 9); t.tube(at + v * .5, at + v, .044, .006, col.darkened(.06), 9))
static func _beard(r: Rig, key: String, col: Color, L: float) -> void:
	_put(r, "Head", key, func(t: Shape) -> void:
		for i in 9: var a := PI * (.06 + .88 * i / 8); t.spike(Vector3(cos(a) * .062, 1.603 + absf(cos(a)) * .022, .012 + sin(a) * .070), Vector3(cos(a) * .006, -.030 - L * sin(a), sin(a) * .022), .026, col if i % 2 else col.lightened(.07), 6)
		for s in [-1.0, 1.0]: t.spike(Vector3(s * .006, 1.622, .090), Vector3(s * .040, -.016, -.012), .010, col, 5))
static func _band(r: Rig, key: String, col: Color) -> void: _put(r, "Head", key, func(t: Shape) -> void: t.tube(Vector3(0, 1.695, .0), Vector3(0, 1.720, -.003), .107, .110, col, 16))

# ---------------------------------------------------------------- townsfolk
const HAIRS := [Color(.30, .18, .10), Color(.82, .62, .32), Color(.14, .10, .10), Color(.62, .28, .14), Color(.78, .76, .74), Color(.46, .30, .18)]
const SKINS := [Color(.97, .88, .82), Color(.80, .64, .52), Color(.94, .82, .72), Color(.60, .44, .34), Color(.88, .74, .62), Color(.48, .34, .27)]
const DYES := [["cloth_blue", Color(.30, .44, .72)], ["cloth_red", Color(.74, .34, .30)], ["cloth_bone", Color(.92, .82, .62)], ["cloth_green", Color(.36, .56, .38)], ["cloth_grey", Color(.62, .56, .70)], ["cloth_red", Color(.86, .58, .34)], ["cloth_blue", Color(.34, .62, .66)], ["cloth_bone", Color(.70, .54, .42)]]
## Somebody nobody has met yet. `role` decides the clothes, `i` everything else.
static func person(role: String, i: int, female: bool) -> Rig:
	var r := Rig.new(); var h: Color = HAIRS[(i * 5 + 2) % 6]; var dye: Array = DYES[(i * 3 + 1) % 8]; var d2: Color = DYES[(i * 5 + 4) % 8][1]; var d := {"tunic_mat": dye[0], "tunic": dye[1], "skirt": dye[1].darkened(.12) if i % 2 else d2, "hair": h, "skin": SKINS[(i * 7 + 3) % 6], "iris": [Color(.22, .15, .09), Color(.20, .36, .50), Color(.24, .40, .22)][i % 3], "pants": [Color(.40, .32, .25), Color(.34, .34, .40), Color(.52, .42, .32)][i % 3], "bald": not female and i % 7 == 3}
	match role:
		"guard": d.merge({"tunic_mat": "cloth_blue", "tunic": Color(.18, .32, .66), "skirt": Color(.18, .32, .66), "armor": true, "helm": true, "armor_tint": Color(.86, .88, .94), "pants": Color(.36, .38, .46), "boots": Color(.30, .30, .36), "bald": false}, true)
		"royal": d.merge({"tunic_mat": "cloth_bone", "tunic": Color(.95, .93, .88), "skirt": Color(.95, .93, .88), "armor": true, "helm": true, "armor_mat": "gold", "armor_tint": Color(1.0, .82, .42), "pants": Color(.80, .78, .74), "boots": Color(.40, .32, .20), "bald": false}, true)
		"lady": d.merge({"tunic_mat": "cloth_blue", "tunic": Color(.20, .30, .62), "skirt": Color(.94, .92, .88), "hair": Color(.70, .68, .66), "skin": SKINS[4]}, true)
		"smith": d.merge({"tunic_mat": "leather_brown", "tunic": Color(.44, .28, .18), "skirt": Color(.30, .20, .15), "hair": Color(.62, .58, .54), "skin": Color(.82, .62, .50), "bald": true}, true)
		"priest": d.merge({"tunic_mat": "cloth_bone", "tunic": Color(.96, .94, .88), "skirt": Color(.96, .94, .88), "hood": true, "hood_mat": "cloth_bone", "hood_col": Color(.90, .84, .70)}, true)
		"alchemist": d.merge({"tunic_mat": "cloth_green", "tunic": Color(.24, .46, .34), "skirt": Color(.20, .36, .28), "hair": Color(.90, .88, .90)}, true)
	if role == "elder": d["hair"] = [Color(.86, .85, .84), Color(.70, .69, .70), Color(.94, .92, .88)][i % 3]; d["bald"] = false
	r.build(female, d); var k := .95 + (i * 37 % 11) * .011; var fat := .94 + (i * 53 % 13) * .016; r.scale = Vector3(k * fat, k, k * fat); var fx := "f" if female else "m"
	if People.townsman(r, role, i, female, h): # the new bodies
		if role in ["guard", "royal", "lady", "smith"]: r.scale = {"guard": Vector3(1.05, 1.03, 1.05), "royal": Vector3(1.08, 1.06, 1.08), "lady": Vector3(.97, 1.03, .97), "smith": Vector3(1.14, 1.03, 1.14)}[role]
		return r
	match role:
		"guard":
			r.scale = Vector3(1.05, 1.03, 1.05); _pauldrons(r, "gp", Color("aeb8c8"), GOLD, .112, 2); _cape(r, "gt", Vector3(0, .990, .172), .24, .28, .46, Color("2f55b8"), GOLD, "Hips", true)
			_put(r, "UpperChest", "gb", func(t: Shape) -> void: t.box(Vector3(0, 1.25, .150), Vector3(.20, .30, .012), Color("2f55b8")); t.ball(Vector3(0, 1.27, .160), Vector3(.060, .060, .012), GOLD, 12, 5)); return r
		"royal":
			r.scale = Vector3(1.08, 1.06, 1.08); _pauldrons(r, "yp", GOLD, Color("fbf3df"), .125, 3); _cape(r, "yc", Vector3(0, 1.475, -.135), .36, .66, 1.05, Color("2f55b8"), GOLD); _cape(r, "yt", Vector3(0, .990, .172), .24, .28, .52, Color("2f55b8"), GOLD, "Hips", true); return r
		"lady":
			r.scale = Vector3(.97, 1.03, .97); _cape(r, "lc", Vector3(0, 1.475, -.135), .36, .80, 1.25, Color("2a3f8a"), GOLD); _cape(r, "lt", Vector3(0, .990, .172), .18, .24, .66, Color("fbf3df"), GOLD, "Hips", true)
			_put(r, "UpperChest", "lf", func(t: Shape) -> void: t.fur(Vector3(0, 1.48, -.02), .155, .125, 22, .085, Color("fbf6ea"), .5)); _put(r, "Head", "lw", func(t: Shape) -> void: t.tube(Vector3(0, 1.70, .0), Vector3(0, 1.728, -.004), .106, .108, GOLD, 18); for a in 5: var q := PI * (.18 + a * .16); t.spike(Vector3(cos(q) * .106, 1.725, sin(q) * .106), Vector3(0, .055 + (.03 if a == 2 else 0.0), 0), .016, GOLD, 5)); _tail(r, "lh", Color(.70, .68, .66), .34); return r
	# hats, aprons, satchels and shawls make a crowd out of one body
	var apron: bool = role in ["smith", "baker", "keeper", "vendor", "alchemist"]
	if apron: var ac: Color = {"smith": Color("5a3a26"), "alchemist": Color("d8dccf")}.get(role, Color("f3ecdc")); var key := "ap%s" % ac.to_html(); _cape(r, key, Vector3(0, .990, .176), .30, .34, .46, ac, ac.darkened(.12), "Hips", true); _put(r, "UpperChest", key + "b", func(t: Shape) -> void: t.box(Vector3(0, 1.21, .152), Vector3(.24, .30, .010), ac); for s in [-1.0, 1.0]: t.tube(Vector3(s * .10, 1.35, .150), Vector3(s * .13, 1.475, .03), .010, .010, ac.darkened(.1), 5))
	if role == "smith": r.scale = Vector3(1.14, 1.03, 1.14); _beard(r, "smd", Color(.62, .58, .54), .13); return r
	if role == "baker": _put(r, "Head", "bh", func(t: Shape) -> void: t.tube(Vector3(0, 1.72, -.01), Vector3(0, 1.79, -.015), .108, .112, Color("fbf6ea"), 14); t.ball(Vector3(0, 1.82, -.015), Vector3(.14, .075, .14), Color("fbf6ea"), 12, 6)); return r
	if role == "priest": _cape(r, "pt", Vector3(0, .990, .172), .16, .20, .62, Color("dcb75c"), Color("fbf3df"), "Hips", true); return r
	match i % 6:
		0: # straw hat
			_put(r, "Head", "h0", func(t: Shape) -> void: t.tube(Vector3(0, 1.735, -.01), Vector3(0, 1.748, -.01), .235, .225, Color("e2c878"), 16); t.ball(Vector3(0, 1.742, -.01), Vector3(.225, .006, .225), Color("e2c878"), 16, 4); t.ball(Vector3(0, 1.745, -.01), Vector3(.118, .10, .125), Color("d8bb66"), 12, 6); t.tube(Vector3(0, 1.755, -.01), Vector3(0, 1.785, -.01), .121, .117, Color("b5544a"), 14))
		1: # flat cap
			var cc: Color = d2.darkened(.2); _put(r, "Head", "h1%d" % (i % 8), func(t: Shape) -> void: t.ball(Vector3(0, 1.755, -.01), Vector3(.128, .055, .140), cc, 12, 6); t.box(Vector3(0, 1.738, .125), Vector3(.17, .014, .09), cc.darkened(.15)))
		2: _put(r, "Hips", "sat", func(t: Shape) -> void: t.box(Vector3(.21, .92, .02), Vector3(.07, .20, .24), Color("8a5a34")); t.box(Vector3(.215, .97, .02), Vector3(.075, .10, .25), Color("6b4428"))); _put(r, "UpperChest", "strap", func(t: Shape) -> void: t.tube(Vector3(-.13, 1.46, .09), Vector3(.17, 1.10, .125), .014, .014, Color("6b4428"), 6))
		3: var sc: Color = d2; _put(r, "UpperChest", "sh%d" % (i % 8), func(t: Shape) -> void: t.tube(Vector3(0, 1.36, -.01), Vector3(0, 1.50, -.01), .215, .105, sc, 16); t.fur(Vector3(0, 1.365, -.01), .205, .185, 24, .05, sc.lightened(.12), .85))
		4: if female: _put(r, "Head", "kf%d" % (i % 8), func(t: Shape) -> void: t.ball(Vector3(0, 1.70, -.012), Vector3(.122, .115, .132), d2, 12, 7, .02)); 
	if female and i % 6 != 4: _tail(r, "th%d" % ((i * 5 + 2) % 6), h, .16 + (i % 3) * .10)
	elif not female and i % 4 == 1: _beard(r, "tb%d" % ((i * 5 + 2) % 6), h, .03 + (i % 3) * .035)
	return r
## A tool or load held in both hands or one.
static func hold(r: Rig, what: String) -> void:
	match what:
		"broom": _put(r, "RightHand", "broom", func(t: Shape) -> void: var c := Vector3(-.80, 1.44, -.04); t.tube(c + Vector3(-.50, 0, -.10), c + Vector3(.92, 0, .16), .014, .014, HIDE, 6); t.tube(c + Vector3(.92, 0, .16), c + Vector3(1.16, 0, .20), .03, .11, Color("d8b45a"), 8))
		"crate": var n := Kit.prop("crate", Vector3(0, .70, .46), 0, Vector3.ONE * .58); r.add_child(n); r.load_ = n
		"mug": _put(r, "RightHand", "mug", func(t: Shape) -> void: t.tube(Vector3(-.82, 1.40, .02), Vector3(-.82, 1.40, .14), .040, .044, Color("c9a877"), 9))
		"book": _put(r, "LeftHand", "book", func(t: Shape) -> void: t.box(Vector3(.83, 1.42, .02), Vector3(.20, .03, .16), Color("7a2f3c")); t.box(Vector3(.83, 1.44, .02), Vector3(.18, .02, .14), Color("f3ead2")))
