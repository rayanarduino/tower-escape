extends Node
## Real key and mouse events from title to combat and back. Needs a window: run under a display.
var m; var bad := 0
func _ready() -> void: go.call_deferred()
func w8(t: float) -> void: await get_tree().create_timer(t, true).timeout
func key(k: int, d: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e)
func tap(k: int, t := .06) -> void: key(k, true); await w8(t); key(k, false); await w8(.12)
func mouse(b: int, d: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = d; e.position = Vector2(640, 360); Input.parse_input_event(e)
func ok(c: bool, n: String) -> void:
	print("ok    " if c else "FAIL  ", n)
	if not c: bad += 1
func go() -> void:
	Settings.seal()
	RenderingServer.render_loop_enabled = false
	SaveStore.dir = "user://input_%d/" % OS.get_process_id(); m = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); await w8(1.0); var G = get_tree().root.get_node("Game")
	await tap(KEY_ENTER); await w8(.3); ok(m.title._step == "slots", "New Journey by keyboard"); await tap(KEY_ENTER); await w8(.3); ok(m.title._step == "intro", "page chosen")
	for i in 4: await tap(KEY_ENTER)
	await w8(.3); ok(m.title._step == "id", "introduction ends"); m.title._c.name = "Wren"; m.title.show_class(); await w8(.4); m.title.show_diff(); await w8(.3)
	for b in m.title.find_children("*", "Button", true, false): if b.text == "Begin": b.grab_focus()
	await tap(KEY_ENTER); await w8(2.5); var s = m.stage; ok(s != null and G.profile.name == "Wren", "the town loads"); await w8(2.0); ok(m.panel != null and m.panel.kind == "lore", "the notice appears"); await tap(KEY_ESCAPE); await w8(.5); ok(m.guide != null, "lessons start"); ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "cursor captured")
	var p = s.player; var z: Vector3 = p.global_position; key(KEY_W, true); await w8(.7); key(KEY_W, false); await w8(.3); ok(p.global_position.distance_to(z) > 1.2, "W walks (%.1f m)" % p.global_position.distance_to(z))
	var y: float = p.cam.yaw; var mm := InputEventMouseMotion.new(); mm.relative = Vector2(200, 0); Input.parse_input_event(mm); await w8(.1); ok(absf(p.cam.yaw - y) > .2, "mouse turns the camera")
	mouse(1, true); await w8(.05); mouse(1, false); await w8(.05); ok(p.state == Player.S.ATTACK, "left button swings"); await w8(1.0); ok(p.state == Player.S.FREE, "swing ends")
	await tap(KEY_CTRL); ok(p.roll_start > 0, "Ctrl rolls"); await w8(.6); mouse(2, true); await w8(.08); ok(p.blocking, "right button blocks"); mouse(2, false); await w8(.1); await tap(KEY_SPACE); ok(p._air or p.global_position.y > .05, "Space jumps"); await w8(.9)
	await tap(KEY_ESCAPE); await w8(.2); ok(m.panel != null and get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape pauses"); await tap(KEY_ESCAPE); await w8(.3); ok(m.panel == null and not get_tree().paused, "Escape resumes")
	await tap(KEY_I); await w8(.2); ok(m.panel != null and m.panel.kind == "inventory", "I opens the pack"); await tap(KEY_I); await w8(.3); ok(m.panel == null, "I closes it")
	p.global_position = w_counter(); await w8(.2); await tap(KEY_E); await w8(.3); ok(m.panel != null and m.panel.kind == "shop", "E opens the shop"); await tap(KEY_ESCAPE); await w8(.3)
	m._command("title", null); await w8(1.4); ok(m.title != null and m.stage == null, "back to title")
	for i in 3: SaveStore.erase(i)
	print("input test: %d failed" % bad); get_tree().quit(bad)
func w_counter() -> Vector3: var s: Dictionary = (get_tree().root.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool: return x is Town)[0] as Town).doors.mara; return s.c + s.b * ((s.spots[0] as Vector3) + Vector3(-.75, 0, .5))
