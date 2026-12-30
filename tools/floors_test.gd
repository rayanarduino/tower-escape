extends Node
## Floors 4 to 10: what is different about each, the way through that nobody has to fight for, and the Warden who can be let off.
## godot --headless --fixed-fps 60 res://tools/floors_test.tscn     (FLOOR=6 for one of them)
var n := 0; var bad := 0; var w: HighFloor
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func _ready() -> void: go.call_deferred()
func ticks(k: int) -> void: for i in k: await get_tree().physics_frame
func start(f: int, mode: String, flags: Array, room: int, story := {}) -> void:
	if is_instance_valid(w): w.queue_free(); await ticks(2)
	Game.create(0, "Test", false, "Knight", mode); Game.profile.highest = f - 1; Game.profile.floor = f; for k: String in story: Game.profile.story[k] = story[k]
	Game.begin_trial(5); for x: String in flags: Game.set_flag(x)
	Game.profile.trial.room = room; w = TowerFloor.make(f); add_child(w); await ticks(20); w.player.hp = 1e6
func upto(i: int) -> Array: return range(1, i).map(func(k: int) -> String: return "r%d" % k)
func go_to(p: Vector3) -> void: w.player.global_position = p + Vector3(0, .05, 0); w.player.velocity = Vector3.ZERO; w.player.reset_physics_interpolation(); w.player.hp = 1e6; await ticks(3)
func uses(word: String) -> Array: return w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable and word in String(x.prompt) and x.enabled)
func near(word: String, room: int) -> Array: return uses(word).filter(func(u: Node3D) -> bool: return w._room_of(u.global_position) == room)
func reachable(u: Node3D) -> bool: var p := w.nav_point(u.global_position); return p.distance_to(u.global_position) < 1.3 and w.path(w.player.global_position, p).size() > 1
func ring(f: int, m := "Normal", story := {}, extra := []) -> bool:
	await start(f, m, upto(Floors.get_floor(f).rooms.size() + 1) + extra, Floors.get_floor(f).rooms.size() + 1, story); await go_to(w.rc + Vector3(0, 0, 9)); await ticks(300); w.player.hp = 1e6; ok(w.fighting_warden(), "floor %d %s: the Warden is up" % [f, m]); return w.fighting_warden()
func freed(f: int, key: String) -> void: ok(w.boss.calm and not w.boss.dead and Game.flag("boss"), "floor %d: let off, and the floor is won" % f); ok(Game.cur().story.get(key, "") == "relieved", "floor %d: remembered" % f); await ticks(200); ok(w.gates.ascent.open, "floor %d: the way up" % f)
func hold(e: Enemy) -> void: e.deaf = true; e.ai = Enemy.A.SCRIPT

func go() -> void:
	SaveStore.dir = "user://floors_test_%d/" % OS.get_process_id(); Floors.released = 10; var only := int(OS.get_environment("FLOOR"))
	for f in range(4, 11):
		if only != 0 and only != f: continue
		# every room: somebody in it, a way in and a way out, and the gate opens when they are gone
		for m: String in ["Easy", "Normal", "Hell"]:
			await start(f, m, [], 0)
			for i in range(1, w.plan.size()):
				w._fill(i); await ticks(2); var q: Dictionary = w.plan[i]; var a := Vector3(q.ix, 0, q.z0 - 1.0); var b := Vector3(q.ox, 0, q.z1 + 1.2); var way := w.path(a, b); ok(way.size() > 1 and way[-1].distance_to(b) < 1.0, "floor %d %s: %s can be crossed" % [f, m, q.name])
				if q.pack == "": continue
				var es := w.of("r%d" % i); ok(es.size() >= 2, "floor %d %s: %s has %d" % [f, m, q.name, es.size()]); for e: Enemy in es: ok(w.nav_point(e.position).distance_to(e.position) < 1.0, "floor %d %s: %s stands on the floor in %s" % [f, m, e.id, q.name])
				if m == "Normal": for e: Enemy in es: e.calm = false; e._die()
				if m == "Normal" and w._locks(q) and q.kind != "chains": await ticks(3); ok(Game.flag("r%d" % i), "floor %d: %s opens for a fighter" % [f, q.name])
		await call("floor%d" % f)
	print("floors: %d checks, %d failed" % [n, bad]); get_tree().quit(int(bad > 0))

func floor4() -> void:
	await start(4, "Normal", [], 1); w._fill(1); await ticks(5); for e: Enemy in w.of("r1"): hold(e)
	ok(near("Ring for supper", 1).size() == 1 and reachable(near("Ring for supper", 1)[0]), "supper can be rung"); near("Ring for supper", 1)[0].use(); await ticks(5); ok(Game.flag("r1") and w.of("r1").all(func(e: Enemy) -> bool: return e.calm), "supper is served"); w.of("r1")[0].take(50, {}, 1, Vector3.ZERO); ok(w.of("r1")[0].hp > 0, "and nobody is hurt at it")
	var js := w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is FireJet); ok(js.size() == 9, "nine ovens, found %d" % js.size())
	await start(4, "Normal", ["r1"], 2); w._fill(2); await ticks(5); var e2: Enemy = w.of("r2")[0]; hold(e2); var j: FireJet = w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is FireJet and w._room_of(x.global_position) == 2)[0]; e2.global_position = j.global_position + j.global_transform.basis.z * 3.0; await go_to(j.global_position + j.global_transform.basis.z * 4.6); var h0: float = e2.hp; await ticks(400); ok(e2.hp < h0, "an oven burns them"); ok(w.player.hp < 1e6, "and you")
	if await ring(4): for k in 3: uses("Push the hand on")[0].use(); await ticks(440); w.player.hp = 1e6
	await freed(4, "carver")
func floor5() -> void:
	for i in [1, 2, 4]:
		await start(5, "Normal", upto(i), i); w._fill(i); await ticks(5); for e: Enemy in w.of("r%d" % i): hold(e)
		var us := near("Pull the bell rope", i); ok(us.size() == 1 and reachable(us[0]), "room %d: a rope in reach" % i); if us.is_empty(): continue
		for k in 3: us[0].use(); await ticks(380); w.player.hp = 1e6
		ok(Game.flag("r%d" % i) and w.of("r%d" % i).all(func(e: Enemy) -> bool: return e.calm), "room %d: they have had enough" % i)
	await start(5, "Normal", [], 1); w._fill(1); await ticks(5); var e1: Enemy = w.of("r1")[0]; e1.ai = Enemy.A.COMBAT; var hp0: float = w.player.hp; await go_to(w.nav_point(e1.global_position + Vector3(0, 0, 6))); await ticks(25); e1.ai = Enemy.A.COMBAT; w.toll(); ok(e1.ai == Enemy.A.STUN, "the bell stops them"); ok(w.player.hp < hp0 and w.player.statuses.has("slow"), "and you, unbraced")
	if await ring(5):
		for k in 3: w.toll(); await ticks(30); w.player.hp = 1e6; var u := uses("Tie the rope"); ok(u.size() == 3 - k, "ropes hang down after a toll"); u[0].use(); await ticks(60)
	await freed(5, "ringer"); ok(uses("Sleep for").size() == 1 and uses("Buy a Health").size() == 1, "a bed and a merchant at the top"); Game.profile.trial.gain.gold = 100; var p0: int = Game.cur().potions.health; uses("Buy a Health")[0].use(); ok(Game.cur().potions.health == p0 + 1 and Game.profile.trial.gain.gold == 55, "and the merchant sells")
func floor6() -> void:
	for i in [1, 2, 3, 4]:
		await start(6, "Normal", upto(i), i); w._fill(i); await ticks(5); for e: Enemy in w.of("r%d" % i): hold(e)
		var us := near("Light the lamp", i); ok(us.size() == 3 and us.all(reachable), "room %d: three lamps in reach" % i); for u: Interactable in us: u.use()
		await ticks(3); ok(Game.flag("r%d" % i), "room %d: morning" % i)
	await start(6, "Normal", [], 1); w._fill(1); await ticks(5); var L: Interactable = near("Light the lamp", 1)[1]; L.use(); var e1: Enemy = w.of("r1")[0]; await go_to(L.global_position + Vector3(-1.2, 0, 0)); e1.global_position = L.global_position + Vector3(-3.0, 0, 0); e1.alert(); for k in 90: await ticks(1); w.player.hp = 1e6
	ok(w.flat(e1.global_position, L.global_position) > 3.6, "it stays out of the light (%.1f)" % w.flat(e1.global_position, L.global_position))
	if await ring(6): for u: Interactable in uses("Light the lamp"): u.use(); await ticks(30)
	await freed(6, "marksman")
func floor7() -> void:
	for i in [1, 3, 4]:
		await start(7, "Normal", upto(i), i); w._fill(i); await ticks(5); for e: Enemy in w.of("r%d" % i): hold(e)
		var ws: Array = w._wicks.filter(func(W: Dictionary) -> bool: return W.room == i); ok(ws.size() == 3 and ws.all(func(W: Dictionary) -> bool: return reachable(W.use)), "room %d: three candles in reach" % i); ws.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.h > b.h)
		for W: Dictionary in ws: W.use.use()
		await ticks(3); ok(not Game.flag("r%d" % i), "room %d: the wrong order is only dark" % i); await ticks(1350); ok(w.lit_in(i) == 3, "room %d: they light again" % i); ws.reverse(); for W: Dictionary in ws: W.use.use()
		await ticks(3); ok(Game.flag("r%d" % i), "room %d: amen" % i)
	await start(7, "Normal", [], 1); w._fill(1); await ticks(5); var e1: Enemy = w.of("r1")[0]; await go_to(w.at(w.plan[1], 0, 2)); e1.ai = Enemy.A.STUN; e1._stun = 9; e1.hp = 10; await ticks(130); ok(e1.hp > 10, "candles mend them")
	if await ring(7): ok(w.ward > .4, "hard to hurt in the light"); for u: Interactable in uses("Snuff"): u.use(); await ticks(20)
	await freed(7, "eater")
func floor8() -> void:
	for i in [1, 2, 4, 5]:
		await start(8, "Normal", upto(i), i); w._fill(i); await ticks(5); for e: Enemy in w.of("r%d" % i): hold(e)
		var st: Array = w._dummies.filter(func(d: Variant) -> bool: return d is HighFloor.Standard and d.room == i); ok(st.size() == 1, "room %d: a standard" % i); await ticks(3); ok(w.of("r%d" % i).any(func(e: Enemy) -> bool: return e.sheltered > 0), "room %d: it shelters them" % i); ok(near("Sound the stand-down", i).is_empty(), "room %d: not yet" % i)
		ok(w.nav_point(st[0].global_position).distance_to(st[0].global_position) < 1.5, "room %d: it can be reached" % i); st[0].fall(); await ticks(5); ok(w.of("r%d" % i).all(func(e: Enemy) -> bool: return e.sheltered == 0), "room %d: and then it does not" % i); var us := near("Sound the stand-down", i); ok(us.size() == 1 and reachable(us[0]), "room %d: the horn" % i); if us.size() == 1: us[0].use(); await ticks(3); ok(Game.flag("r%d" % i), "room %d: as you were" % i)
	if await ring(8, "Normal", {}, ["order"]): ok(uses("Read out").is_empty(), "it will not listen yet"); w.boss.hp = w.boss.max_hp * .45; await ticks(120); ok(uses("Read out").size() == 1, "now it might"); uses("Read out")[0].use(); await ticks(5)
	await freed(8, "captain")
func floor9() -> void:
	await start(9, "Normal", [], 1); w._fill(1); await ticks(5); ok(w.of("r1").all(func(e: Enemy) -> bool: return e.asleep), "asleep"); ok(w._boards.size() >= 8, "boards to give you away"); await go_to(w._boards[0][0]); w.player.velocity = Vector3(0, 0, -5); w._creak_t = 0; w._tick_own(.016); ok(w._creak_t > 0, "running creaks"); w._creak_t = 0; w.player.velocity = Vector3(0, 0, -2); w._tick_own(.016); ok(w._creak_t <= 0, "walking does not")
	if await ring(9): for k in 1300: w.player.hp = 1e6; w.player.velocity = Vector3.ZERO; await ticks(1); if w.boss.calm: break
	await freed(9, "nurse")
func floor10() -> void:
	await start(10, "Normal", [], 0); w._fill(1); await go_to(w.at(w.plan[1], 2.0, 3.4)); await ticks(10); ok(w.of("r1").all(func(e: Enemy) -> bool: return e.calm), "a queue"); uses("Take a number")[0].use(); await ticks(900); ok(Game.flag("r1"), "forty-four")
	await start(10, "Normal", [], 0); w._fill(1); await go_to(w.at(w.plan[1], 0, 3.0)); await ticks(10); w.make_noise(w.player.global_position, 6, "swing"); await ticks(5); ok(w.of("r1").all(func(e: Enemy) -> bool: return not e.calm), "or a riot")
	if await ring(10): w.boss.hp = w.boss.max_hp * .45; await ticks(120); ok(uses("Speak").is_empty(), "nobody to speak for you"); ok(w._filled.has("adds"), "and he calls the guard")
	if await ring(10, "Normal", {"sitter": "relieved", "carver": "relieved", "nurse": "relieved", "captain": "relieved"}): w.boss.hp = w.boss.max_hp * .45; await ticks(120); ok(uses("Speak").size() == 1, "four witnesses"); ok(not w._filled.has("adds"), "he calls nobody"); uses("Speak")[0].use(); await ticks(5)
	await freed(10, "castellan")
	await start(10, "Normal", upto(4), 4); w._fill(4); await ticks(5); var big: Enemy = null # a brute is wider than the way past the altar steps: it used to push at the corner for ever
	for e: Enemy in w.of("r4"): if e.id == "brute" and big == null: big = e
	for e: Enemy in w.of("r4"): if e != big: hold(e); e.global_position = w.at(w.plan[4], 6.0, 20.0)
	for spot: Vector3 in [Vector3(-12.95, .02, -102.16), Vector3(-12.94864, .000941, -102.1482), Vector3(-12.94984, .000942, -102.1612)]: # the last two are where real fights left it, feet pinned under the edge of the slope
		big.global_position = spot; big.velocity = Vector3.ZERO; big.reset_physics_interpolation(); big.ai = Enemy.A.IDLE; await go_to(Vector3(-3.7, 0, -100.84)); big.alert(); var near := 99.0
		for k in 480: w.player.hp = 1e6; w.player.velocity = Vector3.ZERO; await ticks(1); near = minf(near, big.global_position.distance_to(w.player.global_position)); if near < 3.6: break
		ok(near < 3.6, "a brute gets past the altar steps from %s (%.1f)" % [spot, near])
