class_name TowerFloor
extends Floor1
## Builds and runs any floor above the first from its recipe in Floors.
## Rooms run north, one after another, joined by short passages. Each passage may leave to one side,
## so the way bends. The last room opens on the Warden's ring, then the lift.

const KIND := {  # half width, length, wall height, vault spring, rise, rib spacing
	"start": [6.0, 9.0, 4.4, 4.3, 2.2, 4.0], "hall": [10.0, 23.0, 7.0, 6.9, 3.2, 5.2], "chains": [10.0, 21.0, 7.0, 6.9, 3.2, 5.2], "dais": [10.0, 23.0, 7.0, 6.9, 3.2, 5.2],
	"cover": [11.0, 25.0, 7.4, 7.2, 3.4, 5.6], "lane": [11.0, 30.0, 7.4, 7.2, 3.4, 5.6], "crypt": [7.0, 18.0, 4.2, 4.1, 2.4, 5.33], "thorns": [3.0, 20.0, 3.6, 3.5, 1.6, 4.0], "casks": [3.8, 27.0, 4.2, 4.1, 1.9, 5.33], "seals": [6.0, 13.0, 4.4, 4.3, 2.2, 4.0]}
const NECK := 4.6

var fl := 2
var recipe := {}
var plan: Array = []                  ## one Dictionary per room: kind, name, pack, z0, z1, cx, hw, ix, ox
var _filled := {}
var _chain_n := {}

func _build() -> void:
	fl = Game.trial_floor(); recipe = Floors.get_floor(fl); boss_room = recipe.rooms.size() + 1
	_theme(); _layout()
	for i in plan.size(): _room(i)
	var off := rc - RC
	_ring(); kit.room.position = off
	_ascent(); kit.room.position = off

func _theme() -> void:
	var t: Dictionary = recipe.theme; Kit.theme(t); var e := env.environment
	e.fog_light_color = t.fog; e.ambient_light_color = t.amb; e.background_color = Color(t.fog) * .3
	if t.amb.v < .5: e.ambient_light_energy *= .85
	kit.flame = t.flame; kit.witch = t.get("witch", false)

func _layout() -> void:
	var z := 4.0; var x := 0.0; var all: Array = [["start", "The Landing", "", 0, 0]] + recipe.rooms
	if recipe.rooms[0][1] == "The Landing": all[0][1] = "The Foot of the Stair"
	for r in all:
		var k: Array = KIND[r[0]]; var cx: float = x - r[3]
		plan.append({"kind": r[0], "name": r[1], "pack": r[2], "z0": z, "z1": z - k[1], "cx": cx, "hw": k[0], "ix": x, "ox": cx + r[4]})
		x = cx + r[4]; z -= k[1] + NECK
	rc = Vector3(x, 0, plan[-1].z1 - .4 - 15.6)

func at(q: Dictionary, x: float, z: float, y := 0.0) -> Vector3: return Vector3(q.cx + x, y, q.z0 - z)
func boss_id() -> String: return recipe.boss
func extra_looks() -> Array: return ["brute", "stalker", "cooper"]
func sleeps(i: int) -> bool: return i in recipe.get("asleep", [])
func goal() -> Variant: return null
func first_goal() -> String: return recipe.goal
func room_name(i: int) -> String: return plan[i].name if i < plan.size() else ("The Warden's Ring" if i == boss_room else "The Lift")
func spawn_at(r: int) -> Vector3:
	if r < plan.size(): return Vector3(plan[r].ix, 0, plan[r].z0 - (3.0 if r == 0 else 1.0))
	return rc + Vector3(0, 0, 15.0 if r == boss_room else -14.0)
func _arrive(r: int) -> void:
	Game.feat.call_deferred("f%d_in" % fl)
	if r == 0: objective.emit.call_deferred(recipe.goal); line.emit.call_deferred("Floor %d" % fl, "%s. %s" % [recipe.name, recipe.hint])

# ================================================================ rooms
func _room(i: int) -> void:
	var q: Dictionary = plan[i]; var k: Array = KIND[q.kind]; var W: float = q.hw + .4; var h: float = k[2]; var L: float = k[1]; var last := i == plan.size() - 1
	kit.begin("r%d" % i); kit.floor_rect(q.cx - q.hw, q.z1, q.cx + q.hw, q.z0)
	var a := Vector2(q.cx - W, q.z0 + .4); var b := Vector2(q.cx - W, q.z1 - .4); var c := Vector2(q.cx + W, q.z0 + .4); var d := Vector2(q.cx + W, q.z1 - .4)
	var secret: bool = recipe.secret == i; var sz: float = L * .5; var west := []; var east := []
	if q.kind in ["hall", "chains", "dais", "cover", "lane"]:
		for s in [L * .25, L * .78]: west.append([s, .5, 2.2, "slit", 3.6])
		if q.kind != "lane": east.append([L * .6, .5, 2.2, "slit", 3.6])
	if secret: west.append([sz + .4, 2.0, 2.4, "door"])
	kit.wall(a, b, h, west, 1.0); kit.wall(c, d, h, east, -1.0)
	kit.wall(a, c, h, [[q.ix - a.x, 2.6, 2.3, "arch"]] if i > 0 else [], -1.0)
	kit.wall(b, d, h, [[q.ox - b.x, 4.4, 3.0, "big"] if last else [q.ox - b.x, 2.6, 2.3, "arch"]], 1.0)
	kit.vault(q.cx - q.hw, q.cx + q.hw, q.z1, q.z0, k[3], k[4], k[5], "rib%d" % int(q.hw))
	var sc: Color = recipe.theme.shaft
	if q.kind in ["hall", "chains", "dais", "cover", "lane"]: kit.shaft(at(q, -q.hw + .4, L * .25, 5.4), at(q, -q.hw * .2, L * .36), sc, 11, 15); kit.shaft(at(q, -q.hw + .4, L * .78, 5.4), at(q, -q.hw * .1, L * .7), sc, 9, 14)
	elif q.kind == "crypt": kit.shaft(at(q, 3.0, 9.5, 5.6), at(q, 1.0, 9.0), sc, 6, 14)
	for s in [-1.0, 1.0]:
		var tx: float = q.ox + s * (3.0 if last else 2.2)
		if absf(tx - q.cx) < q.hw - .3: kit.torch(Vector3(tx, 2.0, q.z1 + .15), 0, s < 0, 2.8)
	call("_k_" + q.kind, i, q, L)
	if secret: _secret(i, q, sz)
	if fl == 2 and i > 0: _tuns(i, q, L)
	if recipe.chest == i: _chest(at(q, q.hw - .8, L * .42, 1.9 if q.kind == "lane" else 0.0), -90, "chest", func() -> void: _gold(30 + 10 * fl); Game.gain_potion("health"); Game.gain_potion("mana"); Game.notice.emit("%d gold, a Health Potion and a Mana Potion" % (30 + 10 * fl), "good"))
	if recipe.signs.has(i): kit.sign_text(recipe.signs[i], Vector3(q.ix, 3.3 if h < 5 else 4.6, q.z1 + .06) if absf(q.ix - q.ox) > 4.0 and q.hw > 6 else at(q, -q.hw + .05, minf(L * .12 + 1.2, 4.0), 2.0), 0 if absf(q.ix - q.ox) > 4.0 and q.hw > 6 else 90, 38, Color(.80, .76, .66), 620)
	# the way on
	if i > 0 and _locks(q): gates["g%d" % i] = Gate.make(kit.room, "gate_big" if last else "portcullis", Vector3(q.ox, 0, q.z1 - .4), 0, Game.flag("r%d" % i))
	kit.begin("n%d" % i); var n0: float = q.z1; var w := 3.0 if last else 2.0; var n1: float = n0 - (3.6 if last else NECK)
	kit.floor_rect(q.ox - w, n1, q.ox + w, n0); var nh := 5.4 if last else 3.4
	for s in [-1.0, 1.0]: kit.wall(Vector2(q.ox + s * (w + .4), n0 - .6), Vector2(q.ox + s * (w + .4), n1 + .2), nh, [], 1.0 if s < 0 else -1.0, not last)
	if last: kit.box("vault", Vector3(q.ox, 5.6, (n0 + n1) / 2), Vector3(7, .4, 4.4))
	else: kit.vault(q.ox - 2, q.ox + 2, n1, n0, 3.2, 1.0)

## The great casks that give the Cellars their name, three to a wall.
func _tuns(i: int, q: Dictionary, L: float) -> void:
	if q.kind == "casks": return
	var x: float = q.hw - (1.0 if q.kind != "crypt" else .95); var zs: Array = [1.9] if q.kind == "crypt" else ([14.6, 12.4] if q.kind == "chains" else [L - 5.4, L - 3.2])
	for z in zs:
		if recipe.chest == i and absf(z - L * .42) < 2.0: continue
		var b := Kit.prop("barrel"); kit.room.add_child(b); b.position = at(q, x + .75, z, .92); b.rotation_degrees = Vector3(0, 0, 90); b.scale = Vector3(1.9, 1.5, 1.9); kit.col_box(at(q, x + .1, z, .9), Vector3(1.6, 1.8, 1.7)); kit.box("wood", at(q, x, z - .55, .12), Vector3(1.5, .24, .18), false); kit.box("wood", at(q, x, z + .55, .12), Vector3(1.5, .24, .18), false)
		kit.box("trim", at(q, x - .72, z, .62), Vector3(.16, .07, .07), false); kit.box("dark", at(q, x - .74, z, .012), Vector3(.5, .012, .5), false)
func _locks(q: Dictionary) -> bool: return q.pack != "" and not sleeps(plan.find(q)) or q.kind in ["seals", "chains"]
func _pillars(q: Dictionary, xs: Array, zs: Array) -> void:
	for z in zs: for x in xs: kit.prop("pillar_tall", at(q, x, z), 0, Vector3(1, 1.05, 1), Vector3(1.25, 8, 1.25))
func _wall_torch(q: Dictionary, z: float, east := true) -> void: kit.torch(at(q, (q.hw - .15) * (1 if east else -1), z, 2.1), -90 if east else 90, false, 2.6)
func _clutter(q: Dictionary, spots: Array) -> void:
	for s in spots:
		match rng.randi() % 5:
			0: kit.prop("crate", at(q, s[0], s[1]), rng.randf() * 40, Vector3.ONE, Vector3(.8, .8, .8)); kit.prop("crate", at(q, s[0] + .1, s[1], .8), rng.randf() * 90, Vector3.ONE * .7)
			1: for k in 2: kit.prop("barrel", at(q, s[0] + k * .1, s[1] + k * .85), rng.randf() * 90, Vector3.ONE, Vector3(.7, 1, .7))
			2: kit.prop("sacks", at(q, s[0], s[1]), rng.randf() * 360)
			3: kit.prop("rubble", at(q, s[0], s[1]), rng.randf() * 360, Vector3.ONE * 1.2)
			4: kit.prop("shelf", at(q, signf(s[0]) * (q.hw - .35), s[1]), -90 if s[0] > 0 else 90, Vector3.ONE, Vector3(1.8, 2.2, .5))

func _k_start(_i: int, q: Dictionary, _L: float) -> void:
	kit.prop("lift", at(q, 0, 3.0), 0, Vector3.ONE * 1.1); kit.shaft(at(q, 0, 3.0, 6.2), at(q, 0, 3.0), Color(1, .88, .66), 9, 17); _clutter(q, [[-4.8, 7.2], [4.8, 2.0]]); kit.brazier(at(q, 4.6, 7.4))
func _k_hall(_i: int, q: Dictionary, L: float) -> void:
	_pillars(q, [-5.6, 5.6], [6.0, 12.0, 18.0]); kit.brazier(at(q, 8.0, 3.0), true); _wall_torch(q, 9.0); _wall_torch(q, 16.0); _wall_torch(q, 15.0 if L > 20 else 9.0, false)
	kit.prop("table", at(q, 2.6, 9.4), rng.randf() * 40, Vector3.ONE, Vector3(2, .85, .8)); kit.prop("stool", at(q, 1.9, 10.4)); kit.prop("stool", at(q, 3.6, 8.5)); kit.prop("candles", at(q, 2.7, 9.4, .84))
	kit.prop("chandelier", at(q, 0, 11.5, 6.2), 0, Vector3.ONE * 1.5); kit.light(at(q, 0, 11.5, 5.8), kit.flame, 1.7, 13); _clutter(q, [[-8.6, 2.2], [8.8, 20.6], [-8.6, 20.4]]); _banners(q)
func _banners(q: Dictionary) -> void:
	for x in [-1.0, 1.0]:
		var bx: float = q.cx + x * (q.hw - 2.2)
		if absf(bx - q.ox) > 3.2: kit.prop("banner" if fl % 2 == 0 else "banner_blue", Vector3(bx, 6.3, q.z1 + .15), 0, Vector3.ONE * 1.3)
func _k_cover(_i: int, q: Dictionary, L: float) -> void:
	for s in [[-3.6, 7.0, 2.6, 1.25, 12], [3.2, 10.6, 2.2, 1.1, -20], [-5.6, 14.6, 2.8, 1.35, 6], [1.2, 18.6, 2.4, 1.2, 25], [6.8, 15.4, 2.2, 1.3, -8]]: kit.box("wall", at(q, s[0], s[1], s[3] / 2), Vector3(s[2], s[3], .7), true, Vector3(0, deg_to_rad(s[4]), 0), .05); kit.prop("rubble", at(q, s[0] + 1.2, s[1] - .5), s[4] * 7, Vector3.ONE * .8)
	_pillars(q, [-8.0, 8.0], [5.4, 19.6]); kit.brazier(at(q, -9.6, 2.0), true); kit.brazier(at(q, 9.6, 2.0)); _wall_torch(q, 12.0); _wall_torch(q, 12.0 if recipe.secret != _i else 8.5, false); _clutter(q, [[9.6, L - 2.4], [-9.6, L - 2.2]]); _banners(q)
func _k_lane(_i: int, q: Dictionary, L: float) -> void:
	kit.box("wall", at(q, 8.7, 15, .9), Vector3(4.6, 1.8, 13)); kit.box("stone_world", at(q, 8.7, 15, 1.82), Vector3(4.8, .16, 13.2), false, Vector3.ZERO, .05); kit.col_box(at(q, 8.7, 15, 1.4), Vector3(4.6, .95, 13))
	kit.ramp(q.cx + 6.6, q.cx + 10.8, q.z0 - 3.8, 0, q.z0 - 8.5, 1.88); kit.ramp(q.cx + 6.6, q.cx + 10.8, q.z0 - 26.2, 0, q.z0 - 21.5, 1.88)
	for z in [10.5, 13.5, 16.5, 19.5]: kit.box("stone_world", at(q, 6.55, z, 2.3), Vector3(.45, .85, 1.5), true, Vector3.ZERO, .05)
	for s in [[-2.6, 9.0, 2.6, 1.25, -10], [-6.4, 14.0, 2.4, 1.2, 15], [1.0, 17.0, 2.6, 1.3, 8], [-3.6, 22.4, 2.4, 1.1, -22]]: kit.box("wall", at(q, s[0], s[1], s[3] / 2), Vector3(s[2], s[3], .7), true, Vector3(0, deg_to_rad(s[4]), 0), .05)
	_pillars(q, [-8.2], [6.0, 24.0]); kit.brazier(at(q, -9.6, 2.0), true); kit.brazier(at(q, 4.6, 27.6)); kit.torch(at(q, 10.85, 15, 3.8), -90, false, 2.6); _wall_torch(q, 18.6, false); _clutter(q, [[-9.4, L - 2.4]]); _banners(q)
func _k_dais(_i: int, q: Dictionary, L: float) -> void:
	kit.box("wall", at(q, 0, 11.5, .6), Vector3(7.0, 1.2, 5.0)); kit.ramp(q.cx - 3.5, q.cx + 3.5, q.z0 - 6.0, 0, q.z0 - 9.0, 1.2); kit.ramp(q.cx - 3.5, q.cx + 3.5, q.z0 - 17.0, 0, q.z0 - 14.0, 1.2)
	for x in [-2.9, 2.9]: kit.prop("candles", at(q, x, 13.4, 1.2)); kit.prop("pillar_tall", at(q, x * 2.5, 11.5), 0, Vector3(1, 1.05, 1), Vector3(1.25, 8, 1.25))
	kit.light(at(q, 0, 11.5, 4.4), kit.flame, 2.2, 10); kit.brazier(at(q, -8.4, 3.2), true); kit.brazier(at(q, 8.4, 3.2)); _wall_torch(q, 17.0); _wall_torch(q, 16.0, false); kit.arc_band(at(q, 0, 11.5, 1.212), 1.7, 1.85, 0, 170); kit.arc_band(at(q, 0, 11.5, 1.212), 1.7, 1.85, 190, 350); _clutter(q, [[8.6, L - 2.2], [-8.6, L - 2.2]]); _banners(q)
func _k_crypt(i: int, q: Dictionary, _L: float) -> void:
	for z in [4.4, 13.4]: for x in [-4.6, 4.6]:
		if recipe.secret == i and x < 0 and absf(z - 9.0) < 2.5: continue
		kit.box("stone_world", at(q, x, z, .42), Vector3(1.2, .84, 2.3), true, Vector3.ZERO, .06); kit.box("wall", at(q, x, z, .92), Vector3(1.36, .16, 2.46), false, Vector3(0, .05 * x / 4.6, 0), .04)
	for z in [8.9]: kit.box("stone_world", at(q, 4.6, z, .42), Vector3(1.2, .84, 2.3), true, Vector3.ZERO, .06); kit.box("wall", at(q, 4.9, z, .74), Vector3(1.3, .16, 2.4), false, Vector3(0, .3, .5), .04)
	for s in [[-6.2, 2.0], [6.2, 11.2], [-6.2, 16.2], [6.2, 6.6]]: kit.prop("candles", at(q, s[0], s[1]), s[1] * 30); kit.light(at(q, s[0] * .93, s[1], .7), kit.flame, 1.1, 4.5)
	dark_spots.append([at(q, 0, 6.0), 4.0]); dark_spots.append([at(q, 0, 13.0), 4.0])
func _k_thorns(i: int, q: Dictionary, _L: float) -> void:
	for z in [4.0, 13.0]: kit.torch(at(q, -2.85, z, 1.9), 90, z == 4.0, 2.2); kit.torch(at(q, 2.85, z + 3.5, 1.9), -90, false, 2.2)
	var hard: bool = mode in ["Hard", "Nightmare", "Hell"]; var per := 3.0 if not hard else 2.7; var x: float = q.cx
	Spikes.make(self, kit.room, at(q, 0, 4.8), 2.75, 0, 0, true)
	match (fl + i) % 3:
		0:
			Spikes.make(self, kit.room, at(q, 0, 8.6), 2.75, per, 0); Spikes.make(self, kit.room, at(q, 0, 11.8), 2.75, 0, 0, true); Spikes.make(self, kit.room, at(q, 0, 15.4), 2.75, per, 1.2)
		1:
			for s in 2: Spikes.make(self, kit.room, at(q, -1.4 + 2.8 * s, 8.8), 1.35, per, 1.3 * s); Spikes.make(self, kit.room, at(q, 1.4 - 2.8 * s, 12.4), 1.35, per, 1.3 * s)
			Spikes.make(self, kit.room, at(q, 0, 16.0), 2.75, 0, 0, true)
		2:
			Spikes.make(self, kit.room, at(q, 0, 8.4), 2.75, 0, 0, true); Spikes.make(self, kit.room, at(q, 0, 12.0), 2.75, per, .4)
			for s in 2: Spikes.make(self, kit.room, at(q, -1.4 + 2.8 * s, 15.8), 1.35, per, 1.3 * s)
	if x != q.cx: pass
## A sloping cellar passage. Somebody at the top is still doing their job.
func _k_casks(i: int, q: Dictionary, L: float) -> void:
	for z in [3.0, 9.0, 15.0, 21.0]: for x in [-3.65, 3.65]: kit.lamp(at(q, x, z, 2.5), z == 9.0 and x > 0)
	for z in [6.5, 13.5, 20.5]: for x in [-3.3, 3.3]: kit.prop("barrel", at(q, x * .99, z), z * 30, Vector3.ONE * .9)
	for x in [-2.3, 0.0, 2.3]: # the hatches, and the grooves they have worn
		kit.box("dark", at(q, x, L - .30, .62), Vector3(1.15, 1.24, .30), false); kit.box("wood", at(q, x, L - .20, 1.30), Vector3(1.4, .16, .26), false); kit.box("wood", at(q, x - .30, L / 2, .02), Vector3(.10, .04, L - 2.0), false); kit.box("wood", at(q, x + .30, L / 2, .02), Vector3(.10, .04, L - 2.0), false)
	kit.panel(at(q, -2.5, 1.3, 1.95), 24, "[ The Cask Run ]\nOne lane is always clear.\nThe order never changes.", Vector2(1.9, .85))
	if Game.flag("casks"): return
	var r := Cask.Run.new(); r.world = self; r.z0 = q.z0 - 1.5; r.z1 = q.z1; r.cx = q.cx; r.order = {"Easy": [1, 0, 1, 2], "Normal": [0, 1, 2, 1], "Hard": [2, 0, 1, 2, 0], "Nightmare": [0, 2, 1, 0, 2, 1], "Hell": [2, 0, 2, 1, 0]}[mode]; r.beat = {"Easy": 2.5, "Normal": 2.1, "Hard": 1.85, "Nightmare": 1.65, "Hell": 1.5}[mode]; r.sp = {"Easy": 5.6, "Normal": 6.4, "Hard": 7.0, "Nightmare": 7.6, "Hell": 8.2}[mode]; kit.room.add_child(r)
func _k_seals(i: int, q: Dictionary, _L: float) -> void:
	kit.sign_text(recipe.riddle, Vector3(q.ox, 3.6, q.z1 + .06), 0, 40, Color(.86, .78, .6), 1100); kit.brazier(at(q, -4.8, 1.6)); kit.prop("candles", at(q, 4.6, 11.2)); kit.prop("candles", at(q, -4.8, 11.0), 60)
	var order: Array = recipe.order.duplicate(); var k := 0
	for s in ["sun", "moon", "star"]:
		var p := at(q, -3.2 + 3.2 * k, 8.4); k += 1
		kit.prop("pedestal", p, 0, Vector3.ONE, Vector3(.8, 1.15, .8)); var sl := kit.prop("seal_" + s, p + Vector3(0, 1.55, 0), 0, Vector3.ONE * 1.15); kit.sign_text(s.to_upper(), p + Vector3(0, .62, .36), 0, 34, Color(.88, .82, .68)); kit.light(p + Vector3(0, 1.7, .9), kit.flame.lightened(.4), .5, 2.2, false, false); _seal_nodes[s] = sl
		if not Game.flag("r%d" % i): _seal_uses.append(_use(p + Vector3(0, 0, .8), "Turn the %s" % s, func() -> void: _turn(i, s, order), 1.7))
func _turn(i: int, s: String, order: Array) -> void:
	if in_combat() or Game.flag("r%d" % i): return
	var n: Node3D = _seal_nodes[s]; n.create_tween().tween_property(n, "rotation:y", n.rotation.y + PI * 2, .7).set_trans(Tween.TRANS_CUBIC); Sfx.at("click_plate", n.global_position); _seq.append(s)
	if order[_seq.size() - 1] != s: _seq = []; Sfx.ui("error"); line.emit("", "The stone groans and every seal turns back."); return
	if _seq.size() < 3: Sfx.ui("ui_click"); return
	for u in _seal_uses: u.enabled = false
	_finish(i)
func _k_chains(i: int, q: Dictionary, L: float) -> void:
	_pillars(q, [-5.6, 5.6], [6.0, 15.0]); kit.brazier(at(q, 0, 10.5), true, 3.8); _wall_torch(q, 5.0); _wall_torch(q, 14.0); _wall_torch(q, 5.0, false); _clutter(q, [[-8.6, L - 2.0], [8.8, 2.0]]); _banners(q); _chain_n[i] = 0
	for s in [-1.0, 1.0]:
		var p := at(q, s * (q.hw - .5), 17.6 if s > 0 else 3.0); var c := kit.prop("chain", p + Vector3(0, 3.2, 0), 0, Vector3.ONE * 1.4); kit.prop("ring", p + Vector3(0, 1.3, 0), 0, Vector3.ONE * .28); kit.light(p + Vector3(-s * .7, 2.2, 0), kit.flame.lightened(.3), 1.0, 3.2, false, false); var fk := "c%d_%d" % [i, int(s)]
		if Game.flag("r%d" % i): continue
		var u := _use(p + Vector3(-s * .6, 0, 0), "Pull the chain", func() -> void: pass, 2.0)
		u.used.connect(func() -> void:
			if in_combat(): line.emit("", "Not with them at your back."); return
			if Game.flag(fk): return
			Game.set_flag(fk); u.enabled = false; _chain_n[i] += 1; Sfx.at("creak", p, 3); c.create_tween().tween_property(c, "position:y", 2.6, .6).set_trans(Tween.TRANS_CUBIC)
			if _chain_n[i] < 2: line.emit("", "The gate lifts a hand's width and holds. There is another chain.")
			else: _try_open(i))

## A wall that is only barrels. Behind it: a name, a chest, and quiet.
func _secret(i: int, q: Dictionary, sz: float) -> void:
	var x: float = q.cx - q.hw - .8; var z: float = q.z0 - sz; kit.floor_rect(x - 5, z - 2.6, x + .8, z + 2.6)
	kit.wall(Vector2(x - 5.4, z + 3.0), Vector2(x - 5.4, z - 3.0), 3.4, [], 1.0); kit.wall(Vector2(x - 5.4, z + 3.0), Vector2(x, z + 3.0), 3.4, [], -1.0); kit.wall(Vector2(x - 5.4, z - 3.0), Vector2(x, z - 3.0), 3.4, [], 1.0); kit.box("vault", Vector3(x - 2.6, 3.6, z), Vector3(6.4, .4, 6.8))
	kit.prop("candles", Vector3(x - 4.4, 0, z + 1.9)); kit.light(Vector3(x - 3.4, 1.6, z), kit.flame, 1.6, 6); kit.prop("cot", Vector3(x - 2.0, 0, z + 2.0), 0, Vector3.ONE, Vector3(2, .6, .9))
	_chest(Vector3(x - 4.4, 0, z), 90, "secret_chest", func() -> void: _gold(20 + 10 * fl); var it := Game.gain_item(["ring_keen", "ring_hale", "charm_wit", "charm_swift", "head", "chest", "legs", "boots"][rng.randi() % 8], mini(1 + fl / 5, Data.DIFF[mode].rarity + 1)); Game.notice.emit("%d gold and %s" % [20 + 10 * fl, Game.item_name(it)], "gold"))
	if not Game.flag("page"):
		var bk := kit.prop("book", Vector3(x - 2.0, .52, z + 1.9), 35); _use(Vector3(x - 2.0, 0, z + 1.0), "Read the page", func() -> void:
			if not Game.in_trial(): return
			Game.set_flag("page"); bk.visible = false
			if fl not in Game.cur().ledger: Game.cur().ledger.append(fl)
			Game.discover("ledger%d" % fl, "Ledger page: Floor %d" % fl, 40 + 5 * fl); Sfx.ui("confirm"); line.emit("Ledger", recipe.page), 1.8).once = true
	if Game.flag("barrels"): return
	var grp := Node3D.new(); kit.room.add_child(grp); var sb := StaticBody3D.new(); sb.collision_layer = 16; grp.add_child(sb); var sc := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.0, 2.6, 2.4); sc.shape = bs; var bx: float = q.cx - q.hw + .55; sc.position = Vector3(bx, 1.3, z); sb.add_child(sc)
	for p in [[0, -.75], [0, 0], [0, .75], [1, -.4], [1, .4]]: grp.add_child(Kit.prop("barrel", Vector3(bx, p[0] * 1.0, z + p[1]), p[1] * 90))
	_use(Vector3(bx + .7, 0, z), "Shift the barrels", func() -> void:
		Game.set_flag("barrels"); Sfx.at("creak", Vector3(bx, 1, z)); Sfx.at("hit_blunt", Vector3(bx, 1, z)); sc.disabled = true; grp.create_tween().tween_property(grp, "position", Vector3(.3, 0, 2.5), 1.1).set_trans(Tween.TRANS_CUBIC)
		if Game.discover("f%d_secret" % fl, "A hidden room on Floor %d" % fl, 25): Game.notice.emit("Secret found", "gold"); Sfx.ui("title")).once = true

# ================================================================ encounters
## Turns a Normal pack into the pack for this mode.
static func hardened(p: String, m: String) -> String:
	if p == "": return ""
	match m:
		"Easy":
			var o := p.substr(0, maxi(1, p.length() - 1)); return o.replace("b", "g").replace("c", "g").replace("w", "g").replace("l", "k").replace("s", "k") if p.length() < 4 else o.replace("b", "g").replace("c", "g").replace("s", "k")
		"Hard": return p.replace("k", "g") + ("a" if p.count("a") == 0 else "g")
		"Nightmare": return p.replace("k", "g") + ("s" if p.count("s") == 0 else "l")
		"Hell": return p.replace("k", "l").replace("g", "w") + "ga"
	return p

const WHO := {"c": "cooper", "p": "bomber", "h": "horn", "k": "weak", "g": "goblin", "w": "warrior", "a": "archer", "s": "shaman", "b": "brute", "l": "stalker"}
const SPOTS := {"hall": [[0, 15], [-3, 12], [3.4, 13.4], [-7.6, 17], [7.6, 18], [0, 19.5]], "chains": [[3, 12], [-3, 13.5], [0, 16], [7.6, 10], [-7.6, 9.5], [2, 18.4]], "cover": [[-1.4, 14], [4, 16.5], [-3.8, 18.4], [8.6, 12.5], [-8.4, 21.6], [3.6, 21.6]],
	"lane": [[-2, 15.4], [-5.6, 19], [2.6, 21.4], [8.6, 13], [8.6, 17.5], [-6, 26]], "dais": [[6.6, 15], [-6.6, 14.6], [0, 19.4], [0, 11.5], [-4.6, 19.5], [4.6, 19.5]], "crypt": [[-1.6, 11], [2.0, 14], [0, 15.6], [-2.4, 7.6], [2.2, 10.2], [-1.8, 16.2]]}

func _fill(i: int) -> void:
	if i < 1 or i >= plan.size() or _filled.has(i): return
	_filled[i] = true; var q: Dictionary = plan[i]
	if q.pack == "" or Game.flag("r%d" % i): return
	var pack := hardened(q.pack, mode); var spots: Array = SPOTS[q.kind].duplicate(); var high := {"lane": 1.9, "dais": 1.2}; var front := 0
	var fires := [at(q, -q.hw + 2.4, 18), at(q, q.hw - 2.0, KIND[q.kind][1] - 3.0), at(q, -q.hw + 2.0, 8)]
	if q.kind == "lane": fires = [at(q, 8.6, 11, 1.9), at(q, 8.6, 15, 1.9), at(q, 8.6, 19, 1.9)]
	elif q.kind == "dais": fires = [at(q, 1.5, 12, 1.2), at(q, -1.5, 11, 1.2), at(q, 7, 19)]
	var up: Array = [spots[3], spots[4]] if q.kind == "lane" else ([spots[3]] if q.kind == "dais" else [])
	var low: Array = spots.filter(func(s: Array) -> bool: return s not in up)
	for ch in pack:
		var far: bool = ch in ["a", "s"]; var s: Array; var y := 0.0
		if far and not up.is_empty(): s = up.pop_front(); y = high[q.kind]
		elif not low.is_empty(): s = low.pop_back() if far else low.pop_front()
		else: s = [rng.randf_range(-2, 2), 16 + rng.randf()]
		var e := spawn(WHO[ch], at(q, s[0], s[1], y), rng.randf_range(-.5, .5), "r%d" % i); e.fire_points = fires; e.deaf = i > room_i and sleeps(i - 1)
		if sleeps(i): e.asleep = true
		elif not far and front == 0 and q.kind != "crypt": e.patrol = [e.position, nav_point(at(q, -s[0] * .6 - 2.5, s[1] - 4.0)), nav_point(at(q, 3.0, s[1] - 2.0))]
		front += 1 if not far else 0

func spawn(eid: String, pos: Vector3, yaw := 0.0, enc := "") -> Enemy:
	var e := super(eid, pos, yaw, enc); var hm := Floors.hp_mult(fl); var dm := Floors.dmg_mult(fl); e.def = e.def.duplicate(true)
	if e.boss: hm = {"Easy": .75, "Normal": 1.0, "Hard": 1.15, "Nightmare": 1.3, "Hell": 1.5}[mode]
	else: e.def.xp = int(e.def.xp * (1 + .1 * (fl - 1))); e.def.gold = int(e.def.gold * (1 + .1 * (fl - 1)))
	e.max_hp = roundf(e.max_hp * hm); e.hp = e.max_hp
	for m in e.def.moves.values(): m.dmg = minf(40.0, roundf(m.dmg * dm))
	return e

func _populate(r: int) -> void: _fill.call_deferred(r); _fill.call_deferred(r + 1)
func _alive(enc: String) -> bool: return enemies.any(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.dead and e.encounter == enc)

func _on_cleared(enc: String) -> void:
	if enc == "boss":
		for e in enemies.duplicate(): if not e.dead and e.encounter == "adds": e._die()
		super(enc); return
	if enc.begins_with("r"): _try_open(int(enc.substr(1)))

func _try_open(i: int) -> void:
	if plan[i].kind == "chains" and _chain_n[i] < 2:
		if not _alive("r%d" % i): objective.emit("Pull both chains")
		return
	if _alive("r%d" % i): return
	_finish(i)

func _finish(i: int) -> void:
	if Game.flag("r%d" % i): return
	Game.set_flag("r%d" % i); _reward(15 + 3 * fl, 15 + 3 * fl, plan[i].name); Sfx.ui("confirm")
	if gates.has("g%d" % i): gates["g%d" % i].set_open(true)
	objective.emit("Enter the Warden's Ring" if i == plan.size() - 1 else "Go on")

# ================================================================ flow
func _room_of(p: Vector3) -> int:
	if p.z < rc.z - 13.2: return boss_room + 1
	if p.z < rc.z + 13.0: return boss_room
	for i in range(plan.size() - 1, 0, -1): if p.z < plan[i].z0 - .2: return i
	return 0

func _progress() -> void:
	var r := _room_of(player.global_position)
	if r == room_i: return
	var on := r > room_i; room_i = r; _visibility(); room_entered.emit(r); _fill(r); _fill(r + 1); for e in enemies: if e.encounter == "r%d" % r: e.deaf = false
	if on and Game.in_trial() and r > Game.profile.trial.room:
		if r < plan.size() and plan[r].kind == "casks": Game.note_hurt("casks")
		if r < plan.size() and plan[r - 1].kind == "casks": Game.set_flag("casks"); if Game.unhurt_since("casks"): Game.feat("casks")
		if r - 1 < plan.size() and sleeps(r - 1): if _alive("r%d" % (r - 1)) and woken == 0: Game.feat("lullaby"); _reward(20 + 5 * fl, 10 + 5 * fl, "Let them sleep")
		if r < plan.size() and plan[r - 1].kind in ["thorns", "casks"]: _reward(15 + 3 * fl, 15 + 3 * fl, plan[r - 1].name)
		Game.checkpoint(r, player.hp, player.mp)
		if r < plan.size(): objective.emit({"casks": "Cross %s" % plan[r].name.replace("The ", "the "), "thorns": "Cross %s" % plan[r].name.replace("The ", "the "), "seals": "Read the inscription, turn the seals in order", "chains": "Clear the room, then pull both chains"}.get(plan[r].kind, "Fight through") if not sleeps(r) else "Do not wake them. Or do.")

func tense() -> bool: return in_combat() or _boss_state in [2, 3] or room_i < plan.size() and plan[room_i].kind in ["thorns", "casks"]

func _begin_boss() -> void:
	super()
	if recipe.has("adds") and not boss_phase.is_connected(_call_adds): boss_phase.connect(_call_adds)
func _call_adds(_t: String) -> void:
	if _filled.has("adds") or mode == "Easy": return
	_filled["adds"] = true; Sfx.ui("bell"); line.emit("", recipe.get("addline", "A bell. It is not alone.")); var k := 0
	for ch in recipe.adds: var e := spawn(WHO[ch], rc + Vector3(-7.0 + 14.0 * k, 0, -6.5), 0, "adds"); k += 1; e.call_deferred("called", player.global_position)

func _visibility(_all := false) -> void:
	for r in kit.rooms:
		var n := String(r.name)
		if n in ["ring", "ascent"]: r.visible = room_i >= boss_room - 1 and (n == "ring" or room_i >= boss_room)
		else: var i := int(n.substr(1)); r.visible = i >= room_i - 2 and i <= room_i + 1
