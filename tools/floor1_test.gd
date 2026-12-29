extends Node
## What changes between climbs on Floor 1: the golden goblin caught three times, bored, and out of reach; the cat; the quiet ending.
## godot --headless --fixed-fps 60 res://tools/floor1_test.tscn
var n := 0; var bad := 0; var w: Floor1
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func _ready() -> void: go.call_deferred()
func ticks(k: int) -> void: for i in k: await get_tree().process_frame
func start(seed_: int, flags: Array, room: int) -> void:
	if is_instance_valid(w): w.queue_free(); await ticks(2)
	Game.create(0, "Test", false, "Knight", "Easy"); Game.begin_trial(seed_); for f in flags: Game.set_flag(f)
	Game.profile.trial.room = room; w = Floor1.new(); add_child(w); await ticks(20); w.player.hp = 1e6
func seed_for(odd: String, gold: bool) -> int:
	for s in 900: if Watch.oddity(s) == odd and Golden.here(s) == gold: return s
	return -1
func go() -> void:
	SaveStore.dir = "user://floor1_test_%d/" % OS.get_process_id()
	for stage in 3:
		var fl := ["hall_done", "seals", "gauntlet"]; for i in stage: fl.append("gold%d" % i)
		await start(seed_for("", true), fl, Golden.STAGES[stage].room); await ticks(90); var g: Golden = w._golden
		ok(is_instance_valid(g), "stage %d: it is there" % stage); if not is_instance_valid(g): continue
		var box: Array = Golden.STAGES[stage].box; g._seen = true; g._left = 60.0; var out := 0; var far := 0.0; var last := g.global_position; var jump := 0.0
		# a person at a sprint, always running at it
		var got := false; var i_ := 0
		for i in 1500:
			i_ = i; var to := g.global_position - w.player.global_position; to.y = 0
			if to.length() < 1.5 and g._dash <= 0: got = true; break
			var way := NavigationServer3D.map_get_path(w.nav_map, w.player.global_position, g.global_position, true); if way.size() > 1 and to.length() > 3.0: to = way[1] - w.player.global_position; to.y = 0; if to.length() < .3 and way.size() > 2: to = way[2] - w.player.global_position; to.y = 0
			w.player.global_position += to.normalized() * Player.SPRINT / 60.0; await ticks(1); var p := g.global_position; jump = maxf(jump, p.distance_to(last)); far += p.distance_to(last); last = p
			if p.x < box[0] - 1.5 or p.x > box[2] + 1.5 or p.z < box[1] - 1.5 or p.z > box[3] + 1.5: out += 1
		ok(got, "stage %d: a sprint catches it" % stage); print("  stage %d: ran %.0f m, %.1f s" % [stage, far, i_ / 60.0]); ok(far > 9.0, "stage %d: it ran %.0f m, %.1f s" % [stage, far, i_ / 60.0]); ok(jump < .4, "stage %d: it never jumps (%.2f)" % [stage, jump]); ok(out == 0, "stage %d: it stays in its room (%d)" % [stage, out])
		var gold: int = Game.profile.trial.gain.gold; g._dash = 0; g.struck({}, g.mid()); await ticks(40); ok(Game.profile.trial.gain.gold > gold and Game.flag("gold%d" % stage), "stage %d: pays" % stage); ok(not is_instance_valid(g) and w._dummies.all(func(d: Variant) -> bool: return is_instance_valid(d)), "stage %d: gone cleanly" % stage)
	ok("golden" in Game.profile.feats, "three catches are remembered")
	await start(seed_for("", true), ["hall_done"], 1); await ticks(90); var b: Golden = w._golden; b._seen = true; b._left = .1; await ticks(60); ok(Game.flag("gold_lost") and not is_instance_valid(b), "it gets bored"); await ticks(120); ok(not is_instance_valid(w._golden), "and does not come back")
	await start(seed_for("", false), ["hall_done"], 1); await ticks(120); ok(not is_instance_valid(w._golden), "some climbs have none")
	await start(seed_for("cat", false), ["hall_done"], 3); await ticks(10); var cat: Array = w.find_children("*", "Interactable", true, false).filter(func(u: Variant) -> bool: return "cat" in String(u.prompt)); ok(cat.size() == 1, "one cat"); if cat.size() == 1: cat[0].used.emit(); ok(Game.flag("cat"), "it was greeted")
	await start(3, ["hall_done", "seals", "gauntlet", "boss"], 6); w.player.global_position = Vector3(0, 0, -132); Game.profile.trial.flawless = true; await ticks(60); ok(w._quiet_done and w._dusk > .05, "the quiet ending begins"); await ticks(1100); ok(w._dusk < .1, "and the light comes back")
	print("floor 1 extras: %d checks, %d failed" % [n, bad]); get_tree().quit(int(bad > 0))
