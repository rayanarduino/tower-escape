extends Node
## Screen flow. Owns the title, the loaded stage, the HUD and any open panel.

var title: Title
var stage: Floor1
var hud: Hud
var panel: Panels
var guide: Guide
var _fade: ColorRect
var _layer: CanvasLayer
var _busy := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new(); _layer.layer = 5; add_child(_layer); var fl := CanvasLayer.new(); fl.layer = 50; add_child(fl); _fade = ColorRect.new(); _fade.color = Color(.01, .01, .013, 1); _fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.add_child(_fade)
	Settings.device_changed.connect(func(_p: bool) -> void: _cursor()); Settings.pad_lost.connect(_on_pad_lost)
	_show_title(); _to(0.0, .8)

## No pointer on screen while a controller is driving the menus.
var _caught := false
func _cursor() -> void: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _caught else (Input.MOUSE_MODE_HIDDEN if Settings.using_pad else Input.MOUSE_MODE_VISIBLE)
func _on_pad_lost() -> void:
	if stage and panel == null and stage.player and not stage.player.dead: _open("pause"); Game.notice.emit("Controller disconnected", "bad")

var _tick := 0
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if stage and not get_tree().paused and not _busy and _tick > 0 and stage.player: PlayLog.frame((now - _tick) / 1e6)
	_tick = now

func _to(a: float, t := .3) -> void: var tw := create_tween(); tw.tween_property(_fade, "color:a", a, t); await tw.finished

func _show_title() -> void:
	_drop_stage(); title = Title.new(); _layer.add_child(title); title.play.connect(func(s: int) -> void: if not _busy: _enter(s)); _capture(false)

func _drop_stage() -> void:
	get_tree().paused = false; Engine.time_scale = 1.0
	if panel and is_instance_valid(panel): panel.queue_free()
	panel = null
	for n in [guide, hud, stage]: if n and is_instance_valid(n): n.queue_free()
	guide = null; hud = null; stage = null

func _enter(s: int) -> void:
	_busy = true
	if Game.slot != s or not Game.has_profile():
		if not Game.open(s): _busy = false; Game.close(); return
	await _to(1.0, .35)
	if title: title.queue_free(); title = null
	_load_stage()

## Nothing can be opened, paused or chosen until the new place is ready.
func _load_stage() -> void:
	_busy = true; _drop_stage(); await get_tree().process_frame; Game.ensure_weapon() if not Game.in_trial() else null
	stage = TowerFloor.make(Game.trial_floor()) if Game.in_trial() and Game.trial_floor() > 1 else (Floor1.new() if Game.in_trial() else Roads.make()); stage.process_mode = PROCESS_MODE_PAUSABLE; add_child(stage); stage.add_child(Speech.new()); hud = Hud.new(); _layer.add_child(hud); hud.setup(stage); stage.ask.connect(_ask); stage.player.died.connect(_on_died)
	stage.player.cam.process_mode = PROCESS_MODE_PAUSABLE
	await stage.warm_up(stage.boss_id() if not stage.hub_mode else "")
	if stage == null: _busy = false; return
	await get_tree().create_timer(.1).timeout; PlayLog.reset(); _capture(true); _to(0.0, .7); _busy = false
	if stage.hub_mode and not Game.profile.lore_seen: _arrive()
	elif stage.hub_mode and not Game.profile.offer.is_empty(): _open("offer")
	elif stage.hub_mode and not Game.profile.guide_done or Game.in_trial() and Game.trial_floor() == 1 and stage.room_i == 0 and not Game.profile.fight_done: _start_guide()

## The first look at the town: a breath to take it in, then the Tower's notice.
func _arrive() -> void:
	var s := stage; s.player.frozen = true; hud.visible = false; await get_tree().create_timer(1.6, true).timeout
	if stage != s or panel: return
	s.player.frozen = false; _open("lore")

func _start_guide() -> void:
	if guide and is_instance_valid(guide): guide.queue_free()
	guide = Guide.new(); guide.w = stage; guide.hud = hud; add_child(guide)

func _capture(on: bool) -> void: _caught = on; _cursor()

func _ask(k: String) -> void: _open(k)

func _open(k: String, arg: Variant = null) -> void:
	if panel and is_instance_valid(panel) or stage == null or _busy: return
	panel = Panels.new(); _layer.add_child(panel); hud.visible = false; get_tree().paused = true; _capture(false); panel.open(k, stage, arg); panel.command.connect(_command); panel.closed.connect(_closed)

func _closed() -> void:
	panel = null
	if stage and is_instance_valid(stage):
		stage.player.refresh_gear(); stage.player._buf = ""
		await get_tree().process_frame
		if panel == null and hud and not _busy: hud.visible = true; get_tree().paused = false; _capture(true)

func _command(c: String, _arg: Variant) -> void:
	if _busy: return
	if c in ["begin", "ascend", "hub", "climb", "abandon", "title"]: _busy = true     # one way out at a time
	match c:
		"begin":
			Game.profile.guide_done = true; stage.start_trial(); _reload()
		"ascend":
			panel = null; PlayLog.note("clear"); var r := Game.bank(1); await _to(1.0, .5)
			if r.is_empty(): _reload(); return
			_busy = false; _to(.0, .5); _open("clear", r)
		"hub": panel = null; _reload()
		"climb": panel = null; Game.begin_trial(); _reload()
		"abandon": panel = null; PlayLog.note("abandon"); Game.abandon(); _reload()
		"bench": _bench()
		"lore_done": if not Game.profile.guide_done: _start_guide.call_deferred()
		"guide": Game.profile.guide_done = false; Game.profile.fight_done = false; _start_guide()
		"title":
			panel = null
			if stage and stage.hub_mode: Game.save()
			await _to(1.0, .3); Game.close(); _show_title(); _busy = false; _to(0.0, .4)

func _bench() -> void:
	await get_tree().create_timer(.3, true).timeout
	if stage == null or not stage is Town: return
	var b := Bench.new(); b.town = stage; stage.add_child(b); hud.visible = false; b.finished.connect(func(t: String) -> void: hud.visible = true; stage.cam.snap(); stage.line.emit("Speed test", t))
func _reload() -> void: panel = null; await _to(1.0, .35); _load_stage()

func _on_died() -> void:
	var cause := stage.player.last_cause; PlayLog.note("death", cause); Game.suffer("grave", 1.0); Game.remember_fall(stage.player.global_position, stage.room_i, cause)
	if cause == stage.player.last_src: Game.note(stage.player.last_foe, "falls")
	var g: Dictionary = Game.profile.trial.gain if Game.in_trial() else {"xp": 0, "gold": 0, "items": []}
	var info := {"marks0": Game.profile.trial.get("marks0", {}) if Game.in_trial() else {}, "foe": stage.player.last_foe if cause == stage.player.last_src else "", "move": stage.player.last_mid, "cause": cause, "xp": g.xp, "gold": g.gold, "items": g["items"].size()}; info["result"] = Game.die()
	await get_tree().create_timer(2.2, true).timeout
	if panel and is_instance_valid(panel): panel.queue_free(); panel = null
	_open("death", info)

func _unhandled_input(e: InputEvent) -> void:
	if stage == null or panel and is_instance_valid(panel) or stage.player == null or stage.player.dead or stage.player.frozen: return
	if e.is_action_pressed("pause"): _open("pause"); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory"): _open("inventory"); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("character"): _open("status"); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"): _open("map"); get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and stage and is_instance_valid(stage) and stage.player and not stage.player.dead and not stage.player.frozen and (panel == null or not is_instance_valid(panel)) and stage.player.brain == null and DisplayServer.get_name() != "headless": _open("pause")
	if what == NOTIFICATION_WM_CLOSE_REQUEST: if Game.has_profile() and not Game.in_trial(): Game.save()
