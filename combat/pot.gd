class_name Pot
extends Node3D
## A clay pot full of fire, thrown in an arc. It lands, the fuse burns, it goes off. Hit it first and it becomes your pot.
var world: World; var atk := {}; var from: Node3D; var vel := Vector3.ZERO; var fuse := 1.05; var landed := false; var mine := false; var blast := 2.1
# read by World.player_swing, which treats this like any other thing that can be struck
var dead := false; var radius := .34; var height := .6; var velocity := Vector3.ZERO; var def := {}
var _mark: Node3D; var _l: OmniLight3D; var _spark := 0.0
static func throw(w: World, a: Vector3, to: Vector3, atk_: Dictionary, who: Node3D) -> Pot:
	var p := Pot.new(); p.world = w; p.atk = atk_; p.from = who; w.add_child(p); p.global_position = a
	var t := clampf(a.distance_to(to) / 11.0, .45, 1.1); p.vel = (to - a) / t; p.vel.y = (to.y + .2 - a.y) / t + .5 * 14.0 * t
	var m := MeshInstance3D.new(); m.mesh = Loose._mesh("pot"); m.scale = Vector3.ONE * .8; m.position.y = -.2; p.add_child(m); p._l = OmniLight3D.new(); p._l.light_color = Color(1, .55, .2); p._l.omni_range = 3.2; p._l.light_energy = 1.2; p._l.shadow_enabled = false; p._l.position.y = .35; p.add_child(p._l)
	w._dummies.append(p); Sfx.at("swing", a, -2, 1.3); return p
func _exit_tree() -> void: if is_instance_valid(world): world._dummies.erase(self)
func mid() -> Vector3: return global_position + Vector3(0, .1, 0)
func _physics_process(dt: float) -> void:
	if dead: return
	_spark -= dt; _l.light_energy = 1.0 + sin(fuse * 40) * .5
	if _spark <= 0: _spark = .16; world.fx(global_position + Vector3(0, .35, 0), "spark")
	if not landed or mine:
		vel.y -= 14.0 * dt; var a := global_position; var b := a + vel * dt; var h := world.ray(a, b)
		if mine:
			for e in world.enemies: if not e.dead and Rules.seg_capsule(a, b, e.global_position, e.height, e.radius)[0] < e.radius + .3: global_position = b; _go(.0); return
		if not h.is_empty():
			global_position = h.position + h.normal * .2
			if h.normal.y > .6:
				if not landed: landed = true; Sfx.at("stone_hit", global_position, -4, 1.4); _mark = Fx.telegraph(world, global_position - Vector3(0, .18, 0), blast, fuse, Color(1, .45, .12))
				vel = Vector3(vel.x * .35, 0, vel.z * .35) if not mine else Vector3(vel.x * .8, 0, vel.z * .8)
			else: vel = vel.bounce(h.normal) * .3
		else: global_position = b
		rotation.x += vel.length() * dt * (.8 if not landed else .0)
	if landed or mine:
		fuse -= dt
		if fuse <= 0: _go(0.0)
	if global_position.y < -20: queue_free()
## Knocked away by the player: it keeps its fuse and changes owner.
func struck(a: Dictionary, pt: Vector3) -> void:
	if dead: return
	mine = true; landed = true; fuse = maxf(fuse, .55); if _mark and is_instance_valid(_mark): _mark.queue_free()
	var f := world.player.fwd(); var best := 9.0; var aim := f
	for e in world.enemies:   # a small, honest pull toward whoever is already in front
		var d: Vector3 = e.global_position - global_position; d.y = 0
		if not e.dead and d.length() < best and d.normalized().dot(f) > .8: best = d.length(); aim = d.normalized()
	vel = aim * (13.0 if a.get("heavy", false) else 10.5) + Vector3.UP * 2.6; Sfx.at("clang", pt, 0, 1.2); world.fx(pt, "spark"); world.player.event.emit("good", "Returned")
func _go(d: float) -> void:
	if dead: return
	dead = true; if _mark and is_instance_valid(_mark): _mark.queue_free()
	Blast.make(world, Vector3(global_position.x, global_position.y - .15, global_position.z), blast, d, atk, from if is_instance_valid(from) else null, "fire", mine); queue_free()
