class_name Zone
extends Node3D
## Poison pool or slowing sigil. Shape on the floor equals the damaging area.
var kind := "poison"; var radius := 2.2; var life := 5.0; var arm := .8; var world: World
var _d: MeshInstance3D

static func make(w: World, pos: Vector3, k: String, r: float, l: float) -> Zone:
	var z := Zone.new(); z.world = w; z.kind = k; z.radius = r; z.life = l; w.add_child(z); z.global_position = pos + Vector3(0, .04, 0)
	var col := Color(.35, .9, .2) if k == "poison" else Color(.4, .55, 1)
	Fx.telegraph(w, pos, r, z.arm, col)
	z._d = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = .02; c.radial_segments = 40; z._d.mesh = c; z._d.material_override = Fx.glow(col, .35); z._d.visible = false; z._d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; z.add_child(z._d)
	if k == "slow":
		for i in 5:
			var t := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.06, .02, r * 1.8); t.mesh = b; t.material_override = Fx.glow(col, .5); t.rotation.y = i * PI / 5; z._d.add_child(t)
	return z

func _physics_process(dt: float) -> void:
	if arm > 0:
		arm -= dt
		if arm <= 0: _d.visible = true
		return
	life -= dt
	if life <= 0: queue_free(); return
	var p := world.player
	if p and not p.dead and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < radius + .1 and p.global_position.y - global_position.y < .5:
		p.apply_status("poison" if kind == "poison" else "slow")
