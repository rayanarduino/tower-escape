class_name CameraRig
extends Node3D
## Collision-aware third-person camera. Runs at display rate on the interpolated player position.

var player: Player
var cam: Camera3D
var yaw := 0.0
var pitch := -.18
var _dist := 4.0
var _pivot := Vector3.ZERO
var _fov := 72.0
var _shake := 0.0
var _shake_dir := Vector3.ZERO
var _aim := 0.0
var _snapped := false
var override_xf: Variant = null     ## set during reveals
var _ov := 0.0

func _ready() -> void:
	top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam = Camera3D.new(); cam.near = .08; cam.far = 1900.0 if get_parent() is CityParts else 160.0; add_child(cam); cam.current = true

func look(d: Vector2) -> void:
	yaw = wrapf(yaw - d.x, -PI, PI); pitch = clampf(pitch - d.y, -1.15, .95)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and player and player.brain == null:
		var s: float = .0024 * Settings.v.sens * (Settings.v.aim_sens if player.aiming else 1.0)
		look(Vector2(e.relative.x * s, e.relative.y * s * (-1.0 if Settings.v.invert_y else 1.0)))

var _flicked := false
## Controller aim help: the view slows as it crosses an enemy and leans a little toward it. It never aims for you.
func _near_aim() -> Array:
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var best: Enemy = null; var ba := 7.0
	for e in player.world.enemies:
		if e.dead or e.global_position.distance_to(player.global_position) > 26: continue
		var d := e.mid() - _eye; var a := rad_to_deg((-b.z).angle_to(d))
		if a < ba and player.world.los(_eye, e.mid()): ba = a; best = e
	return [best, ba]
func _friction() -> float:
	if not player.aiming or not Settings.using_pad or not Settings.v.aim_assist: return 1.0
	var n := _near_aim(); return 1.0 if n[0] == null else lerpf(.45, 1.0, clampf(n[1] / 7.0, 0, 1))
func _assist(dt: float) -> void:
	var n := _near_aim()
	if n[0] == null or n[1] < .4: return
	var d: Vector3 = n[0].mid() - _eye; var k := 1.0 - exp(-1.6 * dt); yaw = lerp_angle(yaw, atan2(-d.x, -d.z), k); pitch = lerpf(pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)

func kick(dir: Vector3, amount: float) -> void:
	if amount > _shake: _shake = minf(amount, 1.0); _shake_dir = dir.normalized()

## A quick push of the lens toward the blow.
func punch(deg: float) -> void: _punch = maxf(_punch, deg)
var _punch := 0.0
func snap() -> void: _snapped = false

## The aim ray ignores shake, so impulses can never move the shot.
func aim_ray() -> Array:
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	return [_eye, -b.z]
var _eye := Vector3.ZERO
var _lift := 0.0

func _process(dt: float) -> void:
	if player == null: return
	if player.brain == null and not get_tree().paused:
		var st := Vector2(Input.get_joy_axis(Settings.pad_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(Settings.pad_id, JOY_AXIS_RIGHT_Y)); var dz: float = Settings.v.deadzone
		if player.lock_target and not player.aiming:
			if absf(st.x) > .75 and not _flicked: _flicked = true; player.flick_lock(signf(st.x))
			elif absf(st.x) < .35: _flicked = false
		elif st.length() > dz:
			var m := (st.length() - dz) / (1.0 - dz); st = st.normalized() * m * m
			look(Vector2(st.x, st.y * .72 * (-1.0 if Settings.v.invert_y else 1.0)) * 3.6 * dt * Settings.v.pad_sens * (Settings.v.aim_sens if player.aiming else 1.0) * _friction())
		if player.aiming and Settings.using_pad and Settings.v.aim_assist: _assist(dt)
	var pp := player.get_global_transform_interpolated().origin
	var tgt := pp + Vector3(0, 1.52, 0)
	if not _snapped: _pivot = tgt; _snapped = true; _dist = 4.0
	_pivot.x = lerpf(_pivot.x, tgt.x, 1.0 - exp(-30.0 * dt)); _pivot.z = lerpf(_pivot.z, tgt.z, 1.0 - exp(-30.0 * dt)); _pivot.y = lerpf(_pivot.y, tgt.y, 1.0 - exp(-13.0 * dt))
	var lk := player.lock_target
	if lk and is_instance_valid(lk) and not player.aiming:
		var d := lk.get_global_transform_interpolated().origin + Vector3(0, lk.height * .55, 0) - _pivot
		var flat := Vector2(d.x, d.z).length()
		if flat > .9:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-9.0 * dt))
			pitch = lerpf(pitch, clampf(atan2(d.y, flat) - .20, -.7, .25), 1.0 - exp(-6.0 * dt))
	_aim = move_toward(_aim, 1.0 if player.aiming else 0.0, dt / .12)
	var a := smoothstep(0, 1, _aim)
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	var side: float = lerpf(Settings.v.shoulder, .62, a)
	var want := lerpf(4.0, 1.9, a)
	var sp := get_world_3d().direct_space_state
	var shoulder := _cast(sp, _pivot, _pivot + b.x * side)
	var full := shoulder + b.z * want
	var got := _cast(sp, shoulder, full).distance_to(shoulder)
	_dist = got if got < _dist else lerpf(_dist, got, 1.0 - exp(-dt / .06))
	_eye = shoulder + b.z * _dist
	# backed against a wall: rise and look over the shoulder instead of losing the character
	var tight := (1.0 - a) * smoothstep(2.3, .9, _dist); _lift = lerpf(_lift, tight, 1.0 - exp(-10.0 * dt))
	var cb := b
	if _lift > .01: _eye = _cast(sp, _eye, _eye + Vector3.UP * .75 * _lift); cb = b * Basis(Vector3.RIGHT, -.30 * _lift)
	var fx := 0.0
	if _shake > 0:
		_shake = maxf(0, _shake - dt * 5.0); fx = sin(_shake * 26.0) * _shake * .05 * float(Settings.v.shake)
	cam.global_transform = Transform3D(cb, _eye + _shake_dir * fx)
	var spr := 4.0 if player.sprinting else 0.0
	_fov = lerpf(_fov, lerpf(float(Settings.v.fov) + spr, 48.0, a), 1.0 - exp(-14.0 * dt)); _punch = move_toward(_punch, 0.0, dt * 22.0); cam.fov = _fov - _punch * float(Settings.v.shake)
	_ov = move_toward(_ov, 1.0 if override_xf != null else 0.0, dt / .6)
	if _ov > 0 and _last_ov != null or override_xf != null:
		if override_xf != null: _last_ov = override_xf
		cam.global_transform = cam.global_transform.interpolate_with(_last_ov, smoothstep(0, 1, _ov))
	player.rig.visible = cam.global_position.distance_to(_pivot) > .62 or _ov > .3
var _last_ov: Variant = null

func _cast(sp: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Vector3:
	if a.is_equal_approx(b): return a
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = .22; q.shape = s; q.collision_mask = 17 | 128; q.transform.origin = a; q.motion = b - a
	var r := sp.cast_motion(q)
	return a + (b - a) * maxf(r[0] - .01, 0)
