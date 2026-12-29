class_name Golden
extends Dummy
## The Golden Goblin. It carries no weapon and wants nothing from you except to be looked at. Catch it three times in three rooms.
## It is not an enemy: it never counts as a fight, never blocks a door, and a climb is complete without it.
const STAGES := [{"room": 1, "after": "hall_done", "box": [-9.0, -36.5, 9.0, -13.5], "gold": 15}, {"room": 3, "after": "", "box": [-5.2, -65.0, 5.2, -59.0], "gold": 25}, {"room": 4, "after": "gauntlet", "box": [-10.0, -98.5, 6.0, -73.0], "gold": 60}]
const STAY := 38.0                   ## how long it plays before it is bored
var w: Floor1; var stage := 0; var rig: Rig; var _pts: Array = []; var _path: PackedVector3Array = []; var _pi := 0; var _v := 0.0; var _yaw := 0.0; var _left := STAY; var _wind := 5.0; var _trip := 0.0; var _seen := false; var _gone := false; var _giggle := 0.0; var _think := 0.0; var _spark := 0.0; var _slips := 2; var _dash := 0.0; var _mid := Vector3.ZERO
## Half of all climbs have one. The climb's own seed decides, so leaving and coming back changes nothing.
static func here(seed_: int) -> bool: return posmod(int(seed_ / 3.0), 4) in [0, 2]
static func stage_for(room: int, flags: Dictionary) -> int:
	if flags.get("gold_lost", false): return -1
	for i in STAGES.size():
		if flags.get("gold%d" % i, false): continue
		return i if STAGES[i].room == room and (STAGES[i].after == "" or flags.get(STAGES[i].after, false)) else -1
	return -1
static func make(world: Floor1, i: int) -> Golden:
	var g := Golden.new(); g.w = world; g.stage = i; g.radius = .42; g.height = 1.3; world.add_child(g); return g
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; rig = Looks.make("golden"); add_child(rig); rig.set_process(false); var l := OmniLight3D.new(); l.light_color = Color(1, .80, .30); l.light_energy = .9; l.omni_range = 4.0; l.position.y = 1.0; add_child(l)
	var b: Array = STAGES[stage].box
	for x in 5: for z in 5: var p := Vector3(lerpf(b[0], b[2], x / 4.0), 0, lerpf(b[1], b[3], z / 4.0)); var q := w.nav_point(p); if q.distance_to(p) < 1.2 and absf(q.y) < .6: _pts.append(q)
	if _pts.is_empty(): queue_free(); return
	_mid = Vector3((b[0] + b[2]) / 2, 0, (b[1] + b[3]) / 2); _slips = [1, 3, 2][stage]
	global_position = _far(w.player.global_position); _yaw = PI; w._dummies.append(self); _laugh()
func _exit_tree() -> void: if is_instance_valid(w): w._dummies.erase(self)
func mid() -> Vector3: return global_position + Vector3(0, .7, 0)
func _laugh() -> void: _giggle = randf_range(2.2, 4.0); Sfx.at("gob_attack", mid(), -3, 1.9)
## Somewhere to run to: far from you, and not past you to get there.
func _far(from: Vector3) -> Vector3:
	var best: Vector3 = _pts[0]; var bs := -1e9
	for q: Vector3 in _pts:
		var s := q.distance_to(from) * .35 + randf() * 1.5 - 2.5 * maxf(0.0, maxf(absf(q.x - _mid.x) / (float(STAGES[stage].box[2]) - _mid.x), absf(q.z - _mid.z) / (float(STAGES[stage].box[3]) - _mid.z)) - .6) / .4   # a corner is a dead end
		if _seen:
			var tight := 99.0; var L := global_position.distance_to(q)
			for k in range(1, 7): var along := L * k / 6.0; tight = minf(tight, global_position.lerp(q, k / 6.0).distance_to(from.move_toward(global_position, minf(along, 3.0))))   # you will not be standing still
			s += minf(tight, 5.0) * 3.0; s -= 4.0 if L < 3.0 else 0.0
		if s > bs: bs = s; best = q
	return best
func _run(to: Vector3) -> void: _path = NavigationServer3D.map_get_path(w.nav_map, global_position, to, true); _pi = 1
func _process(dt: float) -> void:
	if _gone or w.player == null: return
	var pp := w.player.global_position; var d := global_position.distance_to(pp); _giggle -= dt; _think -= dt; _spark -= dt; _trip = maxf(0, _trip - dt)
	if _spark <= 0: _spark = .5; w.fx(mid() + Vector3(0, -.3, 0), "gold")
	if not _seen and d < 11.0 and w.los(w.player.chest(), mid()): _seen = true; _laugh(); w.player.event.emit("good", "It wants to be chased")
	if w.room_i > STAGES[stage].room: _leave(false); return
	if w.room_i != STAGES[stage].room or w.in_combat(): return
	if _seen: _left -= dt
	if _left <= 0: _leave(true); return
	var want := 0.0
	if _trip > 0: rig.posture = "pray" if _trip > .35 else ""
	elif _seen:
		rig.posture = ""; _dash = maxf(0, _dash - dt)
		if d < 3.6 and _slips > 0 and _dash <= 0: # under your arm and away
			_slips -= 1; _dash = .62; _think = .62; _wind = maxf(_wind, 1.4); Sfx.at("dodge", mid(), 0, 1.5); w.fx(mid(), "dust"); _run(_far(pp))
		if d < 12.0 and (_think <= 0 or _pi >= _path.size()): _think = .45; _run(_far(pp))
		if _pi < _path.size(): want = (6.8 if stage == 1 else 6.3) if d < 6.0 else (5.6 if d < 12.0 else 3.2)
		if _dash > 0: want = 10.5
		if _pi >= _path.size(): rig.posture = "wave"; _yaw = lerp_angle(_yaw, atan2(pp.x - global_position.x, pp.z - global_position.z), 1.0 - exp(-8.0 * dt))
		_wind -= dt * (1.0 if want > 4 else .3); if _wind <= 0: _wind = randf_range(4.0, 6.5); _trip = 1.25; Sfx.at("gob_hurt", mid(), -4, 1.7)   # short legs, heavy sack
		if _giggle <= 0 and d < 18: _laugh()
	else: rig.posture = "wave"; _yaw = lerp_angle(_yaw, atan2(pp.x - global_position.x, pp.z - global_position.z), dt * 3.0)
	_v = move_toward(_v, want, dt * (60.0 if _dash > 0 else 22.0))
	if want > 0 and _pi < _path.size():
		var to: Vector3 = _path[_pi] - global_position; to.y = 0
		if to.length() < .25: _pi += 1
		else: global_position += to.normalized() * minf(_v * dt, to.length()); global_position.y = lerpf(global_position.y, _path[_pi].y, minf(1.0, dt * 8.0)); _yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-12.0 * dt))
	rig.rotation.y = _yaw; rig.motion(Vector2(0, _v / rig.scale.y)); rig.advance(dt)
func struck(_a: Dictionary, pt: Vector3) -> void:
	if _gone or _dash > 0: return
	var s: Dictionary = STAGES[stage]; Game.set_flag("gold%d" % stage); w.fx(pt, "gold"); w.fx(mid(), "gold"); Sfx.at("coin", mid(), 3); Sfx.at("gob_hurt", mid(), 0, 1.6); Game.gain_gold(s.gold)
	if stage < STAGES.size() - 1: w.player.event.emit("good", "%d gold. It is already in the next room" % s.gold); _leave(false); return
	var it := Game.gain_item(["ring_keen", "ring_hale", "charm_wit", "charm_swift"][w.rng.randi() % 4], mini(1 + Data.DIFF[w.mode].rarity, 3)); Game.feat("golden"); Sfx.ui("title"); w.line.emit("", "It sits down, out of breath, and holds out the whole sack. It seems very pleased with you."); Game.notice.emit("%d gold and %s" % [s.gold, Game.item_name(it)], "gold"); _leave(false)
func _leave(bored: bool) -> void:
	_gone = true; dead = true; w._dummies.erase(self); if bored: Game.set_flag("gold_lost"); w.line.emit("", "The golden goblin yawns, climbs into its own sack, and is gone.")
	w.fx(mid(), "gold"); Sfx.at("cloth", mid(), 0, 1.3); var t := create_tween(); t.tween_property(rig, "scale", rig.scale * Vector3(.05, .05, .05), .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_callback(queue_free)
