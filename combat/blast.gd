class_name Blast
extends Node3D
## A circle on the floor, a short wait, then one blow to everything inside it. The circle is the exact size of the blow.
var world: World; var atk := {}; var radius := 2.0; var delay := .8; var from: Node3D; var by_player := false; var style := "fire"; var _t := 0.0
static func make(w: World, pos: Vector3, r: float, d: float, a: Dictionary, who: Node3D, st := "fire", player_side := false) -> Blast:
	var b := Blast.new(); b.world = w; b.radius = r; b.delay = d; b.atk = a; b.from = who; b.style = st; b.by_player = player_side; w.add_child(b); b.global_position = pos
	Fx.telegraph(w, pos, r, d, Color(1, .45, .12) if st == "fire" else Color(1, .28, .12)); return b
func _physics_process(dt: float) -> void:
	_t += dt
	if _t < delay: return
	set_physics_process(false); var c := global_position
	if style == "arrows":
		Sfx.at("arrow_stone", c, 0); world.fx(c + Vector3(0, .1, 0), "dust")
		for i in 6:
			var ar := Kit.prop("w_arrow"); world.add_child(ar); ar.global_position = c + Vector3(randf_range(-1, 1) * radius * .7, .32, randf_range(-1, 1) * radius * .7); ar.rotation_degrees = Vector3(90 + randf_range(-14, 14), 0, randf_range(-14, 14)); world.get_tree().create_timer(2.5, false).timeout.connect(ar.queue_free)
	else: Sfx.at("fire_burst", c, 3, .8); Sfx.at("slam", c, -4); for i in 3: world.fx(c + Vector3(randf_range(-.6, .6), .3, randf_range(-.6, .6)), "ember")
	var p := world.player
	if p and not p.dead and _in(p.global_position, p.RADIUS) and world.los(c + Vector3(0, .5, 0), p.chest()): p.receive(from if is_instance_valid(from) else self, atk, p.chest(), (p.global_position - c).normalized())
	# fire does not take sides
	if style == "fire":
		for e in world.enemies.duplicate():
			if e.dead or not _in(e.global_position, e.radius) or not world.los(c + Vector3(0, .5, 0), e.mid()): continue
			var d: float = minf(float(atk.dmg) * (1.6 if by_player else 1.0), 40.0); var died: bool = e.take(d, {"weapon": "", "dot": true}, 1.0, e.mid())
			if died and by_player: Game.feat("sender")
	queue_free()
func _in(q: Vector3, r: float) -> bool: return Vector2(q.x - global_position.x, q.z - global_position.z).length() < radius + r * .5 and absf(q.y - global_position.y) < 1.8
