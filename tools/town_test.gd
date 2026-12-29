extends Node
## Loads the town with nobody watching and reports on the crowd. godot --headless --fixed-fps 60 res://tools/town_test.tscn -- SECONDS [FLOORS CLEARED]
func _ready() -> void: go.call_deferred()
func go() -> void:
	var secs := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 60
	SaveStore.dir = "user://tt/"; Game.create(0, "T", false, "Knight", "Easy"); Game.profile.lore_seen = true; Game.profile.guide_done = true; if OS.get_cmdline_user_args().size() > 1: Game.profile.highest = int(OS.get_cmdline_user_args()[1])
	var a := Time.get_ticks_msec(); var w := Town.new(); get_tree().root.add_child(w); print("town built in %d ms, %d people, %d loose things, %d homes" % [Time.get_ticks_msec() - a, w.crowd.folk.size(), w._dummies.size(), w.homes.size()])
	print("weld ", w.get_meta("weld"))
	a = Time.get_ticks_msec(); while not w.crowd.ready_: await get_tree().process_frame
	print("streets %d points, ready after %d ms" % [w.crowd.map.size(), Time.get_ticks_msec() - a]); a = Time.get_ticks_usec(); var worst := {}
	for i in secs * 60: await get_tree().physics_frame
	print("%.2f ms per tick" % ((Time.get_ticks_usec() - a) / 1000.0 / (secs * 60))); var kinds := {}; var st := 0; var lost := 0; var one := 0
	for p in w.crowd.folk:
		for k in p.purposes: kinds[k] = int(kinds.get(k, 0)) + p.purposes[k]
		st += p.stuck; if p.stuck > 2: worst[p.who] = [p.stuck, p.global_position.snapped(Vector3.ONE * .1), p.act.get("kind", "")]
		if p.role in ["folk", "elder"] and p.purposes.size() < 2: one += 1
		if p.global_position.length() > 156 or p.global_position.y > 10 or p.global_position.y < -.3 and p.mode == 0: lost += 1; print("off the ground: ", p.who, " ", p.global_position, " ", p.act.get("kind", ""))
	print("did: ", kinds); print("stuck moments %d, lost %d, single-minded %d" % [st, lost, one]); print(worst); get_tree().quit()
