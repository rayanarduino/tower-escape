extends Node
## Floor 3's own ways through: the scales, the rolling stones, and the Sitter being relieved.
## godot --headless --fixed-fps 60 res://tools/floor3_test.tscn
var n := 0; var bad := 0; var w: LongStair
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func _ready() -> void: go.call_deferred()
func ticks(k: int) -> void: for i in k: await get_tree().physics_frame
func start(mode: String, flags: Array, room: int) -> void:
	if is_instance_valid(w): w.queue_free(); await ticks(2)
	Game.create(0, "Test", false, "Knight", mode); Game.profile.highest = 2; Game.profile.floor = 3
	Game.begin_trial(5); for f in flags: Game.set_flag(f)
	Game.profile.trial.room = room; w = LongStair.new(); add_child(w); await ticks(20)
func go_to(p: Vector3) -> void: w.player.global_position = p + Vector3(0, .05, 0); w.player.velocity = Vector3.ZERO; w.player.reset_physics_interpolation(); await ticks(3)
func of(enc: String) -> Array: return w.enemies.filter(func(e: Enemy) -> bool: return e.encounter == enc and not e.dead)
func uses(word: String) -> Array: return w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable and word in String(x.prompt) and x.enabled)
func go() -> void:
	SaveStore.dir = "user://floor3_test_%d/" % OS.get_process_id(); Floors.released = 3
	for i in [1, 2, 4]:
		var fl := []; for k in range(1, i): fl.append("r%d" % k)
		await start("Normal", fl, i); w._fill(i); await ticks(20); var es := of("r%d" % i); for e: Enemy in es: e.deaf = true; e.ai = Enemy.A.SCRIPT
		ok(es.size() >= 2, "room %d: somebody is here" % i); var pan: Array = w._pans.filter(func(p: Array) -> bool: return p[0] == i)[0]; await go_to(w.spawn_at(i)); w.player.hp = 1e6
		ok(not w.gates["g%d" % i].open, "room %d: shut" % i); var st := uses("Roll the stone").filter(func(u: Node3D) -> bool: return u.global_position.distance_to((pan[2] as Node3D).global_position) < 24.0 and w._room_of(u.global_position) == i); ok(st.size() == 3, "room %d: three stones, found %d" % [i, st.size()])
		for u: Interactable in st: ok(w.path(w.player.global_position, w.nav_point(u.global_position)).size() > 1 and w.nav_point(u.global_position).distance_to(u.global_position) < 1.2, "room %d: a stone can be reached" % i)
		(st[0] as Interactable).use(); (st[1] as Interactable).use(); await ticks(420); ok(pan[5] == 2 and not Game.flag("r%d" % i), "room %d: two stones are four, and four is not five" % i)
		await go_to(pan[2].global_position); await ticks(150); ok(Game.flag("r%d" % i) and w.gates["g%d" % i].open, "room %d: you are the fifth" % i); ok(w._alive("r%d" % i), "room %d: and nobody was hurt" % i)
	ok("balanced" in Game.profile.feats, "remembered")
	# a stone does not stop for people
	await start("Normal", ["r1"], 2); w._fill(2); await ticks(20); var e2: Enemy = of("r2")[0]; e2.deaf = true; w.player.hp = 1e6; var s2: Interactable = uses("Roll the stone").filter(func(u: Node3D) -> bool: return w._room_of(u.global_position) == 2)[0]; var pn: Array = w._pans.filter(func(p: Array) -> bool: return p[0] == 2)[0]
	var way := w.path(s2.global_position, pn[2].global_position); e2.global_position = way[0].lerp(way[1], .5); e2.ai = Enemy.A.SCRIPT; await ticks(2); s2.use(); await ticks(60); ok(e2.ai == Enemy.A.STUN, "it goes through whoever is standing there")
	# the Sitter
	for m in ["Easy", "Normal"]:
		await start(m, ["r1", "r2", "r3", "r4"], 5); await go_to(w.rc + Vector3(0, 0, 9)); w.player.hp = 1e6; await ticks(330); ok(w.boss != null and w._boss_state == 3, m + ": the Sitter is up"); if w.boss == null: continue
		var xp: int = Game.profile.trial.gain.xp; var b: Enemy = w.boss; var us := uses("Roll it to the seat"); ok(us.size() == 4, m + ": four stones"); for u: Interactable in us: u.use(); await ticks(200); w.player.hp = 1e6
		await ticks(120); ok(b.calm and not b.dead, m + ": he is let off"); ok(Game.flag("boss") and Game.profile.trial.gain.xp > xp, m + ": the floor is won, and pays"); ok(Game.cur().story.get("sitter", "") == "relieved", m + ": it is remembered"); await ticks(200); ok(w.gates.ascent.open, m + ": the way up is open")
	await start("Normal", ["r1", "r2", "r3", "r4"], 5); await go_to(w.rc + Vector3(0, 0, 9)); w.player.hp = 1e6; await ticks(330); w.boss.hp = w.boss.max_hp * .45; w.boss._turn_phase(); await ticks(60); w.boss._die(); await ticks(200); ok(Game.flag("boss") and w.gates.ascent.open, "or he can be beaten")
	print("floor 3: %d checks, %d failed" % [n, bad]); get_tree().quit(int(bad > 0))
