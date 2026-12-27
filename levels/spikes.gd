class_name Spikes
extends Node3D
## One row of recessed spikes. Click, warning, active, retract. One activation wounds once.
var world: World; var half := Vector2(2.7, .55); var period := 0.0; var phase := 0.0; var plate := false; var dmg := 18.0
var _t := 0.0; var _st := 0; var _sp: Node3D; var _done := false; var _plate: Node3D; var _warn: MeshInstance3D; var x_off := 0.0
const WARN := .60
const LIVE := .50
static func make(w: World, parent: Node3D, p: Vector3, hx: float, cyc: float, ph: float, plate_ := false) -> Spikes:
	var s := Spikes.new(); s.world = w; s.half.x = hx; s.period = cyc; s.phase = ph; s.plate = plate_; s.position = p; parent.add_child(s)
	s._sp = Node3D.new(); s.add_child(s._sp); var n := int(hx * 2 / .3)
	for i in n: for j in 3: s._sp.add_child(Kit.prop("spike", Vector3(-hx + .15 + i * .3 + (.08 if j % 2 else 0.0), 0, -.34 + j * .34), randf() * 90))
	s._sp.position.y = -.85
	s._warn = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(hx * 2, .02, 1.1); s._warn.mesh = b; s._warn.position.y = .015; s._warn.material_override = Kit.mat("dark"); s.add_child(s._warn)
	for z in [-.58, .58]: var e := MeshInstance3D.new(); var eb := BoxMesh.new(); eb.size = Vector3(hx * 2, .05, .07); e.mesh = eb; e.position = Vector3(0, .02, z); e.material_override = Kit.mat("iron"); s.add_child(e)
	if plate_: s._plate = Kit.prop("plate", Vector3(0, .05, 0), 0, Vector3(hx * 1.7, .8, .85)); s.add_child(s._plate)
	return s
func trigger() -> void: if _st == 0: _st = 1; _t = 0; _done = false; Sfx.at("click_plate", global_position); _press(true)
func _press(d: bool) -> void: if _plate: create_tween().tween_property(_plate, "position:y", .0 if d else .05, .08)
func _physics_process(dt: float) -> void:
	if world == null or world.player == null: return
	var p: Player = world.player; var l := p.global_position - global_position
	var inside: bool = absf(l.x) < half.x + p.RADIUS * .6 and absf(l.z) < half.y + p.RADIUS * .6 and l.y < .55 and l.y > -.5
	_t += dt
	match _st:
		0:
			if plate and inside and l.y < .12: trigger()
			elif period > 0:
				if fmod(world.now + phase, period) < dt * 1.5 and absf(l.z) < 24: trigger()
		1:
			_sp.position.y = -.85 + (.13 if _t > .12 else 0.0) + sin(_t * 60) * .008
			if _t >= WARN: _st = 2; _t = 0; Sfx.at("spikes", global_position, 1 if absf(l.z) < 8 else -10); create_tween().tween_property(_sp, "position:y", .02, .05)
		2:
			if inside and not _done: _done = true; p.hurt(dmg * Rules.armor_mult(p.st.armor * .5), "The Path of Thorns", p.global_position + Vector3(0, .3, 0), Vector3.UP)
			if _t >= LIVE: _st = 3; _t = 0; create_tween().tween_property(_sp, "position:y", -.85, .35)
		3: if _t >= .5: _st = 0; _press(false)
