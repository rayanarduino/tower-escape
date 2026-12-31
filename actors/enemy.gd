class_name Enemy
extends CharacterBody3D
## Observe, evaluate, choose, commit, recover. Knows only what it has seen or heard.

signal killed(e: Enemy)

enum A { IDLE, SUSPICIOUS, INVESTIGATE, COMBAT, ATTACK, STUN, SEARCH, RETURN, DEAD, SCRIPT, BEG, FLEE }

var world: World
var def := {}
var id := "weak"
var boss := false
var display := ""
var hp := 30.0
var max_hp := 30.0
var height := 1.5
var radius := .38
var dead := false
var rig: Rig
var ai: A = A.IDLE
var facing := 0.0
var home := Vector3.ZERO
var home_yaw := 0.0
var patrol: Array[Vector3] = []
var fire_points: Array = []
var leash := 40.0
var encounter := ""
var passive_until_seen := false

var _pi := 0
var _wait := 0.0
var _aware := 0.0
var _see := false
var last_seen := Vector3.ZERO
var _seen_t := -99.0
var _sense := 0.0
var _react := 0.0
var _path: PackedVector3Array = []
var _path_i := 0
var _path_t := 0.0
var _goal := Vector3.ZERO
var _atk := {}
var _atk_id := ""
var _t := 0.0
var _hit := false
var _ghost := false
var _prior := false
var _stun := 0.0
var _slow := 0.0
var _slow_amt := 0.0
var _cool := 0.0
var _recent: Array[String] = []
var _teach_i := 0
var _guard := false
var _guard_t := 0.0
var _circle := 1.0
var _circle_t := 0.0
var _token := false
var _heal_cd := 0.0
var _phase2 := false
var _fire := Vector3.INF
var _fire_t := 0.0
var _speed := 0.0
var _icon: Sprite3D
var _bar: Node3D
var _burn := 0.0
var _search_n := 0
var _step := 0.0
var _vel_seen := Vector3.ZERO
var debug := ""
var stagger_seed := 0.0
var immortal := false
var deaf := false                   ## behind a door: hears nothing until you come through it
var calm := false                   ## wants no part of it: sees nobody, answers nobody, cannot be hurt
var asleep := false                 ## wakes for noise or a blow, not for a careful shadow
var elite := false
var stolen := 0                     ## gold a Cutpurse is running with
var sheltered := 0.0                ## share of every blow a standing standard takes for it
var _roused := 0.0                  ## how long a horn's courage lasts
var _feint := 0.0                   ## moment a false start is dropped, 0 for an honest swing
var _beg_t := 0.0
var _spared := false
var _horn_done := false
var _every := {}                    ## earliest time each rationed move may come again
var _was_stance := false
var _stance_end := -9.0

func setup(w: World, eid: String, pos: Vector3, yaw := 0.0) -> Enemy:
	world = w; id = eid; def = Data.enemy(eid); boss = def.get("boss", false); elite = def.get("elite", false); display = def.name
	hp = def.hp; max_hp = def.hp; height = def.h; radius = def.r
	if not boss and People.RANGE.has(eid) and eid not in ["duelist", "golden"]: var c: Array = People.CREATURES[People.creature(eid, Game.trial_floor())]; display = c[2]; height = maxf(height, minf(c[3] * 1.74, 2.30))      # the name and the size of what really stands there
	position = pos; home = pos; facing = yaw; home_yaw = yaw; last_seen = pos
	return self

func _ready() -> void:
	collision_layer = 4; collision_mask = 17 | 2 | 4 | 64; floor_snap_length = .4; floor_max_angle = deg_to_rad(50)
	var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = radius * .9; c.height = height; s.shape = c; s.position.y = height / 2; add_child(s)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	rig = Looks.make(def.look, Game.trial_floor()); add_child(rig); rotation.y = facing
	_icon = Sprite3D.new(); _icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _icon.no_depth_test = true; _icon.fixed_size = true; _icon.pixel_size = .00052; _icon.shaded = false; _icon.position.y = height + .42; _icon.visible = false; add_child(_icon)
	if not boss: _bar = _make_bar(); add_child(_bar)
	stagger_seed = randf() * .1; _sense = stagger_seed
	_circle = 1.0 if randf() < .5 else -1.0

func _make_bar() -> Node3D:
	var n := Node3D.new(); n.position.y = height + .22; n.visible = false
	for i in 2:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.72, .06) if i == 0 else Vector2(.70, .042); m.mesh = q; m.name = "b%d" % i
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.billboard_keep_scale = true; mt.no_depth_test = true; mt.render_priority = i; mt.albedo_color = Color(.03, .03, .03) if i == 0 else Color(.70, .13, .10); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
	return n

func eye() -> Vector3: return global_position + Vector3(0, height * .88, 0)
func mid() -> Vector3: return global_position + Vector3(0, height * .55, 0)
func fwd() -> Vector3: return Vector3(sin(facing), 0, cos(facing))
func aware() -> bool: return ai in [A.COMBAT, A.ATTACK, A.STUN, A.SEARCH]
func engaged() -> bool: return ai in [A.COMBAT, A.ATTACK, A.STUN]

# ---------------------------------------------------------------- senses
func _perceive(dt: float) -> void:
	var p := world.player
	if p == null or p.dead or calm: _see = false; return
	if asleep:
		_see = false; _aware = maxf(0, _aware - dt * .04); if rig.posture != "doze": rig.posture = "doze"
		if global_position.distance_to(p.global_position) < 1.1 and p.velocity.length() > 2.6: _stir(1.0)
		return
	var d := p.global_position - global_position; var L := d.length()
	var ang := absf(rad_to_deg(Vector2(fwd().x, fwd().z).angle_to(Vector2(d.x, d.z))))
	var rng := 24.0 if engaged() else (17.0 if ai != A.IDLE else 13.0)
	rng *= world.exposure(p.global_position)
	var cone := 200.0 if engaged() else 125.0
	_see = false
	if L < rng and (ang < cone * .5 or L < 1.3 and ai != A.IDLE): _see = world.los(eye(), p.chest()) or world.los(eye(), p.global_position + Vector3(0, .4, 0))
	if _see:
		_vel_seen = p.velocity; last_seen = p.global_position; _seen_t = world.now
		if not engaged():
			_aware += dt * lerpf(3.4, .75, clampf(L / 13.0, 0, 1)) * (1.5 if p.sprinting else 1.0)
			if _aware >= 1.0: world.spotted += 1; alert()
			elif _aware > .3 and ai in [A.IDLE, A.RETURN]: _mode(A.SUSPICIOUS)
	elif not engaged(): _aware = maxf(0, _aware - dt * .25)

func hear(pos: Vector3, kind: String) -> void:
	if dead or calm or deaf or engaged() or ai in [A.SCRIPT, A.BEG, A.FLEE]: return
	if asleep and kind == "step" and world.player and Vector2(world.player.velocity.x, world.player.velocity.z).length() < 2.8: _aware = minf(.9, _aware + .09); return   # a walker is nearly nobody
	if asleep: last_seen = pos; _stir(.5 if global_position.distance_to(pos) > 4.5 else .75); return
	last_seen = pos
	if global_position.distance_to(pos) < 4.0:
		_aware += .4
		if _aware >= 1.0: alert(); return
	else: _aware = minf(.85, _aware + .3)
	_mode(A.INVESTIGATE); _goal = world.nav_point(pos); _path_t = 0; _wait = .35

## A sleeper takes two careless noises, or one very close one, to wake.
func _stir(n: float) -> void:
	_aware += n
	if _aware >= .94: _wake()
	else: _flash_icon("alert", .4); Sfx.at("gob_hurt", eye(), -14, .7)
func _wake() -> void:
	if not asleep: return
	asleep = false; rig.posture = ""; _aware = 1.0; world.woken += 1; alert()

func alert(silent := false) -> void:
	deaf = false
	if asleep: asleep = false; rig.posture = ""; world.woken += 1
	if dead or engaged() or ai in [A.SCRIPT, A.BEG, A.FLEE]: return
	_aware = 1.0; _mode(A.COMBAT); _react = Data.DIFF[world.mode].react * def.get("react", 1.0); _cool = _react + randf() * .3
	if world.player: last_seen = world.player.global_position if _see else last_seen
	_seen_t = world.now; if not silent: MonsterWords.call_out(self, "see", .55)
	if not silent:
		Sfx.at("gob_alert", eye(), -2, .8 if boss else 1.0); _flash_icon("alert", .7)
		for e in world.enemies:
			if e != self and not e.dead and not e.engaged() and e.global_position.distance_to(global_position) < 11 and (e.encounter == encounter or world.los(eye(), e.eye())): e.call_deferred("called", last_seen)

func called(pos: Vector3) -> void:
	if dead or calm or deaf or engaged() or asleep or ai in [A.SCRIPT, A.BEG, A.FLEE]: return
	last_seen = pos; get_tree().create_timer(.25 + randf() * .4, false).timeout.connect(func() -> void: if not dead: alert(true))

func _mode(s: A) -> void:
	if ai == s: return
	if s != A.ATTACK: world.release(self)
	ai = s; _wait = 0; _path = []; _guard = false
	if s == A.SEARCH: _search_n = 3; _goal = last_seen

# ---------------------------------------------------------------- tick
func _physics_process(dt: float) -> void:
	if world == null: return
	if dead: velocity.x = move_toward(velocity.x, 0, dt * 12); velocity.z = move_toward(velocity.z, 0, dt * 12); velocity.y -= 18 * dt; move_and_slide(); return
	_sense -= dt
	if _sense <= 0: _sense = .1; _perceive(.1); if rig.has_meta("far"): rig.detail(2 if global_position.distance_squared_to(world.player.global_position) > 676.0 else 0)
	_cool = maxf(0, _cool - dt); _heal_cd = maxf(0, _heal_cd - dt); _guard_t = maxf(0, _guard_t - dt); _t += dt
	if _slow > 0: _slow -= dt
	if _roused > 0: _roused -= dt; if fmod(_roused, .5) < dt: world.fx(global_position + Vector3(0, height + .1, 0), "ember")
	if _burn > 0: _tick_burn(dt)
	if dead: return
	var mv := Vector3.ZERO; var look := Vector3.ZERO; var p := world.player
	_speed = def.walk
	match ai:
		A.BEG: look = p.global_position - global_position; _tick_beg(dt)
		A.FLEE: mv = _tick_flee(dt)
		A.IDLE:
			if asleep: look = Vector3(sin(home_yaw), 0, cos(home_yaw))
			elif patrol.size() > 0:
				if _wait > 0: _wait -= dt
				else:
					mv = _nav(patrol[_pi], dt)
					if global_position.distance_to(patrol[_pi]) < .7: _pi = (_pi + 1) % patrol.size(); _wait = 1.6 + randf()
			else: look = Vector3(sin(home_yaw), 0, cos(home_yaw))
		A.SUSPICIOUS:
			look = last_seen - global_position; _wait += dt
			if _wait > 1.4: _mode(A.INVESTIGATE); _goal = last_seen
		A.INVESTIGATE:
			if _wait > 0: _wait -= dt; look = last_seen - global_position
			else:
				_speed = def.walk * 1.25; mv = _nav(_goal, dt)
				if global_position.distance_to(_goal) < 1.1 or _stuck > 1.5: _mode(A.SEARCH)
		A.SEARCH:
			if _wait > 0: _wait -= dt; look = fwd().rotated(Vector3.UP, sin(world.now * 1.7 + stagger_seed * 50) * .9 * dt * 3)
			else:
				_speed = def.walk * 1.4; mv = _nav(_goal, dt)
				if global_position.distance_to(_goal) < 1.0 or _stuck > 1.2:
					_search_n -= 1; _wait = 1.1
					if _search_n <= 0: _aware = .2; _mode(A.RETURN)
					else: _goal = world.nav_point(last_seen + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
		A.RETURN:
			mv = _nav(home, dt)
			if global_position.distance_to(home) < .8 or _stuck > 4: _mode(A.IDLE); _pi = 0
		A.STUN:
			_stun -= dt
			if _stun <= 0: rig.stop(); _icon.visible = false; _mode(A.COMBAT); _cool = .25
		A.ATTACK: mv = _tick_attack(dt); look = Vector3.ZERO
		A.COMBAT:
			var r := _combat(dt); mv = r[0]; look = r[1]
	if ai != A.ATTACK:
		if look == Vector3.ZERO and mv.length() > .1: look = mv
		if look.length() > .05: _turn(atan2(look.x, look.z), deg_to_rad(def.get("turn", 420.0)) * dt)
	var sl := 1.0 - (_slow_amt if _slow > 0 else 0.0)
	var h := Vector2(velocity.x, velocity.z).move_toward(Vector2(mv.x, mv.z) * sl, (60.0 if ai == A.ATTACK else 22.0) * dt)
	velocity.x = h.x; velocity.z = h.y; velocity.y = -1.0 if is_on_floor() else velocity.y - 18 * dt
	var want := velocity
	move_and_slide()
	Stepper.step(self, want, dt)
	rotation.y = facing
	var lv := Vector3(velocity.x, 0, velocity.z).rotated(Vector3.UP, -facing) / rig.scale.x
	rig.motion(Vector2(lv.x, lv.z)); rig.speed_scale = sl
	_step += h.length() * dt
	if _step > 1.5: _step = 0; Sfx.at("step", global_position, -9 + (5 if boss else 0), .8 if boss else 1.1)
	if _bar and _bar.visible and world.now - _bar_t > 5 and not engaged(): _bar.visible = false

func _turn(y: float, maxd: float) -> void:
	facing = wrapf(facing + clampf(wrapf(y - facing, -PI, PI), -maxd, maxd), -PI, PI)

var _stuck := 0.0
var _last_p := Vector3.ZERO
func _nav(to: Vector3, dt: float) -> Vector3:
	_path_t -= dt
	if _path_t <= 0 or _path.is_empty():
		_path = world.path(global_position, to); _path_i = 1; _path_t = .35 + stagger_seed
	if global_position.distance_to(_last_p) < _speed * dt * .25: _stuck += dt
	else: _stuck = maxf(0, _stuck - dt * 2)
	_last_p = global_position
	while _path_i < _path.size() and Vector2(_path[_path_i].x - global_position.x, _path[_path_i].z - global_position.z).length() < .35: _path_i += 1
	_wedge = _wedge + dt if _stuck > 0 and _round_t <= 0 else maxf(0, _wedge - dt * .5)
	if _round_t > 0: _round_t -= dt; _path_t = 0; return _round * _speed
	if _path_i >= _path.size(): return _step_out(to)
	if _wedge > .7: # pushing against something the route thinks is passable: back off and come at it from the side
		_wedge = 0; _tries += 1; var b := _path[_path_i] - global_position; b.y = 0; var w := _way_round(b.normalized(), [1.3, -1.3, 2.0, -2.0, 2.8] if _tries % 2 else [-1.3, 1.3, -2.0, 2.0, 2.8]); if w != Vector3.ZERO:
			_round_t = .6; global_position += Vector3(0, .06, 0) + w.normalized() * .12 # feet pinned between the floor and the edge of a slope cannot slide in any direction: pick them up. The way there was just tested, from this height
			return w
	var d := _path[_path_i] - global_position; d.y = 0
	return (d.normalized() * _speed + _separate()).limit_length(_speed)

## The clearest way towards a goal that no route leads to: a prop has cut this corner off the map, but a body can still walk out of it. Against a wall, stand still as before.
func _step_out(to: Vector3) -> Vector3:
	var d := to - global_position; if absf(d.y) > .8: return Vector3.ZERO
	d.y = 0; if d.length() < 1.5: return Vector3.ZERO
	return _way_round(d.normalized(), [0.0, .5, -.5, 1.0, -1.0, 1.5, -1.5])
## Picks the first of these turns with half a stride of free ground, and keeps to it for a moment, so that nobody dithers on the spot.
func _way_round(d: Vector3, turns: Array) -> Vector3:
	for a: float in turns:
		var v := d.rotated(Vector3.UP, a); if not test_move(global_transform.translated(Vector3(0, .06, 0)), v * .5): _round = v; _round_t = .45; return v * _speed
	return Vector3.ZERO
var _round := Vector3.ZERO; var _round_t := 0.0; var _wedge := 0.0; var _tries := 0

func _separate() -> Vector3:
	var s := Vector3.ZERO
	for e in world.enemies:
		if e == self or e.dead: continue
		var d := global_position - e.global_position; d.y = 0; var L := d.length()
		if L < 1.5 and L > .01: s += d / L * (1.5 - L) * 2.2
	return s

# ---------------------------------------------------------------- combat decisions
func _combat(dt: float) -> Array:
	var p := world.player
	if p == null or p.dead: _mode(A.RETURN); return [Vector3.ZERO, Vector3.ZERO]
	if world.now - _seen_t > 2.2: _mode(A.SEARCH); return [Vector3.ZERO, Vector3.ZERO]
	var tgt := last_seen; var d := tgt - global_position; d.y = 0; var L := d.length()
	if _react > 0: _react -= dt; return [Vector3.ZERO, d]
	_phase_check()
	_speed = def.run * (1.1 if _phase2 else 1.0) * (1.12 if _roused > 0 else 1.0)
	if _give_up(): return [Vector3.ZERO, d]
	# from Hard upward, nobody waits politely while you drink
	if p.state == Player.S.HEAL and L < 6.5 and world.mode in ["Hard", "Nightmare", "Hell"]: _cool = minf(_cool, .05)
	if def.get("ranged", false): return _ranged(dt, d, L)
	var want: float = def.range + radius
	var may := world.may_attack(self)
	_circle_t -= dt
	if _circle_t <= 0: _circle_t = randf_range(1.2, 2.6); _circle = -_circle if randf() < .5 else _circle
	if def.get("shield", false) and not _guard and _guard_t <= 0 and L < 5.5: _raise(true)
	elif def.get("guards", 0.0) > 0 and _guard_t <= 0 and L < 3 and randf() < def.guards * dt: _raise(true); _guard_t = 1.2
	elif _guard and not def.get("shield", false) and _guard_t <= 0: _raise(false)
	if _cool <= 0 and _see and (may or L < 1.2) and absf(global_position.y - tgt.y) < 1.4:
		var m := _choose(L)
		if m != "" and world.claim(self, def.moves[m].su): _begin(m); return [Vector3.ZERO, d]
	var side := d.normalized().cross(Vector3.UP) * _circle
	if may and _cool < .5:
		if L > want: return [_nav(tgt, dt), d]
		return [side * def.walk * .5, d]
	# waiting for a turn: hold a reserved arc around the player
	var ring := 3.0 + (1.2 if boss else 0.0)
	# from Normal upward, whoever is waiting drifts round to the side nobody is standing on
	if world.mode != "Easy": var k := _crowded_side(d); if k != 0.0: _circle = k; side = d.normalized().cross(Vector3.UP) * _circle
	if L > ring + 1.6: return [_nav(tgt, dt), d]
	_speed = def.walk * 1.3
	var out := side * _speed * (.9 if def.get("circles", .3) > .2 else .4) + _separate()
	if L < ring - .7: out -= d.normalized() * _speed
	elif L > ring + .7: out += d.normalized() * _speed
	if not world.clear(global_position, out.normalized(), .9): _circle = -_circle; out = _separate()
	return [out.limit_length(_speed), d]

func _phase_check() -> void:
	if boss and not _phase2 and hp <= max_hp * .5: _turn_phase()

## Half health. Each Warden stops being the fight you had learned, once, out loud.
func _turn_phase() -> void:
	_phase2 = true; _teach_i = 0; def.teach = def.get("late", {}).keys().filter(func(k: String) -> bool: return not def.late[k].get("chain", false))
	for k in def.get("late", {}): def.moves[k] = def.late[k]
	Sfx.at("boss_roar", eye(), 0, 1.0 if id == "champion" else 1.12); world.fx(mid(), "ember"); world.boss_phase.emit(def.get("turnline", "")); _cool = 1.1; rig.play("HeavySpin" if id in ["warden_iron", "warden_keys"] else "Parried", .9, true, 0, false, 14)
	match id:
		"warden_easy": def.run = 6.0; rig.drop_mantle()
		"warden_iron", "warden_keys":
			var dir := (world.player.chest() - mid()).normalized(); var a := Arrow.launch(world, mid() + fwd() * .7, dir * 15.0, {"dmg": 12, "src": display, "mid": "shield", "who": id, "arrow": 15.0, "bolt": false, "disc": true}, self, false); a.grav = 1.5
			def.erase("shield"); def.erase("turn"); def.run = 5.4; def.moves.erase("bash"); def.moves.erase("retaliate"); _guard = false; rig.set_weapon(def.get("prop", "w_cleaver"), false); Sfx.at("clang", mid(), 2, .8)
		"warden_ash": for k in ["quick", "aimed", "double", "double2", "retreat"]: def.moves[k]["status"] = "burn"; def.moves[k]["lit"] = true
		"warden_shaman": def.moves.erase("sigil"); world.call_choir.call_deferred(self)   # it trades the slowing song for the wail

func _crowded_side(d: Vector3) -> float:
	var n := 0.0; var s := d.normalized().cross(Vector3.UP)
	for e in world.enemies:
		if e == self or e.dead or not e.engaged(): continue
		var q := e.global_position - world.player.global_position; q.y = 0
		if q.length() < 5.0: n += signf(q.normalized().dot(s))
	return 0.0 if absf(n) < .5 else -signf(n)

# ---------------------------------------------------------------- losing heart
## Only the small ones, only on the kinder modes, and only when they are the last of their watch.
func _give_up() -> bool:
	if _spared or boss or elite or id not in ["weak", "goblin", "thief"] or encounter in ["", "spar", "duel", "adds"] or world.mode not in ["Easy", "Normal"] or hp > max_hp * .4 or not world.last_of(self): return false
	_spared = true
	if world.rng.randf() > (.75 if world.mode == "Easy" else .5): return false
	_mode(A.BEG); _beg_t = 0; rig.posture = "beg"; rig.stop(); Sfx.at("gob_hurt", eye(), 0, 1.35); world.player.event.emit("good", "It has stopped fighting"); return true
func _tick_beg(dt: float) -> void:
	_beg_t += dt
	if _beg_t > 5.0:
		rig.posture = ""; _mode(A.FLEE); _beg_t = 0; Game.feat("mercy"); Game.tally("spared"); world.let_go(self)
func _tick_flee(dt: float) -> Vector3:
	_speed = def.run * (1.0 if stolen > 0 else .85); _beg_t += dt; var p := world.player
	if _fire == Vector3.INF or global_position.distance_to(_fire) < 1.2 or _path_t <= -1.0:
		var best := home; var bs := -1e9
		for q in fire_points + [home] + patrol: var s: float = q.distance_to(p.global_position) - q.distance_to(global_position) * .4; if s > bs and q.distance_to(global_position) > 1.4: bs = s; best = q
		_fire = best
	if _beg_t > (11.0 if stolen > 0 else 4.0) and (not _see or _flat(p.global_position) > 5.0) or _beg_t > 20.0: _slip_away()
	return _nav(_fire, dt)
func _slip_away() -> void:
	if dead: return
	dead = true; ai = A.DEAD; world.release(self); collision_layer = 0; collision_mask = 1; world.fx(global_position + Vector3(0, .4, 0), "ash"); rig.visible = false; if _bar: _bar.visible = false
	if stolen > 0: world.player.event.emit("bad", "It got away with %d gold" % stolen)
	world.gone(self); get_tree().create_timer(1.0, false).timeout.connect(func() -> void: world.enemies.erase(self); queue_free())

func _raise(on: bool) -> void:
	_guard = on
	if on: rig.play("Guarding", -1, false, 0, true, 10)
	elif rig.action() == "Guarding": rig.stop()

func guarding_from(from: Vector3) -> bool:
	return _guard and ai == A.COMBAT and def.has("shield") and Rules.in_front(fwd(), from - global_position, 120)

func _ranged(dt: float, d: Vector3, L: float) -> Array:
	if def.role == "shaman" and _heal_cd <= 0 and _cool <= 0:
		var ally := world.wounded_ally(self)
		if ally and world.claim(self): _heal_cd = 15.0; _heal_target = ally; _begin("heal"); return [Vector3.ZERO, d]
	# the horn comes before everything else, once
	if def.moves.has("horn") and not _horn_done and _cool <= 0 and L > 3.0: _begin("horn"); return [Vector3.ZERO, d]
	_fire_t -= dt
	if _fire == Vector3.INF or _fire_t <= 0 or L < 5.0 and _fire_t < 1.6: _fire = _pick_fire(); _fire_t = 3.0 + randf()
	if _cool <= 0 and _see:
		var m := _choose(L)
		if m != "" and (world.claim(self, def.moves[m].su) or L < 1.7): _begin(m); return [Vector3.ZERO, d]
	if L < 4.0 and _cool > .2:
		_speed = def.run
		if _fire.distance_to(world.player.global_position) < 5: _fire = _pick_fire()
	if global_position.distance_to(_fire) > .8: _speed = def.run * (.8 if L > 6 else 1.0); var v := _nav(_fire, dt); return [v, v if L < 7 or not _see else d]
	return [Vector3.ZERO, d]
var _heal_target: Enemy

## Score reachable firing positions by sight line, distance, height, support and escape.
func _pick_fire() -> Vector3:
	var best := global_position; var bs := -1e9; var c: Array = fire_points.duplicate()
	for i in 7: c.append(world.nav_point(global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))))
	var pp := last_seen
	for q in c:
		var L: float = q.distance_to(pp); var s := -absf(L - 11.0) * .6 if L > 14 or L < 8 else 1.0
		if world.los(q + Vector3(0, height * .85, 0), pp + Vector3(0, 1.1, 0)): s += 5
		s += clampf(q.y - pp.y, 0, 3) * .8 - global_position.distance_to(q) * .16
		for e in world.enemies: if e != self and not e.dead and e.global_position.distance_to(q) < 2.0: s -= 3
		if s > bs: bs = s; best = q
	return best

func _choose(L: float) -> String:
	var opts := []; var wt := []; var h := world.habits()
	if boss and def.has("teach") and _teach_i < def.teach.size():
		var id2: String = def.teach[_teach_i]; var m: Dictionary = def.moves[id2]
		if _fits(m, L): _teach_i += 1; return id2
	for k in def.moves:
		var m: Dictionary = def.moves[k]
		if m.get("chain", false) or m.has("only") or not _fits(m, L): continue
		var w := 1.0
		if m.su >= .85: w *= .7 + h.parry * 1.6 + h.block * .8
		if m.has("step") and float(m.step) > 0: w *= .8 + h.retreat * 1.6
		if m.get("next", "") != "": w *= .7 + h.block
		if k == "smash": w *= 3.0 if hp < max_hp * .4 else .25
		if world.mode == "Easy" and k in ["double", "smash"] and not boss: w *= .5
		if m.has("pot") and world.pots() >= (1 if world.mode in ["Easy", "Normal"] else 2): w = 0
		if m.has("every"): w = 0.0 if world.now < _every.get(k, 0.0) else 2.5
		if m.has("stance"): w *= .8 + h.hit * 2.0
		w *= pow(.35, _recent.count(k))
		if k == "precision" and not (h.still > .5): w *= .5
		if m.has("zone") and world.zones() >= (1 if _phase2 else 2): w = 0
		opts.append(k); wt.append(w)
	if opts.is_empty(): return ""
	var tot := 0.0
	for w in wt: tot += w
	var r := randf() * tot
	for i in opts.size():
		r -= wt[i]
		if r <= 0: return opts[i]
	return opts[-1]

func _fits(m: Dictionary, L: float) -> bool:
	if m.has("arrow") or m.has("zone") or m.has("pot") or m.has("rain") or m.has("wave") or m.has("cask"): return L >= m.get("min", 1.8) and L <= m.get("max", 26.0)
	if m.get("shape", "") == "ring": return L <= m.reach * .85
	return L >= m.get("min", 0.0) and L <= m.get("max", m.get("reach", 1.5) + radius * .5 + maxf(0, m.get("step", 0.0)) * .6)

# ---------------------------------------------------------------- attack execution
func _begin(k: String) -> void:
	_atk_id = k; _atk = def.moves[k].duplicate(); _atk["src"] = display; _atk["mid"] = k; _atk["who"] = id
	if _atk.has("su_max"): _atk.su = randf_range(_atk.su, _atk.su_max)
	if _phase2: _atk.re *= .9
	_recent.append(k)
	if _recent.size() > 4: _recent.pop_front()
	if ai != A.ATTACK: _mode(A.ATTACK)
	_guard = false; _t = 0; _hit = false; _ghost = false; _prior = false; _feint = 0.0
	if _atk.has("every"): _every[k] = world.now + _atk.every
	if _roused > 0: _atk.re *= .8
	if _atk.get("horn", false):
		rig.posture = "horn"; Sfx.at("warn", mid(), 2, .7); _flash_icon("alert", _atk.su); return
	if _atk.get("stance", false):
		rig.play("Guarding", -1, false, 0, true, 14); Sfx.at("perfect_block", mid(), -4, 1.5); world.fx(eye() + fwd() * .3, "frost"); _flash_icon("noparry", _atk.su + _atk.ac); return
	# on Nightmare the better ones have learned to lie
	if world.mode in ["Nightmare", "Hell"] and id in ["goblin", "warrior", "duelist"] and _atk.has("shape") and not _atk.get("chain", false) and _atk.su >= .5 and world.rng.randf() < .22: _feint = _atk.su * .5
	_atk["aim"] = last_seen
	rig.strike(_atk.clip, [_atk.su, _atk.ac, _atk.re]) if not _atk.has("arrow") or _atk.get("bolt", false) else rig.play("BowAiming", -1, true, 0, true, 14)
	if _atk.has("arrow") and not _atk.get("bolt", false): Sfx.at("bow_draw", mid(), -3)
	if _atk.has("shape"): rig.trail(_atk.su, _atk.ac)
	if not _atk.get("parry", true): _flash_icon("noparry", _atk.su + .1); Sfx.at("warn", mid(), 1)
	elif _atk.get("tight", false) or _atk.su >= .9: Sfx.at("gob_attack", eye(), 1, .72 if boss else .85)
	else: Sfx.at("gob_attack", eye(), -2, .78 if boss else 1.05)
	if _atk.get("shape", "") == "ring": Fx.telegraph(world, global_position, _atk.reach, _atk.su)
	if _atk.has("zone") or _atk.get("bolt", false) or _atk.has("heal"): Sfx.at("cast", mid(), -1)
	if _atk.has("zone"): _atk["at"] = world.player.global_position + _vel_seen * .35; _atk.at.y = world.player.global_position.y

func _tick_attack(dt: float) -> Vector3:
	var a := _atk; var t := _t; var p := world.player; var mv := Vector3.ZERO
	if a.get("stance", false) and in_stance(): rig.flash(.75 + sin(t * 18.0) * .25); if fmod(t, .24) < dt: world.fx(eye() + fwd() * .35 + Vector3(0, -.2, 0), "frost")
	if _feint > 0 and t >= _feint: _feint = 0.0; rig.stop(16); _icon.visible = false; world.release(self); _mode(A.COMBAT); _cool = .28; return mv
	if t < a.su:
		# faces the player early, then commits
		if t < a.su * .72:
			if _see: last_seen = p.global_position
			var d := last_seen - global_position
			if a.has("arrow") and _see: d += _vel_seen * clampf(d.length() / a.arrow, 0, .5) * .6
			_turn(atan2(d.x, d.z), deg_to_rad(230.0 if not boss else 260.0) * dt)
		if a.has("arrow") and rig.weapon_node and rig.weapon_node.has_meta("string"): rig.weapon_node.get_meta("string").draw(clampf(t / a.su, 0, 1))
		var st: float = a.get("step", 0.0)
		if st < 0 and t > .05: mv = fwd() * st / a.su
		elif st > 0 and t > a.su * .72:
			var span: float = a.su * .28 + a.ac
			if _flat(p.global_position) > radius + .55 + p.RADIUS: mv = fwd() * st / span
	elif t < a.su + a.ac:
		if t - dt < a.su: _release(a)
		if a.get("step", 0.0) > 0 and _flat(p.global_position) > radius + .5 + p.RADIUS: mv = fwd() * a.step / (a.su * .28 + a.ac)
		if a.has("shape") and not p.dead: _contact(a, clampf((t - dt - a.su) / a.ac, 0, 1), clampf((t - a.su) / a.ac, 0, 1))
	else:
		if t - dt < a.su + a.ac: _resolve(a)
		if t >= a.su + a.ac + a.re:
			if a.get("next", "") != "" and not p.dead: _begin(a.next)
			else: _finish()
	return mv

func _flat(q: Vector3) -> float: return Vector2(q.x - global_position.x, q.z - global_position.z).length()

func _contact(a: Dictionary, p0: float, p1: float) -> void:
	var p := world.player; var f := fwd(); var a0: float = a.get("a0", 0.0); var a1: float = a.get("a1", 0.0)
	if not _hit:
		var c := Rules.swing_contact(a.shape, a0, a1, a.reach, p0, p1, global_position, f, p.global_position, p.RADIUS, p.HEIGHT)
		if c >= 0 and not (a.get("shape") == "ring" and p.global_position.y - global_position.y > .45) and world.los(mid(), p.chest()):
			_hit = true
			var pt := p.chest() + (global_position - p.global_position).normalized() * p.RADIUS
			var r := p.receive(self, a, pt)
			if r == "hit" and a.get("steal", false): _pinch()
			if a.get("pull", false) and r != "parry" and r != "none": p.yank(global_position + f * (radius + 1.0)); p.apply_status("slow30")
			if r == "parry" and boss and "boss_parries" in world: world.boss_parries += 1; if world.boss_parries == 5: Game.feat("answers")
			world.habit("parry" if r == "parry" else ("block" if r == "block" else "hit"))
			return
	if _hit: return
	if p.state == Player.S.ROLL and world.now - p.roll_start <= .15 + .001:
		if Rules.swing_contact(a.shape, a0, a1, a.reach, p0, p1, global_position, f, p.roll_origin, p.RADIUS, p.HEIGHT) >= 0: _ghost = true
	elif p.hist.size() >= 30 and world.now - p.roll_start > .8 and world.now - p._block_t > .6 and world.now - p._parry_t > .6:
		if Rules.swing_contact(a.shape, a0, a1, a.reach, p0, p1, global_position, f, p.hist[0], p.RADIUS, p.HEIGHT) >= 0 and p.hist[0].distance_to(p.global_position) > .4:
			if Rules.swing_contact(a.shape, a0, a1, a.reach, p0, p1, global_position, f, p.global_position, p.RADIUS + .5, p.HEIGHT) >= 0: _prior = true

func _resolve(a: Dictionary) -> void:
	if a.has("shape") and not _hit:
		if _ghost: world.player.credit_dodge(); world.habit("roll")
		elif _prior: world.player.credit_evade(); world.habit("retreat")

func _release(a: Dictionary) -> void:
	if a.has("shape"): Sfx.at("swing_heavy" if a.dmg >= 16 else "swing", mid(), 0, .85 if boss else 1.0)
	if a.get("shape", "") == "ring": world.fx(global_position + Vector3(0, .1, 0), "slam"); Sfx.at("slam", global_position, 2)
	if a.has("arrow"):
		var from := mid() + Vector3(0, height * .2, 0) + fwd() * .5; var p := world.player
		var tgt: Vector3 = last_seen + Vector3(0, 1.05, 0) + _vel_seen * clampf(from.distance_to(last_seen) / a.arrow, 0, .6) * .55
		var dir := tgt - from; var flat := fwd() * Vector2(dir.x, dir.z).length(); tgt = from + Vector3(flat.x, dir.y, flat.z)
		a["src"] = display; a["bolt"] = a.get("bolt", false)
		Arrow.launch(world, from, Arrow.solve(from, tgt, a.arrow) if not a.bolt else (tgt - from).normalized() * a.arrow, a, self, false)
		if not a.bolt: Sfx.at("bow_shoot", from); rig.play("BowShoot", .4, true, 0, false, 30); rig.weapon_node.get_meta("string").draw(0)
		else: Sfx.at("fire_burst", from, -6, 1.4)
		if world.now - _seen_t < .3 and p and p.velocity.length() < 1: world.habit("still")
	if a.get("horn", false):
		_horn_done = true; rig.posture = ""; Sfx.at("boss_sting", mid(), 0, 1.5); Sfx.at("bell_far", mid(), 2); world.rouse(self)
	if a.has("pot"):
		var tp: Vector3 = world.player.global_position + _vel_seen * .35 if not a.get("near", false) else global_position + fwd() * 1.4
		Pot.throw(world, mid() + Vector3(0, height * .4, 0) + fwd() * .3, tp, {"dmg": a.dmg, "src": display, "mid": a.mid, "who": id, "parry": false}, self)
	if a.has("cask"): Sfx.at("hit_blunt", mid(), 2, .8); Cask.roll(world, global_position + fwd() * 1.1, fwd(), 8.5, {"dmg": a.dmg, "src": display, "mid": a.mid, "who": id, "parry": false}, self, 18.0)
	if a.has("wave"): Sfx.at("slam", global_position, 3); world.fx(global_position + Vector3(0, .1, 0), "slam"); Wave.make(world, global_position, {"dmg": a.dmg, "src": display, "mid": a.mid, "who": id, "parry": false}, self, a.wave)
	if a.has("rain"):
		for i in int(a.rain):
			var o := Vector3.ZERO if i == 0 else Vector3(world.rng.randf_range(-3.6, 3.6), 0, world.rng.randf_range(-3.6, 3.6)); Blast.make(world, world.nav_point(world.player.global_position + _vel_seen * .3 + o), 1.5, .95 + i * .22, {"dmg": a.dmg, "src": display, "mid": a.mid, "who": id, "parry": false}, self, "arrows")
	if a.get("hop", false): Wave.make(world, global_position, {"dmg": 8, "src": display, "mid": a.mid, "who": id, "parry": false}, self, 5.5, 6.5)
	if a.has("zone"): Zone.make(world, a.at, a.zone, a.zr, a.life)
	if a.has("heal") and is_instance_valid(_heal_target) and not _heal_target.dead: _heal_target.hp = minf(_heal_target.max_hp, _heal_target.hp + a.heal); _heal_target._refresh_bar(); world.fx(_heal_target.mid(), "heal"); Sfx.at("heal", _heal_target.mid())

## Straight into a pocket. From here it only wants to leave.
func _pinch() -> void:
	var g := maxi(12, int(Game.profile.trial.gain.gold * .20)) if Game.in_trial() else 0; g = mini(g, int(Game.profile.trial.gain.gold)) if Game.in_trial() else 0
	if g <= 0: return
	stolen += g; Game.gain_gold(-g); world.player.event.emit("bad", "It took %d gold" % g); Sfx.ui("coin")
	set_deferred("_go_flee", true)
var _go_flee := false:
	set(v): if v and not dead: _mode(A.FLEE); _beg_t = 0; _fire = Vector3.INF
func in_stance() -> bool: return ai == A.ATTACK and _atk.get("stance", false) and _t > _atk.su * .6 and _t < _atk.su + _atk.ac
func riposte() -> void: rig.play("GuardBlocked", .2, false, 0, false, 30); _begin("riposte")

func _finish() -> void:
	if _atk.get("stance", false): rig.stop(); _was_stance = true; _stance_end = world.now
	world.release(self); _mode(A.COMBAT)
	_cool = {"Easy": 1.5, "Normal": 1.05, "Hard": .85, "Nightmare": .65, "Hell": .5}[world.mode] * (.75 if boss else (.85 if elite else 1.0)) * (.55 if _roused > 0 else 1.0) + randf() * .7

func _flash_icon(t: String, dur: float) -> void:
	_icon.texture = load("res://assets/textures/icon_%s.png" % t); _icon.visible = true
	var tag := randi(); _icon.set_meta("tag", tag)
	get_tree().create_timer(dur, false).timeout.connect(func() -> void: if is_instance_valid(_icon) and _icon.get_meta("tag") == tag: _icon.visible = false)

# ---------------------------------------------------------------- being hit
func stun(t: float) -> void:
	if dead: return
	if rig.posture != "": rig.posture = ""
	_mode(A.STUN); _stun = t; _atk = {}; _atk_id = ""; rig.play("Parried", t, true, 0, true, 26)
	if rig.weapon_node and rig.weapon_node.has_meta("string"): rig.weapon_node.get_meta("string").draw(0)
	_flash_icon("stun", t)

func slow(amt: float, dur: float) -> void: _slow_amt = maxf(_slow_amt if _slow > 0 else 0.0, minf(amt, .3) if boss else amt); _slow = maxf(_slow, dur)

func ignite() -> void: if _burn <= 0: _burn_tick = 1.0
var _burn_tick := 1.0
func _tick_burn(dt: float) -> void:
	_burn -= dt; _burn_tick -= dt
	if _burn_tick <= 0: _burn_tick += 1.0; world.fx(mid(), "ember"); take(minf(max_hp * .03, 5.0) if boss else max_hp * .03, {"weapon": "", "status": true}, 1.0, mid())

## Location bonus. Only the best qualifying bonus applies.
func location(from: Vector3, head: bool, unseen: bool) -> float:
	var rear := not Rules.in_front(fwd(), from - global_position, 200)
	var m := 1.0
	if head: m = 1.5
	if unseen and rear: m = maxf(m, 1.5)
	if id == "champion" and rear: m = maxf(m, 1.5 if ai == A.ATTACK and _t > _atk.get("su", 9.0) + _atk.get("ac", 0.0) and _atk.dmg >= 28 else 1.25)
	return m

func arrow_hit(ar: Arrow, h: float, pt: Vector3) -> void:
	var a := ar.info; var origin: Vector3 = a.get("origin", pt - ar.vel)
	if guarding_from(origin) and h < height * .85: Sfx.at("block", pt); world.fx(pt, "spark"); rig.play("GuardBlocked", .3, false, 0, false, 30); _guard = true; hear_hit(origin); return
	world.resolve_hit(self, a, h > height * .80, pt, origin, {"moving": Vector2(velocity.x, velocity.z).length() > .8})

func hear_hit(origin: Vector3) -> void:
	last_seen = origin; _seen_t = world.now; alert()

func take(dmg: float, a: Dictionary, loc: float, pt: Vector3) -> bool:
	if dead or calm: return false
	if ai == A.SCRIPT and encounter == "duel":   # he lets nobody win before the bow
		Sfx.at("parry", pt, 0, .8); world.fx(pt, "parry"); if world.has_method("start_duel"): world.call("start_duel", self)
		return false
	if sheltered > 0 and not a.get("status", false): dmg *= 1.0 - sheltered
	hp -= dmg
	if immortal and hp <= 0: hp = max_hp
	if hp > 0 and hp < max_hp * .3 and hp + dmg >= max_hp * .3: MonsterWords.call_out(self, "lose", .6)
	if ai == A.ATTACK and _atk.get("horn", false) and not a.get("status", false) and _t < _atk.su: _horn_done = true; rig.posture = ""; _mode(A.COMBAT); _cool = 1.2; Sfx.at("gob_hurt", eye(), 2, 1.3); world.player.event.emit("good", "Horn silenced"); Game.feat("horn")
	if world.ward > 0 and boss and not a.get("status", false): hp += dmg * world.ward
	_refresh_bar(); rig.flash(.9 if loc > 1 else .5)
	if not a.get("status", false):
		world.fx(pt, "blood", (pt - global_position).normalized() + Vector3.UP * .5)
		if ai in [A.COMBAT, A.IDLE, A.SEARCH, A.SUSPICIOUS] and not _guard: rig.play("Hurt1", .32, false, 0, false, 26)
		if randf() < .6: Sfx.at("gob_hurt", eye(), -3, .75 if boss else 1.0)
	world.number(pt, dmg, loc)
	if hp <= 0: _die(); return true
	if ai in [A.BEG, A.FLEE]: return false
	if not engaged() and ai != A.SCRIPT: _seen_t = world.now; last_seen = world.player.global_position; _see = true; alert()
	return false

var _bar_t := -99.0
func _refresh_bar() -> void:
	if boss: world.boss_hp.emit(self); return
	_bar.visible = true; _bar_t = world.now; var f := clampf(hp / max_hp, 0.001, 1); (_bar.get_node("b1") as MeshInstance3D).scale.x = f

func _die() -> void:
	if stolen > 0: var g2 := int(stolen * 1.5); Game.gain_gold(g2); world.player.event.emit("good", "%d gold, with interest" % g2); Game.feat("thief"); stolen = 0
	rig.posture = ""; asleep = false; dead = true; hp = 0; world.release(self); ai = A.DEAD; _icon.visible = false; collision_layer = 0; collision_mask = 1
	if _bar: _bar.visible = false
	for e in world.enemies: if e != self and not e.dead and e.engaged() and e.global_position.distance_to(global_position) < 9.0: MonsterWords.call_out(e, "fall", .5); break
	rig.speed_scale = 1.0; rig.play("Die1", 1.4, true, 0, true); Sfx.at("gob_die" if not boss else "boss_roar", eye(), 0, 1.0 if not boss else .7)
	killed.emit(self); world.on_enemy_dead(self)
	get_tree().create_timer(5.0, false).timeout.connect(func() -> void:
		if is_inside_tree(): world.fx(global_position + Vector3(0, .2, 0), "ash"); rig.visible = false; get_tree().create_timer(2.0, false).timeout.connect(func() -> void: world.enemies.erase(self); queue_free()))
