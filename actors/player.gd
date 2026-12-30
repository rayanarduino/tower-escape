class_name Player
extends CharacterBody3D
## The climber. All combat timing advances on the 60 Hz physics tick.

signal died
signal hp_changed
signal event(kind: String, text: String)

enum S { FREE, ATTACK, ROLL, DRAW, HEAL, SWAP, PARRY, DEAD, BUSY }
const HEIGHT := 1.78
const RADIUS := .34
const RUN := 4.5
const WALK := 2.1
const SPRINT := 7.0
const ROLL_DIST := 3.0
const ROLL_TIME := .45
const BUFFER := .20
const NEVER := -999.0

var world: World
var cam: CameraRig
var rig: Rig
var brain: Object = null            ## test driver: supplies move/look/press instead of Input
var state: S = S.FREE
var dead := false
var hp := 100.0
var mp := 50.0
var st: Dictionary = {}
var facing := 0.0                   ## yaw, 0 = +Z
var aiming := false
var sprinting := false
var blocking := false
var lock_target: Enemy = null
var _lock_lost := 0.0

var _t := 0.0
var _atk := {}
var _hit := {}
var _alt := 0
var _swing_done := false
var _buf := ""
var _buf_t := NEVER
var _block_t := NEVER
var _block_used := false
var _parry_t := NEVER
var last_parry := NEVER
var _guard_buff := NEVER
var _last_hit_t := NEVER
var roll_start := NEVER
var roll_origin := Vector3.ZERO
var _roll_dir := Vector3.ZERO
var _roll_speed := 0.0
var _roll_time := ROLL_TIME
var _roll_credit := false
var last_dodge := NEVER
var hist: Array[Vector3] = []
var _coyote := NEVER
var _jump_buf := NEVER
var _air := false
var _air_done := false              ## one blow per jump
var _jump_t := NEVER
var _plunge := false
var _hop := false
var _lag := 0.0                     ## the body climbs a step at once; what is seen climbs it smoothly
var _step_to := Vector3.ZERO
var _face0 := 0.0
var _mark_foe: Enemy = null
var _fall_top := 0.0
var _safe := Vector3.ZERO
var _safe_t := 0.0
var cds := {}
var buffs := {}
var statuses := {}
var _draw_heavy := false
var _draw_skill := ""
var _draw_t := 0.0
var _draw_need := .45
var _drink := ""
var _noswap := 0
var _dash := Vector3.ZERO
var _streak := 0
var _reflex := NEVER
var _step := 0.0
var _slow_until := {}
var _shape: CollisionShape3D
var obstructed := false
var _was_low := false
var frozen := false                 ## menus and reveals

func _ready() -> void:
	collision_layer = 2; collision_mask = 17 | 4 | 32
	floor_max_angle = deg_to_rad(48); floor_snap_length = .35
	_shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = RADIUS; c.height = HEIGHT; _shape.shape = c; _shape.position.y = HEIGHT / 2; add_child(_shape)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	refresh_rig(); refresh_stats(true)
	_safe = global_position

func refresh_rig() -> void:
	if rig: rig.queue_free()
	rig = Looks.player(Game.cur()); add_child(rig)
	refresh_gear()

func refresh_gear() -> void:
	var w := Game.equipped("main")
	rig.set_weapon(Data.WEAPONS[w.id].prop if not w.is_empty() else "", not Game.equipped("off").is_empty())
	rig.set_stance(w.get("id", "") in ["hammer"])
	rig.set_armor(not Game.equipped("chest").is_empty(), not Game.equipped("head").is_empty())
	refresh_stats()

func refresh_stats(fill := false) -> void:
	var old: float = st.get("max_hp", 0.0); var oldm: float = st.get("max_mp", 0.0)
	st = Game.stats()
	if fill: hp = st.max_hp; mp = st.max_mp
	else:
		hp = clampf(hp + maxf(0, st.max_hp - old) if old > 0 and not Game.in_trial() else hp, 0, st.max_hp); mp = clampf(mp + maxf(0, st.max_mp - oldm) if not Game.in_trial() else mp, 0, st.max_mp)
	hp_changed.emit()

func weapon() -> Dictionary: return Data.WEAPONS.get(st.get("weapon", ""), Data.WEAPONS.practice)
func wid() -> String: return Game.wkey(st.get("weapon", "practice"))
func fwd() -> Vector3: return Vector3(sin(facing), 0, cos(facing))
func chest() -> Vector3: return global_position + Vector3(0, 1.2, 0)
func now() -> float: return world.now

# ---------------------------------------------------------------- input
func _move_in() -> Vector2:
	if frozen: return Vector2.ZERO
	if brain: return brain.move()
	var v := Vector2(Input.get_action_strength("right") - Input.get_action_strength("left"), Input.get_action_strength("back") - Input.get_action_strength("forward"))
	if v.length() < .05:
		var j := Vector2(Input.get_joy_axis(Settings.pad_id, JOY_AXIS_LEFT_X), Input.get_joy_axis(Settings.pad_id, JOY_AXIS_LEFT_Y)); var dz: float = Settings.v.deadzone
		if j.length() > dz: v = j.normalized() * clampf((j.length() - dz) / (.92 - dz), 0, 1)
	return v.limit_length(1.0)

func _press(a: String) -> bool:
	if frozen: return false
	if brain: return brain.pressed(a)
	if Settings.using_pad and Input.is_action_pressed("chord") and Settings.pad_code(a) in [0, 1, 2, 3]: return false
	return Input.is_action_just_pressed(a)

func _held(a: String) -> bool:
	if frozen: return false
	if brain: return brain.held(a)
	return Input.is_action_pressed(a)

func _skill_press() -> int:
	if frozen: return -1
	for i in 4:
		if _press("skill%d" % (i + 1)): return i
	if brain == null and Input.is_action_pressed("chord"):
		for p: Array in [[JOY_BUTTON_A, 0], [JOY_BUTTON_B, 1], [JOY_BUTTON_X, 2], [JOY_BUTTON_Y, 3]]:
			var dn := Input.is_joy_button_pressed(Settings.pad_id, p[0])
			if dn and not _chord_prev.get(p[0], false): _chord_prev[p[0]] = true; return p[1]
			if not dn: _chord_prev[p[0]] = false
	return -1
var _chord_prev := {}
var _sprint_tog := false
var _aim_tog := false

func _collect() -> void:
	for a in ["light", "heavy", "roll", "potion", "swap", "parry"]:
		if _press(a): _buf = a; _buf_t = now()
	var k := _skill_press()
	if k >= 0: _buf = "skill%d" % k; _buf_t = now()
	if _press("jump"): _jump_buf = now(); _jump_t = now()
	if _press("block"): _block_t = now(); _block_used = false; _aim_tog = not _aim_tog
	if _press("sprint"): _sprint_tog = not _sprint_tog
	if _press("potion_next") or false: cycle_potion()
	if _press("lock"): toggle_lock()
	if _press("lock_next"): next_lock()

func cycle_potion() -> void:
	var c := Game.cur(); var i := Data.POTION_ORDER.find(c.get("sel_potion", "health"))
	c.sel_potion = Data.POTION_ORDER[(i + 1) % 3]; Sfx.ui("ui_hover"); hp_changed.emit()

# ---------------------------------------------------------------- lock-on
func toggle_lock() -> void:
	if lock_target: lock_target = null; return
	lock_target = _best_lock(null)

func next_lock() -> void: if lock_target: lock_target = _best_lock(lock_target)
## A flick of the right stick moves the lock to the nearest enemy on that side.
func flick_lock(side: float) -> void:
	if lock_target == null: return
	var best: Enemy = null; var bs := 1e9; var at_ := Rules.bearing(global_position, -cam.cam.global_basis.z, lock_target.global_position)
	for e in world.enemies:
		if e == lock_target or e.dead or e.global_position.distance_to(global_position) > 18 or not world.los(chest(), e.mid()): continue
		var d := wrapf(Rules.bearing(global_position, -cam.cam.global_basis.z, e.global_position) - at_, -180, 180) * side
		if d > 2 and d < bs: bs = d; best = e
	if best: lock_target = best; Sfx.ui("ui_hover", -6)

func _best_lock(skip: Enemy) -> Enemy:
	var best: Enemy = null; var bs := 1e9; var cf := -cam.cam.global_basis.z if cam else fwd()
	for e in world.enemies:
		if e.dead or e.calm or e == skip: continue
		var d := e.global_position - global_position; var L := d.length()
		if L > 18: continue
		var ang := rad_to_deg(Vector2(cf.x, cf.z).angle_to(Vector2(d.x, d.z)))
		if absf(ang) > 75 and skip == null: continue
		if not world.los(chest(), e.eye()): continue
		var s := L + absf(ang) * .12
		if skip: s = fposmod(ang + 360, 360)
		if s < bs: bs = s; best = e
	return best if best else skip

func _tick_lock(dt: float) -> void:
	if lock_target == null: return
	if not is_instance_valid(lock_target) or lock_target.dead or lock_target.global_position.distance_to(global_position) > 21: lock_target = null; return
	_lock_lost = 0.0 if world.los(chest(), lock_target.eye()) else _lock_lost + dt
	if _lock_lost > 2.0: lock_target = null; _lock_lost = 0

# ---------------------------------------------------------------- tick
func _physics_process(dt: float) -> void:
	if world == null: return
	if dead:
		velocity.x = move_toward(velocity.x, 0, dt * 20); velocity.z = move_toward(velocity.z, 0, dt * 20); velocity.y -= 18.0 * dt; move_and_slide(); return
	_collect(); _tick_lock(dt)
	for k in cds.keys(): cds[k] = maxf(0, cds[k] - dt)
	for k in buffs.keys():
		buffs[k] -= dt
		if buffs[k] <= 0: buffs.erase(k)
	_tick_status(dt)
	if dead: return
	_sit_still(dt)
	hist.push_back(global_position)
	if hist.size() > 31: hist.pop_front()
	var bow := wid() == "bow"
	aiming = bow and state in [S.FREE, S.DRAW] and (_draw_t > 0 or (_aim_tog if Settings.v.aim_toggle and brain == null else _held("block"))) and is_on_floor()
	blocking = not bow and state == S.FREE and _held("block") and is_on_floor()
	if Game.in_trial(): Game.profile.trial.time += dt
	_t += dt
	match state:
		S.FREE: _free()
		S.ATTACK: _attack(dt)
		S.ROLL: if _t >= _roll_time: _go(S.FREE)
		S.DRAW: _draw(dt)
		S.HEAL: _heal()
		S.SWAP: if _t >= Data.SWAP_TIME: _go(S.FREE); _free()
		S.PARRY: if _t >= .42 or last_parry >= _parry_t: _go(S.FREE); _free()
		S.BUSY: pass
	_move(dt); _face(dt); _pose(dt)

func _go(s: S) -> void:
	state = s; _t = 0.0
	if s != S.ATTACK: _plunge = false; if rig: rig.hold_plunge = false

func _take(a: String) -> bool:
	if _buf == a and now() - _buf_t <= BUFFER + .001: _buf = ""; return true
	return false

func _free() -> void:
	if now() - _buf_t > BUFFER + .001: _buf = ""
	if state != S.FREE: return
	if not is_on_floor() and _air:
		if _take("roll"): _roll(); return
		if _air_done: return
		if wid() == "bow": _air_done = _buf in ["light", "heavy"]
		elif _take("light"): _swing_air(false); return
		elif _take("heavy"): _swing_air(true); return
		if wid() != "bow" or not (_buf in ["light", "heavy"]): return
	if _take("parry") and wid() != "bow": _parry(); return
	if _take("roll"): _roll(); return
	for i in 4: if _take("skill%d" % i): _use_skill(i); return
	if wid() == "staff":
		if _take("light"): _staff("light"); return
		if _take("heavy"): _staff("heavy"); return
	elif wid() == "bow":
		if _take("light"): _begin_draw(false); return
		if _take("heavy"): _begin_draw(true); return
	else:
		if _take("light"): _swing(false); return
		if _take("heavy"): _swing(true); return
	if _take("potion"): _begin_heal(); return
	if _take("swap"): _begin_swap()

# ---------------------------------------------------------------- movement
func speed_mult() -> float:
	var m: float = st.move
	if world.in_combat(): m += .15 if Game.passive("footwork2") else (.10 if Game.passive("footwork1") else 0.0)
	if now() - _reflex < 2.0: m += .20
	var sl := 0.0
	for s in statuses: sl = maxf(sl, Data.STATUS[s].get("slow", 0.0))
	return m * (1.0 - sl)

## Out of danger the climber walks. A fight, a trap or a drawn weapon brings the pace up.
func at_ease() -> bool: return Settings.v.walk and state == S.FREE and not aiming and not world.tense() and now() - _tense_t > 2.5 and lock_target == null
var _tense_t := NEVER

func _move(dt: float) -> void:
	if world.tense() or state == S.ATTACK or state == S.DRAW: _tense_t = now()
	var mi := _move_in(); var v2 := Vector2(velocity.x, velocity.z)
	var yaw := cam.yaw if cam else 0.0
	var wish := Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, yaw)
	var sp := (WALK if at_ease() else RUN) * speed_mult()
	var want_sprint: bool = _sprint_tog if Settings.v.sprint_toggle and brain == null else _held("sprint")
	if mi.length() < .1: _sprint_tog = false
	sprinting = want_sprint and mi.length() > .6 and state == S.FREE and not blocking and not aiming and (is_on_floor() or sprinting)
	if sprinting: sp = SPRINT * speed_mult()
	match state:
		S.ATTACK: sp *= .35 if _atk.get("heavy", false) else .65
		S.DRAW: sp *= .35
		S.HEAL: sp *= .4
		S.SWAP, S.PARRY: sp *= .6
		S.BUSY: sp = 0
	if aiming and state == S.FREE: sp *= .45
	if blocking: sp *= .55
	var tgt := Vector2(wish.x, wish.z) * sp
	var acc := RUN / .12 if tgt.length() > v2.length() - .1 else RUN / .10
	if tgt.length() > .1 and v2.length() > .1 and tgt.dot(v2) < 0: acc *= 1.5
	if not is_on_floor(): acc *= .85 if tgt.length() < .1 else .50      # let go and the jump comes down where you are
	if not is_on_floor() and tgt.length() > .1: tgt = tgt.normalized() * maxf(tgt.length(), minf(v2.length(), RUN))
	v2 = v2.move_toward(tgt, acc * dt)
	if state == S.ROLL:
		var p := _t / _roll_time
		var s := _roll_speed * (1.25 - .5 * p)
		v2 = Vector2(_roll_dir.x, _roll_dir.z) * s
	elif state == S.ATTACK and _dash != Vector3.ZERO: v2 = Vector2(_dash.x, _dash.z)
	elif state == S.ATTACK and _step_to != Vector3.ZERO and is_on_floor() and _t > _atk.su * .40 and _t < _atk.su + _atk.ac * .35: v2 = Vector2(_step_to.x, _step_to.z)      # the foot that carries the blow
	velocity.x = v2.x; velocity.z = v2.y
	if is_on_floor():
		_coyote = now()
		if _air:
			_air = false; _air_done = false; var drop := _fall_top - global_position.y; _land(drop)
			if _plunge: _plunge = false; rig.hold_plunge = false; if state == S.ATTACK: world.fx(global_position + fwd() * _atk.reach * .7 + Vector3(0, .1, 0), "slam"); Sfx.at("slam", global_position, -5, 1.15); _kick(Vector3.UP, .55); _vibrate(.6, .14)
		if velocity.y < 0: velocity.y = -.5
	else:
		if not _air: _air = true; _fall_top = global_position.y
		_fall_top = maxf(_fall_top, global_position.y)
		var g := 18.0 if velocity.y > 0 else 21.0       # a touch heavier on the way down
		if _plunge and _t > _atk.su * .8: g = 46.0
		elif state == S.ATTACK and _atk.get("air", false) and velocity.y < 0 and _t < _atk.su + _atk.ac: g *= .55      # the arc floats for the length of the cut
		if absf(velocity.y) < 1.1: g *= .72             # and hangs a moment at the top
		if velocity.y > 2.6 and brain == null and not _held("jump") and _hop: g *= 1.9     # let go early for a short hop
		velocity.y = maxf(velocity.y - g * dt, -26.0)
	if now() - _jump_buf <= .12 and now() - _coyote <= .10 and state in [S.FREE] and not aiming:
		if v2.length() > 1.2 and v2.length() < RUN: velocity.x = v2.normalized().x * RUN; velocity.z = v2.normalized().y * RUN   # a jump always carries
		velocity.y = 6.5; _hop = true; _jump_buf = NEVER; _coyote = NEVER; _fall_top = global_position.y; _air = true; floor_snap_length = 0
		rig.stop(20); rig.leap(Vector2(velocity.x, velocity.z).length() / RUN); Sfx.at("cloth", global_position, -8)
	elif velocity.y <= 0: floor_snap_length = .35
	var want := velocity
	move_and_slide()
	if _air and state != S.BUSY and velocity.y < 3.2 and is_on_wall():
		var rose := Stepper.mount(self, Vector3(wish.x, 0, wish.z) if wish.length() > .2 else want)
		if rose > 0: velocity = Vector3(want.x, 0, want.z) * .7; _lag -= rose; apply_floor_snap(); if state != S.ATTACK: rig.land(.45)
	if not _air: for i in get_slide_collision_count():
		var q := get_slide_collision(i).get_collider(); if q is Loose: q.shove(-get_slide_collision(i).get_normal(), Vector2(want.x, want.z).length())
	var y0 := global_position.y
	if state != S.BUSY and Stepper.step(self, want, dt): velocity.x = want.x; velocity.z = want.z; _lag -= global_position.y - y0
	_lag = lerpf(_lag, 0.0, 1.0 - exp(-15.0 * dt))
	_steps(dt)
	_safe_t += dt
	if is_on_floor() and _safe_t > .5 and get_slide_collision_count() < 4: _safe_t = 0; _safe = global_position
	if global_position.y < world.depth: _abyss()

func _abyss() -> void:
	global_position = _safe; velocity = Vector3.ZERO; reset_physics_interpolation(); _air = false; _fall_top = _safe.y
	hurt(st.max_hp * .25, "The dark below")

func _land(drop: float) -> void:
	if state == S.ROLL: return
	if drop > 4.0:
		hurt(10.0 * (drop - 4.0), "A long fall"); rig.play("LandHard", .7, true, 0, false, 20); Sfx.at("hit_blunt", global_position)
	if drop > .7: world.fx(global_position + Vector3(0, .05, 0), "dust")
	rig.land(clampf(drop / 2.2, .12, 1.0) * (1.0 if Vector2(velocity.x, velocity.z).length() < 1.5 else .6))
	Sfx.at("step", global_position, 0); world.make_noise(global_position, 5.0 * _quiet(), "step")

func _quiet() -> float: return (.7 if Game.cur().cls == "Ranger" else 1.0) * (1.0 - Game.mark_val("hush")) * (.5 if Game.rule("slippers") else 1.0)
## What a relic adds to a blow, right now.
var _guarded := NEVER
func _favor() -> float: return (1.25 if now() - _guarded < 2.0 and Game.rule("clapper") else 1.0) * (1.15 if roll_start > 0 and now() - roll_start < ROLL_TIME + 1.5 and Game.rule("blindfold") else 1.0)
## The Sitter's way of mending: do nothing, for as long as it takes.
func _sit_still(dt: float) -> void:
	if hp > 0 and hp < st.max_hp * .5 and velocity.length_squared() < .01 and now() - _last_hit_t > 6.0 and state == S.FREE and Game.rule("cushion") and not world.enemies.any(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead and e.engaged()): hp = minf(st.max_hp * .5, hp + 1.5 * dt); hp_changed.emit()

func _steps(dt: float) -> void:
	var s := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or s < .8 or state == S.ROLL: return
	_step += s * dt
	if _step > (.78 if s < 2.7 else (1.35 if s < 5.5 else 1.75)):
		_step = 0; Sfx.at("step", global_position, -10.0 + s * 1.1, .95)
		world.make_noise(global_position, (2.0 if s < 2.6 else (5.0 if s < 5.6 else 9.0)) * _quiet(), "step")

func _face(dt: float) -> void:
	var tgt := facing; var rate := 14.0
	var mi := _move_in(); var wish := Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, cam.yaw if cam else 0.0)
	if state == S.DRAW and lock_target and not _bow_shot: var d := lock_target.global_position - global_position; tgt = atan2(d.x, d.z); rate = 22.0
	elif aiming or state == S.DRAW: tgt = cam.yaw + PI; rate = 22.0
	elif state == S.ATTACK:
		if _t < _atk.su * .6:
			rate = 16.0
			var foe: Enemy = lock_target if lock_target else _mark_foe
			if foe and is_instance_valid(foe) and not foe.dead: var d := foe.global_position - global_position; tgt = atan2(d.x, d.z); rate = 20.0
			elif wish.length() > .3: tgt = atan2(wish.x, wish.z)
			else: tgt = cam.yaw + PI        # standing still, strike where the camera looks
		else: return
	elif state in [S.ROLL, S.BUSY]: return
	elif lock_target and not sprinting: var d := lock_target.global_position - global_position; tgt = atan2(d.x, d.z); rate = 12.0
	elif blocking or state == S.PARRY: tgt = cam.yaw + PI
	elif wish.length() > .15: tgt = atan2(wish.x, wish.z)
	facing = lerp_angle(facing, tgt, 1.0 - exp(-rate * dt))
	rotation.y = facing

func _pose(_dt: float) -> void:
	rotation.y = facing
	var lv := Vector3(velocity.x, 0, velocity.z).rotated(Vector3.UP, -facing)
	rig.motion(Vector2(lv.x, lv.z)); rig.combat = now() - _tense_t < 2.5 or lock_target != null or now() < 1.0 and world.in_combat()
	rig.position.y = _lag; rig.turn_rate = wrapf(facing - _face0, -PI, PI) / maxf(_dt, .001); _face0 = facing
	rig.aim_pitch = lerpf(rig.aim_pitch, cam.pitch if aiming and cam else 0.0, .35)
	if state == S.FREE:
		if blocking:
			if rig.action() not in ["Guarding", "GuardBlocked"]: rig.play("Guarding", -1, false, 0, true, 16)
		elif aiming:
			if rig.action() != "BowAiming": rig.play("BowAiming", -1, false, 0, true)
		elif rig.action() in ["Guarding", "BowAiming"]: rig.stop()
	elif state != S.DRAW and rig.action() == "BowAiming": rig.stop()
	rig.air_v = velocity.y; if _air and not rig.airborne: rig.leap(Vector2(velocity.x, velocity.z).length() / RUN)
	rig.airborne = _air
	if _air and velocity.y < -8.5 and not rig.acting(): rig.play("LightFalling", -1, true, 0, true, 4)
	elif not _air and rig.action() == "LightFalling": rig.stop(20)

# ---------------------------------------------------------------- roll, block, parry
func _roll() -> void:
	var mi := _move_in(); var d := Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, cam.yaw if cam else 0.0)
	if d.length() < .2: d = Vector3(0, 0, 1).rotated(Vector3.UP, cam.yaw if cam else 0.0)
	_roll_dir = d.normalized(); roll_origin = global_position; roll_start = now(); _roll_credit = false
	var dist := ROLL_DIST; _roll_time = ROLL_TIME
	if buffs.has("evasive_step"): dist *= 1.2; _roll_time /= 1.15; buffs.erase("evasive_step")
	_roll_speed = (dist - .28) / _roll_time; _dash = Vector3.ZERO
	_go(S.ROLL); facing = atan2(_roll_dir.x, _roll_dir.z)
	rig.play("Roll", _roll_time + .06, true, .05, false, 24); Sfx.at("cloth", global_position, -2); world.make_noise(global_position, 4.0 * _quiet(), "step")

func _parry() -> void:
	_parry_t = now(); _go(S.PARRY); rig.play("GuardParry", .42, false, .05, false, 26); Sfx.at("swing", global_position, -10, 1.25)

## Called once when an attack that would have struck the pre-dodge body has fully resolved without contact.
func credit_dodge() -> void:
	if _roll_credit: return
	_roll_credit = true; last_dodge = now()
	if Game.passive("combat_reflexes") and cds.get("reflex", 0.0) <= 0: _reflex = now(); cds["reflex"] = 12.0
	Game.count(wid(), "perfect_dodge"); Game.count("*", "perfect_dodge_all")
	_reward_mp(); Sfx.at("dodge", global_position, -4); event.emit("good", "Perfect Dodge")

func credit_evade() -> void: Game.count("*", "evades")

func _reward_mp() -> void: mp = minf(st.max_mp, mp + 3.0 * (1.0 + Game.mark_val("answer"))); hp_changed.emit()

## Enemy contact arrives here. Returns hit, block, parry or none.
func receive(from: Node3D, atk: Dictionary, point: Vector3, dir := Vector3.ZERO) -> String:
	if dead or state == S.BUSY and frozen: return "none"
	var to := (from.global_position - global_position) if is_instance_valid(from) else -dir
	if atk.has("arrow"): to = -dir if dir != Vector3.ZERO else to
	var cone := 150.0 if st.shield else 110.0
	var bow := wid() == "bow"
	var ba := now() - _block_t if blocking and not _block_used else 9.0
	var pa := now() - _parry_t if not bow and state == S.PARRY else 9.0
	var r := Rules.defend(ba, pa, atk, Rules.in_front(fwd(), to, 110.0), Rules.in_front(fwd(), to, cone) and not bow, Game.passive("parry_training"))
	if atk.has("mid"): Game.note(atk.who, atk.mid); last_foe = atk.who; last_src = atk.get("src", ""); last_mid = atk.mid
	if r.parry:
		last_parry = now(); _parry_t = NEVER
		Game.count(wid(), "parry"); Game.suffer("answer", 2.0 if r.perfect else 1.0)
		if r.perfect: Game.count(wid(), "perfect_parry"); Game.count("*", "perfect_parry_all"); _reward_mp()
		Sfx.at("parry", point, 2); world.fx(point, "parry", to.normalized()); _kick(-to, .5); _vibrate(.5, .12); world.hitstop(.11 if r.perfect else .07); if cam: cam.punch(4.0)
		event.emit("good", "Perfect Parry" if r.perfect else "Parry")
		if from is Enemy and not atk.has("arrow"): from.stun(Rules.STUN)
		return "parry"
	var dmg: float = float(atk.dmg) * Rules.armor_mult(st.ward if atk.get("bolt", false) else st.armor)
	if not r.block and _fresh_room and Game.rule("coat"): dmg *= .5
	if dmg > 0 and not r.block: _fresh_room = false
	if r.block:
		_block_used = true; _guarded = now()
		Game.count(wid(), "blocks")
		if r.perfect_block:
			Game.count("*", "perfect_block_all"); _reward_mp(); Sfx.at("perfect_block", point, 1); event.emit("good", "Perfect Block"); last_guard = now()
			if Game.passive("perfect_guard") and cds.get("perfect_guard", 0.0) <= 0: cds["perfect_guard"] = 10.0; r.mult = 0.0
		else: Sfx.at("block", point)
		if st.shield: Game.wear("off")
		if Game.rule("bulwark") and from is Enemy and not atk.has("arrow"): from.take(12.0, {"weapon": "", "status": true}, 1.0, from.mid())
		dmg *= r.mult; world.fx(point, "spark", to.normalized()); rig.play("GuardBlocked", .3, false, 0, false, 30); _kick(-to, .25); _vibrate(.3, .08)
	if atk.get("title_red", true): dmg *= 1.0 - Rules.title_sum(Game.cur().eq_titles, "reduce")
	if buffs.has("unbreakable"): dmg *= .5
	if buffs.has("spear_wall") and Rules.in_front(fwd(), to, 140): dmg *= .3
	if Game.cur().cls == "Vanguard" and state == S.ATTACK and _atk.get("heavy", false) and _t < _atk.su: dmg *= .85
	if buffs.has("ward") and dmg > 0:
		buffs.erase("ward"); Sfx.at("perfect_block", point, 0, 1.3); world.fx(point, "frost"); event.emit("good", "The ward breaks"); return "block"
	if dmg > 0: hurt(dmg, atk.get("src", "Unknown"), point, to)
	if atk.has("status") and not r.block: apply_status(atk.status)
	return "block" if r.block else "hit"

var _fresh_room := true              ## no blow taken since this room began
var _hits := 0
## Dragged off your feet, but never through a wall.
func yank(to: Vector3) -> void:
	var d := to - global_position; d.y = 0; for i in 6: move_and_collide(d / 6.0)
var last_guard := NEVER
var last_cause := ""
var last_foe := ""
var last_src := ""
var last_mid := ""

func hurt(dmg: float, cause: String, point := Vector3.ZERO, to := Vector3.ZERO) -> void:
	if dead or dmg <= 0: return
	if world.safe: event.emit("bad", "Struck. In the tower that costs %d HP." % roundi(dmg)); Sfx.at("hit_blunt", chest()); _kick(-to, .3); return
	if cause in ["The Ovens", "Burn"] and Game.rule("apron"): dmg *= .5
	if Game.rule("epaulette") and world.enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead and e.engaged() and e.global_position.distance_to(global_position) < 5.0).size() >= 2: dmg *= .88
	if cause in ["The Path of Thorns", "The Arrow Walk", "The Cask Run"]: dmg *= (1.0 - Game.mark_val("thorn")) * (1.0 - Rules.title_sum(Game.cur().eq_titles, "trap")); Game.suffer("thorn", dmg)
	elif cause in ["Poison", "Burn"]: Game.suffer("blood", dmg)
	else: dmg *= 1.0 - Game.mark_val("hide"); if dmg < hp: Game.suffer("hide", dmg)
	if Game.in_trial(): Game.profile.trial.hurt = float(Game.profile.trial.get("hurt", 0.0)) + dmg
	Game.stain(); hp -= dmg; _last_hit_t = now(); last_cause = cause
	for sl in ["head", "chest", "legs", "boots"]: Game.wear(sl)
	if state == S.HEAL: rig.play("ItemUseFail", .5, false); _go(S.FREE); event.emit("bad", "Interrupted. The potion is unspent.")
	if point != Vector3.ZERO: world.fx(point, "blood", to.normalized() + Vector3.UP * .4)
	if dmg > 1.0:
		Sfx.at("hit_wet", chest()); Sfx.at("voice_hurt", chest(), -4); _kick(-to, clampf(dmg / 30.0, .25, .9)); _vibrate(.7, .16)
		if state == S.FREE and not rig.acting(): rig.play("Hurt2", .3, false)
	event.emit("hurt", str(roundi(dmg)))
	if hp > 0 and hp < st.max_hp * .1 and Game.passive("second_wind") and cds.get("second_wind", 0.0) <= 0:
		cds["second_wind"] = 90.0; hp += st.max_hp * .15; event.emit("good", "Second Wind")
	if hp <= 0 and Game.rule("knot") and Game.spend_once("knot"): hp = 1.0; world.fx(chest(), "heal"); Sfx.at("perfect_block", chest(), 3, .7); event.emit("good", "The knot holds")
	hp_changed.emit()
	if hp <= 0.0: _die()

func _die() -> void:
	hp = 0; dead = true; _go(S.DEAD); _buf = ""; aiming = false; blocking = false; lock_target = null
	rig.play("Die1", 1.4, true, 0, true); Sfx.ui("death"); died.emit()

func apply_status(k: String) -> void:
	var d: float = Data.STATUS[k].dur * (1.0 - minf(.8, st.res + Game.mark_val("blood")))
	if statuses.has(k): statuses[k].left = maxf(statuses[k].left, d)
	else: statuses[k] = {"left": d, "tick": 1.0}

func _tick_status(dt: float) -> void:
	for k in statuses.keys():
		var s: Dictionary = statuses[k]; s.left -= dt
		if Data.STATUS[k].has("pct"):
			s.tick -= dt
			if s.tick <= 0: s.tick += 1.0; hurt(st.max_hp * Data.STATUS[k].pct, k.capitalize())
			if dead: return
		if s.left <= 0: statuses.erase(k)

func _kick(d: Vector3, a: float) -> void: if cam: cam.kick(d, a)
func _vibrate(s: float, t: float) -> void: if brain == null and Settings.using_pad: Input.start_joy_vibration(Settings.pad_id, s * .5 * Settings.v.vibration, s * Settings.v.vibration, t)

# ---------------------------------------------------------------- melee
func _swing(heavy: bool) -> void:
	var w := weapon(); var m: Dictionary = w.heavy if heavy else w.light[_alt % w.light.size()]; _alt += 1
	var a := m.duplicate(); a["dmg"] = w.dmg * (Data.HEAVY.dmg if heavy else 1.0); a["reach"] = w.reach
	a["su"] = w.su * (Data.HEAVY.su if heavy else 1.0); a["ac"] = w.ac; a["re"] = w.re * (Data.HEAVY.re if heavy else 1.0); a["heavy"] = heavy; a["id"] = "heavy" if heavy else "light"
	_strike(a)

## A blow struck in the air. Light keeps the arc of the jump; heavy throws the climber at the ground.
func _swing_air(heavy: bool) -> void:
	if wid() == "staff": _staff("heavy" if heavy else "light"); _air_done = true; return
	var w := weapon(); var a := {"clip": "AirHeavy" if heavy else "AirLight", "shape": "chop" if heavy else "arc", "a0": 40.0 if heavy else 60.0, "a1": -40.0 if heavy else -60.0}
	if wid() == "spear": a.shape = "thrust"
	a["dmg"] = w.dmg * (1.9 if heavy else 1.15); a["reach"] = w.reach + .15; a["su"] = minf(w.su, .30) * (.9 if not heavy else 1.0); a["ac"] = .18 if not heavy else .22; a["re"] = w.re * (.8 if not heavy else 1.25); a["heavy"] = heavy; a["id"] = "air_heavy" if heavy else "air_light"; a["air"] = true
	_air_done = true; _plunge = heavy; _strike(a)
	if heavy: velocity.y = maxf(velocity.y, 1.6); rig.hold_plunge = true

func _strike(a: Dictionary) -> void:
	var sp: float = st.aspd * (1.25 if buffs.has("blood_rush") else 1.0) * (1.12 if hp < st.max_hp * .5 and Game.rule("belt") else 1.0)
	a.su /= sp; a.ac /= sp; a.re = a.re / sp * (.85 if Game.passive("rapid_recovery") else 1.0)
	if buffs.has("long_reach"): a.reach *= 1.3
	a["mult"] = st.dmg_mult * _favor(); a["weapon"] = wid(); a["snap_weapon"] = st.weapon
	_atk = a; _hit = {}; _swing_done = false; _dash = Vector3.ZERO; _go(S.ATTACK); blocking = false
	_step_to = Vector3.ZERO; _mark_foe = null
	if not a.has("dash") and a.shape != "ring": _reach_for(a)
	rig.strike(a.clip, [a.su, a.ac, a.re], Vector2(velocity.x, velocity.z).length() < 1.0 or a.has("kind") or a.get("heavy", false))
	rig.trail(a.su, a.ac)

## A blow aimed roughly at somebody goes to them: the body turns that way and the leading foot closes the last stretch.
func _reach_for(a: Dictionary) -> void:
	var mi := _move_in(); var to := Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, cam.yaw if cam else 0.0)
	if to.length() < .3: to = Vector3(0, 0, -1).rotated(Vector3.UP, cam.yaw) if cam else fwd()
	var best: Enemy = lock_target; var bs := 1e9; var far: float = a.reach + 1.3
	if best == null:
		for e in world.enemies:
			if e.dead: continue
			var d := e.global_position - global_position; var L := Vector2(d.x, d.z).length() - e.radius
			if L > far or absf(d.y) > 1.8: continue
			var ang := absf(Rules.bearing(global_position, to, e.global_position)); if ang > 55.0: continue
			var s := L + ang * .03; if s < bs and world.los(chest(), e.mid()): bs = s; best = e
	_mark_foe = best; var t: float = a.su * .60 + a.ac * .35
	if best:
		var d := best.global_position - global_position; d.y = 0; var gap: float = d.length() - best.radius - RADIUS - a.reach * .42
		if gap > .05 and d.length() < far + best.radius: _step_to = d.normalized() * minf(gap, 1.15) / t
	elif mi.length() > .3: _step_to = to.normalized() * maxf(.45 / t, RUN * .5 * speed_mult())

func _attack(dt: float) -> void:
	# a plunging blow hangs at its lowest reach until the ground is there, then lands with everything behind it
	if _plunge and _air and _t > _atk.su + _atk.ac * .30: _t = _atk.su + _atk.ac * .30; _swing_done = true
	var a := _atk; var t := _t
	if t >= a.su and t - dt < a.su:
		Sfx.at("swing_heavy" if a.get("heavy", false) or a.weapon in ["hammer", "axe"] else "swing", chest(), -2)
		world.make_noise(global_position, weapon().noise * _quiet(), "swing")
		if a.has("dash"): _dash = fwd() * (a.dash / a.ac)
		if a.shape == "ring" or a.has("slam"): _slam_fx(a)
		if a.weapon != "practice": Game.wear("main", .03)
	if t >= a.su and t - dt < a.su + a.ac:
		var p0 := clampf((t - dt - a.su) / a.ac, 0, 1); var p1 := clampf((t - a.su) / a.ac, 0, 1)
		world.player_swing(self, a, p0, p1, _hit)
		if not _swing_done: _wall_clank(a, p1)
	if t >= a.su + a.ac: _dash = Vector3.ZERO
	if t >= a.su + a.ac and t - dt < a.su + a.ac: _resolve_swing()
	# the tail of a swing belongs to whoever acts first: dodge out of it early, chain out of it a little later
	var live: float = a.su + a.ac; var tail: float = (t - live) / maxf(a.re, .01)
	if t < a.su * .45 and not a.get("heavy", false) and not a.has("kind") and not _air and _take("roll"): _dash = Vector3.ZERO; _go(S.FREE); _roll(); return
	if tail > .30 and not _air:
		if _take("roll"): _dash = Vector3.ZERO; _go(S.FREE); _roll(); return
		if _held("block") and wid() != "bow" or _buf == "parry": _go(S.FREE); _free(); return
	if tail > .55 and (now() - _jump_buf <= .12 or _buf in ["light", "heavy", "skill0", "skill1", "skill2", "skill3"] and now() - _buf_t <= BUFFER): _dash = Vector3.ZERO; _go(S.FREE); _free(); return
	if t >= live + a.re: _dash = Vector3.ZERO; _go(S.FREE); _free()

func _slam_fx(a: Dictionary) -> void:
	var p: Vector3 = global_position + (fwd() * a.reach * .85 if a.shape != "ring" else Vector3.ZERO)
	world.fx(p + Vector3(0, .1, 0), "slam"); Sfx.at("slam", p, -3); _kick(Vector3.UP, .6)
	if a.shape == "ring": Fx.telegraph(world, global_position, a.reach, .12, Color(.9, .75, .5))

func _wall_clank(a: Dictionary, p: float) -> void:
	if a.shape == "ring": return
	var ang := deg_to_rad(lerpf(a.get("a0", 0.0), a.get("a1", 0.0), p)); var d := fwd().rotated(Vector3.UP, -ang)
	var h := world.ray(chest(), chest() + d * a.reach * .8)
	if not h.is_empty() and absf(h.normal.y) < .6 and chest().distance_to(h.position) < a.reach * .7:
		_swing_done = true; Sfx.at("stone_hit", h.position, -5); world.fx(h.position, "spark", h.normal)

func _resolve_swing() -> void:
	var n := 0; var kills := 0
	for e in _hit: if _hit[e] != null: n += 1; kills += 1 if _hit[e].killed else 0
	if n == 0: return
	var w: String = _atk.weapon
	if n >= 2: Game.count(w, "multi2")
	if n >= 3: Game.count(w, "multi3"); Game.feat("three")
	if kills >= 5: Game.count(w, "kill5")

## Outgoing damage to one enemy, from the launch snapshot.
func damage_to(e: Enemy, a: Dictionary, loc: float, extra := {}) -> float:
	var d: float = a.dmg * (st.spell_gear if a.has("spell") else a.mult)
	if loc > 1.0 and a.has("weak_mult"): loc = a.weak_mult
	if loc >= 1.5: loc += st.weak
	d *= loc * (1.0 + st.goblin)
	if hp < st.max_hp * .25: d *= 1.0 + Game.mark_val("brink")
	if buffs.has("hunters_mark"): d *= 1.2
	if a.get("execute", false) and e.hp < e.max_hp * .25: d *= 2.0
	if a.has("unseen") and not e.aware(): d *= 1.0 + a.unseen
	match Game.cur().cls:
		"Knight": if now() - last_parry < 2.0 or now() - last_guard < 2.0: d *= 1.1
		"Reaver": d *= 1.0 + minf(.15, .05 * extra.get("others", 0))
		"Sentinel": if extra.get("tip", false): d *= 1.1
	return d

## Mastery bookkeeping for a confirmed contact.
func on_hit(e: Enemy, a: Dictionary, info: Dictionary) -> void:
	var w: String = a.weapon
	if hp < st.max_hp * .25: Game.suffer("brink", 1.0)
	if info.unseen and info.get("weak", false): Game.suffer("hush", 1.0)
	if info.get("killed", false): Game.note(e.id, "kills")
	Game.count(w, "contacts"); Game.count(w, "damage", info.dealt)
	if now() - last_dodge < 1.0 or (roll_start > 0 and now() - roll_start < 1.0 + ROLL_TIME): Game.count(w, "after_dodge")
	if info.get("tip", false): Game.count(w, "tip_hits")
	if info.weak:
		Game.count(w, "weak_hits"); _streak += 1
		if e.boss: Game.count(w, "boss_weak")
		if _streak >= 5: Game.count(w, "weak_streak5")
	else: _streak = 0
	if info.moving: Game.count(w, "moving_hits")
	if not a.get("status", false) and Game.rule("cinder"): _hits += 1; if _hits % 4 == 0 and not e.dead: e._burn = 4.0; e._burn_tick = 1.0; world.fx(e.mid(), "ember")
	if e._was_stance and world.now - e._stance_end < 1.1: Game.feat("stance")
	if info.killed:
		Game.count(w, "kills"); _noswap += 1; Game.peak(w, "kills_noswap", _noswap)
		if info.unseen: Game.count(w, "unseen_kills")
		if e.boss: Game.count(w, "boss_kills")
	if a.get("id", "") == "staff_light": mp = minf(st.max_mp, mp + (4.0 if Game.cur().cls == "Mage" else 2.0)); hp_changed.emit()
	_kick(fwd(), .18 if info.dealt < 25 else .38); if cam: cam.punch(2.0 if info.dealt < 25 else 3.6)
	_vibrate(.35, .07)

# ---------------------------------------------------------------- bow
var _cast := {}
var _bow_shot := true

func _begin_draw(heavy: bool, skill := "") -> void:
	_bow_shot = true; _cast = Data.SKILLS[skill] if skill != "" else {}
	var w := weapon(); _go(S.DRAW); _draw_heavy = heavy; _draw_skill = skill; _draw_t = .001
	_draw_need = (Data.SKILLS[skill].su if skill != "" else w.su * (Data.HEAVY.su if heavy else 1.0)) / st.aspd
	rig.play("BowAiming", -1, false, 0, true, 14); Sfx.at("bow_draw", chest(), -6)

func _draw(dt: float) -> void:
	if _draw_t > 0:
		_draw_t += dt
		var p := clampf(_draw_t / _draw_need, 0, 1)
		if rig.weapon_node and rig.weapon_node.has_meta("string"): rig.weapon_node.get_meta("string").draw(p)
		if _take("roll"): _undraw(); _roll(); return
		var still := _bow_shot and _held("heavy" if _draw_heavy else "light") and _draw_skill == "" and _draw_t < 6.0
		if p >= 1.0 and not still: _loose()
	elif _t >= _atk.re: _go(S.FREE); _free()

func _undraw() -> void:
	_draw_t = 0
	if rig.weapon_node and rig.weapon_node.has_meta("string"): rig.weapon_node.get_meta("string").draw(0)

func aim_point() -> Vector3:
	var r := cam.aim_ray(); var o: Vector3 = r[0]; var d: Vector3 = r[1]
	o += d * maxf(0.0, (chest() - o).dot(d))
	var far := o + d * 60.0; var h := world.ray(o, far); var best: Vector3 = far if h.is_empty() else h.position
	for e in world.enemies:
		if e.dead: continue
		var c := Rules.seg_capsule(o, best, e.global_position, e.height, e.radius)
		if c[0] < e.radius: best = c[3]
	return best

func muzzle() -> Vector3: return global_position + Vector3(0, 1.45, 0) + fwd() * .35 - fwd().cross(Vector3.UP) * .12

func _loose() -> void:
	var w := weapon(); var a := {"dmg": w.dmg * (Data.HEAVY.dmg if _draw_heavy else 1.0), "mult": st.dmg_mult * _favor(), "weapon": "bow", "arrow": true, "re": w.re * (Data.HEAVY.re if _draw_heavy else 1.0) / st.aspd, "range": w.reach}
	var v := 38.0 if _draw_heavy else 34.0
	if not _cast.is_empty(): a.merge(_cast, true); a["mult"] = st.dmg_mult; a["weapon"] = "bow"; v = a.get("vel", v)
	if a.has("spell"): a["bolt"] = true; a["weapon"] = wid(); if not a.has("col"): a["col"] = Color(1, .45, .12)
	a["origin"] = global_position; a["re"] = a.re * (.85 if Game.passive("rapid_recovery") else 1.0)
	var from := muzzle()
	if wid() == "staff" and rig.weapon_node: from = rig.weapon_node.global_transform * Vector3(0, .9, 0)
	var h := world.ray(chest(), from)
	if not h.is_empty(): from = chest()
	var to := lock_target.mid() if lock_target and a.has("bolt") else aim_point()
	if a.get("kind", "") == "chain": _undraw(); _atk = a; _t = 0; _chain(a); return
	if a.get("kind", "") == "fall": _undraw(); _atk = a; _t = 0; _starfall(a, to); return
	Arrow.launch(world, from, Arrow.solve(from, to, v) if not a.has("bolt") else (to - from).normalized() * v, a, self, true)
	_undraw(); _atk = a; _t = 0
	if a.has("spell"): Sfx.at("fire_burst", from, -4 if a.dmg > 20 else -9, 1.0 if a.spell == "burn" else 1.5)
	else: rig.play("BowShoot", a.re, false, 0, false, 30); Sfx.at("bow_shoot", from)
	if not a.get("silent", false): world.make_noise(global_position, w.noise * _quiet(), "swing")
	Game.wear("main", .03)

# ---------------------------------------------------------------- skills
func skill_ready(id: String) -> String:
	var s: Dictionary = Data.SKILLS[id]
	if cds.get(id, 0.0) > 0: return "Not ready"
	if s.has("mp") and mp < s.mp * st.mp_cost: return "Not enough MP"
	if s.get("counter", false) and now() - last_parry > 2.0: return "Needs a parry first"
	return ""

func _use_skill(i: int) -> void:
	var id: String = Game.loadout()[i]
	if id == "" or id not in Game.cur().skills: return
	var why := skill_ready(id)
	if why != "": event.emit("bad", why); Sfx.ui("error", -10); return
	var s: Dictionary = Data.SKILLS[id].duplicate()
	if s.kind == "blink" and not _blink_ok(): event.emit("bad", "No room to step"); return
	if s.has("mp"): mp -= s.mp * st.mp_cost; hp_changed.emit()
	cds[id] = float(s.cd)
	match s.kind:
		"buff":
			buffs[s.buff] = s.dur; Sfx.at("cast", chest(), -5); world.fx(chest(), "gold"); rig.play("GuardParry", .4, false)
		"shot":
			if s.has("spell"): _cast_spell(id, s)
			else: _begin_draw(false, id)
		"chain", "fall": _cast_spell(id, s)
		"blink": _blink()
		_:
			if s.has("spell"): world.fx(global_position + Vector3(0, .5, 0), "frost")
			s["shape"] = s.kind; s["id"] = id; s["heavy"] = s.su >= .5; _strike(s)
	hp_changed.emit()

func _cast_spell(id: String, s: Dictionary) -> void:
	_go(S.DRAW); _draw_heavy = false; _draw_skill = id; _draw_t = .001; _draw_need = s.su / st.aspd; _bow_shot = false; _cast = s
	rig.strike("ThrowR", [_draw_need, .10, s.re], false); Sfx.at("cast", chest(), -3 if s.su > .4 else -9, 1.0 if s.su > .4 else 1.35)

## Staff light and heavy: free bolts, and a burst that costs a little MP.
func _staff(k: String) -> void:
	var s: Dictionary = Data.CASTS[k].duplicate(); s["kind"] = "bolt"; s["id"] = "staff_" + k
	if s.has("mp"):
		if mp < s.mp * st.mp_cost: event.emit("bad", "Not enough MP"); Sfx.ui("error", -10); return
		mp -= s.mp * st.mp_cost; hp_changed.emit()
	_cast_spell("", s)

func _chain(a: Dictionary) -> void:
	var from := rig.weapon_node.global_transform * Vector3(0, .9, 0) if rig.weapon_node else muzzle(); var hit := {}; var at := from; var n := 0
	while n < 3:
		var best: Enemy = lock_target if n == 0 and lock_target and lock_target.global_position.distance_to(global_position) < a.reach else null; var bd := 1e9
		if best == null:
			for e in world.enemies:
				if e.dead or hit.has(e): continue
				var L := e.mid().distance_to(at)
				if L > (a.reach if n == 0 else 6.0) or not world.los(at, e.mid()) or n == 0 and not Rules.in_front(fwd(), e.global_position - global_position, 100): continue
				if L < bd: bd = L; best = e
		if best == null: break
		hit[best] = true; world.lightning(at, best.mid()); world.resolve_hit(best, a, false, best.mid(), global_position, {"moving": false}); best.slow(.2, 3.0); at = best.mid(); n += 1
	Sfx.at("fire_burst", from, 0, 1.9); Sfx.at("parry", at, -10, 1.6)
	if n == 0: event.emit("bad", "Nothing in reach")

func _starfall(a: Dictionary, to: Vector3) -> void:
	var g := world.ray(to + Vector3(0, .5, 0), to + Vector3(0, -8, 0), 1); var c: Vector3 = g.position if not g.is_empty() else to
	Fx.telegraph(world, c, a.reach, a.delay, Color(.5, .8, 1)); var w := world
	var tw := world.create_tween(); tw.tween_interval(a.delay)      # tied to the place, so leaving it calls the star off
	tw.tween_callback(func() -> void:
		if not is_instance_valid(w) or not is_instance_valid(self): return
		w.fx(c + Vector3(0, .2, 0), "slam"); w.fx(c + Vector3(0, .3, 0), "frost"); w.lightning(c + Vector3(0, 7, 0), c); Sfx.at("slam", c, 2); w.splash(self, a, c, a.reach))

func _blink_dir() -> Vector3:
	var mi := _move_in(); var d := Vector3(mi.x, 0, mi.y).rotated(Vector3.UP, cam.yaw)
	return d.normalized() if d.length() > .2 else fwd()
func _blink_ok() -> bool: return not test_move(global_transform.translated(Vector3(0, .1, 0)), _blink_dir() * 1.2)
func _blink() -> void:
	var d := _blink_dir(); var far := 0.0; var xf := global_transform.translated(Vector3(0, .25, 0)); var step := .25
	while far < 4.5 and not test_move(xf.translated(d * far), d * step):
		if world.ray(global_position + d * (far + step) + Vector3(0, .5, 0), global_position + d * (far + step) + Vector3(0, -2.5, 0), 1).is_empty(): break
		far += step
	world.fx(chest(), "frost"); Sfx.at("dodge", chest(), 0, 1.3); global_position += d * far; reset_physics_interpolation(); world.fx(chest(), "frost"); facing = atan2(d.x, d.z); roll_origin = global_position; _go(S.FREE)

# ---------------------------------------------------------------- potion, swap
func _begin_heal() -> void:
	var c := Game.cur(); var id: String = c.get("sel_potion", "health")
	if c.potions[id] <= 0:
		for k in Data.POTION_ORDER: if c.potions[k] > 0: id = k; break
	if c.potions[id] <= 0: event.emit("bad", "No potions left"); Sfx.ui("error", -10); return
	var p: Dictionary = Data.POTIONS[id]
	if (not p.has("hp") or hp >= st.max_hp - .01) and (not p.has("mp") or mp >= st.max_mp - .01): event.emit("bad", "Already full"); return
	_drink = id; _go(S.HEAL); rig.play("UsePotion", 1.2, false)

func _heal() -> void:
	if _t < 1.1: return
	var p: Dictionary = Data.POTIONS[_drink]; Game.cur().potions[_drink] -= 1
	var more := 1.25 if Game.rule("wick") else 1.0; hp = minf(st.max_hp, hp + p.get("hp", 0.0) * more); mp = minf(st.max_mp, mp + p.get("mp", 0.0) * more)
	Game.run("potion", 1); Sfx.at("heal", chest(), -3); world.fx(chest(), "heal"); hp_changed.emit(); _go(S.FREE)

func _begin_swap() -> void:
	if not Game.swap_weapon(): event.emit("bad", "No prepared weapon"); return
	_go(S.SWAP); _noswap = 0; _streak = 0; _undraw(); refresh_gear(); rig.play("WeaponChange_hip", Data.SWAP_TIME, false); Sfx.at("clang", chest(), -12); hp_changed.emit()

func encounter_done() -> void:
	if hp > 0 and hp < st.max_hp * .25: Game.count("*", "low_finishes")
