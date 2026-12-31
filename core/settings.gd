extends Node
## Autoload. Player options, input map and key rebinding.

signal applied

const FILE := "user://tower_escape_v1/settings.json"
## Tests and tools keep their options in a throwaway file, so a random player that rebinds keys never touches the real one.
var file := FILE
## What each number may be. A settings file edited by hand, or left by another build, is brought back inside these.
const UPSCALE := .67                 ## what smart upscaling starts from, each way
const RANGE := {"master": [0, 1], "music": [0, 1], "sfx": [0, 1], "ambience": [0, 1], "ui": [0, 1], "fps_cap": [0, 1000], "quality": [0, 2], "scale": [.5, 1], "fov": [55, 95], "sens": [.2, 3], "aim_sens": [.2, 1.5], "pad_sens": [.2, 3], "deadzone": [.05, .4], "shake": [0, 1], "vibration": [0, 1], "ui_scale": [.8, 1.4], "gamma": [.7, 1.6], "shoulder": [-.7, .7]}
static func in_range(k: String, x: Variant) -> Variant: return clampf(float(x), RANGE[k][0], RANGE[k][1]) if RANGE.has(k) else x
var v := {"master": .9, "music": .6, "sfx": .9, "ambience": .8, "ui": .8, "fullscreen": false, "vsync": true, "fps_cap": 0, "quality": 1, "scale": 1.0, "fov": 72.0, "sens": 1.0, "aim_sens": .6, "pad_sens": 1.0, "invert_y": false, "deadzone": .16,
	"shake": .7, "vibration": .7, "flash": true, "captions": true, "contrast": false, "ui_scale": 1.0, "sprint_toggle": false, "aim_toggle": false, "gamma": 1.0, "motion_blur": false, "shoulder": .62, "walk": true, "hitstop": true, "marker": true, "minimap": true, "real_street": false, "upscale": false, "numbers": true, "show_fps": false, "aim_assist": true, "pad_icons": "auto", "pad_binds": {}, "binds": {}}

const ACTIONS := {
	"forward": ["Move forward", KEY_W], "back": ["Move back", KEY_S], "left": ["Move left", KEY_A], "right": ["Move right", KEY_D],
	"sprint": ["Sprint", KEY_SHIFT], "jump": ["Jump", KEY_SPACE], "roll": ["Roll", KEY_CTRL], "light": ["Light attack", -1], "heavy": ["Heavy attack", KEY_Q], "block": ["Timed block / aim", -2], "parry": ["Parry", KEY_F],
	"interact": ["Interact", KEY_E], "potion": ["Drink potion", KEY_R], "potion_next": ["Next potion", -5], "swap": ["Swap weapon", KEY_X], "lock": ["Lock target", KEY_TAB], "lock_next": ["Next target", KEY_N],
	"skill1": ["Ability 1", KEY_1], "skill2": ["Ability 2", KEY_2], "skill3": ["Ability 3", KEY_3], "skill4": ["Ability 4", KEY_4],
	"inventory": ["Gear", KEY_I], "character": ["Status", KEY_P], "map": ["Map", KEY_M], "pause": ["Pause", KEY_ESCAPE], "fullscreen": ["Fullscreen", KEY_F11], "debug_ai": ["", KEY_F9],
}
## Default controller layout. Button numbers, or 100 + axis for a trigger. LB held turns A, B, X, Y into abilities.
const PAD := {"sprint": JOY_BUTTON_LEFT_STICK, "jump": JOY_BUTTON_A, "roll": JOY_BUTTON_B, "light": JOY_BUTTON_RIGHT_SHOULDER, "heavy": 100 + JOY_AXIS_TRIGGER_RIGHT, "block": 100 + JOY_AXIS_TRIGGER_LEFT, "parry": JOY_BUTTON_Y, "interact": JOY_BUTTON_X,
	"potion": JOY_BUTTON_DPAD_UP, "potion_next": JOY_BUTTON_DPAD_RIGHT, "swap": JOY_BUTTON_DPAD_LEFT, "lock": JOY_BUTTON_RIGHT_STICK, "inventory": JOY_BUTTON_DPAD_DOWN, "character": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START, "chord": JOY_BUTTON_LEFT_SHOULDER}
const PAD_LABEL := {"chord": "Ability modifier (hold)"}
const GLYPHS := {
	"xbox": {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 104: "LT", 105: "RT"},
	"ps": {0: "✕", 1: "○", 2: "□", 3: "△", 4: "Create", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 104: "L2", 105: "R2"},
	"switch": {0: "B", 1: "A", 2: "Y", 3: "X", 4: "−", 6: "+", 7: "LS", 8: "RS", 9: "L", 10: "R", 104: "ZL", 105: "ZR"}}
const DPAD := {11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right"}
const FACE_COL := {"xbox": [Color("7cc05a"), Color("d9584a"), Color("5a93dd"), Color("e2bf45")], "ps": [Color("8fb0e8"), Color("e07a72"), Color("d79ac8"), Color("77c9a6")], "switch": [Color("d8d4cc"), Color("d8d4cc"), Color("d8d4cc"), Color("d8d4cc")]}

signal device_changed(pad: bool)
signal pad_lost
var defaults := {}
var pad_id := 0
var using_pad := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if SaveStore.home(OS.get_cmdline_args()) != SaveStore.HOME: file = "user://tower_escape_v1/settings_test_%d.json" % OS.get_process_id()
	defaults = v.duplicate(true); merge(_load()); build_map(); apply()
	Input.joy_connection_changed.connect(func(id: int, on: bool) -> void:
		if on: return
		if using_pad and id == pad_id: pad_lost.emit())

## Takes over whatever a saved file holds that makes sense, and leaves the default for the rest.
func merge(d: Dictionary) -> void:
	for k in d:
		var num := typeof(v.get(k)) in [TYPE_INT, TYPE_FLOAT] and typeof(d[k]) in [TYPE_INT, TYPE_FLOAT] and is_finite(d[k])
		if v.has(k) and (num or typeof(v[k]) == typeof(d[k])): v[k] = in_range(k, d[k]) if num else d[k]

func _exit_tree() -> void: if file != FILE and FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
func _load() -> Dictionary:
	if not FileAccess.file_exists(file): return {}
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	return o if typeof(o) == TYPE_DICTIONARY else {}

func save() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tower_escape_v1/"))
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(v))

func code(a: String) -> int: return int(v.binds.get(a, ACTIONS[a][1]))

static func make_event(c: int) -> InputEvent:
	if c < 0:
		var m := InputEventMouseButton.new(); m.button_index = -c as MouseButton; return m
	var k := InputEventKey.new(); k.physical_keycode = c as Key; return k

func build_map() -> void:
	for a in ACTIONS:
		if not InputMap.has_action(a): InputMap.add_action(a, .5)
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a, make_event(code(a)))
	if not InputMap.has_action("chord"): InputMap.add_action("chord", .5)
	InputMap.action_erase_events("chord")
	for a in PAD:
		var c := pad_code(a)
		if c >= 100: var m := InputEventJoypadMotion.new(); m.axis = (c - 100) as JoyAxis; m.axis_value = 1.0; m.device = -1; InputMap.action_add_event(a, m)
		else: var j := InputEventJoypadButton.new(); j.button_index = c as JoyButton; j.device = -1; InputMap.action_add_event(a, j)
	# the engine's own menu actions do not answer to every controller, so spell them out
	for q in [["ui_accept", 0], ["ui_cancel", 1], ["ui_up", 11], ["ui_down", 12], ["ui_left", 13], ["ui_right", 14]]:
		if InputMap.action_get_events(q[0]).any(func(x: InputEvent) -> bool: return x is InputEventJoypadButton and x.device == -1 and x.button_index == q[1]): continue
		var j := InputEventJoypadButton.new(); j.button_index = q[1]; j.device = -1; InputMap.action_add_event(q[0], j)
	for q in [["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0], ["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0]]:
		if InputMap.action_get_events(q[0]).any(func(x: InputEvent) -> bool: return x is InputEventJoypadMotion and x.device == -1): continue
		var a := InputEventJoypadMotion.new(); a.axis = q[1]; a.axis_value = q[2]; a.device = -1; InputMap.action_add_event(q[0], a)
	for q in [["tab_prev", JOY_BUTTON_LEFT_SHOULDER, KEY_Q], ["tab_next", JOY_BUTTON_RIGHT_SHOULDER, KEY_E]]:
		if not InputMap.has_action(q[0]): InputMap.add_action(q[0]); var j := InputEventJoypadButton.new(); j.button_index = q[1]; j.device = -1; InputMap.action_add_event(q[0], j); InputMap.action_add_event(q[0], make_event(q[2]))

# ---------------------------------------------------------------- controller
func pad_code(a: String) -> int: return int(v.pad_binds.get(a, PAD.get(a, -1)))
func pad_family() -> String:
	if v.pad_icons != "auto": return v.pad_icons
	var n := Input.get_joy_name(pad_id).to_lower()
	if n.contains("ps") or n.contains("dual") or n.contains("sony") or n.contains("wireless controller"): return "ps"
	return "switch" if n.contains("nintendo") or n.contains("switch") or n.contains("joy-con") else "xbox"
func pad_name(c: int) -> String: return DPAD[c] if DPAD.has(c) else GLYPHS[pad_family()].get(c, "Button %d" % c)
## The button that casts ability i while the modifier is held.
func pad_skill(i: int) -> String: return "%s+%s" % [pad_name(pad_code("chord")), pad_name(i)]
func rebind_pad(a: String, c: int) -> String:
	var other := ""
	for b in PAD: if b != a and pad_code(b) == c: other = b
	if other != "": v.pad_binds[other] = pad_code(a)
	v.pad_binds[a] = c; build_map(); save(); return other
func reset_pad() -> void: v.pad_binds = {}; build_map(); save()
func _set_pad(on: bool, id := 0) -> void:
	if on: pad_id = id
	if using_pad == on: return
	using_pad = on; device_changed.emit(on)

func conflict(a: String, c: int) -> String:
	for b in ACTIONS: if b != a and ACTIONS[b][0] != "" and code(b) == c: return b
	return ""

func rebind(a: String, c: int) -> void:
	var other := conflict(a, c)
	if other != "": v.binds[other] = code(a)
	v.binds[a] = c; build_map(); save()

static func code_name(c: int) -> String:
	if c < 0: return ["", "LMB", "RMB", "MMB", "Wheel up", "Wheel down", "", "", "Mouse 4", "Mouse 5"][mini(-c, 9)]
	return OS.get_keycode_string(c) if c != KEY_CTRL else "Ctrl"

func key(a: String) -> String:
	match a:
		"tab_prev": return pad_name(9) if using_pad else "Q"
		"tab_next": return pad_name(10) if using_pad else "E"
		"ok": return pad_name(0) if using_pad else "Enter"
		"guide_skip": return pad_name(11) if using_pad else "K"
	if using_pad:
		if PAD.has(a): return pad_name(pad_code(a))
		if a.begins_with("skill"): return pad_skill(int(a.right(1)) - 1)
		if a == "lock_next": return "Right stick flick"
	return code_name(code(a))

func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0): _set_pad(false)
	elif e is InputEventJoypadButton and e.pressed or (e is InputEventJoypadMotion and absf(e.axis_value) > .5): _set_pad(true, e.device)
	if e.is_action_pressed("fullscreen") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ENTER and e.alt_pressed):
		v.fullscreen = not v.fullscreen; apply(); save(); get_viewport().set_input_as_handled()

func apply() -> void:
	for b in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Ambience", "ambience"], ["UI", "ui"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v[b[1]], .0001)))
	if DisplayServer.get_name() != "headless":
		var fs: bool = v.fullscreen
		var m := DisplayServer.window_get_mode()
		if fs and m != DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not fs and m == DisplayServer.WINDOW_MODE_FULLSCREEN: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(v.fps_cap)
	var vp := get_viewport(); var q := clampi(int(v.quality), 0, 2)
	if vp:
		# FSR 2 draws 45% of the points and builds the rest from the frames before. It smooths edges by itself, so nothing else does it twice
		var up := bool(v.upscale) and RenderingServer.get_current_rendering_method() == "forward_plus"
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if up else Viewport.SCALING_3D_MODE_BILINEAR; if up: vp.fsr_sharpness = .25
		vp.scaling_3d_scale = clampf(float(v.scale) * (UPSCALE if up else 1.0), .33 if up else .5, 1.0)
		vp.msaa_3d = Viewport.MSAA_DISABLED if up else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 and not up else Viewport.SCREEN_SPACE_AA_DISABLED
		vp.positional_shadow_atlas_size = [1024, 2048, 4096][q]
		get_window().content_scale_factor = clampf(float(v.ui_scale), .8, 1.5)
	applied.emit()
