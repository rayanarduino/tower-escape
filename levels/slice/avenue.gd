class_name RealAvenue
extends Node3D
## The south avenue of the real town in the realistic look, when the player has asked for it (Options, "Realistic avenue").
## The town still makes everything that can be used, entered or bumped into; this draws the buildings, the ground and the lamps, and follows the town's hour and weather.

const AREA := Rect2(-24, 66, 48, 74)   ## x and z: whose buildings and lamps are drawn here
const Z := [66.0, 140.0]
var town: Town; var kit: StreetKit; var _t := 0.0; var _was := {}

## Only where it can be drawn, and only when its files came with this build.
## Street furniture the town leaves to the scans: [model, place, turn, height] for each piece of the pile.
const SWAP := {
	"crates": [["wooden_crate_01", Vector3(-.5, 0, 0), .06, .46], ["wooden_crate_01", Vector3(.5, 0, .04), -.10, .46], ["wooden_crate_01", Vector3(-.08, .46, 0), .18, .44], ["wine_barrel_01", Vector3(1.15, 0, -.1), 0.0, .87]],
	"barrels": [["wine_barrel_01", Vector3(-.38, 0, -.2), 0.0, .87], ["wine_barrel_01", Vector3(.38, 0, -.24), 1.1, .87], ["wine_barrel_01", Vector3(.02, 0, .42), 2.3, .84]],
	"planter": [["planter_box_01", Vector3(-.47, 0, 0), .02, 0.0], ["planter_box_01", Vector3(.47, 0, 0), PI - .02, 0.0]],
	"urn": [["planter_pot_clay", Vector3.ZERO, 0.0, .55]], "sacks": [], "bed": []}
## Round the market square: whose houses are drawn here.
const MARKET := Rect2(70, -36, 64, 72)
static func house(p: Vector3) -> bool: return AREA.has_point(Vector2(p.x, p.z)) or MARKET.has_point(Vector2(p.x, p.z))
## Is this spot drawn here: on the avenue, or inside the canal?
static func covers(p: Vector3) -> bool: return AREA.has_point(Vector2(p.x, p.z)) or RealPlaza.inside(p)
static func wanted() -> bool: return (bool(Settings.v.get("real_street", false)) or OS.get_environment("REAL_STREET") == "1") and ResourceLoader.exists("res://assets/slice/kit.gdshader") and RenderingServer.get_current_rendering_method() != "gl_compatibility"

static func make(t: Town) -> RealAvenue:
	var a := RealAvenue.new(); a.town = t; a.name = "RealAvenue"; t.add_child(a); a._build(); return a
func _build() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; kit = StreetKit.new(); kit.live = true; kit.furnish = _furnish; kit.build(self, StreetPlan.plots(AREA), 0, Z[0], Z[1])
	var sq := StreetKit.new(); sq.live = true; sq._mats = kit._mats; sq.build(self, StreetPlan.plots(MARKET), 2, 0, 0, false); kit.solids.append_array(sq.solids)
	for q in kit.solids: var b := BoxShape3D.new(); b.size = q[1]; town.kit.fine_shape(b, q[0], q[2])      # flower tubs, for the player to bump into
	RealPlaza.new().build(self); _near_and_far(); Settings.applied.connect(_near_and_far); _weather(true)
## Called by the kit while it still has its brushes out: the piles, with fresh flowers in the boxes and pots, and the carts.
func _furnish() -> void:
	var by := {}; var carts := []; var beds := {}
	for e in town.real_props:
		if e[0] == "cart": carts += e[1]; continue
		if not SWAP.has(e[0]): continue
		for x: Transform3D in e[1]:
			for q in SWAP[e[0]]: var at := x.orthonormalized() * Transform3D(Basis(Vector3.UP, q[2]), q[1]); at.origin.y += .035 if absf(at.origin.x) > StreetKit.EDGE else 0.0; by.get_or_add([q[0], q[3]], []).append(at)
			if e[0] == "planter": for s in [-.47, .47]: beds.get_or_add(int(x.origin.z / 12.0) * signi(int(x.origin.x)), []).append([x.orthonormalized(), Vector3(s, .46, 0), Vector3(.40, .22, .17), 90, 14])
			elif e[0] == "urn": beds.get_or_add(int(x.origin.z / 12.0) * signi(int(x.origin.x)), []).append([x.orthonormalized(), Vector3(0, .62, 0), Vector3(.24, .22, .24), 90, 12])
	for e in town.real_props:
		if e[0] == "bed": for x: Transform3D in e[1]: _bed(x.orthonormalized(), beds)
		if e[0] != "sacks": continue
		for x: Transform3D in e[1]:
			var sk := StallKit.new(); var r := RandomNumberGenerator.new(); r.seed = hash(x.origin); sk.sacking = "flour"; for p in [Vector3(-.36, 0, 0), Vector3(.36, 0, .06), Vector3(0, 0, .5), Vector3(.02, .36, .16)]: sk.sack(p, r, 1.35)
			var m := sk.done(60.0); m.transform = x.orthonormalized(); add_child(m); kit._block_off(m.transform, Vector3(1.2, .6, 1.0))
	for k in beds: kit.pots(beds[k])
	var size := {"wooden_crate_01": Vector3(1.0, .46, .55), "wine_barrel_01": Vector3(.7, .87, .7), "planter_box_01": Vector3(.95, .5, .45), "planter_pot_clay": Vector3(.6, .55, .6)}
	var shade := {}      # a plain block for each throws the shadow; the scans are far too fine to be drawn again for every split
	for k in by:
		var from := get_child_count(); kit._model(k[0], by[k], k[1]); for i in range(from, get_child_count()): (get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x: Transform3D in by[k]:
			kit._block_off(x, size[k[0]]); var c := int(floorf(x.origin.z / 20.0)); if not shade.has(c): shade[c] = KitMesh.new()
			var m: KitMesh = shade[c]; m.xf = x; var z: Vector3 = size[k[0]]; var round_: bool = k[0] in ["wine_barrel_01", "planter_pot_clay"]
			if round_: m.tube("stone", Vector3.ZERO, Vector3(0, z.y, 0), z.x * .45, Color.WHITE, Vector3.RIGHT, 0, TAU, 8)
			else: m.block("stone", Vector3(0, z.y / 2, 0), z * .96, Color.WHITE, 0.0)
	for c in shade: kit._shade(shade[c], Transform3D(), ["stone"])
	for x: Transform3D in carts: var sk := StallKit.new(); var r := RandomNumberGenerator.new(); r.seed = 4; sk.cart(Vector3.ZERO, 0, r); var m := sk.done(70.0); m.transform = x; add_child(m)
	for l in town._dummies: # what can be kicked over keeps its body and gets a better coat
		if not l is Loose or not covers(l.position): continue
		var s: Vector3 = Loose.KIND[l.kind].size; var old: Array = l.find_children("*", "MeshInstance3D", false, false); var from := get_child_count(); var xs := []
		match l.kind:
			"crate": xs = [Transform3D(Basis(), Vector3(0, -s.y / 2, 0)), Transform3D(Basis(Vector3.UP, .12), Vector3(0, 0, 0))]
			_: xs = [Transform3D(Basis(), Vector3(0, -s.y / 2, 0))]
		if not kit._model(StreetKit.MODEL[l.kind][0][0], xs, {"crate": .40, "barrel": .96, "basket": .40, "pot": .46}[l.kind]): continue
		while get_child_count() > from:
			var m: MeshInstance3D = get_child(from); remove_child(m); m.remove_from_group("slice_detail"); m.visibility_range_end = 60.0; l.add_child(m)
			if l.kind == "crate": m.transform = Transform3D(Basis().scaled(Vector3(.86, 1, 1.35)), Vector3.ZERO) * m.transform
		if l.kind == "pot": var f := kit.pots([[Transform3D(), Vector3(0, .24, 0), Vector3(.17, .17, .17), 70, 9]]); remove_child(f); f.remove_from_group("slice_detail"); l.add_child(f)
		for m in old: m.queue_free()
## A flower bed in a curb of cut stone: 3.6 by 1.6 metres.
func _bed(x: Transform3D, beds: Dictionary) -> void:
	var m := KitMesh.new(); var st := Color("e2d8c5"); m.quad("plank", Vector3(-1.7, .2, -.7), Vector3(1.7, .2, -.7), Vector3(1.7, .2, .7), Vector3(-1.7, .2, .7), Vector3.UP, Color("4a3628"), [.7, .7, .7, .7])
	for s in [-1.0, 1.0]:
		for i in 3: m.block("slab", Vector3(-1.2 + i * 1.2, .14, s * .72), Vector3(1.19, .30, .17), kit._vary(st, .05), .02, .85)
		m.block("slab", Vector3(s * 1.72, .14, 0), Vector3(.17, .30, 1.27), kit._vary(st, .05), .02, .85)
	kit._show(m, x, false, true); kit._block_off(x, Vector3(3.6, .3, 1.6)); var k := "bed%d" % int(atan2(x.origin.x, x.origin.z) * 3.0)
	for i in 5: beds.get_or_add(k, []).append([x, Vector3(-1.3 + i * .65, .3, .28 if i % 2 else -.28), Vector3(.42, .22, .32), 70, 13])
func _near_and_far() -> void:
	var q := clampi(int(Settings.v.quality), 0, 2); var lod: float = [20.0, 28.0, 42.0][q]; var tree := get_tree()
	for d in tree.get_nodes_in_group("slice_near"): d.visibility_range_end = lod; d.visibility_range_end_margin = 0.0
	for d in tree.get_nodes_in_group("slice_far"): d.visibility_range_begin = lod; d.visibility_range_begin_margin = 0.0
	for d in tree.get_nodes_in_group("slice_detail"): d.visibility_range_end = [38.0, 60.0, 90.0][q]
	for d in tree.get_nodes_in_group("slice_decal"): d.distance_fade_begin = [16.0, 30.0, 55.0][q]; d.distance_fade_length = 10.0
func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0: _t = .25; _weather()
## The town's own material is told the hour and the weather; what it knows, this knows.
func _weather(all := false) -> void:
	var m := TownMesh.mat()
	for q in [["wet", "rain"], ["snow", "snow"], ["dark", "dark"], ["late", "late"]]:
		var v := float(m.get_shader_parameter(q[0])) if m.get_shader_parameter(q[0]) != null else 0.0
		if all or absf(v - float(_was.get(q[1], -1.0))) > .004: _was[q[1]] = v; for k in kit.mats(): if k is ShaderMaterial: k.set_shader_parameter(q[1], v); if q[1] == "rain" and StreetKit.WET.has(kit._mats.find_key(k)): k.set_shader_parameter("wet", v * .8)     # puddles come with the rain
