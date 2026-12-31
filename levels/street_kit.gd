class_name StreetKit
extends RefCounted
## The realistic street kit: walls, timber, stone, windows, doors, roofs, gutters, road, curbs and props, laid on the plots of StreetPlan.
## It keeps every footprint, floor height, roof shape and colour of the town, so any part of the city can be built from it:
##   StreetKit.new().build(parent, StreetPlan.plots(area), 0, 66, 122)      the plots, one of the eight avenues, and how much of it
## Surfaces are Poly Haven scans (CC0) painted in the town's colours; leaves, glass and decals are made here.

const TEX := "res://assets/slice/tex/"
## Average colour of each scan, from tools/slice_assets.py, how strongly it shows through the paint, relief, and extra roughness.
const SCAN := {"plaster": [Color("aba3a0"), 1.0, 1.0, .05], "timber": [Color("6d655a"), .85, 1.0, 0.0], "stone": [Color("b5a793"), .9, 1.1, 0.0], "roof": [Color("905739"), .75, 1.2, -.05], "cobble": [Color("958f84"), .85, 1.2, 0.0], "slab": [Color("bab79e"), .8, .7, 0.0], "plank": [Color("433122"), .45, .7, -.05]}
## How wet the ground is after the night's rain, and how much its tone wanders.
const WET := {"cobble": [1.0, 1.0], "slab": [.6, .5]}
const STONE := Color("d8cfbe")
const WOOD := Color("7d5638")
const IRON := Color("3a3d44")
const ZINC := Color("7f8a8c")
const TRIM := Color("f3ead8")
const PAINT := [Color("3f7a68"), Color("a8443a"), Color("3f649c"), Color("d9a03c"), Color("6b8f4e"), Color("4d8296")]
const PETAL := [Color("ec5f7d"), Color("ffc94d"), Color("fff6ec"), Color("e2483f"), Color("b77fd6")]
const EDGE := 6.35                     ## where the road stops and the pavement starts, from the middle of the avenue
const BODY := ["plaster", "timber", "plank", "stone", "slab", "roof"]     ## what throws a building's shadow; the rest is too thin to be missed
const WEAR := 4                        ## render layer the wear decals reach, so moss never lands on a passer-by
const LIFT_HIGH := .1                  ## height of the pavement
var LIFT := LIFT_HIGH

var rng := RandomNumberGenerator.new()
var _root: Node3D
var _mats := {}
var _m: KitMesh
var _near := true
var live := false                      ## in the real town: shops stand open, with a room inside; the street lies flat, as the town's does; what the town places itself is left to it
var furnish := Callable()              ## called while the street's small things are being set out
var _again := false                    ## making the same building a second time, for the view from down the street
var _tubs: Array = []
var solids: Array = []                  ## things to walk round: [middle, size, turn about the upright]
var _home := Transform3D()             ## where the building being made stands
var _decals: Array = []                ## picture, middle, size, way it faces, strength

## How the town's own builder turns this plot into a house: the boxes of its floors and the outline of its roof.
static func shape(q: Dictionary) -> Dictionary:
	var trim := .1 if q.base > 0 else 0.0; var w: float = q.w - trim; var d: float = q.d - trim; var up: float = q.tall; var y := 0.0
	var t := TownMesh.new(); t.raise_house(w, d, q.floors, q.roof, q.wall, true, q.seed, q.base); var f := t.facts; var o := {"storeys": [], "timber": f.timber, "along": f.along, "over": f.over}
	if q.base > 0: o.storeys.append({"y": 0.0, "h": q.base, "w": q.w, "d": q.d, "shop": true}); y = q.base
	for i in q.floors:
		o.storeys.append({"y": y * up, "h": StreetPlan.STOREY * up, "w": w, "d": d, "shop": false}); y += StreetPlan.STOREY
		if f.timber: w += .3; d += .3
	o["w"] = w; o["d"] = d; o["eave"] = f.eave * up; o["rise"] = f.rise * up; o["half"] = (w if f.along else d) / 2; o["length"] = d if f.along else w; return o

## `street` false: only the buildings, for a square that has its own ground.
func build(root: Node3D, plots: Array, avenue := 0, z0 := 66.0, z1 := 122.0, street := true) -> void:
	if live: LIFT = .035
	_root = root; rng.seed = 11; if _mats.is_empty(): _materials()
	var turn := Basis(Vector3.UP, TAU * avenue / 8)
	var kept := KitStore.key([plots, avenue, LIFT]) if live else ""; if not live or not KitStore.fetch(kept, self):
		var from := root.get_child_count(); for q in plots:
			_building(q, turn)
			if _near: _again = true; _building(q, turn); _again = false
		if live: KitStore.keep(kept, self, root.get_children().slice(from))
	if street: _street(turn, z0, z1); _things(turn, plots, z0, z1)
	_wear()

# ================================================================ materials
func mats() -> Array: return _mats.values()
func _materials() -> void:
	var fn := FastNoiseLite.new(); fn.frequency = .02; fn.fractal_octaves = 4; var nt := ImageTexture.create_from_image(_rgb(fn.get_seamless_image(256, 256)))
	for k in KitMesh.SIZE:
		if k == "shade": continue
		var m := ShaderMaterial.new(); _mats[k] = m
		if k == "clear": var g := StandardMaterial3D.new(); g.albedo_color = Color(.80, .88, .90, .10); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = .04; g.metallic_specular = .8; _mats[k] = g; continue
		if k in ["leaf", "cloth"]: m.shader = load("res://assets/slice/leaf.gdshader"); m.set_shader_parameter("sway", .012 if k == "leaf" else .035); continue
		m.set_shader_parameter("noise_tex", nt)
		if k == "glass": m.shader = load("res://assets/slice/window.gdshader"); continue
		m.shader = load("res://assets/slice/kit.gdshader"); var on: bool = SCAN.has(k) and ResourceLoader.exists(TEX + k + "_diff.jpg"); m.set_shader_parameter("has_scan", on)
		if not on: m.set_shader_parameter("rough_add", -.35 if k == "metal" else 0.0); continue
		for q in [["albedo_tex", "_diff"], ["normal_tex", "_nor"], ["arm_tex", "_arm"]]: m.set_shader_parameter(q[0], load(TEX + k + q[1] + ".jpg"))
		m.set_shader_parameter("mean", SCAN[k][0]); m.set_shader_parameter("contrast", SCAN[k][1]); m.set_shader_parameter("relief", SCAN[k][2]); m.set_shader_parameter("rough_add", SCAN[k][3])
		if WET.has(k): m.set_shader_parameter("wet", WET[k][0]); m.set_shader_parameter("vary", WET[k][1])
## Three different noises in one picture, with mipmaps.
func _rgb(i: Image) -> Image:
	i.convert(Image.FORMAT_L8); var o := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256: for x in 256: o.set_pixel(x, y, Color(i.get_pixel(x, y).r, i.get_pixel((x + 91) % 256, (y + 47) % 256).r, i.get_pixel((x + 170) % 256, (y + 133) % 256).r))
	o.generate_mipmaps(); return o

## Stone for the backdrop: the wall scan laid on from all sides, large enough to read from the street.
static func far_stone(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .9
	if ResourceLoader.exists(TEX + "stone_diff.jpg"): m.albedo_texture = load(TEX + "stone_diff.jpg"); m.normal_enabled = true; m.normal_texture = load(TEX + "stone_nor.jpg"); m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * .16; m.albedo_color = c * 1.35
	return m

func _show(m: KitMesh, p := Transform3D(), shadow := true, detail := false) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m.done(_mats); i.transform = p; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED if detail else GeometryInstance3D.GI_MODE_STATIC; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.layers = 1 | WEAR; if detail: i.add_to_group("slice_detail")
	_root.add_child(i); return i
func _shade(m: KitMesh, p: Transform3D, only: Array) -> void: var i := MeshInstance3D.new(); i.mesh = m.shade(only); i.transform = p; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; _root.add_child(i)
func _block_off(t: Transform3D, size: Vector3) -> void: if not _again: solids.append([t * Vector3(0, size.y / 2, 0), size, t.basis.get_euler().y])
func _decal(k: String, p: Vector3, size: Vector2, out: Vector3, a := .8) -> void:
	if _again: return
	var t := _home * _m.xf; _decals.append([k, t * p, size, (t.basis * out).normalized(), a])

# ================================================================ one building
func _building(q: Dictionary, turn: Basis) -> void:
	rng.seed = hash(q.c); var f := shape(q); _m = KitMesh.new(); _m.plain = _again; var home := Transform3D(Basis(Vector3.UP, q.yaw), q.c); var side: Vector3 = turn.inverse() * q.c; _near = absf(side.x) < 24.0; var trim: Color = PAINT[rng.randi() % PAINT.size()]
	_home = home
	for i in f.storeys.size():
		var s: Dictionary = f.storeys[i]; var ground: bool = i == 0; var stone: bool = ground and not s.shop and f.timber
		for k in 4: # front, right, back, left: each side is built looking along +Z and then turned into place
			var wide: float = s.w if k % 2 == 0 else s.d; var z: float = (s.d if k % 2 == 0 else s.w) / 2; _m.xf = Transform3D(Basis(Vector3.UP, k * PI / 2), Vector3(0, s.y, 0))
			_side(q, f, s, k, wide, z, ground, stone, trim, home)
		_m.xf = Transform3D()
		if i > 0 and not f.storeys[i - 1].shop and f.timber: _jetty(s, f.storeys[i - 1])
		if s.shop: _m.block("timber", Vector3(0, StreetPlan.SHOP_H + .05, 0), Vector3(s.w + .3, .3, s.d + .3), WOOD, .025, .85)
	_roof(q, f, home); _m.xf = Transform3D(); var parts := [_show(_m, home, false)]
	if _again or not _near: _shade(_m, home, BODY.map(func(k: String) -> String: return "shade" if k == "roof" and _again else k))      # the plain version casts for both, so carved edges are not paid for again in every shadow
	if _near: for p: MeshInstance3D in parts:
		p.add_to_group("slice_far" if _again else "slice_near")
		if not _again: p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED      # the plain version stands for the house in bounced light
	if _again: return
	if live and q.base > 0: _inside(q, home)
	if q.name != "": _sign_board(q, home)

## One side of one floor.
func _side(q: Dictionary, f: Dictionary, s: Dictionary, k: int, wide: float, z: float, ground: bool, stone: bool, trim: Color, home: Transform3D) -> void:
	var h: float = s.h; var hw := wide / 2; var up: float = q.tall; var holes := []; var wins := []; var col: Color = STONE if stone else q.wall; var mat := "stone" if stone else "plaster"; var deep := .34 if live and s.shop and k == 0 else .2; var front := k == 0; var door := 0.0; var has_door := false
	if s.shop:
		if front:
			door = StreetPlan.door_x(q.w); has_door = true; holes.append(Rect2(door - .85, 0, 1.7, StreetPlan.DOOR.y))
			for w in StreetPlan.shop_windows(q.w): var r := Rect2(w[0], StreetPlan.SILL, w[1] - w[0], StreetPlan.HEAD - StreetPlan.SILL); holes.append(r); wins.append([r, "shop"])
		elif k != 2 and _near: for x in [-hw * .45, hw * .4]: var r := Rect2(x - .4, 1.3, .8, 1.1); holes.append(r); wins.append([r, "small"])
	elif ground:
		if front:
			var t := RandomNumberGenerator.new(); t.seed = q.seed; t.randf(); door = (-.5 + t.randf()) * wide * .4; has_door = true; holes.append(Rect2(door - .6, 0, 1.2, 2.3 * up))
			for g in [-1.0, 1.0]: var x: float = g * wide * .33; if absf(x - door) > 1.5: var r := Rect2(x - .55, 1.0 * up, 1.1, 1.2 * up); holes.append(r); wins.append([r, "house"])
	else:
		var xs := [0.0]
		if front: var n := maxi(2, int(wide / 2.4)); xs = range(n).map(func(i: int) -> float: return lerpf(-hw + 1.1, hw - 1.1, float(i) / (n - 1)))
		elif k == 2: xs = [-wide * .25, wide * .25]
		for x in xs: var r := Rect2(x - .45, .95 * up, .9, 1.3 * up); holes.append(r); wins.append([r, "house"])
	var low := ground
	_m.wall(mat, -hw, hw, 0, h, z, col, holes, deep, func(y: float) -> float: return clampf(1.0 - (.62 * exp(-y / .45) if low else .10) - .22 * exp(-(h - y) / .25), 0, 1))
	for w in wins: _window(w[0], w[1], z, trim, f, front)
	if has_door: _door(door, z, 1.7 if s.shop else 1.2, StreetPlan.DOOR.y if s.shop else 2.3 * up, trim, s.shop)
	if ground: # stone foot, broken by the door
		var foot := .5 if not stone else .32; var from := -hw - .06
		var runs := [[from, door - (1.05 if s.shop else .75)], [door + (1.05 if s.shop else .75), hw + .06]] if has_door else [[from, hw + .06]]
		for r in runs: if r[1] - r[0] > .1: _courses(r[0], r[1], foot, z)
	if _near and ground and not stone: _quoins(hw, z, h)
	if f.timber and not ground: _frame(hw, z, h, holes, front)
	elif not ground and _near: _m.block("slab", Vector3(0, .02, z), Vector3(wide + .12, .16, .16), STONE, .03, .8)     # a string course marks the floor
	if _near and front:
		for i in 3: # only on bare plaster, never across a window or a door
			var size := Vector2(1.1, 1.5) * rng.randf_range(.6, 1.1)
			for t in 6:
				var at := Rect2(Vector2(rng.randf_range(-hw + .3, hw - .3 - size.x), rng.randf_range(.5, maxf(.6, h - .3 - size.y))), size)
				if not holes.any(func(r: Rect2) -> bool: return r.grow(.12).intersects(at)): _decal(["stain", "crack", "patch"][i], Vector3(at.get_center().x, at.get_center().y, z), size, Vector3.BACK, [.55, .7, .3][i]); break
	if _near and ground: for i in 2: _decal("moss", Vector3(rng.randf_range(-hw + .6, hw - .6), .32, z + .05), Vector2(rng.randf_range(1.0, 2.0), .7), Vector3.BACK, .65)
	if _near and k == 1 and hash(home.origin) % 3 == 0 and ground: _ivy(hw, z)

## The foot of a wall: two rows of cut blocks standing a little proud.
func _courses(x0: float, x1: float, h: float, z: float) -> void:
	if not _near: _m.block("slab", Vector3((x0 + x1) / 2, h / 2, z), Vector3(x1 - x0, h, .14), STONE.darkened(.12), .03, .5); return
	for r in 2:
		var x := x0; var y := h * (r + .5) / 2
		while x < x1 - .02:
			var L := minf(rng.randf_range(.45, .85), x1 - x)
			if x1 - x - L < .2: L = x1 - x
			_m.block("slab", Vector3(x + L / 2, y, z), Vector3(L - .012, h / 2 - .012, .14 + rng.randf_range(-.012, .02) + (.03 if r == 0 else 0.0)), _vary(STONE.darkened(.10), .07), .02, .45 + .3 * r); x += L
func _quoins(hw: float, z: float, h: float) -> void:
	var y := .5; var i := 0
	while y < h - .25:
		for g in [-1.0, 1.0]: var L := .46 if (i % 2 == 0) == (g > 0) else .28; _m.block("slab", Vector3(g * (hw - L / 2 + .025), y + .15, z - .02), Vector3(L, .29, .09), _vary(STONE, .06), .018, .9)
		y += .3; i += 1
func _vary(c: Color, n: float) -> Color: var k := 1.0 + rng.randf_range(-n, n); return Color(c.r * k * (1.0 + rng.randf_range(-n, n) * .3), c.g * k, c.b * k * (1.0 + rng.randf_range(-n, n) * .3))

## Timber framing: posts, rails and braces standing out from the plaster, never across a window.
func _frame(hw: float, z: float, h: float, holes: Array, front: bool) -> void:
	var o := z + .025; var c := WOOD
	var post := func(x: float, w: float) -> void: _m.beam("timber", Vector3(x, .1, o), Vector3(x, h, o), w, .1, _vary(c, .10), Vector3.BACK, .014, .85)
	post.call(-hw + .11, .24); post.call(hw - .11, .24); _m.beam("timber", Vector3(-hw - .06, .12, o), Vector3(hw + .06, .12, o), .26, .14, _vary(c, .08), Vector3.BACK, .02, .8); _m.beam("timber", Vector3(-hw, h - .08, o), Vector3(hw, h - .08, o), .18, .1, _vary(c, .08), Vector3.BACK, .014, .7)
	if not _near: return
	var sill: float = holes[0].position.y - .02; var last := -hw + .11
	for r: Rect2 in holes:
		for x in [r.position.x - .1, r.end.x + .1]: post.call(x, .15)
	var spans := []; for r: Rect2 in holes: spans.append([last, r.position.x - .1]); last = r.end.x + .1
	spans.append([last, hw - .11])
	for i in spans.size():
		var a: float = spans[i][0]; var b: float = spans[i][1]
		if b - a < .45: continue
		_m.beam("timber", Vector3(a, sill, o), Vector3(b, sill, o), .15, .085, _vary(c, .1), Vector3.BACK, .012, .85); var g := 1.0 if i < spans.size() / 2.0 else -1.0
		if front or b - a > 1.0: var foot := a if g > 0 else b; var head := foot + g * minf(b - a, 1.5); _m.beam("timber", Vector3(foot, .25, o - .004), Vector3(head, sill, o - .004), .14, .08, _vary(c, .1), Vector3.BACK, .012, .85)
	for r: Rect2 in holes: _m.beam("timber", Vector3(r.position.x - .1, sill, o), Vector3(r.end.x + .1, sill, o), .13, .085, _vary(c, .1), Vector3.BACK, .012, .8)
## An upper floor stands out over the one below on the ends of its joists.
func _jetty(s: Dictionary, below: Dictionary) -> void:
	var y: float = s.y; _m.quad("plank", Vector3(-s.w / 2, y, -s.d / 2), Vector3(s.w / 2, y, -s.d / 2), Vector3(s.w / 2, y, s.d / 2), Vector3(-s.w / 2, y, s.d / 2), Vector3.DOWN, WOOD.darkened(.2), [.6, .6, .6, .6])
	if not _near: return
	var n := int(s.w / .55); for i in n: _m.block("timber", Vector3(lerpf(-s.w / 2 + .15, s.w / 2 - .15, float(i) / (n - 1)), y - .08, below.d / 2 + .06), Vector3(.13, .16, .30), _vary(WOOD.darkened(.1), .1), .02, .7)

# ================================================================ openings
## Frame, bars, glass set back in the wall, a stone sill, shutters and flowers for a house.
func _window(r: Rect2, kind: String, z: float, trim: Color, f: Dictionary, front: bool) -> void:
	var a := r.position; var b := r.end; var c := r.get_center(); var g := z - .15; var fr := trim if kind == "shop" else TRIM; var t := .075; var w := r.size.x; var h := r.size.y
	_m.quad("clear" if live and kind == "shop" and not _again else "glass", Vector3(a.x, a.y, g - .02), Vector3(b.x, a.y, g - .02), Vector3(b.x, b.y, g - .02), Vector3(a.x, b.y, g - .02), Vector3.BACK, Color(.55 + rng.randf() * .4 if kind == "shop" else rng.randf() * .6, 0.0 if kind == "shop" else rng.randf_range(.2, .55), rng.randf()), [0.0 if kind == "shop" else 1.0, 0.0 if kind == "shop" else 1.0, 0.0 if kind == "shop" else 1.0, 0.0 if kind == "shop" else 1.0], Vector3.ZERO, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], Vector2(w, h))
	var bev := .012 if _near else 0.0
	for x in [a.x + t / 2, b.x - t / 2]: _m.block("plank", Vector3(x, c.y, g + .01), Vector3(t, h, .09), fr, bev, .9)
	for y in [a.y + t / 2, b.y - t / 2]: _m.block("plank", Vector3(c.x, y, g + .012), Vector3(w, t, .09), fr, bev, .85)
	var nx := maxi(2, roundi(w / (.62 if kind == "shop" else .45))); var ny := 2 if kind == "small" else 3
	if _near:
		for i in range(1, nx): _m.block("plank", Vector3(lerpf(a.x, b.x, float(i) / nx), c.y, g + .005), Vector3(.032 if kind != "shop" else .045, h, .045), fr, .006)
		for i in range(1, ny): if kind != "shop" or i == 2: _m.block("plank", Vector3(c.x, lerpf(a.y, b.y, float(i) / ny), g + .004), Vector3(w, .032, .04), fr, .006)
	else: _m.block("plank", Vector3(c.x, c.y, g + .005), Vector3(.05, h, .04), fr, 0.0)
	if kind == "shop":
		_m.block("timber", Vector3(c.x, a.y - .02, z + .1), Vector3(w + .3, .1, .5), WOOD, .02, .8); _m.block("timber", Vector3(c.x, b.y + .07, z + .01), Vector3(w + .3, .16, .14), WOOD, .02, .85)
		for x in [a.x - .07, b.x + .07]: _m.block("timber", Vector3(x, c.y, z + .01), Vector3(.14, h + .06, .1), WOOD, .015, .85)
		return
	_m.block("slab", Vector3(c.x, a.y - .045, z + .03), Vector3(w + .26, .09, .24), STONE, .02, .85)
	if not _near: return
	_decal("stain", Vector3(a.x + .1, a.y - .55, z), Vector2(.5, .95), Vector3.BACK, .5)
	if not f.timber or kind == "small": _m.block("slab", Vector3(c.x, b.y + .08, z - .02), Vector3(w + .3, .2, .11), STONE, .02, .85)
	if kind == "house" and front:
		var sw := w * .5; for q in [-1.0, 1.0]: _shutter(Vector3(c.x + q * (w / 2 + sw / 2 + .03), c.y, z + (.095 if f.timber else .05)), sw, h, trim, q)
		if rng.randf() < .7: _box(Vector3(c.x, a.y + .02, z + .2), w + .1)
func _shutter(c: Vector3, w: float, h: float, col: Color, q: float) -> void:
	var b := Basis(Vector3.UP, -q * rng.randf_range(.02, .14)); var n := 3; for i in n: _m.block("plank", c + b * Vector3((i - (n - 1) / 2.0) * w / n, 0, 0), Vector3(w / n - .008, h, .028), _vary(col, .05), .006, .85, b)
	for y in [-h * .33, h * .33]: _m.block("plank", c + b * Vector3(0, y, .022), Vector3(w - .03, .09, .022), col.darkened(.08), .006, .8, b); _m.block("metal", c + b * Vector3(-q * w * .35, y, .038), Vector3(w * .3, .03, .008), IRON, .002, .8, b)
## A box of flowers on the sill.
func _box(c: Vector3, w: float) -> void:
	_m.block("plank", c + Vector3(0, -.02, .02), Vector3(w, .2, .2), WOOD.lightened(.05), .012, .7); for g in [-.35, .35]: _m.block("metal", c + Vector3(w * g, -.15, .0), Vector3(.025, .08, .2), IRON, .004)
	_plant(c + Vector3(0, .08, .02), Vector3(w * .48, .15, .12), int(w * 95), int(w * 17))
## A bank of leaves and flowers: every leaf is there.
func _plant(c: Vector3, r: Vector3, leaves: int, flowers: int, green := Color("5f9440")) -> void:
	var after := rng.state; var big := 1.0      # its own run of luck, so whatever is built next does not depend on how many leaves there are
	if _again: leaves = leaves / 4; flowers = flowers / 2; big = 1.7
	for i in leaves:
		var p := Vector3(rng.randf_range(-1, 1), rng.randf_range(-.5, 1), rng.randf_range(-1, 1)); p *= .6 + .4 / maxf(1.0, p.length()); var d := (p + Vector3(0, .5, 0)).normalized(); _leaf(c + p * r, d, rng.randf_range(.05, .095) * big, _vary(green, .28))
	var pc: Color = PETAL[rng.randi() % PETAL.size()]; var p2: Color = PETAL[rng.randi() % PETAL.size()]
	for i in flowers:
		var a := rng.randf() * TAU; var e := rng.randf_range(.15, 1.0); var d := Vector3(cos(a) * cos(e), sin(e), absf(sin(a)) * cos(e)); _flower(c + Vector3(rng.randf_range(-.95, .95) * r.x, 0, 0) + d * Vector3(.06, r.y * 1.25, r.z * 1.3), d, rng.randf_range(.032, .05) * sqrt(big), _vary(pc if i % 3 else p2, .08))
	rng.state = after; rng.randf()
func _leaf(p: Vector3, d: Vector3, L: float, col: Color) -> void:
	var x := d.cross(Vector3(rng.randf() - .5, rng.randf() - .5, rng.randf() - .5)).normalized() * L * .34; var tip := p + d * L + Vector3(0, -L * .3, 0); var n := x.cross(d).normalized(); if n.y < 0: n = -n
	_m.quad("leaf", p, p + d * L * .5 + x, tip, p + d * L * .5 - x, n, col, [1.0, .5, 0.0, .5])
func _flower(p: Vector3, d: Vector3, r: float, col: Color) -> void:
	var x := d.cross(Vector3(.3, 1, .2)).normalized(); var y := d.cross(x); for i in 5: var a := TAU * i / 5; var u := x * cos(a) + y * sin(a); var v := x * cos(a + .62) + y * sin(a + .62); var w := x * cos(a - .62) + y * sin(a - .62); _m.quad("leaf", p, p + w * r * .7 + d * r * .2, p + u * r + d * r * .3, p + v * r * .7 + d * r * .2, d, col, [.6, .3, .2, .3])
	_m.quad("leaf", p + d * .012 + x * r * .25, p + d * .012 + y * r * .25, p + d * .012 - x * r * .25, p + d * .012 - y * r * .25, d, Color("f0b429"), [.6, .6, .6, .6])
func _ivy(hw: float, z: float) -> void:
	for t in 5:
		var p := Vector2(rng.randf_range(hw * .3, hw * .75), .1); var a := PI / 2 + rng.randf_range(-.5, .4)
		for i in 26:
			var n := p + Vector2(cos(a), sin(a)) * .15; a = lerpf(a, PI / 2 + rng.randf_range(-1.0, 1.0), .4); _m.beam("timber", Vector3(p.x, p.y, z + .015), Vector3(n.x, n.y, z + .015), .018, .018, WOOD.darkened(.2), Vector3.BACK, 0.0, .7); p = n
			for k in 9: var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * .24; _leaf(Vector3(p.x + o.x, p.y + o.y, z + rng.randf_range(.02, .08)), Vector3(o.x, -.12, .13).normalized(), rng.randf_range(.07, .13), _vary(Color("4f8238"), .28))

## A planked door on iron straps, set back in a frame, with a worn step.
func _door(x: float, z: float, w: float, h: float, col: Color, shop: bool) -> void:
	var g := z - .15; var n := roundi(w / .19)
	if live and shop and not _again: # it stands open, against the wall inside
		var was := _m.xf; _m.xf = was * Transform3D(Basis(Vector3.UP, PI / 2 + .10), Vector3(x - w / 2 - .02, 0, z - .34))
		for i in n: _m.block("plank", Vector3((i + .5) * w / n, h / 2 + .03, 0), Vector3(w / n - .006, h - .06, .05), _vary(col, .06), .008, .8)
		for y in [.32, h * .5, h - .4]: _m.block("metal", Vector3(w * .42, y, -.032), Vector3(w * .8, .055, .012), IRON, .004, .8)
		_m.xf = was; _door_frame(x, z, w, h, shop); return
	for i in n: _m.block("plank", Vector3(x - w / 2 + (i + .5) * w / n, h / 2 + .03, g), Vector3(w / n - .006, h - .06, .05), _vary(col, .06), .008, .8 if i % 3 else .7)
	for y in [.32, h * .5, h - .4]: _m.block("metal", Vector3(x - w * .08, y, g + .032), Vector3(w * .8, .055, .012), IRON, .004, .8); for i in 4: _m.block("metal", Vector3(x - w * .42 + i * w * .22, y, g + .042), Vector3(.024, .024, .012), IRON.lightened(.1), .005)
	_m.tube("metal", Vector3(x + w * .36, h * .43, g + .035), Vector3(x + w * .36, h * .43, g + .06), .035, Color("8a6a32"), Vector3.RIGHT, 0, TAU, 10); _m.tube("metal", Vector3(x + w * .36, h * .43 - .07, g + .07), Vector3(x + w * .36, h * .43 + .07, g + .07), .012, Color("a8833f"))
	if shop and _near: _m.quad("glass", Vector3(x - w * .28, h * .62, g + .03), Vector3(x + w * .28, h * .62, g + .03), Vector3(x + w * .28, h * .86, g + .03), Vector3(x - w * .28, h * .86, g + .03), Vector3.BACK, Color(.7, 0, .4), [0.0, 0.0, 0.0, 0.0], Vector3.ZERO, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], Vector2(w * .56, h * .24))
	if shop and _near: for q in [-.3, 0.0, .3]: _m.block("plank", Vector3(x + w * q, h * .74, g + .035), Vector3(.045, h * .27, .03), col.darkened(.1), .006)
	if shop and _near: for y in [h * .61, h * .87]: _m.block("plank", Vector3(x, y, g + .035), Vector3(w * .64, .05, .03), col.darkened(.1), .006)
	_door_frame(x, z, w, h, shop)
func _door_frame(x: float, z: float, w: float, h: float, shop: bool) -> void:
	for q in [-1.0, 1.0]: _m.block("timber" if shop else "slab", Vector3(x + q * (w / 2 + .09), h / 2, z), Vector3(.2, h, .16), WOOD if shop else STONE, .02, .7)
	_m.block("timber" if shop else "slab", Vector3(x, h + .11, z), Vector3(w + .44, .24, .2), WOOD if shop else STONE, .025, .8)
	if live: _m.block("slab", Vector3(x, .02, z + .18), Vector3(w + .4, .06, 1.1), STONE.darkened(.06), .02, .7); return
	if _near: _block_off(_home * _m.xf * Transform3D(Basis(), Vector3(x, 0, z + .3)), Vector3(w + .4, .18, .95)); _block_off(_home * _m.xf * Transform3D(Basis(), Vector3(x, 0, z + .95)), Vector3(w + .7, .1 + LIFT / 2, .45))
	_m.block("slab", Vector3(x, .09, z + .3), Vector3(w + .4, .18, .95), STONE.darkened(.06), .035, .7); _m.block("slab", Vector3(x, .05, z + .95), Vector3(w + .7, .1 + LIFT, .45), STONE.darkened(.1), .035, .65)

## Fired clay under a high sun: the town's colours, a little less loud.
func calm(c: Color) -> Color: return Color.from_hsv(c.h, c.s * .78, c.v * .92) if live else c
# ================================================================ roofs
## Rows of tiles laid one over the next, ridge tiles, boards, rafter ends, gutters and pipes, chimney, dormer.
func _roof(q: Dictionary, f: Dictionary, home: Transform3D) -> void:
	var hw: float = f.half; var hl: float = f.length / 2; var rh: float = f.rise; var o: float = f.over; var y: float = f.eave; var turn := Basis() if f.along else Basis(Vector3.UP, PI / 2); _m.xf = Transform3D(turn, Vector3(0, y, 0)); var col: Color = calm(q.roof); var drop := o * rh / hw
	for s in [-1.0, 1.0]:
		var low := Vector3(s * (hw + o), -drop + .2, 0); var top := Vector3(0, rh + .2, 0); _slope(low, top, hl + o, s, col)
		_m.quad("plank", Vector3(s * (hw + o), -drop, -hl - o), Vector3(s * (hw + o), -drop, hl + o), Vector3(0, rh, hl + o), Vector3(0, rh, -hl - o), Vector3(-s * .1, -1, 0), WOOD.darkened(.1), [.7, .7, .7, .7], Vector3.BACK)
		_m.beam("timber", Vector3(s * (hw + o - .02), -drop + .07, -hl - o), Vector3(s * (hw + o - .02), -drop + .07, hl + o), .15, .05, WOOD, Vector3.RIGHT, .01, .7)
		for g in [-1.0, 1.0]: _m.beam("plank", Vector3(s * (hw + o), -drop + .07, g * (hl + o)), Vector3(0, rh + .07, g * (hl + o)), .26, .05, TRIM if not f.timber else WOOD.lightened(.05), Vector3.BACK, .01, .8)
		if not _near: continue
		var n := int((hl + o) * 2 / .6); var slope := Vector3(-s * hw, rh, 0).normalized(); for i in n: var z := lerpf(-hl, hl, (i + .5) / n); var e := Vector3(s * (hw + o - .1), -drop - .03 + .1 * rh / hw, z); _m.beam("timber", e, e + slope * (o + .15), .09, .11, _vary(WOOD, .1), Vector3.BACK, .012, .65)
		_gutter(s, hw + o + .07, -drop + .07, hl + o, f, y, hw)
	# ridge
	var L := hl + o; var k := ceili(L * 2 / (.42 if _near else 1.6)); for i in k: var z := lerpf(-L, L, float(i) / k); _m.tube("roof", Vector3(0, rh + .17, z - .02), Vector3(0, rh + .19, z + L * 2 / k), .135, _vary(col.darkened(.06), .07), Vector3.RIGHT, -PI, 0, 6, .85)
	# gables
	for g in [-1.0, 1.0]:
		var z: float = g * hl; var rows := 5; for i in rows: var a := float(i) / rows; var b := float(i + 1) / rows; _m.quad("plaster", Vector3(-hw * (1 - a), rh * a, z), Vector3(hw * (1 - a), rh * a, z), Vector3(hw * (1 - b), rh * b, z), Vector3(-hw * (1 - b), rh * b, z), Vector3(0, 0, g), q.wall, [.9, .9, .85, .85] if i < 4 else [.85, .85, .6, .6])
		if not f.timber: continue
		var F := Vector3(0, 0, g); var p: float = z + g * .025; _m.beam("timber", Vector3(-hw, .1, p), Vector3(hw, .1, p), .24, .14, WOOD, F, .02, .8)
		if not _near: continue
		_m.beam("timber", Vector3(0, rh * .62, p), Vector3(0, rh * .97, p), .16, .09, _vary(WOOD, .1), F); _m.beam("timber", Vector3(-hw * .38, rh * .6, p), Vector3(hw * .38, rh * .6, p), .16, .1, _vary(WOOD, .1), F)
		for s in [-1.0, 1.0]: _m.beam("timber", Vector3(s * hw * .97, .15, p - g * .004), Vector3(0, rh * .985, p - g * .004), .17, .09, _vary(WOOD, .08), F); _m.beam("timber", Vector3(s * hw * .36, .1, p), Vector3(s * hw * .36, rh * .6, p), .15, .09, _vary(WOOD, .1), F); _m.beam("timber", Vector3(s * hw * .36, rh * .42, p - g * .006), Vector3(s * hw * .74, .15, p - g * .006), .13, .08, _vary(WOOD, .1), F)
	if f.along: # the window in the gable: the wall is not cut here, so frame and glass stand on it
		_m.xf = Transform3D(Basis(), Vector3(0, y, 0)); _window(Rect2(-.42, rh * .32 - .55, .84, 1.1), "gable", hl + .20, TRIM, f, false); _m.xf = Transform3D(turn, Vector3(0, y, 0))
	# chimney
	var cx := hw * .5; var cz := hl * .4; var ct := rh * 1.2; _m.block("stone", Vector3(cx, (rh * .3 + ct) / 2, cz), Vector3(.8, ct - rh * .3, .8), Color("c08a70"), .03, .75); _m.block("stone", Vector3(cx, ct, cz), Vector3(1.0, .16, 1.0), STONE, .03, .6); _m.block("stone", Vector3(cx, ct - .2, cz), Vector3(.9, .1, .9), Color("c08a70"), .02, .7)
	if _near: for i in 2: _m.tube("roof", Vector3(cx, ct + .08, cz - .2 + i * .4), Vector3(cx, ct + .5, cz - .2 + i * .4), .13, Color("b9694a"), Vector3.RIGHT, 0, TAU, 10, .7, true, .1)
	# lead where the chimney meets the tiles
	if _near: var ry := rh * (1 - cx / hw) + .2; for g in [-1.0, 1.0]: _m.beam("metal", Vector3(cx - .44, ry + .44 * rh / hw + .06, cz + g * .41), Vector3(cx + .44, ry - .44 * rh / hw + .06, cz + g * .41), .16, .02, ZINC, Vector3(0, 0, g), .004, .7)
	if not f.along and hw > 2.6: _dormer(q, y, rh, hw)
	_m.xf = Transform3D()
## One side of a roof. Every row overlaps the one below, so the edge of the roof is stepped as a real one is.
func _slope(low: Vector3, top: Vector3, half: float, s: float, col: Color) -> void:
	var L := low.distance_to(top); var up := (top - low) / L; var n := Vector3(s * up.y, absf(up.x), 0).normalized(); var rows := ceili(L / .25) if _near else 1; var cols := ceili(half * 2 / 1.0) if _near else 1; var z: float = KitMesh.SIZE.roof; var e := L / rows; var shift := rng.randf(); var after := rng.state
	if _again: # every row stays, so the roof looks the same from down the street; its shadow comes from one flat sheet just under the tiles
		cols = ceili(cols / 2.0); var h := Vector3(0, 0, half); _m.quad("shade", low - h, low + h, top + h, top - h, n, col)
	for i in rows:
		var a := low + up * (i * e) + n * (.045 if _near else 0.0)
		var b := low + up * minf(L, (i + 1) * e + .02) + n * .012; var butt := a - n * .035; var moss := 1.0 - .4 * exp(-i * .5)
		for j in cols:
			var z0 := lerpf(-half, half, float(j) / cols); var z1 := lerpf(-half, half, float(j + 1) / cols); var c := _vary(col, .055); var w := moss - rng.randf() * .12
			var uv := [Vector2(z0 * -s / z + shift, -i * e / z), Vector2(z1 * -s / z + shift, -i * e / z), Vector2(z1 * -s / z + shift, -(i + 1) * e / z), Vector2(z0 * -s / z + shift, -(i + 1) * e / z)]
			_m.quad("roof", a + Vector3(0, 0, z0), a + Vector3(0, 0, z1), b + Vector3(0, 0, z1), b + Vector3(0, 0, z0), n, c, [w, w, w, w], Vector3(0, 0, -s), uv)
			if _near: _m.quad("roof", a + Vector3(0, 0, z0), a + Vector3(0, 0, z1), butt + Vector3(0, 0, z1), butt + Vector3(0, 0, z0), -up, c.darkened(.35), [.6, .6, .5, .5])
		if _near: for g in [-1.0, 1.0]: _m.quad("roof", a + Vector3(0, 0, g * half), b + Vector3(0, 0, g * half), b - n * .09 + Vector3(0, 0, g * half), a - n * .12 + Vector3(0, 0, g * half), Vector3(0, 0, g), col.darkened(.2), [.7, .7, .6, .6])
	rng.state = after; rng.randf()
func _gutter(s: float, x: float, y: float, L: float, f: Dictionary, eave: float, hw: float) -> void:
	_m.tube("metal", Vector3(s * x, y, -L), Vector3(s * x, y, L), .075, ZINC, Vector3.RIGHT, 0, PI, 7, .75, true)
	for g in [-1.0, 1.0]: _m.block("metal", Vector3(s * x, y - .03, g * L), Vector3(.14, .08, .012), ZINC, .003)
	var n := int(L * 2 / .9); for i in n: _m.tube("metal", Vector3(s * x, y, lerpf(-L + .2, L - .2, float(i) / (n - 1)) - .012), Vector3(s * x, y, lerpf(-L + .2, L - .2, float(i) / (n - 1)) + .012), .084, IRON, Vector3.RIGHT, 0, PI, 7)
	# down the corner of the building to a shoe above the pavement, stepping in with every floor
	var z := L - .55; var at := Vector3(s * x, y - .07, z); var full: Array = f.storeys; var side := func(st: Dictionary) -> float: return (st.w if f.along else st.d) / 2 + .13
	var p := Vector3(s * float(side.call(full[-1])), y - .55, z); _m.tube("metal", at, p, .045, ZINC, Vector3.BACK, 0, TAU, 8, .75)
	for i in range(full.size() - 1, -1, -1):
		var x1: float = s * side.call(full[i]); var foot: float = full[i].y - eave + (.25 if i > 0 else .35); var b := Vector3(x1, foot, z); _m.tube("metal", p, b, .045, ZINC, Vector3.BACK, 0, TAU, 8, .75); for h in [.3, .75]: var c := p.lerp(b, h); _m.block("metal", c, Vector3(.13, .035, .13), IRON, .004)
		if i > 0: p = Vector3(s * side.call(full[i - 1]), full[i].y - eave - .22, z); _m.tube("metal", b, p, .045, ZINC, Vector3.BACK, 0, TAU, 8, .75)
		else: _m.tube("metal", b, b + Vector3(s * .16, -.12, 0), .045, ZINC, Vector3.BACK, 0, TAU, 8, .6)
func _dormer(q: Dictionary, y: float, rh: float, hw: float) -> void:
	_m.xf = Transform3D(Basis(), Vector3(0, y, 0)); var c := Vector3(0, rh * .34, hw * .72); _m.block("plaster", c, Vector3(1.6, 1.6, 1.8), q.wall, 0.0, .85); _window(Rect2(-.4, c.y - .5, .8, 1.0), "gable", c.z + .9 + .16, TRIM, {"timber": true}, false); _m.tri("plaster", c + Vector3(-.95, .7, .9), c + Vector3(.95, .7, .9), c + Vector3(0, 1.6, .9), Vector3.BACK, q.wall)
	for s in [-1.0, 1.0]:
		_m.xf = Transform3D(Basis(), Vector3(0, y, 0) + c + Vector3(0, .62, -.1)); _slope(Vector3(s * 1.1, 0, 0), Vector3(0, 1.12, 0), 1.2, s, calm(q.roof)); _m.beam("plank", Vector3(s * 1.1, -.08, 1.2), Vector3(0, 1.06, 1.2), .18, .04, TRIM, Vector3.BACK, .01, .85)
		if _near: _m.xf = Transform3D(Basis(), Vector3(0, y, 0)); _m.block("timber", c + Vector3(s * .76, 0, .9), Vector3(.12, 1.6, .08), WOOD, .012, .85)

# ================================================================ shop signs and awnings
## The room behind a shop's front, when it can be walked into: plaster, boards and beams. Counters and shelves are the town's.
func _inside(q: Dictionary, home: Transform3D) -> void:
	_m = KitMesh.new(); _m.indoors = true; var th := .34; var hw: float = q.w / 2 - th; var hd: float = q.d / 2 - th; var h := StreetPlan.SHOP_H; var col := Color("ecd9b6"); var dx := StreetPlan.door_x(q.w)
	var even := func(y: float) -> float: return clampf(1.0 - .35 * exp(-y / .3), 0, 1)
	var holes := [Rect2(-dx - .85, 0, 1.7, StreetPlan.DOOR.y)]; for w in StreetPlan.shop_windows(q.w): holes.append(Rect2(-w[1], StreetPlan.SILL, w[1] - w[0], StreetPlan.HEAD - StreetPlan.SILL))
	_m.xf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); _m.wall("plaster", -hw, hw, 0, h, -hd, col, holes, .01, even)
	_m.xf = Transform3D(); _m.wall("plaster", -hw, hw, 0, h, -hd, col, [], .01, even)
	for s in [-1.0, 1.0]: _m.xf = Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3.ZERO); _m.wall("plaster", -hd, hd, 0, h, -hw, col, [], .01, even)
	_m.xf = Transform3D(); var n := int(hd * 2 / .24); for i in n: _m.block("plank", Vector3(0, .012, lerpf(-hd, hd, (i + .5) / n)), Vector3(hw * 2, .03, hd * 2 / n - .006), _vary(Color("a87a4e"), .10), .003, .8)
	_m.quad("plank", Vector3(-hw, h - .02, -hd), Vector3(hw, h - .02, -hd), Vector3(hw, h - .02, hd), Vector3(-hw, h - .02, hd), Vector3.DOWN, WOOD.lightened(.05), [.8, .8, .8, .8], Vector3.RIGHT)
	n = int(hw * 2 / 1.5); for i in n: _m.block("timber", Vector3(lerpf(-hw, hw, (i + .5) / n), h - .14, 0), Vector3(.18, .22, hd * 2), _vary(WOOD, .08), .015, .8)
	_m.block("plank", Vector3(0, .09, -hd + .015), Vector3(hw * 2, .16, .03), WOOD, .006, .7); for s in [-1.0, 1.0]: _m.block("plank", Vector3(s * (hw - .015), .09, 0), Vector3(.03, .16, hd * 2), WOOD, .006, .7)
	_show(_m, home, false, true)
func _sign_board(q: Dictionary, home: Transform3D) -> void:
	_m = KitMesh.new(); var hd: float = q.d / 2; var title: String = q.name; var fl := minf(q.w - 3.6, title.length() * .30 + .8); _m.block("plank", Vector3(.95, 3.32, hd + .06), Vector3(fl, .6, .06), Color("5a3a28"), .015, .85)
	for y in [3.03, 3.61]: _m.block("timber", Vector3(.95, y, hd + .08), Vector3(fl + .08, .06, .1), WOOD.lightened(.1), .012, .9)
	var l := Label3D.new(); l.text = title.to_upper(); l.font = preload("res://assets/fonts/sys.ttf"); l.font_size = 100; l.pixel_size = .0036; l.modulate = Color(1.0, .86, .50); l.outline_size = 10; l.outline_modulate = Color(.12, .07, .03); l.shaded = true; l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS; l.transform = home * Transform3D(Basis(), Vector3(.95, 3.32, hd + .10)); _root.add_child(l)
	# the hanging board on its bracket
	var x := StreetPlan.door_x(q.w) + 1.2; _m.tube("metal", Vector3(x, 3.75, hd), Vector3(x, 3.75, hd + 1.4), .022, IRON); _m.tube("metal", Vector3(x, 3.35, hd), Vector3(x, 3.75, hd + .55), .016, IRON)
	for z in [.55, 1.2]: _m.tube("metal", Vector3(x, 3.75, hd + z), Vector3(x, 3.5, hd + z), .008, IRON, Vector3.RIGHT, 0, TAU, 5)
	_m.block("plank", Vector3(x, 3.12, hd + .875), Vector3(.05, .76, .95), Color("6b4630"), .015); _m.block("plank", Vector3(x, 3.12, hd + .875), Vector3(.064, .62, .81), Color("f3e6c8"), .01, .85); _m.block("plank", Vector3(x, 3.12, hd + .875), Vector3(.072, .3, .3), q.roof, .02, .9, Basis(Vector3.RIGHT, PI / 4))
	# a lantern by the door
	var p := Vector3(StreetPlan.door_x(q.w) - 1.25, 2.3, hd + .24); _m.block("metal", p + Vector3(0, 0, -.12), Vector3(.03, .03, .26), IRON, .004); _m.tube("metal", p + Vector3(0, .13, 0), p + Vector3(0, .24, 0), .12, IRON, Vector3(1, 0, 1), 0, TAU, 4, 1.0, false, .02); _m.quad("glass", p + Vector3(-.07, -.14, .07), p + Vector3(.07, -.14, .07), p + Vector3(.07, .13, .07), p + Vector3(-.07, .13, .07), Vector3.BACK, Color(1, 0, .5), [1.0, 1.0, 1.0, 1.0], Vector3.ZERO, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], Vector2(.3, .3))
	for a in [-1.0, 1.0]: for b in [-1.0, 1.0]: _m.block("metal", p + Vector3(a * .08, 0, b * .08), Vector3(.016, .28, .016), IRON, .002)
	_m.block("metal", p + Vector3(0, -.15, 0), Vector3(.2, .025, .2), IRON, .004)
	if q.awning.a > 0: _awning(q, hd)
	# tubs of flowers under the window
	for w in StreetPlan.shop_windows(q.w): var c: float = (w[0] + w[1]) / 2; for i in 2: _tub(Vector3(c - .5 + i, LIFT, hd + .5), home)
	_show(_m, home, false, true); _shade(_m, home, ["plank", "timber", "cloth"])
## Flowers for boxes and pots that stand somewhere else, all in one piece: [where, middle, size, leaves, flowers].
func pots(qs: Array) -> MeshInstance3D:
	var mid: Vector3 = qs[0][0].origin; _m = KitMesh.new()
	for q in qs: _m.xf = Transform3D(Basis(), -mid) * q[0]; _plant(q[1], q[2], q[3], q[4])
	return _show(_m, Transform3D(Basis(), mid), false, true)
func _tub(c: Vector3, home: Transform3D) -> void: _tubs.append(home * Transform3D(Basis(Vector3.UP, rng.randf_range(-.04, .04)), c)); _block_off(home * Transform3D(Basis(), c), Vector3(.95, .5, .45)); _plant(c + Vector3(0, .46, 0), Vector3(.40, .22, .17), 150, 20)
## Striped canvas that sags between its ribs, with a cut edge.
func _awning(q: Dictionary, hd: float) -> void:
	var x0 := StreetPlan.door_x(q.w) + 1.25; var n := int((q.w / 2 - x0) / .3); var P := func(x: float, t: float) -> Vector3: return Vector3(x, 2.98 - .55 * t - .07 * sin(PI * t) , hd + .06 + 1.3 * t)
	for i in n:
		var a := x0 + i * .3; var b := a + .3; var col: Color = q.awning if i % 2 else Color("fbf6ea")
		for t in 5: var u := t / 5.0; var v := (t + 1) / 5.0; _m.quad("cloth", P.call(a, u), P.call(b, u), P.call(b, v), P.call(a, v), Vector3(0, 1, .4), _vary(col, .02), [1.0, 1.0, 1.0, 1.0])
		var e: Vector3 = P.call(a, 1); var g: Vector3 = P.call(b, 1); _m.quad("cloth", e, g, g - Vector3(0, .13, 0), e - Vector3(0, .13, 0), Vector3.BACK, col, [1.0, 1.0, .8, .8]); _m.tri("cloth", e - Vector3(0, .13, 0), g - Vector3(0, .13, 0), (e + g) / 2 - Vector3(0, .24, 0), Vector3.BACK, col, [.8, .8, .5])
	for x in [x0 + .02, x0 + n * .3 - .02]: _m.tube("metal", Vector3(x, 2.4, hd + .02), Vector3(x, 2.42, hd + 1.33), .016, IRON); _m.tube("metal", Vector3(x, 2.94, hd + .04), Vector3(x, 2.40, hd + 1.33), .016, IRON)

# ================================================================ road, curbs, pavement
func _street(turn: Basis, z0: float, z1: float) -> void:
	rng.seed = 5; _near = true; _m = KitMesh.new(); var at := Transform3D(turn, Vector3.ZERO); _home = at; var stone := Color("9c9489"); var hw := EDGE - .4
	# the road rises to its middle so rain runs to the sides; cart wheels have polished two tracks
	var top := func(x: float) -> float: return .025 * (1.0 - pow(x / hw, 2.0)) - (.008 if live else .02)     # feet stand at 0, so the crown is slight
	var w := func(x: float) -> float: return 1.0 - .35 * exp(-pow((absf(x) - 1.5) / .35, 2.0)) - .45 * pow(absf(x) / hw, 8.0)
	var xs := []; for i in 21: xs.append(lerpf(-hw, hw, i / 20.0))
	var n := int(z1 - z0) + 1; for j in n:
		var a := z0 + j * (z1 - z0) / n; var b := z0 + (j + 1) * (z1 - z0) / n
		for i in 20: _m.quad("cobble", Vector3(xs[i], top.call(xs[i]), a), Vector3(xs[i + 1], top.call(xs[i + 1]), a), Vector3(xs[i + 1], top.call(xs[i + 1]), b), Vector3(xs[i], top.call(xs[i]), b), Vector3.UP, stone, [w.call(xs[i]), w.call(xs[i + 1]), w.call(xs[i + 1]), w.call(xs[i])])
	for s in [-1.0, 1.0]:
		# a stone channel, then curb stones laid one by one
		_m.quad("slab", Vector3(s * hw, -.02, z0), Vector3(s * hw, -.02, z1), Vector3(s * (hw + .2), -.05, z1), Vector3(s * (hw + .2), -.05, z0), Vector3.UP, stone.darkened(.12), [.5, .5, .4, .4]); _m.quad("slab", Vector3(s * (hw + .2), -.05, z0), Vector3(s * (hw + .2), -.05, z1), Vector3(s * (hw + .42), -.02, z1), Vector3(s * (hw + .42), -.02, z0), Vector3.UP, stone.darkened(.12), [.35, .35, .3, .3])
		var z := z0
		while z < z1: var L := rng.randf_range(.8, 1.25); _m.block("slab", Vector3(s * (EDGE + .11) + rng.randf_range(-.008, .008), LIFT / 2 - .06 + rng.randf_range(-.007, .007), z + L / 2), Vector3(.24, LIFT + .14, L - .012), _vary(Color("bdb5a7"), .08), .03, .75); z += L
		_m.quad("cobble", Vector3(s * EDGE, LIFT - .035, z0), Vector3(s * EDGE, LIFT - .035, z1), Vector3(s * 8.8, LIFT - .035, z1), Vector3(s * 8.8, LIFT - .035, z0), Vector3.UP, stone.darkened(.35), [.5, .5, .5, .5])     # what shows in the joints
		# paving slabs up to the houses
		var x := EDGE + .23; var row := 0
		for wide in [.75, .85, .75]:
			z = z0 - rng.randf() * .5
			while z < z1: var L := rng.randf_range(.7, 1.3); _m.block("slab", Vector3(s * (x + wide / 2), LIFT - .05 + rng.randf_range(-.005, .004), z + L / 2), Vector3(wide - .012, .1, L - .012), _vary(Color("c4baa9"), .09), .012, .92 - row * .08); z += L
			x += wide; row += 1
		_m.quad("cobble", Vector3(s * x, LIFT - .025, z0), Vector3(s * x, LIFT - .025, z1), Vector3(s * 46, LIFT - .025, z1), Vector3(s * 46, LIFT - .025, z0), Vector3.UP, stone.darkened(.05), [.75, .75, .7, .7])
		z = z0 + 6; while z < z1: _drain(Vector3(s * (hw + .2), -.03, z)); z += 14.0
	for i in 16: _decal(["patch", "stain", "crack"][i % 3], Vector3(rng.randf_range(-5, 5), .05, rng.randf_range(z0 + 2, z1 - 2)), Vector2(1.6, 2.2) * rng.randf_range(.7, 1.3), Vector3.UP, .5)
	for i in 14: _decal("moss", Vector3((1 if i % 2 else -1) * (EDGE - .1), .02, rng.randf_range(z0 + 1, z1 - 1)), Vector2(.7, rng.randf_range(1.2, 2.4)), Vector3.UP, .7)
	# weeds where nobody walks: along the walls and in the joints of the curb
	for i in 60: var s := 1.0 if i % 2 else -1.0; var p := Vector3(s * (8.55 if i % 3 else EDGE + .24), LIFT - .02, rng.randf_range(z0, z1)); for k in 9: var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(.7, 1.6), rng.randf_range(-1, 1)).normalized(); _leaf(p + Vector3(rng.randf_range(-.05, .05), 0, rng.randf_range(-.08, .08)), d, rng.randf_range(.07, .16), _vary(Color("7a9c45"), .2))
	_show(_m, at, false)      # flat ground
func _drain(p: Vector3) -> void: _m.block("metal", p, Vector3(.36, .03, .5), IRON.darkened(.3), .004, .6); for i in 6: _m.block("metal", p + Vector3(0, .016, -.2 + i * .08), Vector3(.32, .02, .035), IRON.lightened(.08), .006, .7)

# ================================================================ things in the street
## One Poly Haven model many times over. False when the file is not there.
func _model(n: String, xs: Array, tall := 0.0) -> bool:
	var path := "res://assets/slice/props/%s/%s.gltf" % [n, n]
	if xs.is_empty() or not ResourceLoader.exists(path): return false
	var sc: Node = load(path).instantiate(); var parts := sc.find_children("*", "MeshInstance3D", true, false); var box := AABB(); var first := true; var own := {}
	for m: MeshInstance3D in parts:
		var t := Transform3D(); var p: Node = m; while p is Node3D: t = p.transform * t; p = p.get_parent()
		own[m] = t; box = t * m.get_aabb() if first else box.merge(t * m.get_aabb()); first = false
	var k := tall / box.size.y if tall > 0 else 1.0; var fit := Transform3D(Basis().scaled(Vector3.ONE * k), -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k)
	# one by one, not as a multimesh: a multimesh has one level of detail for the whole street, so the farthest lamp was drawn as finely as the nearest. The engine still draws equal meshes together
	for m: MeshInstance3D in parts: for x: Transform3D in xs: var i := MeshInstance3D.new(); i.mesh = m.mesh; i.transform = x * fit * own[m]; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; i.lod_bias = .5; i.add_to_group("slice_detail"); _root.add_child(i)
	sc.free(); return true

## What stands for each thing in StreetPlan.LOOSE and beside the shops: models that take turns, and their height in metres.
const MODEL := {"barrel": [["wine_barrel_01"], .87], "crate": [["wooden_crate_01"], .42], "basket": [["wicker_basket_02"], .32], "pot": [["planter_pot_clay"], .36], "lamp": [["street_lamp_01"], 3.9]}
func _things(turn: Basis, _plots: Array, z0: float, z1: float) -> void:
	rng.seed = 21; var by := {}
	for q in StreetPlan.LOOSE: if q[1] > z0 and q[1] < z1 and absf(q[0]) < 9: by.get_or_add(q[2], []).append(Transform3D(turn * Basis(Vector3.UP, rng.randf() * TAU), turn * Vector3(q[0], LIFT, q[1])))
	if live: by = {}      # the town has its own, that can be kicked over
	for k in by: for t: Transform3D in by[k]: _block_off(t, {"barrel": Vector3(.7, .87, .7), "crate": Vector3(.95, .42, .5), "basket": Vector3(.4, .32, .4), "pot": Vector3(.4, .36, .4)}[k])
	for k in by:
		var ms: Array = MODEL[k][0]; for i in ms.size(): _model(ms[i], range(by[k].size()).filter(func(n: int) -> bool: return n % ms.size() == i).map(func(n: int) -> Transform3D: return by[k][n]), MODEL[k][1])
	_model("planter_box_01", _tubs); if furnish.is_valid(): furnish.call()
	var ls := StreetPlan.lamps(0).filter(func(p: Vector3) -> bool: return p.z > z0 and p.z < z1).map(func(p: Vector3) -> Transform3D: return Transform3D(turn, turn * (p + Vector3(0, LIFT, 0))))
	if not live: for t: Transform3D in ls: _block_off(t, Vector3(.3, 3.4, .3))
	if not _model(MODEL.lamp[0][0], ls, MODEL.lamp[1]):
		for t in ls: _m = KitMesh.new(); _lamp(); _show(_m, t, true, true)
	# bunting across the avenue, where the town hangs it
	_m = KitMesh.new(); var cols := [Color("d9574a"), Color("f3c44f"), Color("4d86c6"), Color("f7f3ea")]; var h := func(f: float) -> float: return 7.4 - sin(PI * f) * 1.5
	for z in StreetPlan.BUNTING:
		if z < z0 or z > z1: continue
		for i in 26:
			var f0 := i / 26.0; var f1 := (i + 1) / 26.0; var a := Vector3(-8.6 + 17.2 * f0, h.call(f0), z); var b := Vector3(-8.6 + 17.2 * f1, h.call(f1), z); _m.tube("metal", a, b, .008, Color("6b5240"), Vector3.UP, 0, TAU, 4); var tip := (a + b) / 2 - Vector3(0, .5, rng.randf_range(-.12, .12)); _m.tri("cloth", a.lerp(b, .08), b.lerp(a, .08), tip, Vector3.BACK, cols[i % 4], [1.0, 1.0, .2])
	_show(_m, Transform3D(turn, Vector3.ZERO), false, true)
## A cast-iron lamp in the size and place of the town's.
func _lamp() -> void:
	var c := IRON; var v := func(y: float) -> Vector3: return Vector3(0, y, 0)
	for q in [[0.0, .12, .21, .2], [.12, .2, .2, .13], [.2, .55, .13, .1], [.55, .62, .12, .12], [.62, .7, .12, .06], [.7, 2.9, .055, .04], [2.9, 2.96, .075, .075], [2.96, 3.15, .04, .06], [3.15, 3.2, .16, .18]]: _m.tube("metal", v.call(q[0]), v.call(q[1]), q[2], c, Vector3.RIGHT, 0, TAU, 12, .8, false, q[3])
	_m.tube("metal", v.call(3.7), v.call(3.95), .25, c, Vector3(1, 0, 1), 0, TAU, 6, .9, false, .05); _m.tube("metal", v.call(3.95), v.call(4.1), .03, c, Vector3.RIGHT, 0, TAU, 6, .9, false, .005); _m.beam("metal", Vector3(-.35, 2.8, 0), Vector3(.35, 2.8, 0), .03, .03, c)
	for i in 6: var a := TAU * (i + .5) / 6; var a1 := TAU * (i + 1.5) / 6; var p := Vector3(cos(a) * .16, 3.2, sin(a) * .16); var q := Vector3(cos(a1) * .16, 3.2, sin(a1) * .16); var t := Vector3(p.x * 1.35, 3.7, p.z * 1.35); var u := Vector3(q.x * 1.35, 3.7, q.z * 1.35); _m.beam("metal", p, t, .02, .02, c, p.normalized(), .003); _m.quad("glass", p, q, u, t, (p + q) * Vector3(1, 0, 1), Color(.7, .0, .5), [1.0, 1.0, 1.0, 1.0], Vector3.ZERO, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], Vector2(.3, .5))

## Stains, cracks, moss and mended patches, laid over the finished surfaces.
func _wear() -> void:
	for d in _decals:
		var path := "res://assets/slice/decals/%s.png" % d[0]
		if not ResourceLoader.exists(path): continue
		var o := Decal.new(); o.texture_albedo = load(path); o.size = Vector3(d[2].x, .35, d[2].y); o.albedo_mix = d[4]; o.normal_fade = .4; o.upper_fade = .01; o.lower_fade = .01; o.distance_fade_enabled = true; o.distance_fade_begin = 50; o.distance_fade_length = 15; o.cull_mask = WEAR
		var y: Vector3 = d[3]; var z := Vector3.DOWN if absf(y.y) < .9 else Vector3.BACK; o.transform = Transform3D(Basis(y.cross(z), y, z), d[1]); o.add_to_group("slice_decal"); _root.add_child(o)
