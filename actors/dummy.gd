class_name Dummy
extends Node3D
## Practice target. Never grants mastery or rewards.
signal hit(a: Dictionary)
var dead := false; var radius := .32; var height := 1.8; var velocity := Vector3.ZERO; var _w := 0.0; var _m: MeshInstance3D; var def := {}
func _ready() -> void:
	_m = Kit.prop("dummy"); add_child(_m)
	var b := StaticBody3D.new(); b.collision_layer = 8; add_child(b)
func mid() -> Vector3: return global_position + Vector3(0, 1.1, 0)
func struck(a: Dictionary, pt: Vector3) -> void:
	_w = 1.0; Sfx.at("hit_blunt", pt); Fx.burst(get_parent(), pt, "dust"); hit.emit(a)
func _process(dt: float) -> void:
	if _w > 0: _w = maxf(0, _w - dt * 1.4); _m.rotation.x = sin(_w * 22) * _w * .14
