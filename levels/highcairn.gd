class_name Highcairn
extends FarCity
## A mining city cut into the side of a mountain, in snow that does not melt. Everybody else climbs. Highcairn digs.
## Aldermere is to the east (+X) and far below. Three terraces go up to the west; the works go straight down through the middle one.

const Y0 := 0.0; const Y1 := 7.0; const Y2 := 14.0
const PIT := Vector3(8, 0, 0)         ## the middle of the shaft
const H := 9.0                        ## half its width
const BOTTOM := -30.0
const CAVE := Rect2(-24, -27, 64, 54) ## the hall at the bottom: x, z, width, length
const ROOFS := [Color("4a5568"), Color("5a4f5c"), Color("6b4a44"), Color("44606a"), Color("51584c")]
const PAINT := [Color("b5573f"), Color("c98f3e"), Color("4f7f80"), Color("a8a39c"), Color("7d8f5a"), Color("c9b48c"), Color("5b6f96")] ## you want to find your own door in a blizzard
const WALLS := [Color("b9b4aa"), Color("a8a39c"), Color("c9c0b0"), Color("9da4ab"), Color("bfae98")]
const DARK := Color("4c4a50"); const RUST := Color("9a5a3a"); const COAL := Color("2c2b30")
## Worth, chance and look. The better you strike, the further down this list you get.
const ORE := [["a lump of lead", 3, Color("7a7f88")], ["good iron", 7, Color("8a6a5a")], ["blue copper", 12, Color("4f8fa8")], ["silver thread", 20, Color("dfe4ec")], ["star iron", 34, Color("a9c4ff")]]
const VEINS := [[-23.2, -16, 1], [-23.2, -6, 1], [-23.2, 6, 1], [-23.2, 17, 1], [-10, -26.2, 0], [22, -26.2, 0], [-8, 26.2, 2], [24, 26.2, 2]]

var _lift: AnimatableBody3D; var _lift_to := Y1; var _wheel: Node3D; var _ropes: MeshInstance3D; var _rode := false; var _cars: Array = []; var _snowmat := 0.0; var _veins: Array = []; var _strike := {}; var _nella: Interactable; var _stones: Array = []; var _cairn_use: Interactable; var _levers: Array = []; var _birds: Array = []; var _mist: Array = []

func _init() -> void:
	super(); key = "highcairn"; span = 240.0; arrive_at = Vector3(92, .05, 0); arrive_yaw = -PI / 2; bed = ["The Eighty-Six", "A bunk with a brick in it. The brick has been by the stove all day. That is the whole trick."]; depth = -46.0
	keepers = {"hc_smith": "Brida Stannic, forgemistress", "hc_armor": "Garrick Pyne, coat seller", "hc_inn": "Elsbeth Marl, soup kitchen"}
## It snows here every other day, and lies on the ground for the rest.
func climate(day: int, hour: float) -> String: return "clear" if day <= 0 else ("snow" if posmod(rand_from_seed(day * 97 + int(hour / 6.0) * 13 + 5)[0], 100) < 46 else "clear")
func map_ground() -> Color: return Color("cfd8e2")
func paint_map(ci: Control, k: float, c: Vector2) -> void:
	for i in 60: var a := i * 2.4; var r := 60.0 + i * 1.0; ci.draw_circle(c + Vector2(cos(a) * r - 30, sin(a) * r) * k, (3.0 + i % 4) * k, Color("b9c4d0") if i % 2 else Color("e6ecf2"))
	super(ci, k, c); ci.draw_rect(Rect2(c + Vector2(PIT.x - H, PIT.z - H) * k, Vector2(H, H) * 2 * k), Color("2c2b30")); ci.draw_rect(Rect2(c + Vector2(PIT.x - 2.6, PIT.z - 2.6) * k, Vector2(5.2, 5.2) * k), Color("9a7a54"))

# ================================================================ the mountain
static func _n(x: float, z: float) -> float: return sin(x * .043 + 1.3) * cos(z * .051 + .4) + .5 * sin(x * .11 + z * .07) + .28 * cos(z * .19 - x * .13)
static func land(x: float, z: float) -> float:
	var n := _n(x, z); var south := maxf(0.0, z - 43.0); var north := maxf(0.0, -z - 41.0); var west := maxf(0.0, -50.0 - x); var y := -1.2 + (Y1 if x < 31.0 else 0.0) + (Y2 - Y1 if x < -13.0 else 0.0)
	var east := maxf(0.0, x - 84.0); if south > 0: y += (south * 1.15 + n * 7.0 * minf(1.0, south / 20.0)) * clampf(1.2 - east / 60.0, 0.0, 1.0)
	if west > 0: y += west * 1.45 + n * 11.0 * minf(1.0, west / 24.0)
	if north > 0: y -= north * 1.1 * clampf((x + 40.0) / 50.0, -.9, 1.0) - n * 4.0
	if east > 0: y -= maxf(0.0, east - 30.0) * .62 + maxf(0.0, absf(z) - 8.0) * .55 * clampf(east / 14.0, 0.0, 1.0)
	var rim := smoothstep(290.0, 200.0, maxf(absf(z), absf(x + 20.0))); return lerpf(-97.0, clampf(y, -95.0, 170.0), rim)
func _mountain() -> void:
	kit.begin("mountain"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var C := 9.0; var snow := Color(.93, .96, 1.0); var rock := Color(.42, .43, .50)
	for i in range(-34, 40): for j in range(-34, 35):
		var x := i * C + 20.0; var z := j * C; if x > -58 and x + C < 90 and z > -50 and z + C < 52 and not (x < -46 or x > 80 or z < -40 or z > 40): continue
		var p := [Vector3(x, land(x, z), z), Vector3(x + C, land(x + C, z), z), Vector3(x + C, land(x + C, z + C), z + C), Vector3(x, land(x, z + C), z + C)]
		for f in [[0, 1, 2], [0, 2, 3]]:
			var nn := ((p[f[2]] - p[f[0]]) as Vector3).cross(p[f[1]] - p[f[0]]).normalized(); if nn.y < 0: nn = -nn
			var c := rock.lerp(snow, smoothstep(.56, .74, nn.y + _n(x * 3.0, z * 3.0) * .05)); for k in [f[0], f[1], f[2]]: st.set_color(c); st.set_normal(nn); st.add_vertex(p[k])
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 1; m.cull_mode = BaseMaterial3D.CULL_DISABLED; Kit.toon(m); _mesh(st.commit(), m, Vector3.ZERO, true).set_meta("keep", true)
	# the plain it all looks down on, and what stands in the middle of it
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.62, .74, .60); gm.roughness = 1; Kit.toon(gm); var pm := PlaneMesh.new(); pm.size = Vector2(5000, 5000); var pl := _mesh(pm, gm, Vector3(2000, -96, 0), false); pl.set_meta("keep", true); far_tower(Vector3(1500, -100, 140), 720.0)
	var r := RandomNumberGenerator.new(); r.seed = 9; var pine := []; var t := TownMesh.new(); var g := Color("3f5f52"); t.cone(Vector3.ZERO, .16, .12, .9, Color("5a4334"), 6); for k in 4: t.cone(Vector3(0, .7 + k * .78, 0), 1.25 - k * .27, .10, 1.25, g.lightened(k * .03), 8, false); t.cone(Vector3(0, 1.12 + k * .78, 0), .86 - k * .20, .06, .86, Color("eef4fa"), 8, false)
	for i in 760:
		var x := r.randf_range(-170, 260); var z := r.randf_range(-190, 210); if x > -56 and x < 88 and z > -46 and z < 48 or absf(z) < 9 and x > 80 and x < 124: continue
		var y := land(x, z); if y > 74 or absf(land(x + 3, z) - y) > 4.2 or absf(land(x, z + 3) - y) > 4.2: continue
		pine.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * r.randf_range(1.2, 2.5)), Vector3(x, y - .8, z)))
	_multi(t.done(), pine)

# ================================================================ the terraces
## A shelf of snow over a face of cut stone.
func _shelf_of(x0: float, x1: float, z0: float, z1: float, y: float, top: Material) -> void:
	kit.col_box(Vector3((x0 + x1) / 2, y - 3, (z0 + z1) / 2), Vector3(x1 - x0, 6, z1 - z0)); var pm := PlaneMesh.new(); pm.size = Vector2(x1 - x0, z1 - z0); var m := _mesh(pm, top, Vector3((x0 + x1) / 2, y, (z0 + z1) / 2)); m.set_meta("keep", true); map_rects.append([Rect2(x0, z0, x1 - x0, z1 - z0), Color("e9eef4").darkened(.10 - y * .006)])
func _face(x: float, z0: float, z1: float, y0: float, y1: float) -> void: # faces east; people live in it
	var t := TownMesh.new(); var n := int((z1 - z0) / 2.2); var r := RandomNumberGenerator.new(); r.seed = int(x) + 40; var rows := int((y1 - y0) / 1.0)
	for j in rows: for i in n: var c: Color = WALLS[(i * 3 + j * 5) % 5].darkened(.10 + r.randf() * .10); t.box(Vector3(x - .3, y0 + (j + .5) * (y1 - y0) / rows, z0 + (i + .5 + .25 * (j % 2)) * (z1 - z0) / n), Vector3(.7 + r.randf() * .22, (y1 - y0) / rows - .04, (z1 - z0) / n - .04), c, Basis(), 63 - 4)
	t.box(Vector3(x - .1, y1 - .05, (z0 + z1) / 2), Vector3(1.4, .34, z1 - z0), Color("eef3f8")); _mesh(t.done())
func _burrow(p: Vector3, col: Color, wide := 2) -> void: # a front door in the cliff, with windows beside it
	var t := TownMesh.new(); t.box(p + Vector3(.18, 1.25, 0), Vector3(.24, 2.6, 1.6), TownMesh.DARK); t.box(p + Vector3(.30, 1.15, 0), Vector3(.10, 2.2, 1.14), col); t.blob(p + Vector3(.40, 1.1, .38), .06, Color("d9b24a"), 5); t.box(p + Vector3(.5, 2.75, 0), Vector3(1.1, .16, 2.2), Color("eef3f8")); t.box(p + Vector3(.45, .07, 0), Vector3(.9, .14, 1.9), STONE)
	for i in wide: t.window(p + Vector3(.24, 1.7, 1.9 + i * 1.7), Vector3.RIGHT, .9, 1.0, i == 0); t.window(p + Vector3(.24, 4.3, -.4 + i * 1.8), Vector3.RIGHT, .8, 1.0)
	t.cone(p + Vector3(.2, 5.4, 2.9), .22, .18, 2.2, DARK, 7); _mesh(t.done()); map_boxes.append([p + Vector3(.2, 0, .8), 1.2, 4.0, 0.0, col])
func _terraces() -> void:
	kit.begin("terraces"); var snow := wild(Color("e8eef6"), Color("c3d0e2"), Color("f8fbff"), .35); var S := H + 0.0
	_shelf_of(30, 84, -41, 44, Y0, snow); _shelf_of(84, 124, -8, 8, Y0, snow); _shelf_of(-50, -14, -41, 44, Y2, snow)
	_shelf_of(-14, 30, S, 44, Y1, snow); _shelf_of(-14, 30, -41, -S, Y1, snow); _shelf_of(-14, PIT.x - S, -S, S, Y1, snow); _shelf_of(PIT.x + S, 30, -S, S, Y1, snow)
	_face(30, -41, 44, Y0, Y1); _face(-14, -41, 44, Y1, Y2); for q in [[Vector3(30.1, 0, -36), RUST], [Vector3(30.1, 0, -4), Color("3f6a5a")], [Vector3(30.1, 0, 34), Color("3c5480")], [Vector3(-13.9, Y1, -36), Color("8a3b34")], [Vector3(-13.9, Y1, -4.4), Color("5a4a78")], [Vector3(-13.9, Y1, 34), Color("3f6a5a")]]: _burrow(q[0], q[1])
	# up from the gate, and up again
	for s in [-1.0, 1.0]:
		flight(Vector3(32.2, Y0, s * 9), Vector3(32.2, Y1, s * 23), 3.4); kit.box("stone_world", Vector3(31.9, Y1 / 2 - .02, s * 25), Vector3(4.0, Y1, 4.0)); rail(Vector3(33.9, Y1, s * 23.1), Vector3(33.9, Y1, s * 27)); rail(Vector3(33.9, Y1, s * 27), Vector3(30.1, Y1, s * 27))
		flight(Vector3(-11.8, Y1, s * 9), Vector3(-11.8, Y2, s * 23), 3.4); kit.box("stone_world", Vector3(-12.1, (Y1 + Y2) / 2 - .02, s * 25), Vector3(4.0, Y2 - Y1, 4.0)); rail(Vector3(-10.1, Y2, s * 23.1), Vector3(-10.1, Y2, s * 27)); rail(Vector3(-10.1, Y2, s * 27), Vector3(-13.9, Y2, s * 27))
	for q in [[30, Y1], [-14, Y2]]: rail(Vector3(q[0], q[1], -22.8), Vector3(q[0], q[1], 22.8)); rail(Vector3(q[0], q[1], -40.6), Vector3(q[0], q[1], -27)); rail(Vector3(q[0], q[1], 27), Vector3(q[0], q[1], 43.4))
	for q in [[30.2, 84, Y0], [-13.8, 30, Y1], [-50, -14, Y2]]: rail(Vector3(q[0], q[2], -40.6), Vector3(q[1], q[2], -40.6)); _solid(Vector3((q[0] + q[1]) / 2, q[2] + 6, -41.4), Vector3(q[1] - q[0] + 1, 14, .6)); _solid(Vector3((q[0] + q[1]) / 2, q[2] + 6, 44.4), Vector3(q[1] - q[0] + 1, 14, .8))
	_solid(Vector3(-50.6, Y2 + 6, 0), Vector3(1, 14, 90)); for s in [-1.0, 1.0]: rail(Vector3(84, 0, s * 7.8), Vector3(121, 0, s * 7.8)); _solid(Vector3(103, 5, s * 8.6), Vector3(40, 12, .8)); rail(Vector3(84, 0, s * 8), Vector3(84, 0, -40.6 if s < 0 else 43.6)); _solid(Vector3(84.6, 5, s * 26), Vector3(.8, 12, 36))
	_solid(Vector3(116, 5, 0), Vector3(1, 12, 18))
	# swept stone, where people walk
	var t := TownMesh.new(); var r := RandomNumberGenerator.new(); r.seed = 2
	for q in [[34, 114, 0, 3.0, 0, Y0], [-40, 40, 40, 2.6, 1, Y0], [-38, 38, 24, 2.4, 1, Y1], [-38, 38, -6.5, 1.8, 1, Y1], [-36, 38, -24, 2.6, 1, Y2]]:
		for i in int((q[1] - q[0]) / 1.5): for k in 3: var u: float = q[0] + (i + .5) * 1.5; var v: float = q[2] + (k - 1) * q[3] * .68; var sz := Vector3(1.3 + r.randf() * .15, .05, q[3] * .62); t.box(Vector3(u, q[5] + .005, v) if q[4] == 0 else Vector3(v, q[5] + .005, u), sz if q[4] == 0 else Vector3(sz.z, .05, sz.x), WALLS[r.randi() % 5].darkened(.12), Basis(Vector3.UP, r.randf_range(-.05, .05)), 63 - 4)
	var swept := TownMesh.mat().duplicate(); swept.set_shader_parameter("snow", 0.0); _mesh(t.done(), swept, Vector3.ZERO, false).set_meta("keep", true)
	# the gate at the end of the road
	t = TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(82, 3.4, s * 4.8), Vector3(1.8, 6.8, 1.8), WALLS[1]); t.box(Vector3(82, 7.0, s * 4.8), Vector3(2.3, .5, 2.3), Color("eef3f8")); t.cone(Vector3(82, 7.2, s * 4.8), .5, .7, .7, DARK, 8)
	t.box(Vector3(82, 6.2, 0), Vector3(1.0, 1.5, 9.0), Color("5a4334")); t.box(Vector3(82, 7.05, 0), Vector3(1.3, .22, 9.2), Color("eef3f8")); _mesh(t.done()); _sign("HIGHCAIRN", Vector3(82.55, 6.2, 0), 90, 240, Color("ffe2b0")); _sign("GO CAREFULLY", Vector3(81.45, 6.2, 0), -90, 150, Color("ffe2b0")); for s in [-1.0, 1.0]: _solid(Vector3(82, 3.4, s * 4.8), Vector3(1.8, 6.8, 1.8)); kit.fire(Vector3(82, 8.0, s * 4.8), .5); kit.light(Vector3(81, 7.6, s * 4.8), Color(1, .66, .34), 2.0, 12.0, false)
	way_home(Vector3(104, 0, 0)); kit.box("wood", Vector3(100, 1.3, 3.8), Vector3(.16, 2.6, .16)); kit.box("wood", Vector3(100, 2.2, 3.8), Vector3(.07, .4, 1.9), false); _sign("ALDERMERE  6 HOURS", Vector3(99.95, 2.2, 3.8), -90, 52); _sign("COATS", Vector3(100.05, 2.2, 3.8), 90, 60)

# ================================================================ streets
func _streets() -> void:
	kit.begin("homes"); var k := 0
	for q in [ # x, z, turn, terrace
		[50, -34, 0, Y0], [60, -34, 0, Y0], [70, -34.4, 0, Y0], [47, 37, PI, Y0], [57.5, 37, PI, Y0], [68, 37, PI, Y0], [77.4, 20, -PI / 2, Y0], [77.4, 30.6, -PI / 2, Y0], [77.4, -20, -PI / 2, Y0], [77.4, -30.6, -PI / 2, Y0], [50.4, -17, PI / 2, Y0],
		[-3, 38, PI, Y1], [6.6, 38, PI, Y1], [16, 38, PI, Y1], [-4, -35.4, 0, Y1], [25, 38, PI, Y1], [-44, -35, 0, Y2], [-34.4, -35, 0, Y2], [-24.6, -35, 0, Y2], [-44, 37.6, PI, Y2], [-34, 37.6, PI, Y2], [-24, 37.6, PI, Y2], [-45, 23, PI / 2, Y2]]:
		k += 1; var fl := 1 + int(k % 3 != 0); house(Vector3(q[0], q[3], q[1]), q[2], 7.6 + (k % 3) * .4, 7.6, fl, ROOFS[k % 5], PAINT[(k * 3) % 7], 300 + k)
		var b := Basis(Vector3.UP, q[2]); var f: Array = [["wood", 0], ["barrels", 0], ["crates", 1], ["sacks", 0], ["wood", 1], ["trough", 0]][k % 6]; fill(f[0], f[1], Vector3(q[0], q[3], q[1]) + b * Vector3(4.9, 0, 2.6), q[2] + (PI / 2 if f[0] == "wood" else 0.0)); if k % 2 == 0: Loose.make(self, ["crate", "barrel", "basket"][k % 3], Vector3(q[0], q[3], q[1]) + b * Vector3(-3.0, 0, 4.9), k)
		if k % 3 == 1: _smoke(Vector3(q[0], q[3] + fl * 3.0 + 4.6, q[1]) + b * Vector3(1.6, 0, -1.0), Color(.86, .88, .92, .34))
	for q in [[41, 5.4, Y0], [52, -5, Y0], [64, 5.4, Y0], [75, -5, Y0], [41, -20, Y0], [41, 20, Y0], [46, 28, Y0], [62, -27, Y0], [24, 12, Y1], [24, -12, Y1], [21, 26, Y1], [21, -26, Y1], [-6, 12, Y1], [-6, -12, Y1], [0, 30, Y1], [0, -28, Y1], [-20, 8, Y2], [-20, -8, Y2], [-20, 28, Y2], [-20, -28, Y2], [-38, -12, Y2], [-38, 14, Y2], [92, 5.6, Y0], [104, -5.6, Y0]]: lamp(Vector3(q[0], q[2], q[1]))
	for q in [[60, 9, .4, Y0], [70, -9.6, 3.0, Y0], [38, -28, PI / 2, Y0], [-9, -14, PI / 2, Y1], [-26, 0, PI / 2, Y2]]: seat(Vector3(q[0], q[3], q[1]), q[2])
	for q in [["wagon", 0, Vector3(70, 0, 12), .4], ["wagon", 2, Vector3(46, 0, -7.6), 1.8], ["flag", 0, Vector3(80, 0, 9.4), 0], ["flag", 1, Vector3(80, 0, -9.4), 0], ["trough", 0, Vector3(63, 0, -11), 0], ["barrow", 0, Vector3(-9.4, Y1, 14), .4], ["barrow", 1, Vector3(20.4, Y1, -14.4), 2.0], ["crates", 0, Vector3(25.6, Y1, 5), PI / 2], ["line", 0, Vector3(-31, Y2, 24), .2], ["saw", 0, Vector3(66, 0, -22), .3], ["wood", 0, Vector3(70, 0, -23), .1], ["tent", 1, Vector3(62, 0, 22), 2.6]]: fill(q[0], q[1], q[2], q[3])
	# coal going round, whether anybody wants it or not
	var t := TownMesh.new(); for z in [-31.4, -30.4]: t.box(Vector3(10, Y1 + .06, z), Vector3(38, .08, .09), DARK)
	for i in 25: t.box(Vector3(-8.4 + i * 1.55, Y1 + .02, -30.9), Vector3(.24, .06, 1.7), TownMesh.WOOD)
	_mesh(t.done())
	for i in 3: var c := free_mesh(_cart(i != 1), Vector3(0, Y1 + .1, -30.9), PI / 2); _cars.append([c, "rail", i * 9.0])
	# a cable with baskets on it, from the gate to the top
	t = TownMesh.new(); for q in [[56, Y0, 8.0], [10, Y1, 9.0], [-30, Y2, 7.0]]: t.box(Vector3(q[0], q[1] + q[2] / 2, 31.4), Vector3(.5, q[2], .5), TownMesh.WOOD); t.box(Vector3(q[0], q[1] + q[2], 31.4), Vector3(.4, .3, 3.0), DARK); _solid(Vector3(q[0], q[1] + q[2] / 2, 31.4), Vector3(.5, q[2], .5))
	for s in [-1.0, 1.0]: for p in [[Vector3(56, 8, 0), Vector3(10, 16, 0)], [Vector3(10, 16, 0), Vector3(-30, 21, 0)]]: var a: Vector3 = p[0] + Vector3(0, 0, 31.4 + s * 1.3); var e: Vector3 = p[1] + Vector3(0, 0, 31.4 + s * 1.3); t.box((a + e) / 2, Vector3(a.distance_to(e), .05, .05), COAL, Basis(Vector3.BACK, atan2(e.y - a.y, e.x - a.x)))
	_mesh(t.done()); for i in 6: var bt := TownMesh.new(); bt.box(Vector3(0, -1.0, 0), Vector3(.05, 2.0, .05), COAL); bt.cone(Vector3(0, -2.6, 0), .5, .62, .7, Color("b58a52"), 9, false); bt.cone(Vector3(0, -2.55, 0), .5, .5, .05, Color("8a6a3a"), 9); bt.blob(Vector3(0, -1.9, 0), .4, [COAL, Color("e8dcc0"), RUST][i % 3], 6); _cars.append([free_mesh(bt.done(), Vector3.ZERO), "wire", i / 6.0])
static func _cart(full: bool) -> ArrayMesh:
	var t := TownMesh.new(); t.box(Vector3(0, .62, 0), Vector3(1.0, .7, 1.5), RUST); t.box(Vector3(0, 1.0, 0), Vector3(1.12, .1, 1.62), DARK); for x in [-.45, .45]: for z in [-.45, .45]: t.cone(Vector3(x, .0, z) + Vector3(0, .16, 0), .17, .17, .06, DARK, 9)
	if full: for i in 9: t.blob(Vector3((i % 3 - 1) * .28, 1.05 + (i % 2) * .1, (int(i / 3.0) - 1) * .42), .22, COAL.lightened((i % 3) * .06), 5)
	return t.done()
func _smoke(p: Vector3, c: Color, big := 1.0) -> void:
	var q := CPUParticles3D.new(); q.amount = 10; q.lifetime = 6.0; q.preprocess = 6.0; q.mesh = Fx._quad(c, 1.5 * big); q.direction = Vector3(.25, 1, .1); q.spread = 8; q.initial_velocity_min = .6; q.initial_velocity_max = 1.0; q.gravity = Vector3(.12, .05, 0); var cv := Curve.new(); cv.add_point(Vector2(0, .25)); cv.add_point(Vector2(1, 1)); q.scale_amount_curve = cv; var g := Gradient.new(); g.set_color(0, c); g.set_color(1, Color(c, 0)); q.color_ramp = g; q.position = p; q.visibility_range_end = 120; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kit.room.add_child(q)
func _shops() -> void:
	kit.begin("shops"); var R := PI / 2
	var s := shop("hc_armor", "Pyne's Coats", Vector3(50.6, 0, 17), R, 10.8, 9, ROOFS[2], WALLS[4], 1, Color("9a5a3a")); _counter(s, Vector3(1.6, 0, -1.4), 4.6, 0, Color("6b4630")); _use(_in(s, Vector3(1.4, 0, -.5)), "Trade with Garrick", func() -> void: ask.emit("shop_hc_armor"), 2.4)
	var t := TownMesh.new()
	for i in 11:
		var x := -3.6 + i * .72; var c: Color = [Color("7a4a3a"), Color("3f5a6a"), Color("6a5a40"), Color("5a3a4a"), Color("d8cdb8")][i % 5]; t.box(Vector3(x, 1.62, 0), Vector3(.52, 1.25, .26), c); t.box(Vector3(x, 2.2, 0), Vector3(.60, .22, .34), Color("efe6d6")); t.box(Vector3(x, .98, 0), Vector3(.60, .14, .34), Color("efe6d6")); t.box(Vector3(x, 2.4, 0), Vector3(.04, .3, .04), DARK)
		for sl in [-1.0, 1.0]: t.box(Vector3(x + sl * .30, 1.66, .02), Vector3(.15, .95, .22), c.darkened(.10), Basis(Vector3.BACK, sl * .10)); t.box(Vector3(x + sl * .34, 1.20, .02), Vector3(.18, .12, .26), Color("efe6d6"))
		for bt in 3: t.box(Vector3(x, 1.95 - bt * .28, .14), Vector3(.05, .05, .03), Color("d9b24a"))
	t.box(Vector3(0, 2.54, 0), Vector3(8.2, .07, .07), TownMesh.WOOD); _mesh(t.done(), null, _in(s, Vector3(.4, 0, -3.8)), true, s.yaw); t = TownMesh.new(); t.box(Vector3(0, 2.54, 0), Vector3(5.2, .07, .07), TownMesh.WOOD); for i in 7: t.box(Vector3(-2.2 + i * .72, 1.7, 0), Vector3(.52, 1.2, .26), [Color("4a5a3a"), Color("8a6a4a"), Color("50506a")][i % 3])
	_mesh(t.done(), null, _in(s, Vector3(-4.5, 0, -1.0)), true, s.yaw + R)
	s = shop("hc_smith", "The Long Fire", Vector3(12, Y1, -34.8), 0, 14, 10, ROOFS[0], WALLS[1], 1); _counter(s, Vector3(-1.6, 0, -.6), 3.4, 0, Color("5a4a40")); _use(_in(s, Vector3(-1.6, 0, .4)), "Trade with Brida", func() -> void: ask.emit("shop_hc_smith"), 2.4)
	for x in [2.6, 5.0]: kit.prop("forge", _in(s, Vector3(x, 0, -3.7)), 0, Vector3(1, .95, 1), Vector3(2.2, 3.2, 1.4)); kit.fire(_in(s, Vector3(x, 1.0, -3.4)), .5)
	kit.light(_in(s, Vector3(3.8, 1.6, -2.2)), Color(1, .54, .24), 2.6, 9.0, false); kit.prop("anvil", _in(s, Vector3(2.6, 0, .2)), 90, Vector3.ONE, Vector3(1.2, 1.0, .6)); for i in 7: kit.prop(["w_sword", "w_axe", "w_hammer"][i % 3], _in(s, Vector3(-5.4 + i * .8, 1.2, -4.5))).rotation = Vector3.ZERO
	s = shop("hc_inn", "The Eighty-Six", Vector3(-4, Y1, 26.6), PI, 15, 10, ROOFS[3], WALLS[2], 2); _counter(s, Vector3(3.8, 0, -2.4), 5.0, 0, Color("6b4630")); _shelf(s, Vector3(3.8, 0, -4.4), 5.4, 0, CityParts.loaves); _use(_in(s, Vector3(3.8, 0, -1.4)), "Order a meal", func() -> void: ask.emit("shop_hc_inn"), 2.4); _use(_in(s, Vector3(-6.0, 0, 2.2)), "Take the bunk with the brick", func() -> void: ask.emit("rest"), 2.2)
	t = TownMesh.new(); t.box(Vector3(0, .74, 0), Vector3(6.0, .10, 1.1), TownMesh.WOOD.lightened(.14)); for z in [-.95, .95]: t.box(Vector3(0, .44, z), Vector3(5.8, .08, .36), TownMesh.WOOD)
	for x in [-2.6, 2.6]: t.box(Vector3(x, .36, 0), Vector3(.12, .72, 1.0), TownMesh.WOOD); for zz in [-.95, .95]: t.box(Vector3(x, .2, zz), Vector3(.1, .4, .3), TownMesh.WOOD)
	for i in 8: t.cone(Vector3(-2.4 + i * .68, .79, .28 if i % 2 else -.28), .13, .17, .09, Color("c9a877"), 9); t.cone(Vector3(-2.4 + i * .68, .87, .28 if i % 2 else -.28), .14, .14, .01, Color("8a4f2a"), 9)
	_furn(t.done(), _in(s, Vector3(-2.6, 0, -2.6)), s.yaw, Vector3(6, .9, 2.2)); _furn(t.done(), _in(s, Vector3(2.0, 0, 2.4)), s.yaw, Vector3(6, .9, 2.2)); t = TownMesh.new(); t.box(Vector3(0, .9, 0), Vector3(1.6, 1.8, 1.2), DARK); t.cone(Vector3(0, 1.8, 0), .22, .20, 1.9, DARK, 8); t.box(Vector3(0, .8, .62), Vector3(.8, .6, .05), Color("ff9a4a")); t.cone(Vector3(0, 1.8, .2), .4, .46, .4, Color("6a5a50"), 12); _furn(t.done(), _in(s, Vector3(-6.4, 0, -3.2)), s.yaw + .5, Vector3(1.6, 1.9, 1.2)); kit.light(_in(s, Vector3(-5.4, 1.4, -2.2)), Color(1, .60, .30), 2.0, 8.0, false)
	# the assayer has a window, a scale and no patience
	t = TownMesh.new(); t.box(Vector3(0, 1.5, -.9), Vector3(3.6, 3.0, .24), WALLS[2]); for x in [-1.8, 1.8]: t.box(Vector3(x, 1.5, 0), Vector3(.24, 3.0, 2.0), WALLS[2])
	t.box(Vector3(0, .55, .8), Vector3(3.6, 1.1, .4), TownMesh.WOOD); t.box(Vector3(0, 1.12, .8), Vector3(3.9, .10, .8), TownMesh.WOOD.lightened(.1)); t.box(Vector3(0, 3.15, .2), Vector3(4.4, .26, 3.0), ROOFS[1]); t.box(Vector3(0, 3.34, .2), Vector3(4.5, .14, 3.1), Color("eef3f8")); t.box(Vector3(.7, 1.45, .8), Vector3(.05, .6, .05), Color("d9b24a")); t.box(Vector3(.7, 1.72, .8), Vector3(.8, .04, .04), Color("d9b24a")); for x in [.34, 1.06]: t.cone(Vector3(x, 1.42, .8), .14, .16, .05, Color("d9b24a"), 9)
	for i in 5: t.blob(Vector3(-1.4 + i * .3, 1.26, .85), .11, ORE[i][2], 5)
	_furn(t.done(), Vector3(25.8, Y1, -20), -R, Vector3(3.8, 3.0, 2.4)); _sign("ASSAYER", Vector3(24.05, Y1 + 3.15, -20), -90, 90); _nella = _use(Vector3(23.6, Y1, -20), "", _sell_ore, 2.2); map_icons.append(["mirror", Vector3(25.8, 0, -20), "The Assayer: sells nothing, buys ore"])
	_indoors()

# ================================================================ the works
func _works() -> void:
	kit.begin("works"); var t := TownMesh.new(); var top := Y1; var x0 := PIT.x - H; var x1 := PIT.x + H; var rock := Color("5e5a62"); var r := RandomNumberGenerator.new(); r.seed = 5; var ceil_ := BOTTOM + 11.0
	for j in 15: # the four sides of the shaft, course by course, older and darker as they go
		var y := lerpf(top - .1, ceil_, (j + .5) / 15.0); var hh := (top - ceil_) / 15.0; var c := WALLS[1].lerp(rock, minf(1.0, j / 6.0)).darkened(j * .016)
		for i in 7: var u := -H + (i + .5) * H * 2 / 7; var cc := c.darkened(r.randf() * .12); var d := .5 + r.randf() * .2; var L := H * 2 / 7 - .04; t.box(PIT + Vector3(u, y, -H - .2), Vector3(L, hh - .04, d), cc); t.box(PIT + Vector3(u, y, H + .2), Vector3(L, hh - .04, d), cc.darkened(.03)); t.box(PIT + Vector3(-H - .2, y, u), Vector3(d, hh - .04, L), cc.lightened(.03)); t.box(PIT + Vector3(H + .2, y, u), Vector3(d, hh - .04, L), cc)
	_mesh(t.done()); var mid := (top + ceil_) / 2; for s in [-1.0, 1.0]: kit.col_box(PIT + Vector3(s * (H + 1), mid - 3, 0), Vector3(2, top - ceil_ - 6, H * 2 + 4)); kit.col_box(PIT + Vector3(0, mid - 3, s * (H + 1)), Vector3(H * 2 + 4, top - ceil_ - 6, 2))
	# six flights round the inside, with a landing at each corner
	var W := 2.6; var e := H - W / 2; var cs := [Vector3(e, 0, e), Vector3(-e, 0, e), Vector3(-e, 0, -e), Vector3(e, 0, -e)]; var n := 6; var dy := (top - BOTTOM) / n; t = TownMesh.new()
	for i in n + 1:
		var c: Vector3 = PIT + cs[i % 4] + Vector3(0, top - dy * i, 0); if i > 0 and i < n: t.box(c - Vector3(0, .2, 0), Vector3(W, .4, W), Color("7a6248")); _solid(c - Vector3(0, .25, 0), Vector3(W + .1, .5, W + .1))
		if i < n:
			var q: Vector3 = PIT + cs[(i + 1) % 4] + Vector3(0, top - dy * (i + 1), 0); var d := (q - c) * Vector3(1, 0, 1); d = d.normalized(); var a := c + d * W / 2; var b := q - d * W / 2; flight(b, a, W, Color("8d8478"))
			var side := Vector3(-d.z, 0, d.x); if (PIT - c).dot(side) < 0: side = -side
			_slant(t, a + side * (W / 2 - .1), b + side * (W / 2 - .1)); var cn := c + side * (W / 2 - .1); if i > 0: t.box(cn + Vector3(0, .5, 0) - d * W / 2, Vector3(.12, 1.0, .12), DARK)
		if i % 2 == 1 or i == 0: var lp: Vector3 = PIT + cs[i % 4] * 1.12 + Vector3(0, top - dy * i + 2.3, 0); _lantern(lp); kit.light(lp, Color(1, .72, .40), 1.9, 13.0, false)
	_mesh(t.done())
	# the rim, with a gap where the stairs begin and another for the gangway
	for q in [[x0, -H, x1, -H], [x0, -H, x0, H], [x1, -H, x1, -1.7], [x1, 1.7, x1, H - W - .1], [x0, H, x1 - W, H]]: rail(Vector3(q[0], top, q[1]), Vector3(q[2], top, q[3]))
	rail(Vector3(x1 - W, top, H - W), Vector3(x1, top, H - W)); _solid(PIT + Vector3(e, top - .25, e), Vector3(W + .1, .5, W + .1)); t = TownMesh.new(); t.box(PIT + Vector3(e, top - .2, e), Vector3(W, .4, W), Color("7a6248")); _mesh(t.done())
	deck(PIT.x + 2.75, x1 + .4, -1.6, 1.6, true, top); map_rects.pop_back(); for s in [-1.0, 1.0]: rail(Vector3(PIT.x + 3.0, top, s * 1.55), Vector3(x1, top, s * 1.55))
	# the wheel that lets everything down
	t = TownMesh.new(); for sx in [-1.0, 1.0]: for sz in [-1.0, 1.0]: var a := PIT + Vector3(sx * (H + .9), top, sz * (H + .9)); var b := PIT + Vector3(sx * 2.0, top + 15.0, sz * 1.2); _beam(t, a, b, .42, TownMesh.WOOD.darkened(.1)); _beam(t, a.lerp(b, .45), PIT + Vector3(-sx * 2.0, top + 15.0, sz * 1.2).lerp(PIT + Vector3(-sx * (H + .9), top, sz * (H + .9)), .55), .22, TownMesh.WOOD); _solid(a + Vector3(0, 1.5, 0), Vector3(.7, 3, .7))
	for y in [5.0, 10.0]: var k: float = lerpf(H + .9, 2.0, y / 15.0); var kz: float = lerpf(H + .9, 1.2, y / 15.0); for s in [-1.0, 1.0]: t.box(PIT + Vector3(0, top + y, s * kz), Vector3(k * 2, .26, .26), TownMesh.WOOD); t.box(PIT + Vector3(s * k, top + y, 0), Vector3(.26, .26, kz * 2), TownMesh.WOOD)
	t.box(PIT + Vector3(0, top + 15.2, 0), Vector3(5.2, .4, 3.6), TownMesh.WOOD); t.box(PIT + Vector3(0, top + 18.6, 0), Vector3(6.4, .3, 4.6), Color("eef3f8")); for sx in [-2.6, 2.6]: for sz in [-1.6, 1.6]: t.box(PIT + Vector3(sx, top + 16.9, sz), Vector3(.2, 3.2, .2), TownMesh.WOOD)
	_mesh(t.done())
	_wheel = Node3D.new(); _wheel.position = PIT + Vector3(0, top + 16.8, 0); add_child(_wheel); t = TownMesh.new(); for i in 20: var a := TAU * i / 20; t.box(Vector3(cos(a) * 1.35, sin(a) * 1.35, 0), Vector3(.16, .46, .3), RUST, Basis(Vector3.BACK, a))
	for i in 4: t.box(Vector3.ZERO, Vector3(.10, 2.6, .12), DARK, Basis(Vector3.BACK, PI / 4 * i))
	var wm := MeshInstance3D.new(); wm.mesh = t.done(); _wheel.add_child(wm)
	_lift = AnimatableBody3D.new(); _lift.collision_layer = 1; _lift.sync_to_physics = true; _lift.position = PIT + Vector3(0, top, 0); t = TownMesh.new(); for i in 9: t.box(Vector3(-2.35 + i * .588, -.1, 0), Vector3(.56, .2, 5.3), Color("a5825c").darkened(.06 * (i % 2)))
	for sx in [-2.5, 2.5]: for sz in [-2.5, 2.5]: t.box(Vector3(sx, 1.6, sz), Vector3(.16, 3.4, .16), DARK)
	for s in [-1.0, 1.0]: t.box(Vector3(0, 3.3, s * 2.5), Vector3(5.2, .16, .16), DARK); t.box(Vector3(s * 2.5, 3.3, 0), Vector3(.16, .16, 5.2), DARK); t.box(Vector3(0, 1.0, s * 2.5), Vector3(5.0, .08, .08), Color("d9b24a"))
	t.box(Vector3(-2.5, 1.0, 0), Vector3(.08, .08, 5.0), Color("d9b24a")); t.box(Vector3(0, 3.3, 0), Vector3(.2, .2, 5.0), DARK); t.box(Vector3(-1.9, .6, -1.9), Vector3(.2, 1.2, .2), RUST); t.box(Vector3(-1.9, 1.3, -1.75), Vector3(.07, .6, .07), Color("d9b24a"), Basis(Vector3.RIGHT, .5))
	var lm := MeshInstance3D.new(); lm.mesh = t.done(); _lift.add_child(lm); for q in [[Vector3(0, -.15, 0), Vector3(5.3, .3, 5.3)], [Vector3(0, .8, -2.5), Vector3(5.2, 1.6, .12)], [Vector3(0, .8, 2.5), Vector3(5.2, 1.6, .12)], [Vector3(-2.5, .8, 0), Vector3(.12, 1.6, 5.2)]]: var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = q[1]; c.shape = bs; c.position = q[0]; _lift.add_child(c)
	add_child(_lift); var ln := OmniLight3D.new(); ln.position = Vector3(0, 2.9, 0); ln.light_color = Color(1, .74, .42); ln.light_energy = 1.5; ln.omni_range = 9.0; ln.shadow_enabled = false; _lift.add_child(ln); _ropes = MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(.07, 1, .07); cb.material = Town._flat_of(COAL); _ropes.mesh = cb; add_child(_ropes)
	var u := Interactable.new(); u.reach = 2.0; u.position = Vector3(-1.6, 0, -1.6); u.prompt = "Pull the lever"; _lift.add_child(u); u.used.connect(func() -> void: _send(BOTTOM if _lift_to > 0 else Y1)); _levers = [_use(Vector3(x1 + 1.6, top, 2.4), "Call the lift", func() -> void: _send(Y1), 2.0), _use(PIT + Vector3(4.6, BOTTOM, 0), "Call the lift", func() -> void: _send(BOTTOM), 2.2)]
	_cavern()
static func _beam(t: TownMesh, a: Vector3, b: Vector3, w: float, c: Color) -> void: t.box((a + b) / 2, Vector3(w, w, a.distance_to(b)), c, Basis.looking_at((b - a).normalized(), Vector3.UP if absf((b - a).normalized().y) < .99 else Vector3.RIGHT))
## A handrail that follows the steps.
func _slant(t: TownMesh, a: Vector3, b: Vector3) -> void:
	_beam(t, a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), .08, Color("d9b24a")); _beam(t, a + Vector3(0, .5, 0), b + Vector3(0, .5, 0), .05, DARK); for i in 8: t.box(a.lerp(b, i / 7.0) + Vector3(0, .5, 0), Vector3(.08, 1.0, .08), DARK)
	var d := b - a; var L := Vector2(d.x, d.z).length(); var bx := BoxShape3D.new(); bx.size = Vector3(.10, 1.1, d.length()); var cs_ := CollisionShape3D.new(); cs_.shape = bx; cs_.position = (a + b) / 2 + Vector3(0, .5, 0); cs_.rotation = Vector3(-atan2(d.y, L), atan2(d.x, d.z), 0); kit.fine_shape(bx, cs_.position); var made: CollisionShape3D = kit._fine.get_child(-1); made.rotation = cs_.rotation; cs_.free()
func _send(y: float) -> void:
	if is_equal_approx(_lift_to, y) and absf(_lift.position.y - y) < .05: return
	if not is_equal_approx(_lift_to, y): Sfx.at("clang", _lift.global_position, -4, .6)
	_lift_to = y
## The lift, and the net under everything.
func _physics_process(dt: float) -> void:
	super(dt); if player == null or _lift == null: return
	var y := _lift.position.y; var left := _lift_to - y; var near_ := minf(minf(absf(left), absf(y - Y1)), absf(y - BOTTOM)); var v := clampf(.5 + near_ * 1.2, .5, 5.2); if absf(left) > .001: _lift.position.y = move_toward(y, _lift_to, v * dt)
	var p := player.global_position; var on := absf(p.x - PIT.x) < 2.7 and absf(p.z - PIT.z) < 2.7 and absf(p.y - _lift.position.y) < 1.0
	if on and p.y < BOTTOM + 4.0: _rode = true
	if _rode and not on and p.y > Y1 - .3 and p.y < Y1 + 2.0: Game.feat("deep"); _rode = false
	if on and p.y > BOTTOM + 8.0: _rode = false
	if player.velocity.y < -15.0 and absf(p.x - PIT.x) < H + .5 and absf(p.z - PIT.z) < H + .5 and p.y > BOTTOM + 2.0 and not player.frozen and not on: player.velocity = Vector3.ZERO; Sfx.at("cloth", p, 2, .6); line.emit("", ["There is a net. There has always been a net. You are not the first.", "The net has a sign on it. The sign says WELL DONE.", "A net, a bounce, and a bored voice from somewhere above you: \"That's four today.\""][randi() % 3]); blink(func() -> void: put(Vector3(PIT.x + H + 2.2, Y1 + .05, 3.6), PI / 2))
func _cavern() -> void:
	kit.begin("cave"); var r := RandomNumberGenerator.new(); r.seed = 14; var t := TownMesh.new(); var rock := Color("7d7680"); var y0 := BOTTOM; var y1 := BOTTOM + 11.0; var c0 := Vector2(CAVE.position); var c1 := Vector2(CAVE.end); var cx := (c0.x + c1.x) / 2; var cz := (c0.y + c1.y) / 2
	kit.col_box(Vector3(cx, y0 - 1, cz), Vector3(CAVE.size.x + 4, 2, CAVE.size.y + 4)); for q in [[Vector3(c0.x - 1, y0 + 5, cz), Vector3(2, 13, CAVE.size.y + 4)], [Vector3(c1.x + 1, y0 + 5, cz), Vector3(2, 13, CAVE.size.y + 4)], [Vector3(cx, y0 + 5, c0.y - 1), Vector3(CAVE.size.x + 4, 13, 2)], [Vector3(cx, y0 + 5, c1.y + 1), Vector3(CAVE.size.x + 4, 13, 2)]]: kit.col_box(q[0], q[1]); t.box(q[0], q[1], rock.darkened(.22))
	for q in [[c0.x, PIT.x - H, c0.y, c1.y], [PIT.x + H, c1.x, c0.y, c1.y], [PIT.x - H, PIT.x + H, c0.y, PIT.z - H], [PIT.x - H, PIT.x + H, PIT.z + H, c1.y]]: var c := Vector3((q[0] + q[1]) / 2, y1 + .8, (q[2] + q[3]) / 2); var s := Vector3(q[1] - q[0], 1.6, q[3] - q[2]); t.box(c, s, rock.darkened(.3)); kit.col_box(c, s)
	for i in 230: # broken stone along every wall and hanging from the roof
		var k := i % 5; var a := r.randf(); var p := Vector3(lerpf(c0.x, c1.x, a), y0 + r.randf() * 9.0, c0.y) if k == 0 else (Vector3(lerpf(c0.x, c1.x, a), y0 + r.randf() * 9.0, c1.y) if k == 1 else (Vector3(c0.x, y0 + r.randf() * 9.0, lerpf(c0.y, c1.y, a)) if k == 2 else (Vector3(c1.x, y0 + r.randf() * 9.0, lerpf(c0.y, c1.y, a)) if k == 3 else Vector3(lerpf(c0.x, c1.x, a), y1 + .2, lerpf(c0.y, c1.y, r.randf())))))
		if k == 4 and absf(p.x - PIT.x) < H + 1.6 and absf(p.z - PIT.z) < H + 1.6: continue
		t.blob(p, r.randf_range(.8, 1.9), rock.darkened(r.randf() * .25).lerp(Color("6a5a50"), r.randf() * .3), 6); if k == 4 and i % 2: t.cone(p - Vector3(0, r.randf_range(1.2, 3.0), 0), .02, .5, 3.0, rock.darkened(.1), 6, false)
	_mesh(t.done()); t = TownMesh.new(); var fl := wild(Color("8c8279"), Color("6d6664"), Color("a39683"), .2); var pm := PlaneMesh.new(); pm.size = CAVE.size; _mesh(pm, fl, Vector3(cx, y0 + .005, cz), false).set_meta("keep", true)
	for q in [[-14, -20], [-14, 20], [30, -20], [30, 20], [-2, -20], [20, 20], [-2, 20], [20, -20]]: # props of whole trees
		t.cone(Vector3(q[0], y0, q[1]), .5, .42, 11.2, Color("7a5f45"), 9); _beam(t, Vector3(q[0], y0 + 8.0, q[1]), Vector3(q[0] + 2.4, y1, q[1]), .3, Color("7a5f45")); _beam(t, Vector3(q[0], y0 + 8.0, q[1]), Vector3(q[0] - 2.4, y1, q[1]), .3, Color("7a5f45")); _post(Vector3(q[0], y0, q[1]), .5, 4.0)
	for z in [-.55, .55]: t.box(Vector3(cx - 4, y0 + .08, 14.4 + z), Vector3(48, .1, .1), DARK)
	for i in 32: t.box(Vector3(cx - 27 + i * 1.5, y0 + .04, 14.4), Vector3(.24, .08, 1.8), Color("6a5440"))
	_mesh(t.done()); var hues := [Color("6fb6ff"), Color("ffb45a"), Color("9a86ff")]
	for q in [[-20, -23, 0], [-21.6, 12, 0], [34, -23.4, 1], [37, 8, 0], [-1, 24.6, 2], [36.6, 23.6, 2], [12, -24.8, 0], [-22, 0, 1]]: # and the light it has of its own
		var cr := SurfaceTool.new(); cr.begin(Mesh.PRIMITIVE_TRIANGLES); var ct := TownMesh.new(); for i in 7: var a := r.randf() * TAU; ct.cone(Vector3(cos(a) * .5 * (i % 3), 0, sin(a) * .5 * (i % 3)), .24, .05, 1.0 + r.randf() * 1.7, Color.WHITE, 6)
		var gm := Fx.glow(hues[q[2]], 1.3).duplicate(); var cm := MeshInstance3D.new(); cm.mesh = ct.st.commit(); cm.material_override = gm; cm.position = Vector3(q[0], y0, q[1]); cm.rotation = Vector3(.2 * sin(q[0]), 0, .25 * cos(q[1])); cm.set_meta("keep", true); kit.room.add_child(cm); kit.light(Vector3(q[0], y0 + 1.8, q[1]), hues[q[2]], 1.7, 12.0, false); cr.clear()
	for q in [[-10, -12], [26, -12], [-10, 10], [28, 10], [18, 22]]: var p := Vector3(q[0], y0 + 3.2, q[1]); kit.box("wood", p + Vector3(0, -1.6, .3), Vector3(.14, 3.4, .14)); _lantern(p); kit.light(p, Color(1, .74, .42), 2.0, 15.0, false)
	for q in [["crates", 0, Vector3(30, y0, -6), .3], ["barrels", 0, Vector3(33, y0, -2), 0], ["sacks", 0, Vector3(-17, y0, -21), 0], ["wood", 0, Vector3(14, y0, 24.2), 0], ["table", 0, Vector3(27, y0, 3.4), .4], ["barrow", 0, Vector3(-18, y0, 2), 1.4], ["barrow", 1, Vector3(-19, y0, -11), 1.8]]: fill(q[0], q[1], q[2], q[3])
	for q in [[-14, -14], [-14, 14], [30, -14], [30, 14], [8, 0]]: kit.light(Vector3(q[0], y0 + 7.0, q[1]), Color(.80, .82, 1.0) if q[0] == 8 else Color(1, .80, .56), 5.0, 30.0, false)
	for i in 2: _cars.append([free_mesh(_cart(i == 0), Vector3(0, y0 + .12, 14.4), PI / 2), "deep", i * 22.0])
	spots["rope"] = Vector3(PIT.x + 4.6, y0 + .02, -7.6); t = TownMesh.new(); for i in 36: t.box(Vector3(PIT.x + 4.6, y0 + .5 + i * 1.0, -8.3), Vector3(.13, 1.02, .13), Color("cbb387").darkened(.06 * (i % 2))); if i % 4 == 0: t.box(Vector3(PIT.x + 4.6, y0 + 1.6 + i, -8.18), Vector3(.24, .16, .05), Color("d9b24a"))
	_mesh(t.done()); _sign("THE DAY'S DEPTH", Vector3(-22.7, y0 + 3.6, 11.5), 90, 90, Color("e8dcc0")); _sign("3,988 ft", Vector3(-22.7, y0 + 2.8, 11.5), 90, 160, Color("fff3d0"))
	for i in VEINS.size(): var q: Array = VEINS[i]; _vein(i, Vector3(q[0], y0, q[1]), [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1)][q[2]])

# ================================================================ a pick, and a place to put it
## Three strikes, each on the beat: the vein brightens and fades, and the brighter it is when you hit it, the better what comes out.
func _vein(i: int, p: Vector3, out: Vector3) -> void:
	var t := TownMesh.new(); var r := RandomNumberGenerator.new(); r.seed = i + 1; for k in 9: t.blob(Vector3(r.randf_range(-1.0, 1.0), .5 + r.randf() * 1.7, r.randf_range(-.2, .2)), r.randf_range(.3, .6), Color("6b6570").darkened(r.randf() * .2), 6)
	var n := Node3D.new(); n.position = p; n.rotation.y = atan2(out.x, out.z); add_child(n); var m := MeshInstance3D.new(); m.mesh = t.done(); n.add_child(m); var g := TownMesh.new(); for k in 6: g.blob(Vector3(r.randf_range(-.8, .8), .8 + r.randf() * 1.2, .38 + r.randf() * .16), .13, Color.WHITE, 5)
	var gl := MeshInstance3D.new(); gl.mesh = g.st.commit(); var mat := Fx.glow(Color(.75, .86, 1.0), .5).duplicate() as StandardMaterial3D; gl.material_override = mat; n.add_child(gl); var u := _use(p + out * 1.5, "Work the vein", func() -> void: pass, 1.9); u.used.connect(_swing_pick.bind(i)); _veins.append({"n": n, "mat": mat, "glow": gl, "use": u, "at": p, "out": out})
const BEAT := 1.25
static func beat(t: float) -> float: return pow(maxf(0.0, sin(PI * fposmod(t, BEAT) / BEAT)), 3.0)
## 0, 1 or 2 for one strike, by how bright the vein was.
static func strike_worth(b: float) -> int: return 2 if b > .80 else (1 if b > .35 else 0)
static func ore_for(score: int) -> int: return clampi([0, 0, 1, 1, 2, 3, 4][clampi(score, 0, 6)], 0, 4)
func _ore_book() -> Dictionary:
	var b: Dictionary = Pastimes.book().get_or_add("ore", {"day": -1, "done": [], "bag": [], "best": 0}); if int(b.day) != hours.day: b.day = hours.day; b.done = []
	return b
func _worked(i: int) -> bool: var d: Array = _ore_book().done; return d.has(i) or d.has(float(i))
func _swing_pick(i: int) -> void:
	if _worked(i): return
	var v: Dictionary = _veins[i]
	if _strike.get("i", -1) != i: _strike = {"i": i, "t": 0.0, "n": 0, "score": 0}; v.use.prompt = "Strike when it is brightest   (1 of 3)"; Sfx.at("click_plate", v.at, -6, 1.4); return
	var w := strike_worth(beat(_strike.t)); _strike.n += 1; _strike.score += w; Sfx.at("clang", v.at, -2 + w * 2, .8 + w * .25); fx(v.at + v.out * .7 + Vector3(0, 1.3, 0), "spark" if w > 0 else "dust"); Game.notice.emit(["A dull knock.", "It rings.", "It sings!"][w], "")
	if _strike.n < 3: v.use.prompt = "Strike when it is brightest   (%d of 3)" % (_strike.n + 1); return
	var k := ore_for(_strike.score); var b := _ore_book(); b.done.append(i); b.bag.append(k); _strike = {}; if k == 4: b["star"] = 1
	Game.notice.emit("You have %s." % ORE[k][0], "gold" if k > 2 else ""); Sfx.ui("coin", -6); Game.save(); _ore_words()
func _ore_words() -> void:
	var b := _ore_book(); for i in _veins.size(): var on := not _worked(i); _veins[i].glow.visible = on; _veins[i].use.enabled = on; if on and _strike.get("i", -1) != i: _veins[i].use.prompt = "Work the vein"
	var sum := 0; for k in b.bag: sum += int(ORE[int(k)][1])
	if _nella: _nella.enabled = sum > 0; _nella.prompt = "Sell %d piece%s of ore   (%d gold)" % [b.bag.size(), "" if b.bag.size() == 1 else "s", sum]
func _sell_ore() -> void:
	var b := _ore_book(); if b.bag.is_empty(): return
	var sum := 0; var best := 0; for k in b.bag: sum += int(ORE[int(k)][1]); best = maxi(best, int(k))
	b.bag = []; Game.profile.gold = int(Game.profile.gold) + sum; Game.changed.emit(); Sfx.ui("coin"); Game.notice.emit("+%d gold" % sum, "gold"); line.emit("Nella Voss", ["Lead. ...Lead. Well, somebody has to find it.", "Iron. Plain, honest iron. Good.", "Copper, and blue with it. You have a decent ear.", "Is that thread? Hold it to the light. ...Yes. Do not tell my uncle that I smiled.", "Shut the door. Shut it. That is star iron. It looks like something you would kick, does it not?"][best]); if best == 4: Game.feat("ore")
	Game.save(); _ore_words()

# ================================================================ the top terrace
func _heights() -> void:
	kit.begin("heights"); var t := TownMesh.new() # the cairn the place is named for
	for i in 60: var a := i * 2.4; var y := (i / 60.0) * 3.4; var rr := 2.3 * (1.0 - y / 4.2); t.blob(Vector3(cos(a) * rr * .8, y + .2, sin(a) * rr * .8), .62 - y * .08, WALLS[i % 5].darkened(.12 + .08 * (i % 3)), 6)
	_furn(t.done(), Vector3(-33, Y2, 0), 0, Vector3(4.4, 3.2, 4.4)); for i in 28: var a := i * 2.05; var ring := 2.9 + (i % 3) * .42; var m := MeshInstance3D.new(); var s := TownMesh.new(); s.blob(Vector3.ZERO, .24 + (i % 4) * .05, WALLS[(i * 2) % 5], 6); m.mesh = s.done(); m.position = Vector3(-33 + cos(a) * ring, Y2 + .12, sin(a) * ring); m.visible = false; add_child(m); _stones.append(m)
	_cairn_use = _use(Vector3(-29.4, Y2, 1.6), "Add a stone", _add_stone, 2.4); _sign("ONE EACH", Vector3(-30.2, Y2 + .55, -2.6), 90, 60, Color("4a4a52")); kit.box("stone_world", Vector3(-30.6, Y2 + .5, -2.6), Vector3(.7, 1.0, 1.7), true, Vector3.ZERO, .06)
	# the count house: one room, one book
	var s0 := shop("hc_count", "The Count House", Vector3(-44.6, Y2, -16), PI / 2, 11, 9, ROOFS[1], WALLS[0], 1); map_icons[-1][0] = "guild"; _shelf(s0, Vector3(0, 0, -3.95), 8.0, 0, _ledgers); _shelf(s0, Vector3(4.9, 0, -.6), 4.6, -PI / 2, _ledgers); t = TownMesh.new(); t.box(Vector3(0, .5, 0), Vector3(2.6, 1.0, 1.1), TownMesh.WOOD); for s in [-1.0, 1.0]: t.box(Vector3(s * .5, 1.12, 0), Vector3(.98, .16, .84), Color("f3ead0"), Basis(Vector3.BACK, s * -.08))
	t.box(Vector3(0, 1.03, 0), Vector3(2.1, .05, .95), Color("6a2f34")); _furn(t.done(), _in(s0, Vector3(.6, 0, -1.4)), s0.yaw, Vector3(2.7, 1.2, 1.2)); _use(_in(s0, Vector3(.6, 0, -.2)), "Read the count", _read_count, 2.2); _indoors()
	# the bell, on its own rock
	t = TownMesh.new(); for x in [-1.3, 1.3]: _beam(t, Vector3(x * 1.5, 0, 0), Vector3(x, 4.6, 0), .3, TownMesh.WOOD)
	t.box(Vector3(0, 4.7, 0), Vector3(4.0, .34, .5), TownMesh.WOOD); t.box(Vector3(0, 5.0, 0), Vector3(4.6, .2, 1.8), Color("eef3f8")); t.cone(Vector3(0, 2.9, 0), .86, .60, .25, Color("c49a44"), 14, false); t.cone(Vector3(0, 3.15, 0), .60, .36, 1.1, Color("d9b24a"), 14); t.blob(Vector3(0, 2.84, 0), .17, DARK, 6); _furn(t.done(), Vector3(-44.8, Y2, 6.5), PI / 2, Vector3(4.2, 2.6, .8)); _use(Vector3(-42.4, Y2, 6.5), "Ring the bell", func() -> void: Sfx.at("bell", Vector3(-44.8, Y2 + 3, 6.5), 6, .7); line.emit("", "It goes out over the edge and does not come back. Somewhere under your feet, very small, a bird answers."), 2.4)
	# a pool that has never once frozen
	t = TownMesh.new(); for i in 22: var a := TAU * i / 22; t.blob(Vector3(cos(a) * 4.0, .12, sin(a) * 3.1), .55 + (i % 3) * .1, WALLS[i % 5].darkened(.2), 6)
	_mesh(t.done(), null, Vector3(-26, Y2, 17)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for i in 22: for v in [Vector3.ZERO, Vector3(cos(TAU * i / 22) * 4.0, 0, sin(TAU * i / 22) * 3.1), Vector3(cos(TAU * (i + 1) / 22) * 4.0, 0, sin(TAU * (i + 1) / 22) * 3.1)]: st.set_normal(Vector3.UP); st.add_vertex(v)
	var wm := ShaderMaterial.new(); wm.shader = preload("res://assets/water.gdshader"); _mesh(st.commit(), wm, Vector3(-26, Y2 + .16, 17), false).set_meta("keep", true); for i in 3: _smoke(Vector3(-28 + i * 2, Y2 + .3, 16.4 + i % 2), Color(1, 1, 1, .20), .8)
	kit.plan(Vector3(-26, Y2 + .4, 17), Vector3(8.6, .8, 6.8)); _use(Vector3(-21.4, Y2, 17), "Put your hands in", func() -> void: line.emit("", ["Hot, all the way to the elbow. You had forgotten that you had fingers.", "Somebody has scratched a line on the edge stone: \"Boots off. H. Oxley.\"", "It smells of matches. You stay a little longer than you meant to."][randi() % 3]), 2.6)
	_use(Vector3(-15.4, Y2, 0), "Look out", func() -> void: line.emit("", "The whole plain, white at this end and green at the other. The Tower stands in the middle of it, and from here you can see how thin it is, and how much of the sky it has used."), 2.4)
func _ledgers(t: TownMesh, y: float, L: float) -> void: for i in int(L / .16): t.box(Vector3(-L / 2 + .12 + i * .16, y + .17, 0), Vector3(.13, .30 + (i * 7 % 5) * .015, .24), [Color("6a2f34"), Color("3f4a5a"), Color("5a4a38")][(i * 3 + int(y * 9)) % 3])
func _read_count() -> void: var q := int(Game.profile.highest); line.emit("The count", ["\"One foot. Hard.\"", "\"Four inches. Found a boot.\"", "\"No digging. Snow to the lintel. Sang.\"", "\"Six feet! Nobody knows why. Went to bed.\"", "\"Twelve.\"", "\"A climber came through today. Going up, %d floors so far. I told them we would meet them on the other side.\"" % q][randi() % 6])
func _cairn() -> Dictionary: return Pastimes.book().get_or_add("cairn", {"day": -1, "n": 0})
func _cairn_words() -> void:
	var c := _cairn(); for i in _stones.size(): _stones[i].visible = i < int(c.n)
	_cairn_use.enabled = int(c.day) != hours.day
func _add_stone() -> void: var c := _cairn(); c.day = hours.day; c.n = int(c.n) + 1; Sfx.at("click_plate", player.global_position, -2, .7); line.emit("", "You put a stone with the others. There are %d of yours now." % int(c.n) if int(c.n) > 1 else "You put a stone with the others. Nobody claps. Somebody nods."); Game.save(); _cairn_words(); if int(c.n) >= 7: Game.feat("stone")

# ================================================================ putting it together
func _raise() -> void:
	_mountain(); _terraces(); _streets(); _shops(); _works(); _heights(); notices(Vector3(56, 0, 5.8), PI, NOTICES)
	var t := TownMesh.new(); for id in doors: var d: Dictionary = doors[id]; t.box(d.c + Vector3(0, .008, 0), Vector3(d.w - .4, .012, d.d - .4), Color("4a3728"), Basis(Vector3.UP, d.yaw)) # no snow between the boards
	_mesh(t.done(), null, Vector3.ZERO, false)
	map_names = [["The Road", Vector2(104, 0)], ["Coat Street", Vector2(58, 0)], ["Coat Street North", Vector2(58, -28)], ["Coat Street South", Vector2(60, 28)], ["The Works", Vector2(8, 0)], ["Fire Street", Vector2(12, -24)], ["Soup Street", Vector2(8, 25)], ["The Cairn", Vector2(-33, 0)], ["Top Row", Vector2(-34, -27)], ["The Warm Pool", Vector2(-27, 20)]]; MiniMap.paint(self)
func more_roofs() -> Array: return [[Vector4(PIT.x, PIT.z, .1, .1), Vector4(0, 1, 0, 0)]]
func place_name() -> String: return "The Bottom of the Works" if player.global_position.y < BOTTOM + 9.0 else ("The Shaft" if player.global_position.y < -1.0 else super())
func _process(dt: float) -> void:
	super(dt); if player == null or hours == null: return
	var deep_ := smoothstep(4.0, -16.0, player.global_position.y); hours.dim = lerpf(1.0, .85, deep_); hours.indoors = deep_ > .3; TownMesh.mat().set_shader_parameter("snow", maxf(.74, float(hours.air.snow) * .92))
	var y := _lift.position.y; var top := Y1 + 15.6; _ropes.position = Vector3(PIT.x, (y + 3.3 + top) / 2, PIT.z); _ropes.scale.y = top - y - 3.3; _wheel.rotation.z = y * .74
	for q in _cars:
		var n: Node3D = q[0]
		match q[1]:
			"rail": var u := pingpong(now * 1.2 + q[2], 34.0); n.position.x = -7.0 + u; n.rotation.z = sin(now * 9.0 + q[2]) * .008
			"deep": var u := pingpong(now * 1.5 + q[2], 42.0); n.position.x = -17.0 + u
			"wire": var u := fposmod(now * .012 + q[2], 1.0) * 2.0; var back := u > 1.0; var f := 2.0 - u if back else u; var k := 46.0 / 86.0; var a := Vector3(56, 8, 0); var b := Vector3(10, 16, 0); var c := Vector3(-30, 21, 0); n.position = (a.lerp(b, f / k) if f < k else b.lerp(c, (f - k) / (1.0 - k))) + Vector3(0, 0, 31.4 + (1.3 if back else -1.3)); n.rotation.x = sin(now * 1.3 + q[2] * 20.0) * .08
	if not _strike.is_empty():
		_strike.t += dt; var v: Dictionary = _veins[_strike.i]; v.mat.emission_energy_multiplier = .3 + beat(_strike.t) * 5.0; v.glow.scale = Vector3.ONE * (1.0 + beat(_strike.t) * .25)
		if player.global_position.distance_to(v.use.global_position) > 3.2: v.mat.emission_energy_multiplier = .5; v.glow.scale = Vector3.ONE; _strike = {}; _ore_words()
	for b in _birds: b[0].position.y = b[1] + absf(sin(now * 3.0 + b[1])) * .04; b[0].rotation.y = sin(now * .8 + b[2]) * 1.2

func _people() -> void:
	named("Foreman Hild Oxley", "smith", true, 6, Vector3(19.6, Y1, 5.0), -PI / 2, "fold", ["Mind the edge."]); named("Osk Barrow, liftman", "folk", false, 7, Vector3(19.0, Y1, -3.4), -PI / 2 + .3, "hips", ["Up or down?"]); named("Old Tam Quill, who keeps the count", "elder", false, 3, _in(doors["hc_count"], Vector3(.6, 0, -2.6)), PI / 2, "read", ["One foot. Hard."])
	named("Nella Voss, assayer", "folk", true, 14, Vector3(26.0, Y1, -20), -PI / 2, "fold", ["Lead. ...Lead."]); named("Fenn Tallow, canary keeper", "folk", true, 10, Vector3(24.0, BOTTOM, 6.4), -PI / 2, "talk", ["Shh. Listen to him."]); named("Mother Ursel, bell in the snow", "priest", true, 2, Vector3(-41.6, Y2, 9.0), PI / 2, "pray", ["Come toward the bell."]); named("Joss Underhill, digger", "folk", false, 16, Vector3(-19.4, BOTTOM, 11.0), -PI / 2, "hammer", ["Cheese, anybody?"])
	for q in [["hc_armor", "keeper", false, 12, Vector3(1.4, 0, -2.5)], ["hc_smith", "smith", true, 1, Vector3(2.6, 0, -.9)], ["hc_inn", "baker", true, 5, Vector3(3.8, 0, -3.4)]]: var d: Dictionary = doors[q[0]]; named(keepers[q[0]], q[1], q[2], q[3], _in(d, q[4]), d.yaw, "hammer" if q[1] == "smith" else "serve")
	for i in 2:
		var t := TownMesh.new(); var g := Color("d9b24a"); t.cone(Vector3.ZERO, .3, .3, .04, g, 12); t.cone(Vector3(0, .62, 0), .3, .05, .22, g, 12, false); for k in 10: t.box(Vector3(cos(TAU * k / 10) * .29, .32, sin(TAU * k / 10) * .29), Vector3(.015, .62, .015), g)
		t.box(Vector3(0, .2, 0), Vector3(.5, .02, .02), TownMesh.WOOD); var c := MeshInstance3D.new(); c.mesh = t.done(); c.position = Vector3(26.6 + i * .8, BOTTOM + .92, 3.2 + i * .3); add_child(c); var bt := TownMesh.new(); bt.ball(Vector3.ZERO, Vector3(.07, .08, .10), Color("f2cf3a"), 8, 5); bt.ball(Vector3(0, .09, .06), Vector3(.05, .05, .05), Color("f2cf3a"), 7, 5); bt.box(Vector3(0, .09, .12), Vector3(.02, .02, .04), Color("d9743a")); var b := MeshInstance3D.new(); b.mesh = bt.done(); b.position = c.position + Vector3(0, .28, 0); add_child(b); _birds.append([b, b.position.y, i * 2.0])
	way([Vector3(100, 0, 0), Vector3(88, 0, 0), Vector3(76, 0, 0), Vector3(64, 0, .6), Vector3(52, 0, -.4), Vector3(40, 0, 0), Vector3(40, 0, 7.6), Vector3(32.4, 0, 7.6), Vector3(32.4, Y1, 24.6), Vector3(26, Y1, 24.6), Vector3(24, Y1, 15), Vector3(24, Y1, 0), Vector3(24, Y1, -13), Vector3(20.4, Y1, -24.6), Vector3(12, Y1, -25.6), Vector3(2, Y1, -24.4), Vector3(-7, Y1, -20), Vector3(-6.4, Y1, -7.6), Vector3(-11.8, Y1, -7.6), Vector3(-11.8, Y2, -24.6), Vector3(-18, Y2, -24.6), Vector3(-24, Y2, -12), Vector3(-24, Y2, 5), Vector3(-19.4, Y2, 12), Vector3(-18.6, Y2, 24.6), Vector3(-11.8, Y2, 24.6), Vector3(-11.8, Y1, 7.6), Vector3(-6.4, Y1, 7.6), Vector3(-4, Y1, 14.6), Vector3(8, Y1, 14.6), Vector3(24, Y1, 15)])
	way([Vector3(40, 0, 0), Vector3(40, 0, -7.6), Vector3(32.4, 0, -7.6), Vector3(32.4, Y1, -24.6), Vector3(26, Y1, -24.6), Vector3(20.4, Y1, -24.6)]); way([Vector3(64, 0, .6), Vector3(64, 0, 13), Vector3(58, 0, 28), Vector3(68, 0, 28.6), Vector3(71, 0, 18), Vector3(76, 0, 0), Vector3(71, 0, -14), Vector3(66, 0, -27.4), Vector3(54, 0, -26.6), Vector3(43.6, 0, -24), Vector3(40, 0, -7.6)]); way([Vector3(-18, Y2, -24.6), Vector3(-30, Y2, -26), Vector3(-37, Y2, -24.6), Vector3(-37.4, Y2, -10), Vector3(-39, Y2, 2), Vector3(-37, Y2, 26), Vector3(-26, Y2, 28), Vector3(-18.6, Y2, 24.6)]); way([Vector3(-6.4, Y1, -7.6), Vector3(-5.4, Y1, 0), Vector3(-6.4, Y1, 7.6)]); way([Vector3(24, Y1, 0), Vector3(21, Y1, 0)])
	way([Vector3(26, Y1, 24.6), Vector3(18, Y1, 30), Vector3(8, Y1, 31), Vector3(8, Y1, 14.6)]); strollers(30, ["folk", "smith", "folk", "child", "folk", "elder", "folk", "vendor", "folk", "guard"], GREET, 41)
	var deep_ := nodes.size(); way([Vector3(20, BOTTOM, 0), Vector3(22, BOTTOM, -13), Vector3(4, BOTTOM, -17), Vector3(-13, BOTTOM, -14), Vector3(-15, BOTTOM, 0), Vector3(-12, BOTTOM, 11), Vector3(4, BOTTOM, 11.4), Vector3(20, BOTTOM, 10.6), Vector3(20, BOTTOM, 0)]); _diggers(deep_)
	TownMesh.mat().set_shader_parameter("under", -4.0); _ore_words(); _cairn_words()
func _diggers(first: int) -> void:
	for i in 7:
		var v := Villager.new(); v.city = self; v.role = "smith" if i % 3 == 0 else "folk"; v.idx = 60 + i * 3; v.rig = Outfit.person(v.role, v.idx, i % 2 == 1); v.speed = 1.1 + i * .06; v.node = first + (i * 3) % (nodes.size() - first); v.from = v.node; v.position = nodes[v.node]; v.goal = v.position; v.greet = DEEP.slice(i % 4, i % 4 + 4)
		if i % 3 == 2: Outfit.hold(v.rig, "crate"); v.rig.posture = "carry"
		add_child(v); folk.append(v)
const DEEP := ["Watch your head. Watch all of it.", "Hear that? No? Good.", "Up there it is snowing. Down here it is Tuesday.", "If you find a sandwich, it is mine.", "You get used to the dark. It gets used to you as well.", "Strike when it is bright. Any fool can hit a rock.", "They say that there is a bottom. I say that they can carry the coal, then."]
const NOTICES := ["The cart wheel squeaks on the left side only. It has been seen to. It is not tired. It is a wheel.", "FOUND. One red scarf, in the ore cart. It is warm. If nobody asks by Friday, I never found it.", "The kettle sings at the same hour every morning. Please do not sing back. It only encourages it.", "One sock by the coal heap. The other is still in the boot. The boot is still in the snow.", "The snow by the gate is three feet deep and good for sitting on. Kindly sit on that, and not on the hinges."]
const GREET := ["You walked up? On purpose?", "Soup first. Then we talk.", "My goat ate my shirt again. It is his shirt now.", "You did not bring a coat, did you.", "Up is that way. Everybody knows about up.", "Do not lick the railings. I should not have to say it.", "Coal's in. Coal's always in.", "Eighty-six for supper, and now you. Elsbeth will have to do her sums again.", "My roof came off in the spring. We found it in the autumn.", "You will want soup.", "If the bell rings, walk toward it. If it does not ring, you are fine where you are.", "I can see your Tower from my bedroom. I keep the curtain shut.", "We have a saying here. It is a long one, and it is cold, so never mind.", "The lift is quicker. The stairs are braver.", "Put a stone on the cairn. One each. Someone is counting."]
