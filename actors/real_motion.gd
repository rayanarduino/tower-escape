class_name RealMotion
extends RefCounted
## Small life on top of the game's own animation, for realistic bodies only: breath, a shift of weight, heads and eyes that follow, a cape that ripples.
## It never touches timing, reach or the weapon hand's path, so a fight reads and lands exactly as before.
static func step(r: Rig, dt: float) -> void:
	var gob: bool = r.get_meta("real") == "goblin"; var t: float = r.get_meta("life", randf() * 9.0) + dt; r.set_meta("life", t); var calm := 1.0 - maxf(r._full, r._upper); var sp := minf(r._loco.length(), 1.5); var effort := lerpf(r.get_meta("effort", 0.0), clampf(sp * .7 + (1.0 - calm), 0, 1), 1.0 - exp(-.8 * dt)); r.set_meta("effort", effort)
	var puff: float = r.get_meta("puff", 0.0) + dt * (1.5 if not gob else 2.3) * (1.0 + effort * 1.3); r.set_meta("puff", puff); var b := sin(puff) * (.010 + .014 * effort) * (1.5 if gob else 1.0) * (.35 + .65 * calm); var s := r.skel
	if r.human: # the chest carries the sword arm, so a player's breath shows in the neck alone
		_turn(s, "Neck", Basis(Vector3.RIGHT, -b * .8))
	else:
		_turn(s, "UpperChest", Basis(Vector3.RIGHT, -b)); _turn(s, "Neck", Basis(Vector3.RIGHT, b * .8)); var idle := calm * (1.0 - minf(sp * 3.0, 1.0)); if idle > .05: _turn(s, "Spine", Basis(Vector3.BACK, sin(t * .55) * .022 * idle) * Basis(Vector3.UP, sin(t * .37 + 2.0) * .035 * idle))
		_watch(r, dt, calm)
	if r.has_meta("cape"): (r.get_meta("cape") as MeshInstance3D).set_instance_shader_parameter("wind", clampf(r._sway * .62, .10, 1.0)); _drape(r, dt)
static func _turn(s: Skeleton3D, bone: String, q: Basis) -> void: # about the body's own axes, wherever the bone points
	var i := s.find_bone(bone); var g := s.get_bone_global_pose(i).basis; var p := s.get_bone_global_pose(s.get_bone_parent(i)).basis; s.set_bone_pose_rotation(i, (p.orthonormalized().inverse() * q * g.orthonormalized()).get_rotation_quaternion())
## A goblin that has seen you keeps its eyes on you.
static func _watch(r: Rig, dt: float, calm: float) -> void:
	var e := r.get_parent() as Enemy; var want := Vector2.ZERO; var w := 0.0
	if e and not e.dead and e.aware() and e.world and e.world.player:
		var l: Vector3 = r.global_transform.affine_inverse() * (e.world.player.global_position + Vector3(0, 1.5, 0)) - Vector3(0, 1.5, 0); var yaw := atan2(l.x, l.z); if absf(yaw) < 1.9: want = Vector2(clampf(yaw, -.95, .95), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -.35, .35)); w = .35 + .65 * calm
	var v: Vector3 = r.get_meta("gaze", Vector3.ZERO); v = v.lerp(Vector3(want.x, want.y, w), 1.0 - exp(-7.0 * dt)); r.set_meta("gaze", v)
	if v.z > .01: var q := Basis(Vector3.UP, v.x * v.z); var p := Basis(Vector3.RIGHT, v.y * v.z); _turn(r.skel, "Neck", Basis(Vector3.UP, v.x * v.z * .35) * Basis(Vector3.RIGHT, v.y * v.z * .35)); _turn(r.skel, "Head", q.slerp(Basis(), .40) * p.slerp(Basis(), .40))
## The cape is pushed out by whichever leg is behind, so it folds over a lunge instead of cutting through it.
static func _drape(r: Rig, dt: float) -> void:
	var pv := (r.get_meta("cape") as Node3D).get_parent() as Node3D; var root := Vector3(0, 1.478, -.128); var need := 0.0
	for sd in ["Left", "Right"]:
		var k := r.skel.get_bone_global_pose(r.skel.find_bone(sd + "LowerLeg")).origin; var f := r.skel.get_bone_global_pose(r.skel.find_bone(sd + "Foot")).origin; var h := r.skel.get_bone_global_pose(r.skel.find_bone(sd + "UpperLeg")).origin
		for q: Vector3 in [h.lerp(k, .6), k, k.lerp(f, .35), k.lerp(f, .7), f]: var d := root.y - q.y; if d > .35 and d < 1.22: need = maxf(need, atan2(-q.z + .215 - (.150 + .175 * pow(minf(d / 1.02, 1.0), .72)), d))
	var a: float = lerpf(r.get_meta("push", 0.0), need, 1.0 - exp(-(22.0 if need > r.get_meta("push", 0.0) else 7.0) * dt)); r.set_meta("push", a); pv.rotate_object_local(Vector3.RIGHT, a)
