extends Node
## Walks every small job from its first word to its last in the real town, through the real window, and checks who is where by day and by night.
## godot --headless --fixed-fps 60 res://tools/errand_test.tscn
var w: Town; var bad := 0; var n := 0
func _ready() -> void: go.call_deferred()
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func panel(k: String) -> Panels: var p := Panels.new(); get_tree().root.add_child(p); p.open(k, w); return p
func go() -> void:
	SaveStore.dir = "user://et/"; Game.create(0, "T", false, "Knight", "Easy"); Game.profile.lore_seen = true; Game.profile.guide_done = true; Game.profile.highest = 1; Game.profile.gold = 100
	w = Town.new(); get_tree().root.add_child(w); while not w.crowd.ready_: await get_tree().process_frame
	w.hours.hold = true; w.hours.set_to(11.0, "clear"); w.crowd.resettle(); await get_tree().create_timer(1.0).timeout; var asked := []; w.ask.connect(func(k: String) -> void: asked.append(k))
	for q in Folk.PEOPLE:
		var p := w.errands.person(q.n); ok(p != null, q.n + " exists"); if p == null: continue
		var want := Vector3(q.day[0], 0, q.day[1]); var d := p.global_position.distance_to(want); ok(d < 2.5, "%s stands %.1f m from the right place" % [q.n, d]); ok(p.visible, q.n + " is out by day")
		var id: int = w.crowd.map.star.get_closest_point(want); ok(w.crowd.map.star.get_point_position(id).distance_to(want) < 9.0, q.n + " is near a street")
	for id: String in Jobs.LIST:
		var guard := 0
		while not Jobs.over(id) and guard < 9:
			guard += 1; var s := Jobs.step(id); var pn: Panels
			if s.has("at"):
				var p := w.errands.person(s.at); ok(p != null, "%s: %s is in the city" % [id, s.at]); if p == null: break
				if Jobs.state(id) != "": ok(w.errands.goal() != null, id + " points somewhere"); ok(Jobs.with(s.at) == id or Jobs.with(s.at) != "", id + ": they have something to say")
				if p._use and p.visible: asked.clear(); p._talked(); ok("talk_" + s.at in asked, "%s opens the talk" % s.at)
				else: ok(s.at in Panels.KEEPERS.values(), s.at + " is spoken to over a counter or is out")
				if Jobs.with(s.at) != id: break # somebody with two jobs finishes the other first
				pn = panel("talk_" + s.at)
			else:
				w.errands.refresh(); await get_tree().process_frame; ok(w.errands._thing != null and w.errands._thing_for == id, id + ": the thing is there"); var at: Vector3 = w.errands._thing.global_position; ok(at.distance_to(s.find[0]) < 2.6, "%s: moved %.1f m" % [id, at.distance_to(s.find[0])]); ok(w.crowd.map.clear(at, at + Vector3(0, .01, 0), .3), id + ": the thing is not inside a wall"); pn = panel("job_" + id)
			var bs := pn.find_children("*", "Button", true, false); ok(bs.size() >= s.opts.size(), id + ": the answers are on screen"); (bs[0] as Button).pressed.emit(); await get_tree().process_frame; await get_tree().process_frame; if is_instance_valid(pn): pn.queue_free()
		ok(Jobs.over(id), id + " can be finished, stopped at '" + Jobs.state(id) + "'")
	for k in ["jobs", "rest", "guild", "shop_mara", "shop_inn", "talk_Mara", "map"]: var pn := panel(k); await get_tree().process_frame; ok(pn._box.get_child_count() > 0, k + " opens"); pn.queue_free()
	var out := func() -> int: return w.crowd.folk.filter(func(p: Person) -> bool: return p.visible).size()
	var day: int = out.call(); w.sleep_until(23.0); await get_tree().create_timer(1.0).timeout; var night: int = out.call(); ok(night < day * .65, "fewer people at night: %d by day, %d by night" % [day, night]); ok(w.crowd.folk.all(func(p: Person) -> bool: return p.role != "vendor" or not p.visible), "the stalls are empty at night"); ok(w.errands.person("Hesper Rook").visible, "the night watch is out")
	w.sleep_until(19.0); await get_tree().create_timer(1.0).timeout; var inn: int = w.crowd.folk.filter(func(p: Person) -> bool: return p.act.get("shop", "") == "inn").size(); ok(inn >= 4, "the inn is busy in the evening: %d" % inn)
	w.sleep_until(10.0); await get_tree().create_timer(1.0).timeout; ok(out.call() > day * .8, "and everybody is back in the morning: %d" % out.call())
	print("errands: %d checks, %d failed; %d out by day, %d by night, %d at the inn" % [n, bad, day, night, inn]); get_tree().quit(mini(bad, 100))
