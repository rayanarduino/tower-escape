class_name Gate
extends Node3D
## A portcullis or barred door. Closed gates block bodies, sight and arrows.
var open := false; var _m: Node3D; var _c: CollisionShape3D; var _h := 3.7; var kind := "portcullis"
static func make(parent: Node3D, k: String, p: Vector3, yaw := 0.0, start_open := false) -> Gate:
	var g := Gate.new(); g.kind = k; g.position = p; g.rotation_degrees.y = yaw; parent.add_child(g)
	var w := 2.6; g._h = 3.75
	if k == "gate_big": w = 4.4; g._h = 5.3
	if k == "door_leaf":
		g._m = Node3D.new(); g.add_child(g._m); g._m.position = Vector3(-1.3, 0, 0)
		for i in 2: var d := Kit.prop("door_leaf", Vector3(0 if i == 0 else 2.6, 0, 0), 0 if i == 0 else 180, Vector3(1, 1.32, 1)); g._m.add_child(d)
	else: g._m = Kit.prop(k); g.add_child(g._m)
	var b := StaticBody3D.new(); b.collision_layer = 16; g.add_child(b); g._c = CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(w, g._h, .3); g._c.shape = s; g._c.position.y = g._h / 2; b.add_child(g._c)
	if start_open: g.open = true; g._pose(1.0); g._c.disabled = true
	return g
func _pose(f: float) -> void:
	if kind == "door_leaf": _m.get_child(0).rotation_degrees.y = 100 * f; _m.get_child(1).rotation_degrees.y = 180 - 100 * f
	else: _m.position.y = (_h - .35) * f
func set_open(o: bool, t := 1.3) -> void:
	if o == open: return
	open = o; Sfx.at("gate" if kind != "door_leaf" else "creak", global_position + Vector3(0, 1.5, 0), 2)
	_c.set_deferred("disabled", o)
	var tw := create_tween(); tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT if o else Tween.EASE_IN); tw.tween_method(_pose, 0.0 if o else 1.0, 1.0 if o else 0.0, t if o else .45)
