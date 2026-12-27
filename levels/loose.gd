class_name Loose
extends RigidBody3D
## Small things with weight. They can be shoved, knocked over and broken.
const KIND := {
	"crate": {"mass": 14.0, "hp": 2, "size": Vector3(.8, .8, .8), "prop": "crate", "col": Color("9a6a42")},
	"barrel": {"mass": 18.0, "hp": 2, "size": Vector3(.35, .98, .35), "prop": "barrel", "col": Color("8a5a38")},
	"pot": {"mass": 5.0, "hp": 1, "size": Vector3(.26, .58, .26), "col": Color("c46a44")},
	"basket": {"mass": 3.5, "hp": 1, "size": Vector3(.32, .42, .32), "col": Color("d0a860")},
}
var kind := "crate"; var hp := 1; var dead := false; var radius := .42; var height := .9; var velocity := Vector3.ZERO; var def := {}; var world: World; var _hit_t := -9.0
static func make(w: World, k: String, p: Vector3, yaw := 0.0) -> Loose:
	var l := Loose.new(); l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; l.kind = k; l.world = w; var d: Dictionary = KIND[k]; l.hp = d.hp; l.mass = d.mass; var s: Vector3 = d.size; l.height = s.y; l.radius = s.x * .5 if k == "crate" else s.x
	l.collision_layer = 4; l.collision_mask = 1 | 2 | 4 | 16 | 32; l.continuous_cd = false; l.linear_damp = .5; l.angular_damp = 1.6; var pm := PhysicsMaterial.new(); pm.friction = .75; pm.bounce = .08; l.physics_material_override = pm
	var c := CollisionShape3D.new()
	if k == "crate": var b := BoxShape3D.new(); b.size = s; c.shape = b
	else: var y := CylinderShape3D.new(); y.radius = s.x; y.height = s.y; c.shape = y
	l.add_child(c); var m: MeshInstance3D
	if d.has("prop"): m = Kit.prop(d.prop, Vector3(0, -s.y / 2, 0))
	else: m = MeshInstance3D.new(); m.mesh = _mesh(k); m.position.y = -s.y / 2
	m.visibility_range_end = 70.0; l.add_child(m); w.kit.room.add_child(l); l.position = p + Vector3(0, s.y / 2 + .02, 0); l.rotation.y = yaw; l.can_sleep = true; l.sleeping = true; w._dummies.append(l); return l
static var _ms := {}
static func _mesh(k: String) -> Mesh:
	if not _ms.has(k):
		var t := TownMesh.new(); var c: Color = KIND[k].col
		if k == "pot": t.cone(Vector3.ZERO, .15, .26, .26, c, 12, false); t.cone(Vector3(0, .26, 0), .26, .15, .20, c.lightened(.06), 12, false); t.cone(Vector3(0, .46, 0), .15, .19, .10, c.darkened(.1), 12); t.cone(Vector3(0, .555, 0), .16, .16, .01, Color("4a2c20"), 12); t.blob(Vector3(0, .62, 0), .17, Color("6fae52"), 7); t.blob(Vector3(.08, .74, .05), .06, Color("e2607a"), 5); t.blob(Vector3(-.07, .72, -.04), .06, Color("f2c14e"), 5)
		else:
			t.cone(Vector3.ZERO, .24, .32, .34, c, 12, false); t.cone(Vector3(0, .32, 0), .34, .34, .05, c.darkened(.15), 12)
			for i in 3: t.cone(Vector3(0, .06 + i * .10, 0), .262 + i * .022, .266 + i * .022, .03, c.darkened(.2), 12, false)
			for i in 8: t.blob(Vector3(cos(i * 2.4) * .16, .40 + (i % 3) * .03, sin(i * 2.4) * .16), .10, [Color("d9493f"), Color("f0a83c"), Color("7bb04f")][i % 3], 6)
		_ms[k] = t.done()
	return _ms[k]
func mid() -> Vector3: return global_position
## Shoved by a body walking into it.
func shove(dir: Vector3, speed: float) -> void:
	dir.y = 0; if dir.length() < .01: return
	sleeping = false; var want := dir.normalized() * minf(speed, 3.2); var dv := want - Vector3(linear_velocity.x, 0, linear_velocity.z); if dv.dot(want) > 0: apply_impulse(dv * mass * .32, Vector3(0, height * .12, 0))
func struck(a: Dictionary, pt: Vector3) -> void:
	if dead: return
	var d: Vector3 = global_position - world.player.global_position; d.y = 0; sleeping = false; apply_impulse((d.normalized() * 3.4 + Vector3.UP * 1.6) * mass * (1.35 if a.get("heavy", false) else 1.0), pt - global_position); apply_torque_impulse(Vector3(d.z, .3, -d.x) * mass * .12)
	hp -= 2 if a.get("heavy", false) or a.get("weapon", "") in ["hammer", "axe"] else 1; Sfx.at("hit_blunt" if kind != "pot" else "stone_hit", pt, 0, 1.1 if kind != "pot" else 1.5); world.fx(pt, "dust")
	if hp <= 0: smash.call_deferred(d.normalized())
func smash(dir: Vector3) -> void:
	if dead: return
	Game.tally("broken")
	dead = true; world._dummies.erase(self); var c: Color = KIND[kind].col; Sfx.at("stone_hit" if kind == "pot" else "creak", global_position, 2, 1.6)
	for i in 7:
		var r := RigidBody3D.new(); r.collision_layer = 0; r.collision_mask = 1; r.mass = .6; var m := MeshInstance3D.new(); var s := Vector3(.10, .05, randf_range(.25, .5)) if kind in ["crate", "barrel"] else Vector3(.12, .04, .14); m.mesh = LevelKit._box_mesh(s); m.material_override = Kit.mat("wood") if kind in ["crate", "barrel"] else _paint(c); r.add_child(m); var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; r.add_child(cs)
		get_parent().add_child(r); r.global_position = global_position + Vector3(randf_range(-.2, .2), randf_range(-.1, .3), randf_range(-.2, .2)); r.rotation = Vector3(randf(), randf(), randf()) * TAU; r.linear_velocity = dir * randf_range(1, 3.5) + Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 3.5), randf_range(-1.5, 1.5)); r.angular_velocity = Vector3(randf(), randf(), randf()) * 9
		var t := r.create_tween(); t.tween_interval(4.0 + randf()); t.tween_property(m, "scale", Vector3.ONE * .01, .4); t.tween_callback(r.queue_free)
	queue_free()
static func _paint(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; Kit.toon(m); return m
