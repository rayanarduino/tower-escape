class_name Crowd
extends Node3D
## Runs everybody in town: who they are, what there is to do, and how often each of them needs attention.
var town: Town; var map := Streets.new(); var folk: Array[Person] = []; var taken := {}; var ready_ := false; var clock := 0.0
var _greet_t := 0.0; var _shout_t := 0.0; var _look := 0; var _near_cache := {}; var _talk: Array = []

const NAMES_F := ["Marta", "Ilse", "Junia", "Pernel", "Sabeth", "Orla", "Tilda", "Greta", "Lisbet", "Nell", "Hanne", "Roswyn", "Cate", "Yorva"]
const NAMES_M := ["Anselm", "Dorrin", "Hobb", "Jory", "Kester", "Lorens", "Matti", "Osk", "Piers", "Rolf", "Sten", "Tobiah", "Ulric", "Wat"]
const JOBS := ["weaver", "cooper", "mason", "carter", "candlemaker", "fishwife", "clerk", "tinker", "gardener", "tiler", "cobbler", "scribe"]

func _ready() -> void: _open.call_deferred()
func _open() -> void:
	for i in 3: await get_tree().physics_frame
	if not is_inside_tree(): return
	map.build(town); for p in folk: if not p.act.get("forever", false) and p.friend == null: _place(p)
	ready_ = true; town.jobs_changed.call_deferred()

# ---------------------------------------------------------------- who lives here
func _add(role: String, n: String, female: bool, pos: Vector3, yaw := 0.0, child := false) -> Person:
	var p := Person.new(); p.crowd = self; p.role = role; p.who = n; p.female = female; p.idx = folk.size(); p.child = child; p.rig = Outfit.person(role, p.idx, female)
	if child: p.rig.scale *= .66; p.rig.scale_bone("Head", Vector3.ONE * 1.28); p.speed = 1.7
	elif role in ["guard", "royal"]: p.speed = 1.25; p.rig.set_weapon("w_spear")
	else: p.speed = randf_range(1.15, 1.55)
	p.position = pos; p.rotation.y = yaw; add_child(p); folk.append(p); return p
func _post(p: Person, kind: String, pose := "", extra := {}) -> void:
	p.act = {"kind": kind, "pose": pose, "forever": true, "face": p._yaw}; p.act.merge(extra, true); p.mode = Person.M.DO; p.rig.posture = pose; p.purposes[kind] = 1
func populate() -> void:
	seed(5); var q := int(Settings.v.quality); var d := town.doors
	var at_ := func(id: String, l: Vector3) -> Vector3: return d[id].c + d[id].b * l
	# behind the counters
	for k in [["mara", "keeper", "Mara", true], ["potion", "alchemist", "Odile", true], ["bakery", "baker", "Pell", false], ["inn", "keeper", "Tam Orrel", false], ["armor", "keeper", "Wren Hale", true], ["guild", "keeper", "Registrar Voss", true]]:
		var p := _add(k[1], k[2], k[3], at_.call(k[0], d[k[0]].keep), d[k[0]].yaw); p.role = "keeper"; if p._use: p._use.queue_free(); p._use = null
		_post(p, "serve", "serve")
	var sm := _add("smith", "Brannoch Vey", false, at_.call("smith", d.smith.keep), d.smith.yaw); sm.rig.look["weapon_scale"] = .42; sm.rig.set_weapon("w_hammer"); sm.rig.two_hand = ""; if sm._use: sm._use.queue_free(); sm._use = null
	sm.role = "keeper"; _post(sm, "forge", "", {"spark": d.smith.anvil + Vector3(0, 1.0, 0)})
	# market
	for i in town.stalls.size():
		if i % 3 == 2: continue
		var s: Array = town.stalls[i]; var p := _add("vendor", _name(i), i % 2 == 0, s[0] + Basis(Vector3.UP, s[1]) * Vector3(0, 0, -.45), s[1]); _post(p, "stall", "serve")
	# the watch
	for g in [[Vector3(3.4, 0, -95.0), 0.0], [Vector3(-3.4, 0, -95.0), 0.0], [Vector3(4.4, 0, -110.6), 0.0], [Vector3(-4.4, 0, -110.6), 0.0], [Vector3(4.6, 0, 145.8), PI], [Vector3(-4.6, 0, 145.8), PI], [Vector3(145.8, 0, 4.6), -PI / 2], [Vector3(-145.8, 0, -4.6), PI / 2], [Vector3(6.9, 0, 22.0), 0.0], [Vector3(-6.9, 0, 22.0), 0.0]]:
		var p := _add("guard", "Guard " + _name(folk.size()), folk.size() % 3 == 0, g[0], g[1]); _post(p, "watch")
	for s in [-1.0, 1.0]: var p := _add("royal", "Hall Guard", s > 0, Vector3(s * 6.6, 0, -134.2), 0.0); _post(p, "watch")
	var lady := _add("lady", "Lady Iselle, Castellan of Aldermere", true, Vector3(0, .64, -137.1), 0.0); _post(lady, "sit", "sit"); lady.rig.seat = .50; var stw := _add("folk", "Steward Alwin", false, Vector3(3.2, .64, -136.4), -.3); Outfit.hold(stw.rig, "book"); _post(stw, "read", "read")
	for k in 3: # pairs on the streets
		var a := _add("guard", "Guard " + _name(folk.size()), k == 1, Vector3(4 - k * 2, 0, 96 + k * 3)); a.beat = [[Vector3(0, 0, 134), Vector3(0, 0, 66), Vector3(64, 0, 0), Vector3(90, 0, 4)], [Vector3(0, 0, 66), Vector3(-64, 0, 0), Vector3(-63, 0, -63), Vector3(0, 0, -88)], [Vector3(0, 0, 32), Vector3(22, 0, 0), Vector3(0, 0, -22), Vector3(-64, 0, 0), Vector3(-90, 0, 0), Vector3(-90, 0, 40)]][k]; var b := _add("guard", "Guard " + _name(folk.size()), k == 2, a.position + Vector3(1.2, 0, 0)); b.friend = a
	for k in 4: var ang := PI / 2 * k + .5; var p := _add("guard", "Wall Guard " + _name(folk.size()), k % 2 == 0, CityParts.at(151.4, ang, 9.08), ang); p.beat = [ang - .5, ang + .5]; p.post = "wall"
	# people with names and habits
	if Game.has_profile() and Game.profile.story.get("tamsin", "") == "freed":
		var tm := _add("folk", "Tamsin, climber", true, d.guild.out + d.guild.b * Vector3(2.2, 0, -.7), d.guild.yaw); _post(tm, "watch", "fold")
	var f := _add("lamp", "Fenn, lamplighter", false, Vector3(5, 0, 95)); f.home = Vector3(12, 0, 113)
	var sa := _add("priest", "Sister Aveline", true, Vector3(-91.5, 0, 6.6), PI / 2); _post(sa, "pray", "pray")
	var co := _add("elder", "Old Corvin", false, Vector3(5, 0, 36)); co.speed = .85
	for k in (6 if q > 0 else 4): var c := Vector3(72, 0, 72) if k % 2 else Vector3(-74, 0, 76); var p := _add("child", ["Pim", "Wick", "Little Orla", "Bram", "Dot", "Finch"][k], k in [2, 4], c + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 0, true); p.home = c
	for k in 2: var p := _add("sweeper", _name(folk.size()) + ", sweeper", k == 0, Vector3(-6, 0, 92 + k * 6)); Outfit.hold(p.rig, "broom")
	for k in 3: var p := _add("porter", _name(folk.size()) + ", porter", k == 1, Vector3(50, 0, -90)); Outfit.hold(p.rig, "crate"); p.rig.load_.visible = false
	for k in ([12, 26, 34][q]):
		var fem: bool = k % 2 == 1; var p := _add("folk", "%s, %s" % [_name(folk.size()), JOBS[k % JOBS.size()]], fem, Vector3.ZERO); var h: Array = town.homes[randi() % town.homes.size()] if not town.homes.is_empty() else [Vector3(0, 0, 90), 0.0]; p.home = h[0]; p.home_yaw = h[1]
	for fp in Folk.here(int(Game.profile.highest) if Game.has_profile() else 0): # and the ones with something to say
		var p := _add(fp.role, fp.n, fp.f, Vector3(fp.day[0], 0, fp.day[1]), deg_to_rad(fp.day[2])); p.named = fp; p.home = p.position; var best := 1e9; for hm in town.homes: var dd: float = p.position.distance_squared_to(hm[0]); if dd < best: best = dd; p.home = hm[0]; p.home_yaw = hm[1]
	randomize()
## Standing room as near as possible to where somebody was meant to be.
func spot(p: Vector3, r := .45) -> Vector3:
	for i in 60: var q := p + CityParts.at(.35 * sqrt(i) * 1.1, i * 2.4); if map.clear(q, q + Vector3(0, .01, 0), r): return q
	return p
func _name(i: int) -> String: return NAMES_F[i / 2 % NAMES_F.size()] if i % 2 else NAMES_M[i / 2 % NAMES_M.size()]
## Everyone starts the day somewhere sensible, half of them already busy.
func _place(p: Person) -> void:
	if not p.named.is_empty():
		p.choose(); if p.mode == Person.M.WALK: p.global_position = p.path[-1]; p.pi = p.path.size(); p._arrive()
		return
	if p.post == "wall" or p.child: p.choose(); return
	if p.role in ["folk", "elder", "porter", "sweeper"]:
		var ids := map.star.get_point_ids(); var n: Vector3 = map.star.get_point_position(ids[randi() % ids.size()])
		if p.idx % 2 == 0: for k in 12: if absf(n.x) > 34 or n.z < 18: n = map.star.get_point_position(ids[randi() % ids.size()])   # the south side is where people are met
		p.global_position = n + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	p.choose()
	if p.role in ["folk", "elder"] and randf() < .55 and p.path.size() > 1 and p.act.kind != "home": p.global_position = p.path[-1]; p.pi = p.path.size(); p._arrive(); p.t *= randf()

## The clock has jumped: everybody is found where the new hour would have them.
func resettle() -> void:
	if not ready_: return
	for p in folk:
		if p.act.get("forever", false) or p.friend != null: continue
		if p.mode == Person.M.CHAT: p._end_chat()
		free_spot(p.act); p.act = {}; p.rig.posture = ""; if p.mode == Person.M.INSIDE: p.visible = true; p.collision_layer = 4; if p._use: p._use.enabled = true
		_place(p); if p.act.kind == "home" and p.mode == Person.M.WALK: p.global_position = p.path[-1]; p.pi = p.path.size(); p._arrive()
		p.reset_physics_interpolation()
	_keep_hours(true)
## Stallholders pack up for the night, and the pairs on patrol carry a lantern. Nobody vanishes while you are looking.
var _shift_t := 0.0; var _lanterns: Array[OmniLight3D] = []
func _keep_hours(now := false) -> void:
	var night: bool = town.hours.part() == "night"; var eye := town.player.global_position
	for p in folk:
		if p.role == "vendor" and p.visible == night and (now or p.global_position.distance_to(eye) > 48.0): p.visible = not night; p.collision_layer = 0 if night else 4; if p._use: p._use.enabled = not night
		if not p.beat.is_empty() and p.post == null and not p.has_node("Lantern"): var l := OmniLight3D.new(); l.name = "Lantern"; l.light_color = Color(1, .72, .38); l.omni_range = 7.0; l.position = Vector3(.35, 1.25, .5); l.distance_fade_enabled = true; l.distance_fade_begin = 45; l.distance_fade_length = 12; p.add_child(l); _lanterns.append(l)
	var k: float = town.hours.dark(); for l in _lanterns: l.visible = k > .3; l.light_energy = 1.7 * k

# ---------------------------------------------------------------- what there is to do
func _claim(key: String) -> bool:
	if taken.has(key): return false
	taken[key] = true; return true
func free_spot(a: Dictionary) -> void: if a.has("slot"): taken.erase(a.slot)
func errand(p: Person) -> Dictionary:
	if p.post == "wall": p._beat_i += 1; return {"kind": "wall", "at": p.beat[p._beat_i % 2], "time": randf_range(5, 11), "pose": "", "face": p.beat[p._beat_i % 2]}
	var hr := town.hours.h; var part := town.hours.part(); var foul: bool = town.hours.weather == "rain"
	if not p.named.is_empty():
		var q: Variant = p.named.day if part in ["day", "dawn"] or p.named.get("night", "") == "stay" else (p.named.eve if part == "evening" else null)
		if q is Array: return {"kind": "post", "at": spot(Vector3(q[0], 0, q[1])), "face": deg_to_rad(q[2]), "pose": q[3], "time": randf_range(30, 60)}
		if q is String: var s: Dictionary = town.doors.inn; for i in s.seats.size(): if _claim("in%d" % i): return {"kind": "sit", "shop": "inn", "at": s.seats[i][0], "rise": s.seats[i][0] + Basis(Vector3.UP, s.seats[i][1]) * Vector3(0, 0, -.55), "face": s.seats[i][1], "time": randf_range(40, 70), "slot": "in%d" % i, "pose": "sit"}
		return {"kind": "home", "at": p.home, "face": p.home_yaw + PI, "time": randf_range(20, 40)}
	if p.beat.is_empty() and p.role in ["folk", "elder", "porter", "sweeper"] or p.child: # most of the city keeps sensible hours, and nobody likes rain
		var bed := p.child and (hr < 6.8 or hr >= 19.6) or part == "night" and p.idx % 6 != 0 or part == "evening" and randf() < .25 or foul and randf() < .45
		if bed: return {"kind": "home", "at": p.home if not p.child else _around(p.home, 9.0), "face": p.home_yaw + PI, "time": randf_range(30, 70)}
	if not p.beat.is_empty(): p._beat_i += 1; return {"kind": "patrol", "at": p.beat[p._beat_i % p.beat.size()], "time": randf_range(3, 8)}
	if p.child: return {"kind": "play", "at": _around(p.home, 7.0), "time": randf_range(.2, 1.6), "pace": 1.9, "pose": ["wave", "", "hips", ""][randi() % 4]}
	match p.role:
		"lamp":
			if randf() < .8: var z: float = [70.0, 82.0, 98.0, 110.0, 125.0][randi() % 5]; var s := -1.0 if randi() % 2 else 1.0; return {"kind": "lamp", "at": Vector3(s * 6.3, 0, z), "face": PI / 2 * s, "time": randf_range(5, 9), "pose": "point"}
			var a := TAU * (randi() % 24) / 24; return {"kind": "gaze", "at": CityParts.at(29.0, a), "face": a + PI, "time": 9.0, "pose": "gaze"}
		"sweeper": var ids := ["mara", "potion", "bakery", "inn", "smith", "armor", "guild"]; var s: Dictionary = town.doors[ids[randi() % ids.size()]]; return {"kind": "sweep", "at": s.out + s.b * Vector3(randf_range(1.2, 4.0), 0, randf_range(-.6, .3)), "face": s.yaw + randf_range(-.5, .5), "time": randf_range(14, 26), "pose": "sweep"}
		"porter":
			var loaded: bool = p.rig.load_.visible
			if not loaded: return {"kind": "pick", "at": [Vector3(47, 0, -93), Vector3(86, 0, 9), Vector3(5.4, 0, 124.5)][randi() % 3], "time": 1.6}
			var s: Dictionary = town.doors[["mara", "inn", "smith", "bakery", "armor"][randi() % 5]]; return {"kind": "drop", "at": s.out + s.b * Vector3(1.4, 0, -.7), "face": s.yaw + PI, "time": 1.8}
	for tries in 8:
		var r := randf(); var old: bool = p.role == "elder"
		if r < .30 and not old:
			var id: String = ["mara", "potion", "bakery", "bakery", "smith", "armor", "guild", "mara"][randi() % 8]; var s: Dictionary = town.doors[id]; var k: int = randi() % s.spots.size(); var key := "%s%d" % [id, k]
			if _claim(key): return {"kind": "counter", "shop": id, "at": s.c + s.b * s.spots[k], "face": s.yaw + PI, "time": randf_range(8, 18), "pose": "talk", "slot": key}
		elif r < .48:
			var i := randi() % town.stalls.size(); var x := -1 if randi() % 2 else 1; var key := "st%d%d" % [i, x]
			if _claim(key): var s: Array = town.stalls[i]; return {"kind": "stall", "at": s[0] + Basis(Vector3.UP, s[1]) * Vector3(x * .75, 0, 1.75), "face": s[1] + PI, "time": randf_range(7, 15), "pose": ["talk", "hips", "point"][randi() % 3], "slot": key}
		elif r < .64 or old and r < .9:
			var i := randi() % town.benches.size(); var x := -1 if randi() % 2 else 1; var key := "be%d%d" % [i, x]
			if _claim(key): var s: Array = town.benches[i]; var b := Basis(Vector3.UP, s[1]); return {"kind": "sit", "at": s[0] + b * Vector3(x * .45, 0, .08), "rise": s[0] + b * Vector3(x * .45, 0, .80), "face": s[1], "time": randf_range(20, 45), "slot": key}
		elif r < .74 and not old:
			var s: Dictionary = town.doors.inn; var i: int = randi() % s.seats.size(); var key := "in%d" % i
			if _claim(key): var out: Vector3 = Basis(Vector3.UP, s.seats[i][1]) * Vector3(0, 0, -.55); return {"kind": "sit", "shop": "inn", "at": s.seats[i][0], "rise": s.seats[i][0] + out, "face": s.seats[i][1], "time": randf_range(25, 50), "slot": key, "pose": "sit"}
		elif r < .82:
			var k := randi() % 6; var key := "pr%d" % k
			if _claim(key): return {"kind": "pray", "at": Vector3(-90.0 + (k % 2) * 2.0, 0, -3.6 + int(k / 2.0) * 3.4), "face": -PI / 2, "time": randf_range(12, 24), "pose": "pray", "slot": key}
		elif r < .92: var a := TAU * randf(); return {"kind": "gaze", "at": CityParts.at(randf_range(25.5, 29.5), a) if absf(wrapf(a - 5.42, -PI, PI)) > .5 else Vector3(3, 0, 28), "face": a + PI, "time": randf_range(7, 14), "pose": "gaze"}
		else: var h: Array = town.homes[randi() % town.homes.size()] if randf() < .3 else [p.home, p.home_yaw]; return {"kind": "home", "at": h[0], "face": h[1] + PI, "time": randf_range(10, 24)}
	return {"kind": "gaze", "at": Vector3(4, 0, 28), "face": PI, "time": 8.0, "pose": "gaze"}
func _around(c: Vector3, r: float) -> Vector3:
	for i in 8: var p := c + CityParts.at(randf_range(1.5, r), randf() * TAU); if map.clear(p, p + Vector3(0, .01, 0), .5): return p
	return c

# ---------------------------------------------------------------- getting there
func _nearest(p: Vector3, keep := false) -> int:
	var k := Vector3i((p * 2).round()); if _near_cache.has(k): return _near_cache[k]
	var n := map.near(p); if keep: _near_cache[k] = n
	return n
func route(p: Person, a: Dictionary) -> Array:
	var o: Array = []; var from := p.global_position
	if a.kind == "wall":
		var now := atan2(from.x, from.z); var d := wrapf(a.at - now, -PI, PI); var n := maxi(1, int(absf(d) / .07)); for i in n: o.append(CityParts.at(151.3, now + d * (i + 1) / n, from.y))
		return o
	if a.kind == "play": return [a.at]
	var inside: String = p.get_meta("in", "")
	if inside != "":
		var s: Dictionary = town.doors[inside]
		if inside == a.get("shop", ""): return _within(s, from, a)
		o.append_array(_aisle(s, from)); o.append(s.door); o.append(s.out); from = s.out
	var goal: Vector3 = a.get("rise", a.at); if a.has("shop"): goal = town.doors[a.shop].out
	var i0 := _nearest(from, inside != ""); var i1 := _nearest(goal, true)
	if i0 >= 0 and i1 >= 0:
		var pts := map.star.get_point_path(i0, i1); var off: float = .75 + (p.idx % 5) * .32
		for i in pts.size():
			var q: Vector3 = pts[i]; var prev: Vector3 = pts[i - 1] if i > 0 else from; var next: Vector3 = pts[i + 1] if i + 1 < pts.size() else goal; var d := next - prev; d.y = 0
			if d.length() > .5: d = d.normalized(); var z := q + Vector3(-d.z, 0, d.x) * off; if map.clear(q, z, .36) and (o.is_empty() or map.clear(o[-1], z, .36)): q = z
			if i > 0 and i < pts.size() - 1 or pts.size() < 3 or i > 0: o.append(q)
	# no need to walk past the place and come back
	while o.size() > 1 and inside == "" and map.clear(o[-2], goal, .36) and o[-2].distance_to(goal) < o[-2].distance_to(o[-1]) + 6.0 and o[-1].distance_to(goal) > 2.0: o.pop_back()
	if a.has("shop"): var s: Dictionary = town.doors[a.shop]; o.append(s.out); o.append(s.door); var back := _aisle(s, goal if a.kind != "sit" else a.rise); back = _aisle(s, a.get("rise", a.at)); back.reverse(); o.append_array(back); o.append(a.get("rise", a.at)); p.set_meta("in", a.shop)
	else: o.append(goal); p.set_meta("in", "")
	return o
## Shop floors are small: one turning point beside the door is enough to miss the furniture.
func _aisle(s: Dictionary, p: Vector3) -> Array:
	var l: Vector3 = s.b.inverse() * (p - s.c); var lane: Vector3 = Vector3(clampf(l.x, -s.w / 2 + 1.0, s.w / 2 - 1.0), 0, s.d / 2 - 1.15)
	if map.clear(s.door, p, .30): return []
	for z in [s.d / 2 - 1.2, .0, -.6]: lane = Vector3(l.x, 0, z); var q: Vector3 = s.c + s.b * lane; if map.clear(s.door, q, .30) and map.clear(q, p, .30): return [q]
	for x in 9: for z in [2.6, 1.2, -.2, -1.4]: var q: Vector3 = s.c + s.b * Vector3(-s.w / 2 + 1.0 + x * (s.w - 2.0) / 8, 0, z); if map.clear(s.door, q, .30) and map.clear(q, p, .30): return [q]
	return []
func _within(s: Dictionary, from: Vector3, a: Dictionary) -> Array: var o := _aisle(s, from); o.append(s.door); var b := _aisle(s, a.get("rise", a.at)); b.reverse(); o.append_array(b); o.append(a.get("rise", a.at)); return o

# ---------------------------------------------------------------- the daily round
func _physics_process(dt: float) -> void:
	if not ready_ or town.player == null: return
	clock += dt; _greet_t -= dt; _shout_t -= dt; var pp := town.player.global_position; var tick := Engine.get_physics_frames()
	# a few people look around each tick, so nobody has to look at everybody at once
	var n := folk.size()
	for k in 12:
		_look = (_look + 1) % n; var a := folk[_look]; if a.mode != Person.M.WALK or a.global_position.distance_to(pp) > 70: a._nb = Vector3.ZERO; continue
		var push := Vector3.ZERO; var f := Vector3(sin(a._yaw), 0, cos(a._yaw)); var rt := Vector3(-f.z, 0, f.x)
		for b in folk:
			if b == a or b.mode == Person.M.INSIDE: continue
			var d := b.global_position - a.global_position; if absf(d.x) > 2.4 or absf(d.z) > 2.4 or absf(d.y) > 2: continue
			var L := maxf(d.length(), .05); if L > 2.3: continue
			if L < 2.0 and a.get_instance_id() < b.get_instance_id(): a.try_chat(b); if a.mode != Person.M.WALK: break
			var ah := f.dot(d / L); if ah > .2: push += rt * (2.3 - L) * (.55 if b.friend != a and a.friend != b else 0.0); if L < .75: a._slow = .3
			elif L < .7: push -= d / L * (.7 - L)
		a._nb = push.limit_length(.9)
	for i in n:
		var p := folk[i]; var d := p.global_position.distance_to(pp); var every := 1 if d < 26 else (2 if d < 55 else 6)
		if (tick + i) % every == 0:
			if p.friend: _escort(p, dt * every, d < 14.0)
			else: p.step(dt * every, d < 14.0)
	_lines(dt); _playing(dt)
func _escort(p: Person, dt: float, near: bool) -> void:
	var l := p.friend; var to := l.global_position + Basis(Vector3.UP, l._yaw) * Vector3(-1.15, 0, -.25) - p.global_position; to.y = 0; var L := to.length()
	if p.mode == Person.M.ALARM: p.step(dt, near); return
	p.act = {"kind": "patrol"}; p.purposes["patrol"] = 1; p.mode = Person.M.DO; p.t = 9.0; p.step(dt, near); if p.mode == Person.M.ALARM: return
	var v := minf(L * 1.6, 2.4) if L > .12 else 0.0; if L > 40: p.global_position = l.global_position + Vector3(1, 0, 1)
	p.global_position += to.normalized() * v * dt; p._v = lerpf(p._v, v, 1.0 - exp(-8.0 * dt)); p._yaw = lerp_angle(p._yaw, atan2(to.x, to.z) if L > .9 else l._yaw, 1.0 - exp(-5.0 * dt)); p.rig.rotation.y = p._yaw; p.rig.motion(Vector2(0, p._v / p.rig.scale.y))
## Animation follows the camera: close people move every frame, distant ones every few, far ones not at all.
func _process(dt: float) -> void:
	if town.player == null: return
	_shift_t -= dt; if _shift_t <= 0: _shift_t = 1.5; _keep_hours()
	var cp := town.cam.cam.global_position; var fw := -town.cam.cam.global_basis.z; var tick := Engine.get_process_frames(); var far := [55.0, 80.0, 110.0][int(Settings.v.quality)] as float
	for i in folk.size():
		var p := folk[i]; var d := p.global_position - cp; var L := d.length(); p.rig.visible = L < far; p._anim += dt; p.rig.detail(0 if L < 16 else (1 if L < 32 else 2))
		if L > far or p.mode == Person.M.INSIDE: p._anim = 0; continue
		var every := 1 if L < 14 else (2 if L < 28 else (4 if L < 50 else 8)); if fw.dot(d) < -2.0 and L > 5: every = maxi(every, 8)
		if (tick + i) % every == 0: p.rig.advance(minf(p._anim, .25)); p._anim = 0

# ---------------------------------------------------------------- what they say
func yard_far(p: Vector3) -> bool: return p.distance_to(Vector3(-26, 0, 22)) > 10.0 and p.distance_to(Vector3(-54, 0, -99)) > 13.0
func shout() -> bool:
	if _shout_t > 0: return false
	_shout_t = 2.6; return true
func may_greet() -> bool:
	if _greet_t > 0: return false
	_greet_t = 5.0; return true
const CLASS_LINE := {"Knight": ["A knight! Stand up straight, children.", "That shield has seen some use."], "Vanguard": ["Mind the lintel with that hammer.", "You could knock on the Tower itself with that."], "Reaver": ["Saints, the size of you.", "Whatever you are hunting, I pity it."], "Sentinel": ["Is that point sharp? No, do not show me.", "My sister carried a spear. Same walk."], "Ranger": ["Did not hear you coming.", "Good eyes, I will bet."], "Mage": ["Is that thing floating? It is floating.", "We do not get many of you. We do not get any of you."]}
func greeting(p: Person) -> String:
	var worn: Array = Game.profile.eq_titles.filter(func(t: String) -> bool: return Deeds.CALLED.has(t)) if Game.has_profile() else []
	if not worn.is_empty() and not p.child and randf() < .45: var ls: Array = Deeds.CALLED[worn[randi() % worn.size()]]; return ls[randi() % ls.size()]
	var c: String = Game.profile.cls; var won := int(Game.profile.highest) > 0; var fell := int(Game.profile.deaths) > 0
	if p.role in ["guard", "royal"]: return ["Climber.", "Move along safely.", "All quiet.", "Tower is open. It is always open."][randi() % 4]
	var sky := StreetTalk.key(town.hours.part(), town.hours.weather); if sky != "" and randf() < .5: var hs: Array = StreetTalk.HELLO[sky]; return hs[randi() % hs.size()]
	if p.child: return ["Are you going IN?", "Can I hold it? Just the handle.", "You are it!", "My brother says you will not come back."][randi() % 4]
	if p.role == "vendor": return ["Fresh this morning!", "Apples, two for one.", "Come and look, looking is free.", "Best in Aldermere. Ask anyone but him."][randi() % 4]
	var r := randf()
	if r < .45: return CLASS_LINE[c][randi() % 2]
	if won and r < .75: return ["That is the one who cleared the first floor!", "You came back. Good. Good for you.", "Floor 1! My cousin never saw Floor 1."][randi() % 3]
	if fell and r < .75: return ["Rough climb? You are standing. That counts.", "The Tower gives most of us back, they say.", "Eat something before you go in again."][randi() % 3]
	return ["Watch the step at the bridge.", "Good climbing.", "Mind how you go.", "Morning." if town.hours.h < 12.0 else "Good day.", "Fine weather for it." if town.hours.weather == "clear" and town.hours.dark() < .3 else "Go well."][randi() % 5]
const TALK := {
	"Fenn, lamplighter": ["A hundred floors, they say. I have only ever counted lamps.", "You can see the rings turn at dusk. My mother said they speed up when somebody is close."],
	"Sister Aveline": ["One wish to the one who reaches the top. The Tower has never once said it was free.", "People come for gold. The ones who climb far always came for a person."],
	"Old Corvin": ["I reached the fourth floor. Forty years ago. I tell people it was the knee.", "The arrows always fly in the same order. It wants you to learn. I think that is the worst thing about it."],
	"Pim": ["Are you going in? Can I have your room if you do not come back?", "There is a wall in there that sinks if you ask it nicely three times. My brother told me. He was a liar, though."],
	"Lady Iselle, Castellan of Aldermere": ["You are welcome in this hall, climber. My family has kept the wall for nine generations. None of us has ever kept the Tower.", "If you reach the top, be careful how you word it. My grandfather's friend wished for quiet.", "The gates open for traders and close for everyone else. You came here to climb, so climb."],
	"Steward Alwin": ["Four hundred and six climbers this year. I have the figure for how many came back, if you would like it. You would not like it."]}
const SMALL := ["The market is out along the east avenue. Go early for bread, late for bargains.", "You can walk the top of the wall. The stairs are at the end of the slanting avenues.", "Odile's potions taste of pond. They work, though.", "Brannoch will tell you a blade is ruined and then fix it in a minute.", "The Last Lantern does a stew that holds you up for a whole climb.", "The castle doors are open in the daytime. Wipe your feet.", "My father saw the third ring stop once. Just for a breath. Then it went on.", "They say the Warden on the first floor used to be a gardener."]
const GUARD := ["South gate, east gate, west gate. All shut to climbers until the Tower is done with you.", "If you want to swing at something, there is a yard on the plaza for it.", "I took the wall over the Tower. The wall stays where you left it.", "Stairs to the walk are at the ends of the slanting avenues. Mind the edge."]
func reply(p: Person, i: int) -> String:
	if p.who.begins_with("Tamsin"):
		if not Game.profile.story.has("knot"): Game.profile.story["knot"] = 1; Game.add_item(Game.profile, "tamsin_knot"); Game.save(); Game.notice.emit("Tamsin's Knot", "gold"); return "I said I would think of something better than thank you. I could not. So here: my brother tied this for me. It holds once. Then it needs a day."
		return ["His name was scratched off the wall. I found the place. You can still feel the T.", "I am going back up. Not today. Today I am having soup, sitting down.", "If you meet a goblin in a coat that is too big for it, that was a person's coat. I would like you to know that."][i % 3]
	if TALK.has(p.who) and (Jobs.remember(p.who).is_empty() or i % 2 == 1): return TALK[p.who][i % TALK[p.who].size()]
	var sky := Folk.sky(p.who, town.hours if "hours" in town else null); if not sky.is_empty() and i % 3 == 0: return sky[0]
	var past := Jobs.remember(p.who)
	if not past.is_empty() and i % 2 == 0: return past[(i / 2) % past.size()]
	var ls := Folk.lines(p.who, int(Game.profile.highest)); if not ls.is_empty(): return ls[(i / 2 if not past.is_empty() else i) % ls.size()]
	if p.role in ["guard", "royal"]: return GUARD[(p.idx + i) % GUARD.size()]
	if p.child: return ["We are playing Warden. You can be the Warden.", "I am going to climb it when I am nine.", "Dot says there is a star in there. In a room. An actual star."][(p.idx + i) % 3]
	return SMALL[(p.idx * 3 + i) % SMALL.size()]
const CHATS := [
	["Did you hear? Another one went in this morning.", "And came out?", "Not yet."], ["The price of candles!", "Do not start.", "I am only saying."], ["Your roof still leaking?", "Only when it rains.", "That will do it."],
	["I dreamt about the top again.", "What was there?", "A door. Just another door."], ["Pell burned the first batch.", "He burns the first batch every day.", "I like the burnt ones."], ["My girl wants to climb.", "What did you say?", "I said after supper."],
	["The rings look faster to you?", "They always look faster to you.", "One day I will be right."], ["Guard at the east gate smiled at me.", "He was squinting.", "Let me have this."], ["What would you wish for?", "A longer lunch.", "Be serious.", "I was."],
	["They say the hobgoblins polish their boots every dawn.", "More than you do.", "I polish them. In spirit."], ["There are ogres in there. Red ones.", "What do they eat?", "I hid my supper under the bed."], ["A troll does nothing but carry a hammer and sigh.", "So does my husband.", "Is he grey, too?"],
	["My cousin met an orc. Very proud, he said.", "Your cousin has never left the bakery.", "He met it in the queue."]]
func converse(a: Person, b: Person) -> void:
	if a.role == "elder" and b.role == "elder" and a.female != b.female and randf() < .8: _talk.append([a, b, StreetTalk.COUPLE[randi() % StreetTalk.COUPLE.size()], 0, .6]); return
	var sky := StreetTalk.key(town.hours.part(), town.hours.weather); var from: Array = StreetTalk.CHATS[sky] if StreetTalk.CHATS.has(sky) and randf() < .6 else CHATS
	_talk.append([a, b, from[randi() % from.size()], 0, .6])
## Children do not stop to talk: they argue while they run. Guards at night do not stop either, since they are not going anywhere. Only when you are near enough to hear it.
var _game := []; var _game_t := 6.0
func _playing(dt: float) -> void:
	_game_t -= dt; if _game_t > 0: return
	if _game.is_empty():
		_game_t = 2.0; var near := folk.filter(func(p: Person) -> bool: return p.child and p.visible and p.mode in [Person.M.WALK, Person.M.DO] and p.act.get("kind", "") == "play" and p.global_position.distance_to(town.player.global_position) < 16.0)
		for a: Person in near: for b: Person in near: if a != b and _game.is_empty() and a.global_position.distance_to(b.global_position) < 9.0 and randf() < .6: _game = [a, b, StreetTalk.PLAY[randi() % StreetTalk.PLAY.size()], 0]
		if _game.is_empty() and town.hours.part() == "night":
			near = folk.filter(func(p: Person) -> bool: return p.role == "guard" and p.visible and p.mode == Person.M.DO and p.global_position.distance_to(town.player.global_position) < 16.0)
			for a: Person in near: for b: Person in near: if a != b and _game.is_empty() and a.global_position.distance_to(b.global_position) < 10.0 and randf() < .6: _game = [a, b, StreetTalk.WATCH[randi() % StreetTalk.WATCH.size()], 0]
		if _game.is_empty(): return
	var ls: Array = _game[2]; var s: Person = _game[_game[3] % 2]
	if _game[3] >= ls.size() or not is_instance_valid(s) or not s.visible or s.busy(): _game = []; _game_t = randf_range(12.0, 26.0); return
	s.say(ls[_game[3]]); _game[3] += 1; _game_t = 2.2 + String(ls[_game[3] - 1]).length() * .03
func _lines(dt: float) -> void:
	for c in _talk.duplicate():
		c[4] -= dt; if c[4] > 0: continue
		var a: Person = c[0]; var b: Person = c[1]; if c[3] >= c[2].size() or a.mode != Person.M.CHAT or a.partner != b: _talk.erase(c); continue
		var s: Person = a if c[3] % 2 == 0 else b; var o: Person = b if s == a else a; s.say(c[2][c[3]]); s.rig.posture = "talk"; if o.rig.posture == "talk": o.rig.posture = ["", "hips", "fold"][randi() % 3]
		c[3] += 1; c[4] = 2.8 + String(c[2][c[3] - 1]).length() * .03

## One complaint per outburst, however many guards are standing there.
var _warn_t := -99.0
func warn() -> bool:
	if clock - _warn_t < 12.0: return false
	_warn_t = clock; return true
