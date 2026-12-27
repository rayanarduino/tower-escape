class_name Arrow
extends Node3D
## Finite-flight projectile. Swept every tick against bodies and cover. Carries its launch snapshot.

var vel := Vector3.ZERO
var grav := 6.0
var from_player := false
var info := {}            ## damage snapshot taken on launch
var shooter: Node3D
var world: World
var flown := 0.0
var max_dist := 30.0
var bolt := false
var dead := false
var _roll_near := false

static func launch(w: World, pos: Vector3, v: Vector3, data: Dictionary, owner_: Node3D, player_side: bool) -> Arrow:
	var a := Arrow.new(); a.world = w; a.vel = v; a.info = data; a.shooter = owner_; a.from_player = player_side
	a.bolt = data.get("bolt", false); a.max_dist = data.get("range", 30.0); a.grav = 0.0 if a.bolt else 6.0
	w.add_child(a); a.global_position = pos
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if a.bolt:
		var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .11; s.height = .22; m.mesh = s; var c: Color = data.get("col", Color(.3, 1, .5)); m.material_override = Fx.glow(c, 1.0); a.add_child(m)
		var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 4; l.light_energy = 1.6; l.shadow_enabled = false; a.add_child(l)
	else:
		var m := Kit.prop("w_shield" if data.get("disc", false) else "w_arrow"); m.rotation_degrees.x = 90; a.add_child(m)
		if data.get("lit", false): var l := OmniLight3D.new(); l.light_color = Color(1, .55, .2); l.omni_range = 4; l.light_energy = 1.8; l.shadow_enabled = false; a.add_child(l); var b := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .07; s.height = .14; b.mesh = s; b.material_override = Fx.glow(Color(1, .6, .2), 1.0); b.position.z = .35; a.add_child(b)
	a._aim(); a.reset_physics_interpolation()
	return a

func _aim() -> void:
	if vel.length() > .1: look_at(global_position - vel, Vector3.UP if absf(vel.normalized().y) < .98 else Vector3.RIGHT)

func _physics_process(dt: float) -> void:
	if dead: return
	vel.y -= grav * dt
	var a := global_position; var b := a + vel * dt
	var hit := world.ray(a, b)
	var wall_t := 1.0 if hit.is_empty() else a.distance_to(hit.position) / a.distance_to(b)
	if from_player:
		var best: Enemy = null; var bt := 2.0; var bc := []
		for e in world.enemies:
			if e.dead: continue
			var c := Rules.seg_capsule(a, b, e.global_position, e.height, e.radius)
			if c[0] <= e.radius + .05 and c[2] < bt: best = e; bt = c[2]; bc = c
		if best and bt <= wall_t + .02:
			dead = true
			best.arrow_hit(self, bc[1], bc[3])
			if info.has("splash"): _pop(bc[3], best)
			_stick(bc[3], best); return
	else:
		var p := world.player
		if p and not p.dead:
			var c := Rules.seg_capsule(a, b, p.global_position, p.HEIGHT, p.RADIUS)
			if c[0] <= p.RADIUS + .04 and c[2] <= wall_t + .02:
				dead = true
				var r := p.receive(shooter, info, c[3], -vel.normalized())
				if r == "block" or r == "parry": world.fx(c[3], "spark", -vel.normalized())
				queue_free(); return
			if p.state == Player.S.ROLL and world.now - p.roll_start <= .15 and not _roll_near:
				var g := Rules.seg_capsule(a, b, p.roll_origin, p.HEIGHT, p.RADIUS)
				if g[0] <= p.RADIUS + .04: _roll_near = true; p.credit_dodge()
	if not hit.is_empty():
		dead = true; global_position = hit.position
		if bolt:
			if info.has("splash"): _pop(hit.position + hit.normal * .2, null)
		if bolt: world.fx(hit.position, "ember" if info.get("spell", "") == "burn" else "frost", hit.normal); Sfx.at("arrow_stone", hit.position, -14, .7); queue_free(); return
		Sfx.at("arrow_stone", hit.position, -6); world.fx(hit.position, "spark", hit.normal)
		if from_player and not info.get("silent", false): world.make_noise(hit.position, 5.0, "arrow")
		get_tree().create_timer(12.0, false).timeout.connect(queue_free); return
	global_position = b; flown += vel.length() * dt; _aim()
	if flown > max_dist * 1.6 or b.y < -30: queue_free()

func _pop(c: Vector3, skip: Enemy) -> void:
	world.fx(c, "frost"); Sfx.at("fire_burst", c, -2, 1.3)
	if from_player: world.splash(shooter, info, c, info.splash, skip)

func _stick(_pos: Vector3, _e: Enemy) -> void: queue_free()

## Straight-line launch direction that lands on a point under projectile gravity.
static func solve(from: Vector3, to: Vector3, speed: float, g := 6.0) -> Vector3:
	var t := from.distance_to(to) / speed
	for i in 3: t = from.distance_to(to + Vector3(0, .5 * g * t * t, 0)) / speed
	return (to + Vector3(0, .5 * g * t * t, 0) - from).normalized() * speed
