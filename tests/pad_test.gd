extends Node
## Drives the whole game with controller events only. Needs a display.
## godot --fixed-fps 60 res://tests/pad_test.tscn -- [shots]
var bad := 0; var m: Node; var G: Node; var shots := false; var n := 0
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func w8(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func btn(b: int, on: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e)
func ax(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func tap(b: int, t := .06) -> void: btn(b, true); await w8(t); btn(b, false); await w8(.08)
func ok(c: bool, t: String) -> void: print("ok    " if c else "FAIL  ", t); if not c: bad += 1
func shot(t: String) -> void:
	if not shots: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/pad_%02d_%s.jpg" % [n, t], .9); n += 1; RenderingServer.render_loop_enabled = false
func go() -> void:
	Settings.seal()
	shots = OS.get_cmdline_user_args().size() > 0; RenderingServer.render_loop_enabled = false
	SaveStore.dir = "user://pad_%d/" % OS.get_process_id(); G = get_tree().root.get_node("Game"); m = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); await w8(1.0)
	await tap(JOY_BUTTON_A); ok(Settings.using_pad, "controller noticed"); await w8(.3); ok(m.title._step == "slots", "A opens New Journey"); await tap(JOY_BUTTON_A); await w8(.3); ok(m.title._step == "intro", "page chosen")
	for i in 4: await tap(JOY_BUTTON_A)
	await w8(.3); ok(m.title._step == "id", "introduction ends"); var g: Button = null
	for b in m.title.find_children("*", "Button", true, false): if b.text == "Give me a name": g = b
	for i in 8:
		if get_viewport().gui_get_focus_owner() == g: break
		await tap(JOY_BUTTON_DPAD_DOWN)
	ok(get_viewport().gui_get_focus_owner() == g, "D-pad reaches the name button"); await tap(JOY_BUTTON_A); ok(m.title._c.name != "", "a name without a keyboard: " + m.title._c.name)
	await reach(m.title, "Choose a class"); await tap(JOY_BUTTON_A); await w8(.3); ok(m.title._step == "class", "class screen"); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await w8(.2); ok(m.title._c.cls == "Vanguard", "class picked"); await shot("class")
	await tap(JOY_BUTTON_B); await w8(.3); ok(m.title._step == "id", "B goes back"); m.title.show_class(); await w8(.3); await reach(m.title, "Choose a difficulty"); await tap(JOY_BUTTON_A); await w8(.3); ok(m.title._step == "diff", "difficulty screen")
	for b in m.title.find_children("*", "Button", true, false): ok(not b.text.contains("Hell"), "no Hell in the list")
	await reach(m.title, "Begin"); await tap(JOY_BUTTON_A); await w8(3.0); var s: Node = m.stage; ok(s != null, "the town loads"); if s == null: get_tree().quit(99); return
	var p: Player = s.player; await w8(2.2); ok(m.panel != null and m.panel.kind == "lore", "the notice appears on arrival"); await shot("lore")
	for i in 5: await tap(JOY_BUTTON_A); await w8(.2)
	await w8(.5); ok(m.panel == null and G.profile.lore_seen and m.guide != null, "A reads it through, then the lessons begin"); await shot("town")
	var z := p.global_position; ax(JOY_AXIS_LEFT_Y, -.5); await w8(.7); var slow := p.global_position.distance_to(z); ax(JOY_AXIS_LEFT_Y, -1.0); z = p.global_position; await w8(.7); var fast := p.global_position.distance_to(z); ax(JOY_AXIS_LEFT_Y, 0); await w8(.3); ok(slow > .2 and fast > slow * 1.4, "stick tilt sets pace (%.1f, %.1f m)" % [slow, fast])
	var y: float = p.cam.yaw; ax(JOY_AXIS_RIGHT_X, 1.0); await w8(.3); ax(JOY_AXIS_RIGHT_X, 0); ok(absf(p.cam.yaw - y) > .3, "right stick turns the view")
	ok(G.equipped("main").id == "hammer", "a Vanguard arrives with a hammer"); G.add_item(G.profile, "sword"); G.equip(G.profile.inv[-1].uid, "main"); G.profile.points = 6; p.refresh_gear(); await tap(JOY_BUTTON_RIGHT_SHOULDER); ok(p.state == Player.S.ATTACK, "RB light"); await w8(1.0); ax(JOY_AXIS_TRIGGER_RIGHT, 1.0); await w8(.08); ax(JOY_AXIS_TRIGGER_RIGHT, 0); ok(p.state == Player.S.ATTACK and p._atk.get("heavy", false), "RT heavy"); await w8(1.6)
	ax(JOY_AXIS_TRIGGER_LEFT, 1.0); await w8(.08); ok(p.blocking, "LT blocks"); ax(JOY_AXIS_TRIGGER_LEFT, 0); await w8(.2); await tap(JOY_BUTTON_Y); ok(p.state == Player.S.PARRY, "Y parries"); await w8(.9); await tap(JOY_BUTTON_B); ok(p.roll_start > 0, "B rolls"); await w8(.9); await tap(JOY_BUTTON_A); ok(p._air or p.global_position.y > .03, "A jumps"); await w8(1.0)
	var rs := p.roll_start; btn(JOY_BUTTON_LEFT_SHOULDER, true); await w8(.05); await tap(JOY_BUTTON_B); btn(JOY_BUTTON_LEFT_SHOULDER, false); ok(p.roll_start == rs, "LB + B is an ability, not a roll"); await w8(.3)
	await tap(JOY_BUTTON_BACK); await w8(.3); ok(m.panel != null and m.panel.kind == "status", "View opens the status window"); await shot("status")
	for k in ["inventory", "character", "marks", "notes", "titles", "deeds", "pause", "map", "status"]: await tap(JOY_BUTTON_RIGHT_SHOULDER); await w8(.2); ok(m.panel.kind == k, "RB turns to " + k); await shot(k)
	await tap(JOY_BUTTON_B); await w8(.3); ok(m.panel == null, "B closes"); await tap(JOY_BUTTON_START); await w8(.3); ok(m.panel != null and m.panel.kind == "pause", "Menu pauses"); await shot("pause")
	m.panel.kind = "settings"; m.panel.tab = 5; m.panel._build(); await w8(.2); await shot("controller"); await reach(m.panel, "roll"); await tap(JOY_BUTTON_A); await w8(.3); await tap(JOY_BUTTON_Y); await w8(.2); ok(Settings.pad_code("roll") == JOY_BUTTON_Y and Settings.pad_code("parry") == JOY_BUTTON_B, "rebinding trades places"); Settings.reset_pad()
	await tap(JOY_BUTTON_B); await w8(.2); await tap(JOY_BUTTON_B); await w8(.4); ok(m.panel == null, "back to play")
	p.global_position = w_counter(); await w8(.3); await shot("prompt"); await tap(JOY_BUTTON_X); await w8(.3); ok(m.panel != null and m.panel.kind == "shop", "X opens the shop"); await shot("shop"); await tap(JOY_BUTTON_B); await w8(.3)
	p.global_position = Vector3(0, 0, Town.TOWER_R + 3.0); await w8(.3); await tap(JOY_BUTTON_X); await w8(.3); ok(m.panel != null and m.panel.kind == "gate", "X opens the gate"); await shot("gate"); await tap(JOY_BUTTON_B); await w8(.3)
	Settings.pad_lost.emit(); await w8(.2); ok(m.panel != null and m.panel.kind == "pause", "unplugging pauses")
	for i in 3: SaveStore.erase(i)
	print("pad test: %d failed" % bad); get_tree().quit(bad)
func reach(root: Node, t: String) -> void:
	for d in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for i in 40:
			var f := get_viewport().gui_get_focus_owner()
			if f is Button and (f.text.begins_with(t) or f.get_meta("act", "") == t): return
			await tap(d, .03)
	ok(false, "cannot reach " + t)
func w_counter() -> Vector3: var s: Dictionary = (get_tree().root.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool: return x is Town)[0] as Town).doors.mara; return s.c + s.b * ((s.spots[0] as Vector3) + Vector3(-.75, 0, .5))
