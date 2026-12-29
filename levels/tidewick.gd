class_name Tidewick
extends FarCity
## A harbour on stilts. Four times a day the sea goes out, and there is another town underneath: wrecks, pools, shells, and the way to the lighthouse on foot.
## Aldermere is to the north (-Z), the sea to the south (+Z). The decks are at height 0 and the bottom of the harbour is at MUD.

const MUD := -3.9
const HIGH := -.95; const LOW := -4.12
const TURN := 6.0                     ## hours from one high water to the next
const ROOFS := [Color("4f6f8c"), Color("5f8a94"), Color("7b8794"), Color("b0604c"), Color("3f7f86"), Color("8a6a78")]
const WALLS := [Color("f3ead8"), Color("e8b9a4"), Color("a9d3cf"), Color("f2dc9c"), Color("bcd0e6"), Color("f6f2ea"), Color("d9a58c")]
const LIGHT := Vector3(0, 0, 112)     ## the lighthouse rock
const LAMP_Y := 17.2
const LR := 4.2                       ## the lighthouse wall
const SHELLS := [[38, 12], [52, -9], [70, 16], [84, 4], [60, 30], [-36, 8], [-52, 22], [-88, 10], [-30, 74], [22, 78], [-14, 92], [40, 90], [74, 64], [-70, 70], [18, 36], [-20, 84]]
const FISH := [["Pier Dab", 6, "", 14, 34, 6], ["Glass Shrimp", 5, "", 2, 5, 4], ["Harbour Bass", 5, "day", 30, 74, 12], ["Lamp Squid", 5, "night", 25, 60, 18], ["Storm Cod", 6, "rain", 40, 95, 20], ["Dusk Mackerel", 5, "evening", 22, 41, 10], ["Fog Skate", 5, "mist", 35, 88, 24], ["Morning Sprat", 5, "dawn", 7, 13, 8], ["A Spoon", 2, "", 14, 16, 2], ["The Old Conger", 1, "", 180, 260, 70]]

var tide_y := HIGH; var _sea: MeshInstance3D; var _pools: MeshInstance3D; var _floats: Array = []; var _gulls: Array = []; var _crabs: Array = []; var _bell_at := -1; var _beam: Node3D; var _lens: MeshInstance3D; var _glint: MeshInstance3D; var _talk_t := 6.0
var _rods: Array[Interactable] = []; var _rod: Interactable; var _bob: Node3D; var _line_in := false; var _wait := 0.0; var _bite := 0.0; var _shells: Array = []; var _pim: Interactable; var _board: Label3D; var _walked := false; var _drying := false; var _wreck: Interactable

func _init() -> void:
	super(); key = "tidewick"; span = 250.0; arrive_at = Vector3(0, .05, -74); arrive_yaw = 0.0; bed = ["The Standing Herring", "A small dry room over the kitchen. You can hear the sea thinking about it under the floor."]
	keepers = {"tw_potion": "Merrin Vane, bottler", "tw_smith": "Jorun Keel, hooksmith", "tw_inn": "Bess Crane, innkeeper"}

# ================================================================ the tide
## 1 at high water, 0 at low. It stands still at both ends and turns in about a minute.
static func level(t: float) -> float: return smoothstep(-.36, .36, cos(TAU * t / TURN))
## Hours until the sea next begins to move.
static func until_turn(t: float) -> float:
	var f := fposmod(t, TURN); for q in [1.15, 4.15, 7.15]: if f < q: return q - f
	return 0.0
static func coming_in(t: float) -> bool: return sin(TAU * t / TURN) < 0.0
func at_hour() -> float: return hours.h if hours else 0.0
func tide_words() -> String:
	var t := at_hour(); var l := level(t); var m := int(until_turn(t) * 60.0); var s := "HIGH WATER" if l > .97 else ("LOW WATER" if l < .03 else ("COMING IN" if coming_in(t) else "GOING OUT"))
	return s + ("\nmoves in %d min" % (int(m / 10.0) * 10) if s.ends_with("WATER") else "\nstand clear")
func _tide(dt: float) -> void:
	var t := at_hour(); var l := level(t); tide_y = lerpf(LOW, HIGH, l); _sea.position.y = tide_y + sin(now * .7) * .03
	var due := until_turn(t) < .3 and level(t) < .5
	if due and _bell_at != int(hours.day * 4 + t / TURN): _bell_at = int(hours.day * 4 + t / TURN); Sfx.ui("bell_far", 0); if player.global_position.y < -1.2: line.emit("", "The harbour bell. The sea is about to come back.")
	if Engine.get_process_frames() % 20 == 0 and _board: _board.text = tide_words()
	for q in _floats: # boats ride the water, and lie down on the mud when there is none
		var n: Node3D = q[0]; var y := maxf(tide_y - .12, MUD + .02); var up: bool = tide_y > MUD + .35; n.position.y = y + (sin(now * 1.1 + q[1]) * .05 if up else 0.0); n.rotation.z = lerpf(n.rotation.z, sin(now * .9 + q[1]) * .04 if up else .20, 1.0 - exp(-1.5 * dt)); n.rotation.x = sin(now * .8 + q[1] * 2.0) * .025 if up else 0.0
	if player.dead or player.frozen: return
	var p := player.global_position
	if p.y < tide_y - 1.05 and p.z > -48.0: _fished_out(p)
	if p.y < -3.0 and tide_y < -3.0:
		if p.z > 66 and p.z < 90: _walked = true
	if _walked and p.z > 100 and p.y > -.4: Game.feat("low_tide"); _walked = false
const STAIRS := [[Vector3(0, .05, 63), PI], [Vector3(60, .05, -24), PI], [Vector3(-60, .05, -24), PI], [Vector3(0, .05, 100.5), 0.0]]
func _fished_out(p: Vector3) -> void:
	var best: Array = STAIRS[0]; for s in STAIRS: if p.distance_to(s[0]) < p.distance_to(best[0]): best = s
	Sfx.at("slosh", p, 4, .8); fx(Vector3(p.x, tide_y, p.z), "frost"); line.emit("", ["Somebody hooks you by the collar with a boathook. \"Mind the harbour,\" they say.", "You are pulled out by the belt. Nobody makes a fuss. It happens to visitors.", "A hand, a rope, a blanket. \"That was the bell, that was,\" says somebody."][randi() % 3]); blink(func() -> void: put(best[0], best[1]))
func wait_tide() -> void: var u := until_turn(at_hour()); blink(func() -> void: hours.pass_time(u + .75); jobs_changed(); Game.save(); Game.notice.emit("You watch the water make up its mind. It is %s." % Hours.words(hours.h), ""))

# ================================================================ building it
func _raise() -> void:
	_sea_and_shore(); _decks(); _stilts(); _homes(); _shops(); _square(); _slip(); _lighthouse(); _below(); _boats(); _birds(); _angling(); notices(Vector3(-5.6, 0, -5.7), PI, NOTICES)
	far_tower(Vector3(-60, -10, -1150), 560.0); _glint = far(null, Vector3(-60, 575, -1150)); var q := SphereMesh.new(); q.radius = 13; q.height = 26; q.material = Fx.glow(Color(.72, .88, 1.0), 2.4); _glint.mesh = q; _glint.visible = false
	map_names = [["The Shore", Vector2(0, -78)], ["The Long Board", Vector2(0, -44)], ["Net Row", Vector2(-34, -25)], ["Net Row East", Vector2(36, -25)], ["Herring Square", Vector2(0, 13)], ["Shell Row", Vector2(34, 47)], ["The Slip", Vector2(-76, 34)], ["The Lighthouse", Vector2(0, 112)], ["The Wreck", Vector2(64, 8)]]
	MiniMap.paint(self)
func map_ground() -> Color: return Color("4f9ac0")
func paint_map(ci: Control, k: float, c: Vector2) -> void:
	ci.draw_rect(Rect2(0, 0, 1024, (-50 + span / 2) * k), Color("8fb868")); ci.draw_rect(Rect2(0, (-52 + span / 2) * k, 1024, 9 * k), Color("d9c794")); ci.draw_rect(Rect2(c + Vector2(-3, -125) * k, Vector2(6, 73) * k), Color("c9b48a"))
	ci.draw_circle(c + Vector2(LIGHT.x, LIGHT.z) * k, 14 * k, Color("9a9488")); super(ci, k, c); ci.draw_circle(c + Vector2(LIGHT.x, LIGHT.z) * k, 5 * k, Color("d9574a")); ci.draw_circle(c + Vector2(LIGHT.x, LIGHT.z) * k, 3 * k, Color("f6f0e2")); ci.draw_rect(Rect2(c + Vector2(58, 4) * k, Vector2(14, 6) * k), Color("6b4e38"))

func _sea_and_shore() -> void:
	kit.begin("shore"); var grass := _paint(Color(.55, .74, .42)); var sand := _paint(Color(.86, .78, .58)); var mud := wild(Color("a08e70"), Color("76705c"), Color("c9b88e"))
	_sheet([Vector3(-900, 0, -56), Vector3(900, 0, -56), Vector3(900, 0, -130), Vector3(-900, 0, -130)], grass); _sheet([Vector3(-900, 0, -130), Vector3(900, 0, -130), Vector3(900, 26, -700), Vector3(-900, 26, -700)], grass); _sheet([Vector3(-900, 26, -700), Vector3(900, 26, -700), Vector3(900, -30, -1500), Vector3(-900, -30, -1500)], grass)
	_sheet([Vector3(-900, 0, -51), Vector3(900, 0, -51), Vector3(900, 0, -56), Vector3(-900, 0, -56)], sand); _sheet([Vector3(-900, MUD, -39), Vector3(900, MUD, -39), Vector3(900, 0, -51), Vector3(-900, 0, -51)], sand)
	_sheet([Vector3(-190, MUD, 175), Vector3(190, MUD, 175), Vector3(190, MUD, -39), Vector3(-190, MUD, -39)], mud); _sheet([Vector3(-260, -9, 240), Vector3(260, -9, 240), Vector3(190, MUD, 175), Vector3(-190, MUD, 175)], mud)
	kit.col_box(Vector3(0, -2, -96), Vector3(320, 4, 90)); var L := Vector2(12, 3.9).length(); var a := atan2(3.9, 12.0); kit.col_box(Vector3(0, MUD / 2 - .5 * cos(a), -45 - .5 * sin(a)), Vector3(320, 1.0, L + .4), Vector3(a, 0, 0)); kit.col_box(Vector3(0, MUD - 2, 68), Vector3(320, 4, 220))
	for q in [[Vector3(104, 0, 20), Vector3(1, 30, 280)], [Vector3(-104, 0, 20), Vector3(1, 30, 280)], [Vector3(0, 0, 141), Vector3(210, 30, 1)], [Vector3(0, 8, -94), Vector3(210, 30, 1)]]: kit.col_box(q[0], q[1])
	var wm := ShaderMaterial.new(); wm.shader = preload("res://assets/sea.gdshader"); var pm := PlaneMesh.new(); pm.size = Vector2(3000, 3000); _sea = _mesh(pm, wm, Vector3(0, HIGH, 1420), false); _sea.set_meta("keep", true)
	# the road, the gate, and the hills it came down from
	var t := TownMesh.new(); for i in 24: t.box(Vector3(sin(i * .9) * .25, .012, -57.0 - i * 3.0), Vector3(5.6 + sin(i * 2.1) * .5, .03, 3.1), Color("cdb88e").darkened(.04 * (i % 3)))
	for s in [-1.0, 1.0]: t.box(Vector3(s * 5.2, 3.2, -57), Vector3(.7, 6.4, .7), TownMesh.WOOD); t.box(Vector3(s * 5.2, 6.6, -57), Vector3(1.0, .3, 1.0), Color("d8c49a")); t.box(Vector3(s * 4.4, 5.2, -57), Vector3(.22, 2.2, .22), TownMesh.WOOD, Basis(Vector3.BACK, s * .8))
	t.box(Vector3(0, 6.0, -57), Vector3(12.0, .5, .5), TownMesh.WOOD); t.box(Vector3(0, 7.0, -57), Vector3(7.6, 1.4, .24), Color("2f5f86")); t.box(Vector3(0, 7.0, -57), Vector3(7.2, 1.0, .28), Color("3a739e")); _mesh(t.done()); _sign("TIDEWICK", Vector3(0, 7.0, -57.2), 180, 230, Color("fff3d0")); _sign("MIND THE GAP", Vector3(0, 7.0, -56.8), 0, 150, Color("fff3d0"))
	for s in [-1.0, 1.0]: _solid(Vector3(s * 5.2, 3.2, -57), Vector3(.7, 6.4, .7))
	var r := RandomNumberGenerator.new(); r.seed = 4; var sets := [[], [], []]
	for i in 260:
		var p := Vector3(r.randf_range(-420, 420), 0, r.randf_range(-560, -66)); if absf(p.x) < 13: continue
		if p.z < -130: p.y = (-130 - p.z) / 570.0 * 26.0
		var s := r.randf_range(1.3, 2.8); sets[i % 3].append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * s), p - Vector3(0, .1, 0))); if p.z > -96 and absf(p.x) < 104: _post(p, .19 * s, 3.0 * s)
	for i in 3: _multi(TownMesh.tree([Color("5f9e4e"), Color("7ab055"), Color("9cb85a")][i]), sets[i])
	for q in [["wagon", 1, Vector3(9.5, 0, -64), .5], ["crates", 1, Vector3(-9.5, 0, -61), .2], ["barrels", 0, Vector3(-11.6, 0, -62), 0], ["net", 0, Vector3(14, 0, -58.5), .1], ["net", 1, Vector3(20, 0, -58.8), -.1], ["flag", 0, Vector3(8.4, 0, -57), 0], ["flag", 1, Vector3(-8.4, 0, -57), 0], ["garden", 1, Vector3(-19, 0, -66), 0], ["hive", 0, Vector3(-25, 0, -64), 0]]: fill(q[0], q[1], q[2], q[3])
	house(Vector3(-20, 0, -76), 0, 9, 8, 1, ROOFS[3], WALLS[0], 31); house(Vector3(21, 0, -74), .2, 8, 8, 2, ROOFS[0], WALLS[3], 32); lamp(Vector3(-6.4, 0, -60)); lamp(Vector3(6.4, 0, -60)); way_home(Vector3(0, 0, -86)); far_sign(Vector3(3.6, 0, -84))
func far_sign(p: Vector3) -> void: kit.box("wood", p + Vector3(0, 1.3, 0), Vector3(.16, 2.6, .16)); kit.box("wood", p + Vector3(-.5, 2.2, 0), Vector3(1.9, .4, .07), false); _sign("ALDERMERE  4 HOURS", p + Vector3(-.5, 2.2, .05), 0, 52); _sign("UPHILL", p + Vector3(-.5, 2.2, -.05), 180, 60)
func _paint(c: Color) -> StandardMaterial3D: return Town._flat_of(c)
func _sheet(p: Array, m: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized(); var ord := [0, 2, 1, 0, 3, 2] if n.y > 0 else [0, 1, 2, 0, 2, 3]; if n.y < 0: n = -n
	for k in ord: st.set_normal(n); st.add_vertex(p[k])
	_mesh(st.commit(), m, Vector3.ZERO, false).set_meta("keep", true)

const DECKS := [[-7, 7, -52, -30, false], [-66, 66, -30, -20, true], [-7, 7, -20, -4, false], [-26, 26, -4, 30, true], [-7, 7, 30, 42, false], [-62, 62, 42, 52, true], [-7, 7, 52, 66, false],
	[9, 66, -41, -30, true], [-66, -9, -41, -30, true], [10, 56, -20, -9.4, true], [-56, -10, -20, -9.4, true], [28, 62, 32, 42, true], [-62, -28, 32, 42, true], [10, 58, 52, 63, true], [-58, -10, 52, 63, true], [26, 41, -3, 29, false], [-41, -26, -3, 29, false], [-86, -62, 43, 51, true]]
func _decks() -> void:
	kit.begin("decks"); for i in DECKS.size(): var d: Array = DECKS[i]; deck(d[0], d[1], d[2], d[3], d[4], 0.0, Color("a5825c") if i < 7 else Color("967a5a"))
	# down to the bottom of the harbour, where nobody has built in the way
	kit.ramp(-3, 3, 66, 0, 78, MUD, 22); kit.ramp(57.6, 62.4, -20, 0, -8, MUD, 22); kit.ramp(-62.4, -57.6, -20, 0, -8, MUD, 22)
	for q in [[-7, -52, -7, -41.2], [7, -52, 7, -41.2], [-7, -19.8, -7, -4], [7, -19.8, 7, -4], [-7, 30, -7, 42], [7, 30, 7, 42], [-7, 63.2, -7, 66], [7, 63.2, 7, 66], [-7, 66, -3.2, 66], [3.2, 66, 7, 66], [66, -41, 66, -20], [-66, -41, -66, -20], [62.6, -20, 66, -20], [-66, -20, -62.6, -20], [56, -20, 57.4, -20], [-57.4, -20, -56, -20], [8, 30, 26, 30], [-26, 30, -8, 30], [8, -4, 26, -4], [-26, -4, -8, -4], [62, 32, 62, 52], [58, 52, 62, 52], [58, 52, 58, 63], [-62, 52, -58, 52], [-58, 52, -58, 63], [8, 42, 28, 42], [-28, 42, -8, 42], [-86, 43, -86, 51], [-86, 51, -62, 51], [-86, 43, -80, 43], [-70, 43, -62, 43]]: rail(Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[3]))
	for z in [-46, -36, -14, -8, 36, 58, 64]: for s in [-1.0, 1.0]: if (int(z) % 4 == 0) == (s > 0) or z == 64: lamp(Vector3(s * 6.3, 0, z))
	for x in [-60, -46, -32, -18, 18, 32, 46, 60]: lamp(Vector3(x, 0, -20.7 if int(x) % 4 else -29.3)); lamp(Vector3(x * .96, 0, 51.3 if int(x) % 4 else 42.7))
	for q in [[-24.8, -2.8], [24.8, -2.8], [-24.8, 28.8], [24.8, 28.8]]: lamp(Vector3(q[0], 0, q[1]))
func _stilts() -> void:
	kit.begin("stilts"); var xs := []; var bars := []; var seen := {}
	for d in DECKS:
		var nx := maxi(1, roundi((d[1] - d[0]) / 6.5)); var nz := maxi(1, roundi((d[3] - d[2]) / 5.5))
		for i in nx + 1: for j in nz + 1:
			var p := Vector3(lerpf(d[0] + .4, d[1] - .4, float(i) / nx), 0, lerpf(d[2] + .4, d[3] - .4, float(j) / nz)); var k := Vector2i(roundi(p.x / 2.2), roundi(p.z / 2.2)); if seen.has(k): continue
			seen[k] = 1; if p.z < -44: continue
			xs.append(Transform3D(Basis(Vector3.UP, i * 1.3 + j), Vector3(p.x, MUD - .6, p.z))); var c := CylinderShape3D.new(); c.radius = .24; c.height = 3.6; kit.fine_shape(c, Vector3(p.x, MUD + 1.8, p.z)); if (i + j) % 3 == 0: bars.append(Transform3D(Basis(Vector3.UP, PI / 2 * (i % 2)), Vector3(p.x, MUD + 1.6, p.z)))
	var t := TownMesh.new(); t.cone(Vector3.ZERO, .27, .22, 4.4, Color("6e5a48"), 8); t.cone(Vector3.ZERO, .31, .29, 1.9, Color("51604e"), 8); for i in 7: t.blob(Vector3(sin(i * 2.4) * .27, .9 + (i % 4) * .32, cos(i * 2.4) * .27), .09, Color("d9d4c4") if i % 2 else Color("39424a"), 5)
	_multi(t.done(), xs); t = TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(1.6, .3, s * .16), Vector3(3.9, .14, .1), Color("5f4c3c"), Basis(Vector3.BACK, s * .5))
	_multi(t.done(), bars)

func _homes() -> void:
	kit.begin("homes"); var r := RandomNumberGenerator.new(); r.seed = 12; var k := 0
	for q in [[14, 62, -35.6, 0.0, -41], [-62, -14, -35.6, 0.0, -41], [15, 52, -14.4, PI, -9.4], [-52, -15, -14.4, PI, -9.4], [33, 58, 36.4, 0.0, 32], [-58, -33, 36.4, 0.0, 32], [15, 53, 57.6, PI, 63], [-53, -15, 57.6, PI, 63]]:
		var n := int(round((q[1] - q[0]) / 9.3)) + 1
		for i in n:
			var x := lerpf(q[0], q[1], float(i) / (n - 1)); k += 1; var w := r.randf_range(6.6, 7.8); var fl := 1 + int(r.randf() < .55) + int(k % 9 == 0); house(Vector3(x, 0, q[2]), q[3], w, 8.2, fl, ROOFS[(k * 5) % 6], WALLS[(k * 3 + int(r.randf() * 2)) % 7], 100 + k)
			var f := 1.0 if q[3] == 0.0 else -1.0; var what: Array = [["barrels", 0], ["net", 1], ["crates", 2], ["planter", 1], ["line", 0], ["urn", 2], ["sacks", 0]][k % 7]
			if i < n - 1 and k % 2 == 0: fill(what[0], what[1], Vector3((x + lerpf(q[0], q[1], float(i + 1) / (n - 1))) / 2, 0, q[2] + f * 5.6), 0.0 if f > 0 else PI)
			if k % 3 == 1: Loose.make(self, ["barrel", "pot", "basket", "crate"][k % 4], Vector3(x + w * .5, 0, q[2] + f * 4.9), k)
func _shops() -> void:
	kit.begin("shops"); var R := PI / 2
	var s := shop("tw_potion", "The Low Water Bottle", Vector3(-31.4, 0, 5), R, 10.8, 9, Color("3f7f86"), Color("dfeee8"), 1, Color("4fa7a0")); _counter(s, Vector3(1.6, 0, -1.4), 4.6, 0, Color("4d6b6e")); _shelf(s, Vector3(1.4, 0, -3.95), 5.4, 0, CityParts.bottles, 4); _shelf(s, Vector3(-4.65, 0, -1.6), 4.0, PI / 2, CityParts.bottles, 4); _use(_in(s, Vector3(1.4, 0, -.5)), "Trade with Merrin", func() -> void: ask.emit("shop_tw_potion"), 2.4)
	s = shop("tw_smith", "Hook and Hammer", Vector3(-31.4, 0, 19.5), R, 11.6, 9, Color("6f5a5a"), Color("d8cfc0")); _counter(s, Vector3(-1.2, 0, -.9), 2.8, 0, Color("5a4a40")); _use(_in(s, Vector3(-1.2, 0, 0)), "Trade with Jorun", func() -> void: ask.emit("shop_tw_smith"), 2.4)
	kit.prop("forge", _in(s, Vector3(3.6, 0, -3.3)), rad_to_deg(s.yaw), Vector3(1, .95, 1), Vector3(2.4, 3.2, 1.4)); kit.fire(_in(s, Vector3(3.6, 1.0, -3.0)), .42); kit.light(_in(s, Vector3(3.4, 1.5, -2.0)), Color(1, .58, .28), 2.0, 6.5, false); kit.prop("anvil", _in(s, Vector3(2.4, 0, .1)), rad_to_deg(s.yaw) + 90, Vector3.ONE, Vector3(1.2, 1.0, .6))
	for q in [[-4.0, "w_axe"], [-3.2, "w_sword"], [-2.4, "w_axe"], [-1.6, "w_sword"]]: kit.prop(q[1], _in(s, Vector3(q[0], 1.25, -4.02))).rotation = Vector3(0, s.yaw, 0)
	var h := TownMesh.new(); for i in 9: var x := -1.6 + i * .4; h.box(Vector3(x, 2.5, 0), Vector3(.03, .5, .03), Color("6a6f78")); h.box(Vector3(x + .06, 2.24, 0), Vector3(.15, .04, .04), Color("8a909a")); h.box(Vector3(x + .13, 2.31, 0), Vector3(.03, .14, .03), Color("8a909a"))
	_mesh(h.done(), null, _in(s, Vector3(.8, 0, -3.9)), true, s.yaw)
	s = shop("tw_inn", "The Standing Herring", Vector3(32.3, 0, 6.5), -R, 15, 11, Color("b0604c"), Color("f2dc9c"), 2); _counter(s, Vector3(4.2, 0, -3.0), 5.0, 0, Color("6b4630")); _shelf(s, Vector3(4.2, 0, -4.95), 5.4, 0, CityParts.bottles, 4); _use(_in(s, Vector3(4.2, 0, -2.0)), "Order a meal", func() -> void: ask.emit("shop_tw_inn"), 2.4); _use(_in(s, Vector3(-5.8, 0, 1.9)), "Take the small dry room", func() -> void: ask.emit("rest"), 2.2)
	for q in [Vector3(-3.4, 0, -3.4), Vector3(.2, 0, -3.6), Vector3(1.6, 0, 1.9), Vector3(5.0, 0, 1.8)]: _table(s, q); for i in 3: var o := Vector3(sin(i * 2.1 + q.x), 0, cos(i * 2.1 + q.x)) * 1.05; _stool_at(_in(s, q + o))
	var t := TownMesh.new(); t.box(Vector3(0, 1.0, 0), Vector3(2.8, 2.0, .9), Color("a59c90")); t.box(Vector3(0, 2.7, -.1), Vector3(1.8, 1.6, .7), Color("958c80")); t.box(Vector3(0, .75, .46), Vector3(1.5, 1.2, .06), Color("2a1a16")); t.cone(Vector3(0, .5, .8), .42, .55, .6, Color("3c3f4a"), 12); t.cone(Vector3(0, 1.08, .8), .5, .5, .03, Color("e8c98a"), 12); _furn(t.done(), _in(s, Vector3(-6.6, 0, -1.8)), s.yaw + R, Vector3(2.8, 2, 1.0)); kit.fire(_in(s, Vector3(-6.1, .4, -1.8)), .34); kit.light(_in(s, Vector3(-5.2, 1.4, -1.8)), Color(1, .62, .3), 1.8, 7.0, false)
	s = shop("tw_office", "Harbour Office", Vector3(31.4, 0, 21), -R, 10.5, 9, Color("4f6f8c"), Color("f6f2ea"), 1); map_icons[-1][0] = "guild"; _counter(s, Vector3(1.6, 0, -1.4), 4.6, 0, Color("8a6a48")); _shelf(s, Vector3(1.4, 0, -3.95), 5.4, 0, _ledgers); _shelf(s, Vector3(-4.65, 0, -1.6), 4.0, R, _ledgers); _use(_in(s, Vector3(3.0, 0, -.5)), "Read the harbour book", func() -> void: line.emit("The harbour book", _book()), 2.0)
	_indoors()
func _ledgers(t: TownMesh, y: float, L: float) -> void: for i in int(L / .13): t.box(Vector3(-L / 2 + .1 + i * .13, y + .15, 0), Vector3(.10, .26 + (i * 7 % 5) * .015, .22), [Color("7a2f3c"), Color("2f5f86"), Color("5a4a38"), Color("4a6a4e")][(i * 3 + int(y * 9)) % 4])
func _book() -> String: return ["\"Tuesday. Tide in. Tide out. A goose.\"", "\"Mister Oar was sick on the Aldermere mail. We have dried what we could.\"", "\"Abel Crane bought nails. Nobody asked.\"", "\"The light winked two hundred and twelve times. I counted with a bun in each hand, so give or take.\"", "\"Piano sighted off the second post. Claimed by nobody. It is in E flat.\"", "\"Visitor in the water. Not from here. They never are.\""][randi() % 6]
func _stool_at(p: Vector3) -> void:
	var t := TownMesh.new(); t.cone(Vector3(0, .40, 0), .22, .22, .06, TownMesh.WOOD.lightened(.14), 9); for i in 3: t.box(Vector3(sin(i * 2.1) * .13, .2, cos(i * 2.1) * .13), Vector3(.05, .4, .05), TownMesh.WOOD)
	_furn(t.done(), p, 0, Vector3(.44, .46, .44))

func _square() -> void:
	kit.begin("square"); var b := Color("b98a45"); var t := TownMesh.new() # the herring stood once, and has been standing ever since
	t.cone(Vector3.ZERO, 2.0, 1.8, .5, STONE, 12); t.cone(Vector3(0, .5, 0), 1.3, 1.1, 1.0, STONE.darkened(.05), 12); t.ball(Vector3(0, 3.2, 0), Vector3(.52, 1.55, .36), b, 14, 10); t.tri(Vector3(0, 1.95, 0), Vector3(-.85, 1.45, .1), Vector3(.0, 1.6, 0), b, Vector3.BACK); t.tri(Vector3(0, 1.95, 0), Vector3(.85, 1.45, .1), Vector3(.0, 1.6, 0), b, Vector3.BACK); t.tri(Vector3(0, 1.95, -.05), Vector3(-.85, 1.45, 0), Vector3(0, 1.6, -.05), b, Vector3.FORWARD); t.tri(Vector3(0, 1.95, -.05), Vector3(.85, 1.45, 0), Vector3(0, 1.6, -.05), b, Vector3.FORWARD)
	for s in [-1.0, 1.0]: t.box(Vector3(s * .2, 1.7, .05), Vector3(.12, .6, .12), b.darkened(.1)); t.box(Vector3(s * .24, 1.52, .16), Vector3(.16, .08, .34), b.darkened(.1)); t.ball(Vector3(s * .30, 4.0, .22), Vector3(.09, .09, .06), Color("fff3d0"), 8, 5); t.box(Vector3(s * .55, 3.1, .05), Vector3(.5, .22, .06), b.lightened(.1), Basis(Vector3.BACK, s * -.5))
	_furn(t.done(), Vector3(0, 0, 13), PI, Vector3(3.4, 4.6, 3.4)); _sign("HERE IT STOOD", Vector3(0, .98, 11.83), 180, 56)
	for i in 4: var a := PI / 4 + PI / 2 * i; seat(Vector3(sin(a) * 4.4, 0, 13 + cos(a) * 4.4), a)
	var k := 0
	for q in [[-15, 2.4, 0.0], [-9.6, 2.0, 0.0], [10.2, 2.2, 0.0], [15.4, 2.6, 0.0], [-15.6, 24.4, PI], [-10.2, 24.8, PI], [15.2, 24.0, PI], [20.5, 13.0, -PI / 2]]:
		_furn(TownMesh.stall([Color("4f8fae"), Color("d9574a"), Color("e9b13f"), Color("5fa08a")][k % 4]), Vector3(q[0], 0, q[1]), q[2], Vector3(3.2, 2.2, 1.6)); map_boxes.append([Vector3(q[0], 0, q[1]), 3.0, 2.0, q[2], Color("e9b13f")]); k += 1
		var bs := Basis(Vector3.UP, q[2]); Loose.make(self, ["basket", "barrel", "crate", "pot"][k % 4], Vector3(q[0], 0, q[1]) + bs * Vector3(2.2, 0, .3), k)
	for q in [["fish", 0, Vector3(-19.8, 0, 9), PI / 2], ["fish", 1, Vector3(-19.8, 0, 12), PI / 2], ["fish", 0, Vector3(9.0, 0, 23.6), PI], ["net", 0, Vector3(-20, 0, 16.6), PI / 2], ["table", 0, Vector3(9.4, 0, 9.2), .4], ["table", 0, Vector3(-9.4, 0, 17.8), 1.2], ["flag", 0, Vector3(-8.2, 0, -2.6), 0], ["flag", 2, Vector3(8.2, 0, -2.6), 0], ["flag", 1, Vector3(-8.2, 0, 28.6), 0], ["flag", 0, Vector3(8.2, 0, 28.6), 0], ["crates", 0, Vector3(23.6, 0, 27.4), .1], ["barrels", 0, Vector3(-23.4, 0, 27.2), 0], ["planter", 2, Vector3(-23.8, 0, -1.6), 0], ["planter", 3, Vector3(23.8, 0, -1.6), 0]]: fill(q[0], q[1], q[2], q[3])
	# the tide board, and the bell that goes with it
	t = TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(s * 1.6, 1.8, 0), Vector3(.18, 3.6, .18), TownMesh.WOOD)
	t.box(Vector3(0, 2.3, 0), Vector3(3.1, 1.7, .12), Color("2b3a44")); t.box(Vector3(0, 3.55, 0), Vector3(3.9, .16, .9), Color("4f6f8c")); t.cone(Vector3(2.4, 2.0, 0), .34, .16, .5, Color("d9b24a"), 12); t.box(Vector3(2.0, 2.9, 0), Vector3(1.4, .12, .12), TownMesh.WOOD); t.box(Vector3(2.4, 2.7, 0), Vector3(.03, .4, .03), Color("6a6f78")); _furn(t.done(), Vector3(5.2, 0, -5.6), PI, Vector3(3.4, 3, .4))
	_board = Label3D.new(); _board.font = preload("res://assets/fonts/sys.ttf"); _board.font_size = 100; _board.pixel_size = .004; _board.modulate = Color("fff3d0"); _board.outline_size = 0; _board.position = Vector3(5.2, 2.32, -5.70); _board.rotation.y = PI; _board.text = "HIGH WATER"; kit.room.add_child(_board)
	_use(Vector3(5.2, 0, -6.6), "Wait for the tide to turn", wait_tide, 2.2)
	t = TownMesh.new(); var cols := [Color("d9574a"), Color("f3c44f"), Color("4d86c6"), Color("f7f3ea")]
	for z in [3.0, 21.0, -14.0, 36.0]:
		var hw := 24.0 if z > 0 and z < 30 else 6.2
		var n := int(hw * 1.1); var hang := func(f: float) -> Vector3: return Vector3(-hw + 2 * hw * f, 5.4 - sin(PI * f) * 1.3, z)
		for i in n:
			var a: Vector3 = hang.call(float(i) / n); var e: Vector3 = hang.call(float(i + 1) / n); t.box((a + e) / 2, Vector3(a.distance_to(e), .03, .03), Color("6b5240"), Basis(Vector3.BACK, atan2(e.y - a.y, e.x - a.x)))
			for s in [-1.0, 1.0]: t.tri(a.lerp(e, .15), e.lerp(a, .15), (a + e) / 2 - Vector3(0, .6, 0), cols[i % 4], Vector3(0, 0, s))
		for s in [-1.0, 1.0]: t.box(Vector3(s * hw, 2.8, z), Vector3(.14, 5.6, .14), TownMesh.WOOD); _post(Vector3(s * hw, 0, z), .1, 5.0)
	_mesh(t.done(), null, Vector3.ZERO, false)

## Long, clinker built, and with a face. L metres from end to end.
static func hull(t: TownMesh, L: float, W: float, H: float, col: Color, open := true) -> void:
	var n := 9; var pts := []; for i in n + 1: var f := float(i) / n; var w := sin(PI * pow(lerpf(.10, .97, f), .85)) * W / 2; pts.append([lerpf(-L / 2, L / 2, f), w, H * (1.0 + .45 * pow(absf(f - .42) * 1.7, 2.2))])
	for i in n:
		var a: Array = pts[i]; var b: Array = pts[i + 1]
		for s in [-1.0, 1.0]:
			for k in 4:
				var f0 := k / 4.0; var f1 := (k + 1) / 4.0
				var u := func(q: Array, f: float) -> Vector3: return Vector3(q[1] * s * (.28 + .72 * sqrt(f)), q[2] * f, q[0])
				t.quad(u.call(a, f0), u.call(b, f0), u.call(b, f1), u.call(a, f1), col.darkened(.07 * (k % 2)) if k < 3 else col.lightened(.35), Vector3(s, .1, 0)); if open: t.quad(u.call(a, f0) * Vector3(.92, 1, .98), u.call(b, f0) * Vector3(.92, 1, .98), u.call(b, f1) * Vector3(.92, 1, .98), u.call(a, f1) * Vector3(.92, 1, .98), TownMesh.WOOD.lightened(.1), Vector3(-s, .2, 0))
			var r0 := Vector3(a[1] * s, a[2], a[0]); var r1 := Vector3(b[1] * s, b[2], b[0]); t.box((r0 + r1) / 2, Vector3(.12, .10, r0.distance_to(r1) + .05), TownMesh.WOOD, Basis.looking_at((r1 - r0).normalized()) if r0.distance_to(r1) > .01 else Basis())
		if not open: t.quad(Vector3(-a[1] * .95, a[2] * .82, a[0]), Vector3(a[1] * .95, a[2] * .82, a[0]), Vector3(b[1] * .95, b[2] * .82, b[0]), Vector3(-b[1] * .95, b[2] * .82, b[0]), Color("a5825c").darkened(.05 * (i % 2)), Vector3.UP)
	t.quad(Vector3(-pts[0][1], pts[0][2], pts[0][0]), Vector3(pts[0][1], pts[0][2], pts[0][0]), Vector3(pts[0][1] * .3, 0, pts[0][0]), Vector3(-pts[0][1] * .3, 0, pts[0][0]), col, Vector3.FORWARD); t.box(Vector3(0, H * .4, 0), Vector3(.16, .2, L * .96), TownMesh.WOOD)
	for s in [-1.0, 1.0]: t.ball(Vector3(s * W * .17, H * 1.12, L * .40), Vector3(.05, .11, .11), Color("fff8e6"), 8, 5)
static func smack(col: Color, sail: Color) -> ArrayMesh:
	var t := TownMesh.new(); hull(t, 8.6, 2.7, 1.25, col, false); t.box(Vector3(0, 3.9, .7), Vector3(.17, 6.4, .17), TownMesh.WOOD); t.box(Vector3(0, 2.0, -1.0), Vector3(.12, .12, 3.6), TownMesh.WOOD); t.box(Vector3(0, 5.8, -.5), Vector3(.1, .1, 2.8), TownMesh.WOOD, Basis(Vector3.RIGHT, .5))
	for i in 5: t.cone(Vector3(0, 2.18 + i * .02, -2.5 + i * .68), .15, .15, .16, sail.darkened(.05 * (i % 2)), 7)
	t.box(Vector3(0, 1.7, -2.6), Vector3(1.5, 1.4, 1.5), WHITE); t.box(Vector3(0, 2.45, -2.6), Vector3(1.8, .12, 1.8), col); t.box(Vector3(0, 1.85, -1.83), Vector3(.7, .5, .04), TownMesh.PANE); for i in 3: t.cone(Vector3(.5 - i * .5, 1.1, 2.0 + .3 * (i % 2)), .3, .34, .3, Color("c9a75e"), 9)
	t.quad(Vector3(0, 6.9, .7), Vector3(0, 6.6, -.4), Vector3(0, 6.4, -.4), Vector3(0, 6.5, .7), sail, Vector3.RIGHT); return t.done()
func _slip() -> void:
	kit.begin("slip"); var t := TownMesh.new(); hull(t, 19.0, 5.4, 3.0, Color("d8b98a"), false); t.box(Vector3(0, 6.5, 1.5), Vector3(.3, 9.0, .3), TownMesh.WOOD); t.box(Vector3(0, 4.1, -5.5), Vector3(3.2, 2.6, 3.6), Color("e9dcc0")); t.box(Vector3(0, 5.5, -5.5), Vector3(3.7, .2, 4.1), Color("4f6f8c")); for s in [-1.0, 1.0]: for i in 3: t.box(Vector3(s * 1.62, 4.3, -6.5 + i), Vector3(.05, .5, .6), TownMesh.PANE)
	var p := Vector3(-75, -1.6, 31); var m := t.done(); _furn(m, p, 0, Vector3(5.2, 6, 19)); map_boxes.append([p, 5.4, 19.0, 0.0, Color("d8b98a")]) # everybody can see it, and nobody says so
	t = TownMesh.new(); for i in 5: for s in [-1.0, 1.0]: t.box(Vector3(s * 2.2, -1.1, -7.0 + i * 3.5), Vector3(.3, 3.2, .3), Color("7a6248"), Basis(Vector3.BACK, s * .35))
	for i in 5: t.box(Vector3(0, -2.2, -7.0 + i * 3.5), Vector3(5.6, .3, .4), Color("7a6248"))
	for s in [-1.0, 1.0]: for i in 4: t.box(Vector3(s * 4.0, .4, -7.0 + i * 4.6), Vector3(.2, 5.6, .2), Color("8a6f50")); t.box(Vector3(s * 3.6, 1.5, -7.0 + i * 4.6), Vector3(1.2, .1, .3), Color("8a6f50"))
	for s in [-1.0, 1.0]: t.box(Vector3(s * 3.7, 1.6, 0), Vector3(1.0, .08, 15.5), Color("a5825c"))
	_mesh(t.done(), null, p); spots["slip"] = Vector3(-72.4, .02, 45.4); _use(Vector3(-76, 0, 44.4), "Look at the boat", func() -> void: line.emit("", ["Every plank meets the next as if they had agreed on it beforehand.", "She is about five yards wide. You look at the piles on either side. You look at the boat again.", "Somebody has carved a very small herring under the rail, where only a person painting it would ever see."][randi() % 3]), 2.4)
	for q in [["wood", 0, Vector3(-83.4, 0, 49.6), 0], ["saw", 0, Vector3(-80, 0, 48.9), .3], ["barrels", 0, Vector3(-84.6, 0, 45), 0], ["crates", 1, Vector3(-68.4, 0, 50), .1]]: fill(q[0], q[1], q[2], q[3])

# ================================================================ the lighthouse
func _spiral(r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, n: int) -> ConcavePolygonShape3D:
	var f := PackedVector3Array()
	for i in n:
		var a := lerpf(a0, a1, float(i) / n); var b := lerpf(a0, a1, float(i + 1) / n); var ya := lerpf(y0, y1, float(i) / n); var yb := lerpf(y0, y1, float(i + 1) / n); var q := [at(r0, a, ya), at(r1, a, ya), at(r1, b, yb), at(r0, b, yb)]
		for k in [0, 1, 2, 0, 2, 3]: f.append(q[k])
	var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = true; return s
func _band(r: float, a0: float, a1: float, y0: float, y1: float, h: float, n: int) -> ConcavePolygonShape3D:
	var f := PackedVector3Array()
	for i in n: var a := lerpf(a0, a1, float(i) / n); var b := lerpf(a0, a1, float(i + 1) / n); var ya := lerpf(y0, y1, float(i) / n); var yb := lerpf(y0, y1, float(i + 1) / n); for v in [at(r, a, ya), at(r, b, yb), at(r, b, yb + h), at(r, a, ya), at(r, b, yb + h), at(r, a, ya + h)]: f.append(v)
	var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = true; return s
func _lighthouse() -> void:
	kit.begin("light"); var t := TownMesh.new(); var rock := Color("8f8a80"); t.cone(Vector3(0, MUD - 1, 0), 17.5, 13.6, 4.6, rock.darkened(.1), 13, false); t.cone(Vector3(0, -.3, 0), 13.6, 13.0, .3, rock, 13); var top := t.done(); kit.fine(top, Transform3D(Basis(), LIGHT)); _mesh(top, null, LIGHT); kit.plan(LIGHT - Vector3(0, 2, 0), Vector3(19, 4, 19)); t = TownMesh.new()
	var r := RandomNumberGenerator.new(); r.seed = 3
	for i in 34:
		var a := lerpf(-PI + .45, PI - .45, i / 33.0); t.blob(at(14.4 + r.randf() * 2.4, a, MUD + r.randf() * 2.8), r.randf_range(1.0, 2.3), rock.darkened(r.randf() * .2), 6)
	_mesh(t.done(), null, LIGHT); kit.ramp(-2.4, 2.4, 88.6, MUD, 100.2, 0, 22); kit.col_box(Vector3(0, -.45, 101), Vector3(4.8, .9, 3))
	t = TownMesh.new(); var red := Color("cf4a3c")
	for i in 5: t.cone(Vector3(0, i * LAMP_Y / 5.0, 0), LR, LR, LAMP_Y / 5.0, red if i % 2 else WHITE, 28, false)
	t.cone(Vector3(0, LAMP_Y + .1, 0), 2.5, 2.5, .8, WHITE, 16); t.cone(Vector3(0, LAMP_Y + 3.5, 0), 3.1, .2, 1.9, red, 16, false); t.cone(Vector3(0, LAMP_Y + 5.3, 0), .12, .03, 1.8, Color("3c3f4a"), 6); for i in 8: var a := TAU * i / 8; t.box(at(2.35, a, LAMP_Y + 2.2), Vector3(.12, 2.8, .12), Color("3c3f4a"))
	t.cone(Vector3(0, LAMP_Y - .1, 0), LR, LR, .1, STONE, 28); t.box(at(LR + .02, PI, 1.25), Vector3(1.4, 2.5, .2), TownMesh.DARK); t.box(at(LR + .1, PI, 1.2), Vector3(1.1, 2.3, .14), Color("3a739e"))
	for i in 6: var a := PI + .9 + i * 1.02; t.window(at(LR, a, 2.4 + i * 2.55), at(1, a), .7, 1.0)
	# one turn of stairs, outside, with a rail
	var a0 := PI + .55; var a1 := a0 + TAU; var n := 88; var w := 1.9
	for i in n: var a := lerpf(a0, a1, (i + .5) / n); var y := LAMP_Y * (i + 1) / n; t.box(at(LR + w / 2, a, y - .13), Vector3((LR + w) * TAU / n + .04, .26, w), STONE.darkened(.05 * (i % 2)), Basis(Vector3.UP, a)); if i % 4 == 0: t.box(at(LR + w - .08, a, y + .5), Vector3(.07, 1.1, .07), Color("3c3f4a"))
	for i in n: var a := lerpf(a0, a1, (i + .5) / n); var y := LAMP_Y * (i + .5) / n; t.box(at(LR + w - .08, a, y + 1.05), Vector3((LR + w) * TAU / n + .1, .07, .07), Color("d9b24a"), Basis(Vector3.UP, a) * Basis(Vector3.BACK, atan2(LAMP_Y / n, (LR + w) * TAU / n)))
	for i in 40: var a := lerpf(a1, a1 + TAU - .95, (i + .5) / 40); t.box(at(LR + 1.2, a, LAMP_Y - .12), Vector3((LR + 2.4) * (TAU - .95) / 40 + .03, .24, 2.5), STONE.darkened(.04 * (i % 2)), Basis(Vector3.UP, a)); t.box(at(LR + 2.32, a, LAMP_Y + 1.05), Vector3((LR + 2.4) * (TAU - .95) / 40 + .06, .07, .07), Color("d9b24a"), Basis(Vector3.UP, a)); t.box(at(LR + 2.32, a, LAMP_Y + .5), Vector3(.07, 1.1, .07), Color("3c3f4a"), Basis(Vector3.UP, a))
	var lm := _mesh(t.done(), null, LIGHT); kit.view(lm.mesh, Transform3D(Basis(), LIGHT)); var c := CylinderShape3D.new(); c.radius = LR; c.height = LAMP_Y; kit.fine_shape(c, LIGHT + Vector3(0, LAMP_Y / 2, 0)); c = CylinderShape3D.new(); c.radius = 2.5; c.height = 5; kit.fine_shape(c, LIGHT + Vector3(0, LAMP_Y + 2.5, 0))
	kit.fine_shape(_spiral(LR - .3, LR + w, a0, a1, 0, LAMP_Y, 72), LIGHT); kit.fine_shape(_spiral(1.0, LR + 2.5, a1, a1 + TAU - .95, LAMP_Y, LAMP_Y, 40), LIGHT); kit.fine_shape(_band(LR + w - .05, a0 + .12, a1 - .30, 0, LAMP_Y * .95, 2.3, 60), LIGHT); kit.fine_shape(_band(LR + 2.36, a1 + .02, a1 + TAU - .95, LAMP_Y, LAMP_Y, 2.3, 40), LIGHT); kit.fine_shape(_spiral(LR - .4, LR + .02, a1 - .95, a1, LAMP_Y, LAMP_Y, 6), LIGHT)
	_lens = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .8; s.height = 1.7; s.material = Fx.glow(Color(1, .90, .62), 1.8); _lens.mesh = s; _lens.position = LIGHT + Vector3(0, LAMP_Y + 2.1, 0); kit.room.add_child(_lens); _lens.set_meta("keep", true)
	_beam = Node3D.new(); _beam.position = _lens.position; add_child(_beam); var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; bm.albedo_color = Color(1, .92, .66, .045); bm.cull_mode = BaseMaterial3D.CULL_DISABLED; bm.disable_fog = true; bm.vertex_color_use_as_albedo = true
	for k in 2:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for i in 10: var a := TAU * i / 10; var b := TAU * (i + 1) / 10; for v in [[a, .6, .0, 1.0], [b, .6, .0, 1.0], [b, 9.0, 130.0, 0.0], [a, .6, .0, 1.0], [b, 9.0, 130.0, 0.0], [a, 9.0, 130.0, 0.0]]: st.set_color(Color(1, 1, 1, v[3])); st.add_vertex(Vector3(cos(v[0]) * v[1], sin(v[0]) * v[1], v[2] * (1.0 if k == 0 else -1.0)))
		var bi := MeshInstance3D.new(); bi.mesh = st.commit(); bi.material_override = bm; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _beam.add_child(bi)
	_use(LIGHT + at(LR + 1.5, a1 + 1.6, LAMP_Y), "Watch the two of them argue", _watch, 2.6)
	# the keeper's cottage, washing and all
	house(LIGHT + Vector3(8.2, 0, 3.6), -PI / 2, 6.2, 5.6, 1, ROOFS[0], WALLS[0], 77); for q in [["line", 0, LIGHT + Vector3(-9, 0, 3), .5], ["garden", 2, LIGHT + Vector3(-8.6, 0, -2.6), PI / 2], ["barrels", 0, LIGHT + Vector3(4.8, 0, 8.6), 0], ["butt", 0, LIGHT + Vector3(4.4, 0, 5.6), -PI / 2]]: fill(q[0], q[1], q[2], q[3])
	seat(LIGHT + Vector3(-2.6, 0, 9.6), 0.0); lamp(LIGHT + Vector3(3.4, 0, -10.6))
	_use(Vector3(6.0, 0, 60.4), "Ask Dunmore Gull for a crossing   (5 gold)", func() -> void: _ferry(true), 2.2); _use(LIGHT + Vector3(-3.6, 0, -10.6), "Ring for the ferry   (free, going back)", func() -> void: _ferry(false), 2.0)
	kit.box("wood", LIGHT + Vector3(-4.2, 1.1, -11.2), Vector3(.14, 2.2, .14)); var bl := TownMesh.new(); bl.cone(Vector3.ZERO, .2, .09, .3, Color("d9b24a"), 10); _mesh(bl.done(), null, LIGHT + Vector3(-3.9, 1.75, -11.2))
func _ferry(out: bool) -> void:
	if out and int(Game.profile.gold) < 5: line.emit("Dunmore Gull", "Five gold. Or wait six hours, and walk. The sea does not charge."); return
	if out: Game.profile.gold = int(Game.profile.gold) - 5; Game.changed.emit(); Game.save()
	var low := tide_y < -3.0; Sfx.at("slosh", player.global_position, 0, .9)
	blink(func() -> void: put(Vector3(0, .05, 101.5) if out else Vector3(3.6, .05, 60), 0.0 if out else PI); hours.pass_time(.2); line.emit("Dunmore Gull", ("There was no water. I carried you some of it. I hope that you did not mind." if low else ["Two hundred and six. There you are.", "Mister Oar likes you. He does not get up for everybody.", "Mind the step. It is not always there."][randi() % 3])))
## The Tower winks, and the light winks back once more. They have been at it for thirty-one years.
var _say := []; var _winks := 0.0
func _argue(dt: float) -> void:
	var d := hours.dark() if hours else 0.0; _beam.visible = d > .25; _beam.rotation.y += dt * .5; _beam.scale = Vector3.ONE * (1.0 if d > .25 else .01); (_lens.mesh as SphereMesh).material.emission_energy_multiplier = lerpf(.8, 3.0, d)
	_talk_t -= dt; if _talk_t <= 0: var n := 2 + randi() % 3; _talk_t = 16.0; _say = [["tower", n], ["light", n + 1]]; _winks = 0.0
	_glint.visible = false; var big := 1.0
	if not _say.is_empty():
		_winks += dt * 2.6; var on := fmod(_winks, 1.0) < .45 and _winks < float(_say[0][1]); if _say[0][0] == "tower": _glint.visible = on
		elif on: big = 2.1
		if _winks > float(_say[0][1]) + 1.4: _say.pop_front(); _winks = 0.0
	_lens.scale = _lens.scale.lerp(Vector3.ONE * big, 1.0 - exp(-18.0 * dt))
func _watch() -> void:
	Game.feat("argue"); _talk_t = 14.0; _say = [["tower", 4], ["light", 5]]; _winks = -1.2; player.facing = PI; cam.yaw = 0.0
	line.emit("", "Over the hill, four small winks from the top of the Tower. Behind your head the great lens answers. Five." if Jobs.state("light") != "=home" else "The Tower winks, a great many times. The lens behind you winks nine. For a moment nobody says anything.")

# ================================================================ under the town
func _below() -> void:
	kit.begin("below"); var r := RandomNumberGenerator.new(); r.seed = 8; var t := TownMesh.new(); var weed := [Color("4f7a4a"), Color("6a8a42"), Color("7a5a3a")]
	for i in 210:
		var p := Vector3(r.randf_range(-100, 100), MUD, r.randf_range(-34, 135)); if Vector2(p.x, p.z).distance_to(Vector2(0, 112)) < 17: continue
		match i % 5:
			0, 1: t.blob(p, r.randf_range(.18, .7), Color("8a8578").darkened(r.randf() * .25), 6)
			2: for k in 5: t.box(p + Vector3(sin(k * 2.0) * .2, .16, cos(k * 2.0) * .2), Vector3(.05, .5, .12), weed[(i + k) % 3], Basis(Vector3.RIGHT, sin(k) * .9) * Basis(Vector3.BACK, cos(k * 2.0) * .9))
			3: t.cone(p, .5, .1, .06, Color("a59678"), 7)
			_: t.box(p + Vector3(0, .05, 0), Vector3(r.randf_range(.6, 2.2), .12, .18), Color("6e5a48"), Basis(Vector3.UP, r.randf() * TAU))
	_mesh(t.done()); t = TownMesh.new()
	for i in 130: # meadows of weed, thickest under the decks where the light comes through
		var c := Vector3(r.randf_range(-96, 96), MUD, r.randf_range(-30, 100)); for k in 9: var q := c + Vector3(r.randf_range(-1.6, 1.6), .2, r.randf_range(-1.3, 1.3)); t.box(q, Vector3(.05, r.randf_range(.35, .8), .10), weed[(i + k) % 3].darkened(r.randf() * .2), Basis(Vector3.RIGHT, r.randf_range(-.35, .35)) * Basis(Vector3.BACK, r.randf_range(-.35, .35)))
	for q in [[-24, 60, .4], [44, 66, 1.8], [-58, 58, 2.6]]: # anchors nobody came back for
		var o := Vector3(q[0], MUD, q[1]); var b := Basis(Vector3.UP, q[2]) * Basis(Vector3.RIGHT, 1.0); t.box(o + b * Vector3(0, 1.0, 0), Vector3(.2, 2.6, .2), Color("4a4f58"), b); t.box(o + b * Vector3(0, 2.1, 0), Vector3(1.2, .16, .16), Color("4a4f58"), b); for s in [-1.0, 1.0]: t.box(o + b * Vector3(s * .5, .05, 0), Vector3(1.1, .22, .2), Color("4a4f58"), b * Basis(Vector3.BACK, s * .6))
	for i in 7: for s in [-1.0, 1.0]: t.box(Vector3(-84 + i * 1.5, MUD + .7, 70 + s * (1.6 - absf(i - 3) * .3)), Vector3(.2, 2.2, .24), Color("5f4c3c"), Basis(Vector3.RIGHT, s * -.5)) # and the ribs of something older
	_mesh(t.done()); var pm := ShaderMaterial.new(); pm.shader = preload("res://assets/sea.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var p := Vector3(r.randf_range(-95, 95), MUD + .025, r.randf_range(-20, 96)); var rx := r.randf_range(1.4, 4.4); var rz := r.randf_range(1.0, 3.0)
		var u := func(x: float) -> Vector3: return p + Vector3(cos(x) * rx * (1.0 + sin(x * 3.0 + i) * .14), 0, sin(x) * rz * (1.0 + cos(x * 2.0 + i) * .16))
		for k in 14: for v in [p, u.call(TAU * k / 14), u.call(TAU * (k + 1) / 14)]: st.set_normal(Vector3.UP); st.add_vertex(v)
	var pw := st.commit(); _pools = _mesh(pw, pm, Vector3.ZERO, false); _pools.set_meta("keep", true)
	# the Second Thought, which went out once and changed its mind
	t = TownMesh.new(); hull(t, 13.0, 4.2, 2.2, Color("6b4e38"), true); t.box(Vector3(.4, 2.8, 1.0), Vector3(.26, 5.6, .26), Color("5a4434"), Basis(Vector3.BACK, .5))
	for i in 6: t.box(Vector3(0, .5, -4.5 + i * 1.8), Vector3(3.0, .16, .2), Color("5a4434"))
	for i in 12: t.blob(Vector3(sin(i * 2.0) * 1.9, .5 + (i % 3) * .4, -5.0 + i * .9), .2, weed[i % 3], 5)
	var wp := Vector3(65, MUD - .35, 7); var wm := t.done(); var wx := Transform3D(Basis(Vector3.UP, 1.25) * Basis(Vector3.BACK, .24), wp); kit.fine(wm, wx); var wi := _mesh(wm, null, wp); wi.transform = wx; kit.plan(wp + Vector3(0, 1, 0), Vector3(12, 2, 4)); _sign("SECOND THOUGHT", wp + Vector3(-1.5, 1.7, -2.6), 180, 60, Color("cfc4a8"))
	_wreck = _use(wp + Vector3(1.4, .5, 1.0), "Look under the boards", _plunder, 2.6); _wreck_word(); spots["wreck"] = Vector3(60, MUD, 2)
	# a piano with one note
	t = TownMesh.new(); t.box(Vector3(0, .65, 0), Vector3(1.6, 1.3, .6), Color("3a2a24")); t.box(Vector3(0, .82, .45), Vector3(1.5, .10, .4), Color("e8e0cc")); for i in 9: t.box(Vector3(-.6 + i * .15, .89, .42), Vector3(.05, .04, .24), Color("2a2224"))
	t.blob(Vector3(.5, 1.34, 0), .2, weed[0], 6); _furn(t.done(), Vector3(-40, MUD - .12, 20), 2.4, Vector3(1.6, 1.3, .9)); _use(Vector3(-40.6, MUD, 19.2), "Play the piano", func() -> void: Sfx.at("bell", player.global_position, -2, 1.19); line.emit("", "It still has one note. It is a good one."), 2.2)
	t = TownMesh.new(); t.box(Vector3(0, .02, 0), Vector3(.05, .03, .26), Color("c9ced6")); t.ball(Vector3(0, .03, .16), Vector3(.05, .02, .07), Color("c9ced6"), 8, 4); _mesh(t.done(), null, Vector3(-7.7, MUD, 30.6)); _use(Vector3(-7.9, MUD, 30.9), "A spoon", func() -> void: line.emit("", "It is standing up in the sand beside the third post, very clean. You leave it where it is."), 1.6)
	for q in [[-3, -14], [5, 4], [-18, 14], [19, 20], [2, 36], [-3, 57]]: var o := Vector3(q[0], -1.5, q[1]); _lantern(o); kit.light(o - Vector3(0, .5, 0), Color(1, .78, .46), 1.6, 11.0, false)
	for i in SHELLS.size():
		var m := MeshInstance3D.new(); m.mesh = _shell(i); m.position = Vector3(SHELLS[i][0], MUD + .04, SHELLS[i][1]); m.rotation.y = i * 1.7; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); var u := _use(m.position, "Pick up the shell", func() -> void: pass, 1.7, self); u.used.connect(_pick_shell.bind(i)); _shells.append([m, u])
	for i in 9: var m := MeshInstance3D.new(); m.mesh = _crab(); var h := Vector3(r.randf_range(-60, 60), MUD, r.randf_range(-6, 90)); m.position = h; m.visibility_range_end = 40; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _crabs.append([m, h, 0.0, h])
static func _shell(i: int) -> ArrayMesh:
	var t := TownMesh.new(); var c: Color = [Color("f3d9c4"), Color("e8a08c"), Color("cfd9e6"), Color("f2e2a0"), Color("d8b4d0")][i % 5]
	if i % 2: for k in 7: t.box(Vector3(sin((k - 3) * .32) * .16, .05, cos((k - 3) * .32) * .16 - .06), Vector3(.05, .05, .26), c.darkened(.06 * (k % 2)), Basis(Vector3.UP, (k - 3) * .32))
	else: for k in 5: t.blob(Vector3(0, .07 + k * .035, k * .055 - .1), .15 - k * .024, c.darkened(.05 * (k % 2)), 7)
	return t.done()
static func _crab() -> ArrayMesh:
	var t := TownMesh.new(); var c := Color("d8603c"); t.ball(Vector3(0, .11, 0), Vector3(.17, .08, .12), c, 9, 5); for s in [-1.0, 1.0]: t.blob(Vector3(s * .22, .12, .12), .07, c.lightened(.1), 5); t.box(Vector3(s * .05, .20, .10), Vector3(.02, .07, .02), c.darkened(.2)); for k in 3: t.box(Vector3(s * .2, .05, -.08 + k * .07), Vector3(.14, .03, .03), c.darkened(.15), Basis(Vector3.BACK, s * -.5))
	return t.done()
func _shell_book() -> Dictionary:
	var b: Dictionary = Pastimes.book().get_or_add("shells", {"day": -1, "got": [], "bag": 0, "sold": 0}); if int(b.day) != hours.day: b.day = hours.day; b.got = []
	return b
func _pick_shell(i: int) -> void:
	var b := _shell_book(); if b.got.has(i) or b.got.has(float(i)): return
	b.got.append(i); b.bag = int(b.bag) + 1; Sfx.ui("coin", -8); Game.notice.emit("A shell. You have %d. Pim Cockle buys them on Shell Row." % int(b.bag), ""); _shell_words()
func _shell_words() -> void:
	var b := _shell_book(); for i in _shells.size(): var on: bool = not (b.got.has(i) or b.got.has(float(i))); _shells[i][0].visible = on; _shells[i][1].enabled = on
	if _pim: _pim.enabled = int(b.bag) > 0; _pim.prompt = "Sell %d shell%s to Pim   (%d gold)" % [int(b.bag), "" if int(b.bag) == 1 else "s", int(b.bag) * 3]
func _sell_shells() -> void:
	var b := _shell_book(); var n := int(b.bag); if n == 0: return
	b.bag = 0; b.sold = int(b.sold) + n; Game.profile.gold = int(Game.profile.gold) + n * 3; Game.changed.emit(); Sfx.ui("coin"); Game.notice.emit("+%d gold" % (n * 3), "gold"); line.emit("Pim Cockle", ["Three each. I do not do bulk.", "That one is chipped. I will take it, but I want you to know that I saw.", "Good. Good. ...Is there anybody in this one?", "I am writing you down as a supplier."][randi() % 4])
	if int(b.sold) >= 30: Game.feat("shells"); Pastimes.prize("shell_30", 60, "Pim gives you a share in the business.")
	Game.save(); _shell_words()
func _wreck_word() -> void: if Pastimes.book().has("wreck"): _wreck.prompt = "Look at the wreck"
func _plunder() -> void:
	if Pastimes.book().has("wreck"): line.emit("", "The last page of the ship's log is still pinned to the beam. \"Fine weather. I have been thinking.\""); return
	Pastimes.prize("wreck", 90, "A tin box, and a dry one."); _wreck_word(); line.emit("", "Under the boards is a tin box. Inside are ninety gold pieces and a note: \"For whoever comes looking. I went home by the road.\"")

# ================================================================ afloat, and above
func _boats() -> void:
	kit.begin("boats"); var k := 0
	for q in [[12.5, 71, .3], [-12, 73, -.2], [46, 26, 1.5], [-46, 10, 1.7], [49, -3, 1.4], [-50, 25, 1.5], [72, 46, .1], [70, -30, .2], [-73, -28, -.1], [20, 34.6, 1.6], [-18, 35, 1.5]]:
		k += 1; var big := k % 3 != 0; var n := Node3D.new(); n.position = Vector3(q[0], HIGH, q[1]); n.rotation.y = q[2]; add_child(n); var m := MeshInstance3D.new(); n.add_child(m)
		if big and absf(q[1] - 35) > 2: m.mesh = smack([Color("3a739e"), Color("cf4a3c"), Color("4f8f7a"), Color("e0a63c")][k % 4], [Color("f3ead8"), Color("c9604a"), Color("e9c46a")][k % 3])
		else: var t := TownMesh.new(); hull(t, 4.4, 1.6, .7, [Color("e9b13f"), Color("6f9a83"), Color("b5544a")][k % 3], true); for z in [-.9, .6]: t.box(Vector3(0, .5, z), Vector3(1.3, .06, .3), TownMesh.WOOD.lightened(.12)); m.mesh = t.done()
		var c := StaticBody3D.new(); c.collision_layer = 32; c.collision_mask = 0; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(2.3, 1.1, 8.0) if big and absf(q[1] - 35) > 2 else Vector3(1.3, .6, 4.0); cs.shape = bs; cs.position.y = bs.size.y / 2; c.add_child(cs); n.add_child(c); _floats.append([n, k * 1.7])
	for q in [[-210, 190, 1.0], [160, 260, -1.2], [-90, 330, .6], [260, 150, 2.2]]: var n := Node3D.new(); n.position = Vector3(q[0], HIGH, q[1]); n.rotation.y = q[2]; add_child(n); var m := MeshInstance3D.new(); m.mesh = smack(Color("cf4a3c") if q[0] > 0 else Color("3a739e"), Color("f3ead8")); n.add_child(m); _floats.append([n, q[0]])
func _birds() -> void:
	for i in 16:
		var n := Node3D.new(); add_child(n); var w := []
		var t := TownMesh.new(); t.ball(Vector3.ZERO, Vector3(.10, .09, .26), Color("f7f5ef"), 8, 5); t.ball(Vector3(0, .05, .26), Vector3(.07, .07, .08), Color("f7f5ef"), 7, 5); t.box(Vector3(0, .04, .37), Vector3(.03, .03, .10), Color("e9a13f")); t.box(Vector3(0, 0, -.28), Vector3(.12, .02, .16), Color("cfd3d8")); var b := MeshInstance3D.new(); b.mesh = t.done(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(b)
		for s in [-1.0, 1.0]: var g := TownMesh.new(); g.box(Vector3(s * .28, 0, 0), Vector3(.52, .02, .20), Color("dfe3e8")); g.box(Vector3(s * .66, 0, -.04), Vector3(.30, .02, .13), Color("5a606a")); var m := MeshInstance3D.new(); m.mesh = g.done(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m); w.append(m)
		_gulls.append([n, w, i * 2.4, 14.0 + (i * 7 % 5) * 9.0, 9.0 + (i * 5 % 7) * 2.2, [Vector3(0, 0, 13), Vector3(-60, 0, 30), Vector3(40, 0, -20), LIGHT][i % 4], .16 + (i % 5) * .03])
func _alive(dt: float) -> void:
	for q in _gulls:
		q[2] += dt * q[6]; var n: Node3D = q[0]; var a: float = q[2]; n.position = q[5] + Vector3(cos(a) * q[3], q[4] + sin(a * 3.0) * 1.4, sin(a) * q[3]); n.rotation = Vector3(0, -a, .35); var f := sin(now * 7.0 + a * 9.0) * (.55 if sin(a * 5.0) > -.2 else .08); q[1][0].rotation.z = -f; q[1][1].rotation.z = f
	if tide_y > -3.6: for q in _crabs: q[0].visible = false
	else:
		for q in _crabs:
			var n: MeshInstance3D = q[0]; n.visible = true; q[2] -= dt; var d := n.global_position - player.global_position; if d.length() < 2.6: q[3] = q[1] + Vector3(d.x, 0, d.z).normalized() * 3.0; q[2] = 1.4
			elif q[2] <= 0: q[2] = randf_range(1.5, 5.0); q[3] = q[1] + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
			var to: Vector3 = q[3] - n.position; to.y = 0; if to.length() > .08: n.position += to.normalized() * dt * (1.9 if d.length() < 4 else .5); n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z) + PI / 2, dt * 6.0) # sideways, of course

# ================================================================ a line in the water
func _angling() -> void:
	kit.begin("rods")
	for q in [[6.4, 57.2, PI / 2], [-6.4, 60.6, -PI / 2], [65.2, -25.5, PI / 2], [-65.2, -24.0, -PI / 2]]:
		var i := _use(Vector3(q[0], 0, q[1]), "Fish off the pier", func() -> void: pass, 1.7); i.used.connect(_fish.bind(i)); i.set_meta("yaw", q[2]); _rods.append(i); var t := TownMesh.new(); t.box(Vector3(0, .95, .25), Vector3(.035, 1.9, .035), TownMesh.WOOD.lightened(.2), Basis(Vector3.RIGHT, .35)); t.cone(Vector3(.4, 0, -.1), .15, .19, .34, Color("7f93a0"), 9); _mesh(t.done(), null, i.position, true, q[2])
	_bob = Node3D.new(); var bt := TownMesh.new(); bt.ball(Vector3.ZERO, Vector3(.13, .13, .13), Color("d8432f")); bt.box(Vector3(0, .36, 0), Vector3(.04, .5, .04), Color("f6f0e2")); bt.box(Vector3(.12, .54, 0), Vector3(.24, .17, .02), Color("d8432f")); var m := MeshInstance3D.new(); m.mesh = bt.done(); _bob.add_child(m); _bob.visible = false; add_child(_bob)
func _reel(words: String) -> void: _line_in = false; _bob.visible = false; _rod.prompt = "Fish off the pier"; Game.notice.emit(words, "")
func _fish(i: Interactable) -> void:
	if not _line_in:
		if tide_y < -3.0: Game.notice.emit("You cast into a harbour with no water in it. A crab looks up.", ""); return
		_line_in = true; _rod = i; _bob.visible = true; _bob.position = i.global_position + Basis(Vector3.UP, i.get_meta("yaw")) * Vector3(0, 0, 4.6); _wait = randf_range(3.0, 8.0); _bite = 0; i.prompt = "Wait for it..."; Sfx.at("slosh", _bob.position, -8, 1.5); return
	if _bite <= 0: _reel("Too soon. The harbour keeps its fish."); return
	var from := FISH.filter(func(f: Array) -> bool: return f[2] == "" or f[2] == hours.part() or f[2] == hours.weather); var sum := 0.0; for f in from: sum += f[1]
	var x := randf() * sum; var got: Array = from[-1]; for f in from: x -= f[1]; if x <= 0: got = f; break
	var cm := roundi(lerpf(got[3], got[4], pow(randf(), 1.6))); var log_: Dictionary = Pastimes.book().get_or_add("sea", {}); var old: Array = log_.get(got[0], [0, 0]); log_[got[0]] = [int(old[0]) + 1, maxi(int(old[1]), cm)]; Sfx.at("slosh", _bob.position, 0, 1.2); _reel("%s, %d cm.%s" % [got[0], cm, "" if int(old[0]) > 0 else "  New!"]); Game.save()
	if int(old[0]) == 0: Pastimes.prize("sea_" + got[0], got[5], "Hettie writes it in the harbour book.")
	if log_.size() >= FISH.size(): Pastimes.prize("sea_all", 160, "Every fish off the pier, and the spoon.")
func _angle(dt: float) -> void:
	if not _line_in: return
	if player.global_position.distance_to(_rod.global_position) > 3.4 or tide_y < -3.0: _reel("You leave the rod where you found it."); return
	if _bite > 0:
		_bite -= dt; _bob.position.y = tide_y - .1 + sin(now * 26.0) * .07; if _bite <= 0: _reel("Gone. It will tell the others.")
		return
	_wait -= dt; _bob.position.y = tide_y + sin(now * 2.0) * .03; if _wait <= 0: _bite = 1.1; _rod.prompt = "Now! Pull it in"; Sfx.at("slosh", _bob.position, 2, 1.0); fx(_bob.position, "frost")

# ================================================================ who lives here
func _people() -> void:
	named("Hettie Brine, harbourmaster", "folk", true, 9, Vector3(2.2, 0, -7.0), PI, "hips", ["Mind the edge.", "Tide's on the board!", "Boots wiped? Good."]); named("Ingrith Wray, lighthouse keeper", "elder", true, 8, LIGHT + Vector3(-3.4, 0, -7.4), PI, "gaze", ["There! No. You missed it."])
	named("Abel Crane, shipwright", "folk", false, 13, Vector3(-77.6, 0, 45.6), PI, "hammer", ["Nearly there.", "Pass me that. No, the other one."]); named("Wick Harrow, net mender", "elder", false, 5, Vector3(-40, 0, -27.6), PI, "read", ["Holes, holes, holes."]); named("Sabra Tull, who swims", "folk", true, 19, Vector3(5.2, 0, 50.2), .4, "gaze", ["It is lovely once you are in."])
	named("Dunmore Gull, ferryman", "folk", false, 1, Vector3(5.4, 0, 62.6), -PI / 2 - .6, "fold", ["Five gold to the light!"]); var pim := named("Pim Cockle, who buys shells", "folk", true, 4, Vector3(24, 0, 44.4), 0.0, "fold", ["Shells! I am buying shells!"]); pim.rig.scale *= .68; pim.child = true
	var st := TownMesh.new(); st.box(Vector3(0, .35, 0), Vector3(1.6, .1, .7), TownMesh.WOOD.lightened(.1)); for x in [-.7, .7]: st.box(Vector3(x, .17, 0), Vector3(.1, .34, .6), TownMesh.WOOD)
	st.box(Vector3(1.2, .55, .1), Vector3(.7, .5, .05), Color("f3e6c8"))
	var stm := MeshInstance3D.new(); stm.mesh = st.done(); stm.position = Vector3(24, 0, 45.4); add_child(stm)
	for i in 6: var m := MeshInstance3D.new(); m.mesh = _shell(i); m.position = Vector3(23.4 + i * .24, .41, 45.4); m.rotation.y = i; add_child(m)
	kit.begin("pim"); _sign("SHELLS 3g", Vector3(25.2, .58, 45.54), 0, 34, Color("7a2f3c")); _pim = _use(Vector3(24, 0, 46.2), "", _sell_shells, 1.6)
	for q in [["tw_potion", "alchemist", true, 22, Vector3(1.4, 0, -2.5)], ["tw_smith", "smith", false, 0, Vector3(2.4, 0, -.92)], ["tw_inn", "keeper", true, 7, Vector3(4.2, 0, -4.0)]]: var d: Dictionary = doors[q[0]]; named(keepers[q[0]], q[1], q[2], q[3], _in(d, q[4]), d.yaw, "hammer" if q[1] == "smith" else "serve")
	var dog := MeshInstance3D.new(); dog.mesh = _dog(); dog.position = Vector3(4.2, 0, 63.6); dog.rotation.y = 2.4; add_child(dog); _use(dog.position, "Say hello to Mister Oar", func() -> void: Sfx.at("cloth", dog.global_position, -6, 1.4); line.emit("", ["He puts one paw on your boot, and leaves it there.", "Mister Oar has seen people like you before. He approves.", "He looks at the water, and then at you, and then at the water. It is on the board, his face says."][randi() % 3]), 1.6)
	way([Vector3(0, 0, -72), Vector3(0, 0, -50), Vector3(0, 0, -36), Vector3(0, 0, -25), Vector3(0, 0, -11), Vector3(0, 0, -.5), Vector3(-6.6, 0, 5), Vector3(-6.8, 0, 13), Vector3(-6.6, 0, 21), Vector3(0, 0, 27), Vector3(0, 0, 36), Vector3(0, 0, 47), Vector3(0, 0, 57), Vector3(-1, 0, 63)])
	way([Vector3(0, 0, -.5), Vector3(6.8, 0, 5.5), Vector3(6.9, 0, 13), Vector3(6.6, 0, 20.5), Vector3(0, 0, 27)]); way([Vector3(-62, 0, -25), Vector3(-48, 0, -24.4), Vector3(-34, 0, -25.4), Vector3(-20, 0, -24.6), Vector3(0, 0, -25), Vector3(20, 0, -25.4), Vector3(34, 0, -24.6), Vector3(48, 0, -25.4), Vector3(62, 0, -25)])
	way([Vector3(-80, 0, 47), Vector3(-64, 0, 47), Vector3(-48, 0, 47.4), Vector3(-32, 0, 46.8), Vector3(-16, 0, 47), Vector3(0, 0, 47), Vector3(14, 0, 48), Vector3(32, 0, 48.6), Vector3(46, 0, 47.4), Vector3(58, 0, 47)]); way([Vector3(-6.8, 0, 13), Vector3(-14.5, 0, 12.6), Vector3(-17.4, 0, 6), Vector3(-6.6, 0, 5)]); way([Vector3(6.9, 0, 13), Vector3(14, 0, 9.6), Vector3(17.6, 0, 18), Vector3(6.6, 0, 20.5)])
	strollers(30, ["folk", "folk", "child", "elder", "folk", "vendor", "folk", "guard", "child", "folk"], GREET, 17); _shell_words()
## The board by the tide board. One for each day, round and round.
const NOTICES := ["LOST. One brown shoe, third step of the stone stairs. The other one is here and it is worried.", "The rope with the red thread is MINE. It is holding a bucket. It is not for you.", "The gulls take bread from the flat rock at noon. They will not take buttons. Stop trying.", "A crab lives in the post by the lantern. Please do not poke it. It has started to poke back.", "Two buckets of salt by the door. One is for the floor and one is for the soup. We are no longer sure."]
const GREET := ["Mind the third plank. At low tide it is only a plank.", "Dry your coat on the third railing. It dries first there.", "We sweep the decks at dawn. The tide brings the sand back. We have an understanding.", "Morning. It is always morning somewhere under a pier.", "Tide goes out, tide comes in. I have stopped taking it personally.", "You walk like somebody whose floor does not move.", "My house has a back door and a down door.", "Is it true the Tower is dry inside? All of it?", "Three herring for two. Do not ask what is wrong with the third.", "My uncle went to climb. He writes. Well, he wrote.", "I dropped a ring through that gap in the year I got married. I still say good morning to it.", "They say it will rain. It is the sea. It has heard about rain.", "You want chowder. Go and see Bess. Do not ask her how old it is.", "Listen. When it goes quiet underneath, that is low water.", "Nobody here locks a door. Where would you run to?", "I have never seen a hill up close. Are they heavy?", "The lighthouse is in a mood again."]
static func _dog() -> ArrayMesh:
	var t := TownMesh.new(); var c := Color("8a6a4a"); t.box(Vector3(0, .34, 0), Vector3(.24, .24, .58), c); for x in [-.08, .08]: for z in [-.2, .2]: t.box(Vector3(x, .11, z), Vector3(.07, .24, .08), c.darkened(.1))
	t.box(Vector3(0, .55, .36), Vector3(.2, .2, .24), c.lightened(.06)); t.box(Vector3(0, .50, .52), Vector3(.12, .11, .14), Color("e8dcc4")); t.box(Vector3(0, .54, .60), Vector3(.05, .04, .03), Color("2a2224"))
	for s in [-1.0, 1.0]: t.box(Vector3(s * .12, .56, .32), Vector3(.05, .18, .11), c.darkened(.3))
	t.box(Vector3(0, .54, -.36), Vector3(.06, .06, .26), c, Basis(Vector3.RIGHT, .7)); t.box(Vector3(0, .44, .24), Vector3(.26, .08, .14), Color("cf4a3c"))
	return t.done()
func _process(dt: float) -> void:
	super(dt); if player == null or hours == null: return
	_tide(dt); _argue(dt); _alive(dt); _angle(dt)
