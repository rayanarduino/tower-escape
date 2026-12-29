extends Node
## Floor 2's own ways through: the musical box, the Great Tun, the barrel that is not one, the cages and the keys.
## godot --headless --fixed-fps 60 res://tools/floor2_test.tscn
var n := 0; var bad := 0; var w: Cellars
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func _ready() -> void: go.call_deferred()
func ticks(k: int) -> void: for i in k: await get_tree().physics_frame
func seed_for(odd: String) -> int:
	for s in 400: if Cellars.oddity(s) == odd: return s
	return -1
func start(mode: String, seed_: int, flags: Array, room: int, keys := "") -> void:
	if is_instance_valid(w): w.queue_free(); await ticks(2)
	Game.create(0, "Test", false, "Knight", mode); Game.profile.highest = 1; Game.profile.floor = 2; if keys != "": Game.profile.story["keys"] = keys
	Game.begin_trial(seed_); for f in flags: Game.set_flag(f)
	Game.profile.trial.room = room; w = Cellars.new(); add_child(w); await ticks(20)
func go_to(p: Vector3) -> void: w.player.global_position = p + Vector3(0, .05, 0); w.player.velocity = Vector3.ZERO; w.player.reset_physics_interpolation(); await ticks(3)
func of(enc: String) -> Array: return w.enemies.filter(func(e: Enemy) -> bool: return e.encounter == enc and not e.dead)
func use(word: String) -> bool:
	for u: Variant in w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable): if word in String(u.prompt) and u.enabled: u.used.emit(); return true
	return false
func go() -> void:
	SaveStore.dir = "user://floor2_test_%d/" % OS.get_process_id(); Floors.released = 2
	# the Cold Store
	await start("Normal", seed_for(""), [], 1); await ticks(30); var sl := of("r1"); ok(sl.size() == 4 and sl.all(func(e: Enemy) -> bool: return e.asleep), "everybody is asleep")
	await go_to(w.at(w.plan[1], 0, 1.5)); ok(use("Wind"), "the box can be wound"); await go_to(w.at(w.plan[1], -1.6, 8.4)); w._mumble = 0; await ticks(70); ok(sl.any(func(e: Enemy) -> bool: return e.get_children().any(func(c: Node) -> bool: return c is Label3D and "..." in c.text)), "somebody talks in their sleep")
	for i in 12: w.make_noise(sl[0].global_position, 20, "swing"); await ticks(6)
	ok(sl.all(func(e: Enemy) -> bool: return e.asleep), "nobody hears a thing while it plays"); await go_to(w.at(w.plan[1], 3.0, 2.0)); ok(use("Take the musical"), "the box can be taken"); await ticks(200)
	ok(sl.filter(func(e: Enemy) -> bool: return not e.asleep).size() >= 1, "and the silence wakes one"); ok(Game.flag("box"), "the box is remembered")
	# the Great Tun
	for m in ["Easy", "Normal", "Nightmare"]:
		await start(m, seed_for(""), ["r1"], 2); w._fill(2); await ticks(20); var pk := of("r2"); ok(pk.size() >= 1, m + ": somebody works here"); await go_to(w.at(w.plan[2], 7.4, 5.0)); w.player.hp = 1e6
		for e: Enemy in pk: e.deaf = true
		ok(use("Pull the cord"), m + ": the cord pulls"); await go_to(w.at(w.plan[2], 0, -3.0)); var t := 0
		while t < 3000 and not Game.flag("r2"): t += 10; await ticks(10)
		ok(Game.flag("r2") and pk.all(func(e: Enemy) -> bool: return e.asleep), "%s: they drink and nod off (%.0f s)" % [m, t / 60.0]); ok(w.gates.g2.open if "open" in w.gates.g2 else true, m + ": the gate is open"); print("  %s: %.0f s, %d of them" % [m, t / 60.0, pk.size()])
	# not a barrel
	await start("Normal", seed_for("barrel"), ["r1", "r2", "casks", "r3"], 4); w._fill(4); await ticks(20); var k := of("r4").size(); ok(is_instance_valid(w._hider), "one barrel too many"); await go_to(w._hide_at + Vector3(0, 0, 2.0)); await ticks(20); ok(of("r4").size() == k + 1, "and it stands up")
	# the ring
	for m in ["Easy", "Normal"]:
		await start(m, 3, ["r1", "r2", "casks", "r3", "r4", "box"], 5); w._fill(5); await ticks(5); var pr := of("adds"); ok(pr.size() == 2 and pr.all(func(e: Enemy) -> bool: return e.calm), m + ": two in cages"); var at0: Vector3 = pr[0].global_position
		await go_to(w.rc + Vector3(0, 0, 9)); w.player.hp = 1e6; pr[0].take(50, {}, 1.0, pr[0].mid()); ok(pr[0].hp == pr[0].max_hp, m + ": bars keep blows out"); await ticks(330); ok(w.boss != null and w._boss_state == 3, m + ": the Keeper is up"); if w.boss == null: continue
		w.boss.hp = w.boss.max_hp * .45; w.boss._turn_phase(); await ticks(130); ok(w.boss.ai == Enemy.A.STUN, m + ": it stops to listen"); await ticks(120)
		ok(pr[0].calm == (m == "Easy"), m + ": the cages open when they should"); if m != "Easy": ok(pr[0].global_position.distance_to(at0) > 1.0, m + ": and they come out"); 
		var bs: Enemy = w.boss; bs._die(); await ticks(60); ok(Game.flag("boss"), m + ": the floor is won"); await go_to(w.rc + Vector3(0, 0, 8)); await ticks(900)
		ok(of("kept").size() == 2 and of("kept").all(func(e: Enemy) -> bool: return e.ai == Enemy.A.SCRIPT), m + ": they go back by themselves"); ok(use("Leave the keys"), m + ": the keys can be left"); ok(Game.cur().story.get("keys", "") == "left", m + ": and that is remembered")
	await start("Normal", 3, ["r1", "r2", "casks", "r3", "r4"], 5, "left"); w._fill(5); await ticks(5); ok(of("adds").is_empty(), "later the cages are empty")
	print("floor 2: %d checks, %d failed" % [n, bad]); get_tree().quit(int(bad > 0))
