extends Node
## The realistic street on its own. It keeps a separate save folder, so nothing done here touches a real climber.
const SAVES := "user://slice/"
var stage: SliceStreet; var hud: Hud; var _layer: CanvasLayer; var _menu: Control; var _read: Label; var _old := ""; var _q := 1; var _foes := true; var bench: Node; var _ms := PackedFloat32Array(); var _t := 0.0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; _old = SaveStore.dir; SaveStore.dir = SAVES; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES)); RealLook.on = true
	_q = SliceStreet.start if SliceStreet.start >= 0 else (0 if OS.has_feature("arm64") else 1); Game.create(0, "Rowan Vale", false, "Knight", "Normal"); Game.profile.lore_seen = true; Game.profile.guide_done = true; Game.profile.fight_done = true
	_layer = CanvasLayer.new(); _layer.layer = 5; add_child(_layer); _read = UI.label("", 17, UI.BONE, "sys"); _read.position = Vector2(24, 690); _read.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _read.offset_top = -84; _read.offset_left = 24; _read.add_theme_constant_override("outline_size", 6); _read.add_theme_color_override("font_outline_color", Color(0, 0, 0, .7)); _layer.add_child(_read); _load()
	var a := OS.get_cmdline_user_args(); if "bench" in a: await get_tree().create_timer(3.0, true).timeout; run_bench(true)
func _load() -> void:
	get_tree().paused = false; Engine.time_scale = 1.0; for n in [hud, stage]: if n and is_instance_valid(n): n.queue_free()
	stage = SliceStreet.new(); stage.preset = _q; stage.foes = _foes; stage.process_mode = PROCESS_MODE_PAUSABLE; add_child(stage); hud = Hud.new(); _layer.add_child(hud); hud.setup(stage); stage.player.cam.process_mode = PROCESS_MODE_PAUSABLE; stage.look(_q)
	stage.player.died.connect(func() -> void: var s := stage; await get_tree().create_timer(2.6, true).timeout; if stage == s and is_inside_tree(): _load())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _process(dt: float) -> void:
	_ms.append(dt * 1000.0); _t += dt; if _t < .5: return
	_t = 0.0; var s := 0.0; for x in _ms: s += x
	var worst := 0.0; for x in _ms: worst = maxf(worst, x)
	var avg := s / _ms.size(); _ms.clear(); _read.text = "%s quality   %.1f ms   %d frames a second   slowest %.1f ms\nF5 Laptop   F6 Medium   F7 High   F8 speed test   F9 goblins %s   Esc menu" % [SliceStreet.PRESETS[_q], avg, roundi(1000.0 / avg), worst, "off" if not _foes else "on"]
func quality(q: int) -> void: _q = q; stage.look(q)
func _input(e: InputEvent) -> void:
	if bench: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F5: quality(0)
			KEY_F6: quality(1)
			KEY_F7: quality(2)
			KEY_F8: run_bench(false)
			KEY_F9: _foes = not _foes; stage.set_foes(_foes); get_viewport().set_input_as_handled()
			_: if e.is_action_pressed("pause"): _pause()
	elif e.is_action_pressed("pause"): _pause()
func _pause() -> void:
	get_viewport().set_input_as_handled()
	if _menu: _resume(); return
	get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _menu = CenterContainer.new(); _menu.theme = UI.theme(); _menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var w := UI.Win.new(26); _menu.add_child(w); var v := UI.vbox(8); w.add_child(v); v.add_child(UI.sys("Realistic street", 30))
	v.add_child(UI.button("Continue", _resume, 340)); for i in 3: v.add_child(UI.button("%s quality%s" % [SliceStreet.PRESETS[i], "   (now)" if i == _q else ""], func() -> void: quality(i); _resume(), 340))
	v.add_child(UI.button("Goblins %s" % ("off" if _foes else "on"), func() -> void: _foes = not _foes; stage.set_foes(_foes); _resume(), 340)); v.add_child(UI.button("Speed test", func() -> void: _resume(); run_bench(false), 340)); v.add_child(UI.button("Leave", leave, 340)); _layer.add_child(_menu); (v.get_child(1) as Control).grab_focus()
func _resume() -> void: if _menu: _menu.queue_free(); _menu = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func leave() -> void: get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://main.tscn")
func _exit_tree() -> void: RealLook.on = false; Game.close(); SaveStore.dir = _old; SliceStreet.start = -1
func run_bench(all: bool) -> void:
	if bench: return
	bench = SliceBench.new(); bench.main = self; bench.presets = [0, 1, 2] if all else [_q]; add_child(bench)
	bench.finished.connect(func(t: String) -> void: bench = null; hud.visible = true; _read.visible = true; stage.set_foes(_foes); stage.cam.snap(); stage.line.emit("Speed test", t); if all: get_tree().quit())
