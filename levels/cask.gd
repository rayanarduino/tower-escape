class_name Cask
extends Node3D
## A full barrel, rolling. Step out of its way, jump it, block it or break it.
var world: World; var dir := Vector3.BACK; var speed := 6.0; var atk := {}; var from: Node3D; var life := 30.0; var _hit := false; var _m: Node3D; var _snd := 0.0
var dead := false; var radius := .44; var height := .88; var velocity := Vector3.ZERO; var def := {}
static func roll(w: World, p: Vector3, d: Vector3, sp: float, a: Dictionary, who: Node3D = null, range_ := 30.0) -> Cask:
	var c := Cask.new(); c.world = w; c.dir = d.normalized(); c.speed = sp; c.atk = a; c.from = who; c.life = range_; w.add_child(c); c.global_position = p + Vector3(0, .42, 0); c.rotation.y = atan2(c.dir.x, c.dir.z)
	c._m = Node3D.new(); c.add_child(c._m); var b := Kit.prop("barrel", Vector3.ZERO); var h := Node3D.new(); h.rotation_degrees.z = 90; h.add_child(b); b.position = Vector3(0, -.49, 0); c._m.add_child(h); w._dummies.append(c); return c
func _exit_tree() -> void: if is_instance_valid(world): world._dummies.erase(self)
func mid() -> Vector3: return global_position
func _physics_process(dt: float) -> void:
	if dead: return
	var step := dir * speed * dt; var h := world.ray(global_position, global_position + dir * (radius + speed * dt)); velocity = dir * speed; life -= speed * dt
	if not h.is_empty() or life <= 0: smash(); return
	global_position += step; _m.rotate_x(speed * dt / radius); _snd -= dt; var p := world.player
	if _snd <= 0 and p and p.global_position.distance_to(global_position) < 14: _snd = .34; Sfx.at("stone_hit", global_position, -14, .55)
	if p and not p.dead and not _hit:
		var d := p.global_position - global_position; var up := d.y + .42; d.y = 0; var along := absf(d.dot(dir)); var side := absf(d.dot(dir.cross(Vector3.UP)))
		if along < radius + p.RADIUS * .8 and side < .42 + p.RADIUS * .8 and up < .74: _hit = true; var r := p.receive(from if is_instance_valid(from) else self, atk, p.global_position + Vector3(0, .6, 0), dir); if r != "none": smash(); return
	for e in world.enemies:
		if e.dead or e == from: continue
		var q := e.global_position - global_position; q.y = 0
		if q.length() < radius + e.radius: e.take(minf(float(atk.dmg) * 1.4, 30.0), {"weapon": "", "dot": true}, 1.0, e.mid()); smash(); return
func struck(_a: Dictionary, pt: Vector3) -> void: world.fx(pt, "dust"); world.player.event.emit("good", "Broken"); smash()
func smash() -> void:
	if dead: return
	dead = true; Sfx.at("creak", global_position, 0, 1.5); Sfx.at("hit_blunt", global_position, -2, .9); world.fx(global_position, "dust")
	for i in 6:
		var m := MeshInstance3D.new(); m.mesh = LevelKit._box_mesh(Vector3(.10, .04, .42)); m.material_override = Loose._paint(Color("8a5a38")); world.add_child(m); m.global_position = global_position + Vector3(randf_range(-.3, .3), randf_range(-.2, .3), randf_range(-.3, .3)); m.rotation = Vector3(randf(), randf(), randf()) * TAU
		var t := m.create_tween(); t.set_parallel(); t.tween_property(m, "position", m.position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) - Vector3(0, m.position.y - .04, 0), .45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(m, "scale", Vector3.ONE * .01, .4).set_delay(2.2); t.chain().tween_callback(m.queue_free)
	queue_free()

## The slope they come down. One lane is always clear, and the order repeats, so it can be learned.
class Run extends Node3D:
	var world: World; var z0 := 0.0; var z1 := 0.0; var cx := 0.0; var beat := 2.0; var sp := 6.5; var order: Array = []; var _t := 0.0; var _i := 0; var on := true; const LANE := [-2.3, 0.0, 2.3]
	func _physics_process(dt: float) -> void:
		var p := world.player
		if p == null or p.global_position.z > z0 + 9.0 or p.global_position.z < z1 + 1.5: return
		_t += dt
		if _t < beat: return
		_t = 0.0; var free_: int = order[_i % order.size()]; _i += 1; Sfx.at("creak", Vector3(cx, 1.5, z1), -4, .8)
		for k in 3: if k != free_: Cask.roll(world, Vector3(cx + LANE[k], 0, z1 + .9), Vector3.BACK, sp, {"dmg": 14, "src": "The Cask Run", "parry": false}, null, z0 - z1 + 2.5)
