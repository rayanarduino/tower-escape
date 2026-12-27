extends Node
## Is the motion on screen even at 144 frames a second? Run with --fixed-fps 144.
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func go() -> void:
	Settings.seal()
	SaveStore.dir = "user://smooth/"; Game.create(0, "S", false, "Knight", "Easy"); var T := Town.new(); get_tree().root.add_child(T)
	for i in 80: await get_tree().process_frame
	var p := T.player; p.global_position = Vector3(0, 0, 30); p.reset_physics_interpolation(); T.cam.yaw = PI / 2; Input.action_press("forward")
	for i in 150: await get_tree().process_frame
	var b := []; var c := []; var h := []; var lb := Vector3.ZERO; var lc := Vector3.ZERO; var off := []
	for i in 120:
		await get_tree().process_frame
		var x := p.get_global_transform_interpolated().origin; var y := T.cam.cam.global_position; var k: Vector3 = p.rig.weapon_node.get_global_transform_interpolated().origin
		if i > 0: b.append(x.distance_to(lb)); c.append(y.distance_to(lc)); off.append(k.distance_to(x))
		lb = x; lc = y
	Input.action_release("forward")
	var wb := worst(b); var wc := worst(c)
	print("smooth: speed %.2f m/s; body unevenness %.0f%%, camera %.0f%%, hand reach %.2f..%.2f" % [b[60] * 144.0, wb * 100, wc * 100, off.min(), off.max()]); get_tree().quit(0 if wb < .1 and wc < .1 else 1)
func worst(a: Array) -> float:
	var m := 0.0
	for q in a: m += q
	m /= a.size(); var w := 0.0
	for q in a: w = maxf(w, absf(q - m) / m)
	return w
