extends Node
## Frame-time probe: compares the first use of each combat event with the second. Needs a display to include shader work.
var last := 0; var rec := []; var on := false; var tag := ""; var out := {}
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func _process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	if on: rec.append((t - last) / 1000.0)
	last = t
func ev(n: String, f: Callable, fr := 14) -> void:
	rec = []; on = true; f.call()
	for i in fr: await get_tree().process_frame
	on = false; rec.sort(); print("%-24s worst %6.1f ms   median %5.1f ms" % [n, rec[-1], rec[rec.size() / 2]])
func go() -> void:
	SaveStore.dir = "user://hitch/"; var G = get_tree().root.get_node("Game"); get_window().size = Vector2i(480, 270)
	var m = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); await get_tree().create_timer(.5).timeout
	G.create(0, "H", false, "Knight", "Easy"); G.profile.guide_done = true; G.buy("sword"); G.begin_trial(4); m._enter(0)
	while m.stage == null or m.stage.player == null: await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	var w = m.stage; var p = w.player; p.global_position = Vector3(0, 0, -20); p.reset_physics_interpolation(); p.cam.yaw = 0
	for e in w.enemies: e.ai = Enemy.A.SCRIPT
	await get_tree().create_timer(1.5).timeout; var e: Enemy = w.enemies[0]; e.global_position = Vector3(0, 0, -21.7); e.max_hp = 999; e.hp = 999; e.reset_physics_interpolation(); await get_tree().create_timer(.6).timeout
	for i in 2:
		var s := " #%d" % (i + 1); await ev("baseline" + s, func() -> void: pass)
		await ev("goblin alarm" + s, func() -> void: e.ai = Enemy.A.IDLE; e.alert())
		e.ai = Enemy.A.SCRIPT; await ev("sword swing and hit" + s, func() -> void: p._go(Player.S.FREE); p._swing(false), 22); await get_tree().create_timer(.8).timeout
		await ev("enemy attack" + s, func() -> void: e.last_seen = p.global_position; e._begin("lunge"), 26); e.ai = Enemy.A.SCRIPT; e.rig.stop(); await get_tree().create_timer(.6).timeout
		await ev("parry burst" + s, func() -> void: w.fx(p.chest(), "parry"); Sfx.at("parry", p.chest())); await ev("death" + s, func() -> void: w.enemies[1 + i].global_position = Vector3(1, 0, -22); w.enemies[1 + i].take(999, {}, 1.0, Vector3(1, 1, -22)))
	await ev("boss spawn", func() -> void: w.spawn("warden_easy", Vector3(0, 0, -26), 0, "x"))
	SaveStore.erase(0); get_tree().quit()
