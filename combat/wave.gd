class_name Wave
extends Node3D
## A ring that runs outward along the floor. Jump it, block it, or be far enough away that it has died.
var world: World; var atk := {}; var from: Node3D; var r := .8; var speed := 7.5; var top := 9.0; var _done := false; var _m: MeshInstance3D; var _tm: TorusMesh; var _mat: StandardMaterial3D
static func make(w: World, pos: Vector3, a: Dictionary, who: Node3D, reach := 9.0, sp := 7.5, col := Color(1, .42, .16)) -> Wave:
	var v := Wave.new(); v.world = w; v.atk = a; v.from = who; v.top = reach; v.speed = sp; w.add_child(v); v.global_position = pos + Vector3(0, .10, 0)
	v._m = MeshInstance3D.new(); v._tm = TorusMesh.new(); v._tm.rings = 48; v._tm.ring_segments = 6; v._m.mesh = v._tm; v._mat = Fx.glow(col, .9).duplicate(); v._m.material_override = v._mat; v._m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(v._m); v._shape(); return v
func _shape() -> void: _tm.outer_radius = r + .16; _tm.inner_radius = maxf(.05, r - .16)
func _physics_process(dt: float) -> void:
	var was := r; r += speed * dt; _shape(); _mat.albedo_color.a = .9 * clampf((top - r) / 2.0, 0, 1); var p := world.player
	if p and not p.dead and not _done:
		var L := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if L >= was - p.RADIUS * .5 and L <= r + p.RADIUS * .5:
			if p.global_position.y - global_position.y < .22 and world.los(global_position + Vector3(0, .5, 0), p.chest()): _done = true; p.receive(from if is_instance_valid(from) else self, atk, p.global_position + Vector3(0, .4, 0), (p.global_position - global_position).normalized())
		elif L < was - p.RADIUS: _done = true
	if r >= top: queue_free()
