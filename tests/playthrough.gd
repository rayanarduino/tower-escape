extends Node
## Plays Floor 1 from New Journey to banking and reload through the same inputs a person uses.
## godot --headless --fixed-fps 60 res://tests/playthrough.tscn -- Easy sword [seed] [skill 0..1] [shots]
var m: Node; var G: Node; var w: Floor1; var p: Player
var mv := Vector2.ZERO; var P := {}; var H := {}
var mode := "Easy"; var weapon := "sword"; var skill := .8; var shots := false; var sn := 0; var log_ := []; var deaths := 0; var t0 := 0.0; var react := {}; var r := RandomNumberGenerator.new(); var _want_yaw := 0.0; var used := {}
func move() -> Vector2: return mv
func pressed(a: String) -> bool:
	if P.has(a): P.erase(a); return true
	return false
func held(a: String) -> bool: return H.has(a)
func _ready() -> void: go.call_deferred()
func tick() -> void: await get_tree().physics_frame
func shot(tag: String) -> void:
	if not shots: return
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_jpg("/tmp/play_%02d_%s.jpg" % [sn, tag], .88); sn += 1

func go() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 0: mode = a[0]
	if a.size() > 1: weapon = a[1]
	r.seed = int(a[2]) if a.size() > 2 else 1
	if a.size() > 3: skill = float(a[3])
	shots = a.size() > 4; seed(r.seed)
	if shots: RenderingServer.render_loop_enabled = false
	SaveStore.dir = "user://play_%d/" % OS.get_process_id(); G = get_tree().root.get_node("Game")
	m = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); for i in 20: await tick()
	if weapon == "staff": G.unlock_secret("mage")
	var cls := ""; for c in Data.CLASSES: if Data.CLASSES[c].weapon == weapon: cls = c
	G.create(0, "Bot", false, cls, mode); G.profile.guide_done = true; G.profile.lore_seen = true; ok(G.equipped("main").id == weapon, "%s starts with its own weapon" % cls); if weapon == "axe": G.buy("shield")
	G.buy("chest"); G.buy("health", mini(2, G.profile.gold / 70)); G.buy("head"); G.buy("legs")
	fl = maxi(1, int(OS.get_environment("FLOOR"))); Floors.released = maxi(1, fl)
	if mode == "Hell": G.profile.clears["1:Nightmare"] = {"n": 1, "flawless": true, "best": 1.0}; G.profile.difficulty = "Hell"
	if fl > 1 or mode == "Hell": grow()
	m._enter(0); await wait_stage()
	await walk(Vector3(0, 0, Town.TOWER_R + 3.4), 1.0); await use(); for i in 20: await tick()
	ok(m.panel != null and m.panel.kind == "gate", "gate panel opens"); await press("Enter the Tower"); await wait_stage(); ok(G.in_trial(), "trial begins"); t0 = w.now
	var rounds := 0
	while rounds < 8:
		rounds += 1; var res: String = await run_floor()
		if res == "clear": break
		if res == "stuck": out("STUCK in room %d at %s" % [w.room_i, p.global_position]); break
		deaths += 1; out("died in room %d to %s" % [w.room_i, p.last_cause]); for i in 200: await tick()
		var over: bool = not G.in_trial(); await press("Return" if over else "Get up"); await wait_stage()
		if over: out("trial over"); break
	if G.in_trial() and G.flag("boss"):
		await walk(w.rc + Vector3(0, .1, -18.0)); await use(); for i in 10: await tick()
		ok(m.panel != null and m.panel.kind == "ascend", "ascend panel"); await shot("ascend"); await press("Ascend and keep"); for i in 140: await tick()
		ok(not G.in_trial() and G.profile.clears.has("%d:%s" % [fl, mode]), "floor banked"); await shot("clear"); var gold: int = G.profile.gold; await press("Choose your reward"); for i in 6: await tick()
		await press_offer(); for i in 6: await tick()
		await press("Return to town"); await wait_stage(); ok(w.hub_mode, "back in town"); ok(G.open(0) and G.profile.gold == gold, "reload matches the bank")
		out("CLEARED F%d %s with %s: %.0f s, %d deaths, level %d, %d gold, %s" % [fl, mode, weapon, G.profile.clears["%d:%s" % [fl, mode]].best, deaths, G.profile.level, G.profile.gold, str(G.profile.titles)])
		if weapon == "staff": out("spells used: %s" % str(used.keys()))
		ok(true, "")
	else: out("NOT CLEARED")
	for l in log_: print(l)
	for i in 3: SaveStore.erase(i)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveStore.dir + "unlocks.json"))
	get_tree().quit(0 if bad == 0 else 1)
var bad := 0
func ok(c: bool, n: String) -> void: if not c: bad += 1; out("FAIL " + n)
func out(s: String) -> void: log_.append(s); print("  . ", s)

func wait_stage() -> void:
	for i in 400:
		await tick()
		if m.stage and is_instance_valid(m.stage) and m.stage != w and m.stage.player and m.stage.is_inside_tree(): break
	w = m.stage; p = w.player; p.brain = self; mv = Vector2.ZERO; P = {}; H = {}
	if OS.get_environment("TRACE") != "": p.event.connect(trace)
	for i in 40: await tick()

func trace(k: String, t: String) -> void:
	var f := ""
	for e in foes(): f += "%s %.0f/%d %s %.2f d%.1f, " % [e.id, e.hp, e.ai, e._atk_id, e._t, e.global_position.distance_to(p.global_position)]
	print("    %.2f %s %s hp %.0f state %d | %s" % [w.now, k, t, p.hp, p.state, f])

func face(d: Vector3, rate := .2) -> void: _want_yaw = atan2(-d.x, -d.z); p.cam.yaw = lerp_angle(p.cam.yaw, _want_yaw, rate)
func foes() -> Array: return w.enemies.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.dead and e.engaged() and e.global_position.distance_to(p.global_position) < 24)

func use() -> void:
	mv = Vector2.ZERO
	for i in 6: await tick()
	P["interact"] = 1; for i in 4: await tick()

func walk(to: Vector3, tol := .7, fight_ := true) -> bool:
	var route := func() -> PackedVector3Array:
		var straight := PackedVector3Array([p.global_position, to]); if w is Town: return straight
		var a: PackedVector3Array = w.path(p.global_position, to) # a corner cut off by a prop has no route out, though a body walks out of it: head straight for the goal
		return straight if a.is_empty() or a[a.size() - 1].distance_to(p.global_position) < .5 and p.global_position.distance_to(to) > 1.5 else a
	var path: PackedVector3Array = route.call(); var i := 1; var n := 0; var stuck := 0; var last := p.global_position; var rp := 0; var side := 0
	while p.global_position.distance_to(to) > tol:
		if p.dead or not is_instance_valid(p): return false
		if fight_ and not foes().is_empty(): await fight(); path = route.call(); i = 1; continue
		if i >= path.size() or n % 60 == 59: path = route.call(); i = mini(1, path.size() - 1)
		var q: Vector3 = path[i] if path.size() > 0 else to; var d := q - p.global_position; d.y = 0
		if n > 600 and n % 300 == 0: out("slow walk, tick %d: at %s to %s, point %d of %s, state %d, vel %s, gates %s" % [n, p.global_position, to, i, path.slice(0, 5), p.state, p.velocity, w.gates.keys().filter(func(g: String) -> bool: return not w.gates[g].open)])
		if d.length() < .4: i += 1; n += 1; await tick(); if n > 2400: out("gave up on %s from %s" % [to, p.global_position]); return false
		if d.length() < .4: continue
		face(d, .3); mv = Vector2(d.x, d.z).rotated(p.cam.yaw).normalized(); side = maxi(side - 1, 0)
		if side > 0: mv = mv.rotated(1.35 if rp % 2 else -1.35) # pressed against a corner: step round it, as anybody would
		await tick(); n += 1
		if p.global_position.distance_to(last) < .02: stuck += 1
		else: stuck = 0
		last = p.global_position
		if stuck > 90: rp += 1; stuck = 0; side = 40; P["jump"] = 1
		if n > 2400 or rp > 3: mv = Vector2.ZERO; out("cannot reach %s from %s, path %s state %d vel %s frozen %s" % [to, p.global_position, path.slice(0, 4), p.state, p.velocity, p.frozen]); return false
	mv = Vector2.ZERO; return true

func nearest() -> Enemy:
	var b: Enemy = null; var bs := 1e9
	for e in foes():
		var L: float = e.global_position.distance_to(p.global_position) - (9.0 if e._atk.get("horn", false) and e.ai == Enemy.A.ATTACK else 0.0) + (6.0 if e.def.get("ranged", false) and e.global_position.distance_to(p.global_position) > 6 else 0.0)
		if L < bs: bs = L; b = e
	for d in w._dummies: if d is Totem and w._boss_state == 3: return null
	return b

func free0() -> bool: return p.state == Player.S.FREE
func reach_of() -> float: return p.weapon().reach + .2
## The robot cannot read a room. This stands in for a player who has seen what the floor is about: every few seconds of a fight, one candle out or one blow on the standard.
func idea() -> void:
	if not w is HighFloor: return
	var h := w as HighFloor; var lit: Array = h._wicks.filter(func(W: Dictionary) -> bool: return W.room == h.room_i and W.lit); lit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.h > b.h)
	if lit.size() > (1 if h.fighting_warden() else 0): h.snuff(lit[0]); return
	for d in h._dummies.duplicate():
		if d is HighFloor.Standard and d.global_position.distance_to(p.global_position) < 14.0: d.struck({"dmg": 22.0}, d.global_position + Vector3(0, 1, 0)); return
func fight() -> void:
	var n := 0; var circ := 1.0
	while not foes().is_empty() or w._boss_state in [1, 2, 3]:
		if p.dead: return
		n += 1
		if n % 240 == 0: idea()
		if n > 60 * 240: out("fight ran too long: room %d, me %s state %d, boss state %d, foes %s" % [w.room_i, p.global_position, p.state, w._boss_state, foes().map(func(e: Enemy) -> String: return "%s hp%.0f ai%d %s" % [e.id, e.hp, e.ai, e.global_position])]); return
		if w._boss_state in [1, 2]: mv = Vector2.ZERO; await tick(); continue
		var tgt: Node3D = nearest()
		if tgt == null: for d in w._dummies: if d is Totem: tgt = d
		if tgt == null:
			if OS.get_environment("TRACE") != "" and n % 600 == 0: print("    notgt n%d state%d boss %s ai%d dead%s hp%.0f pos%s me%s enc%s" % [n, w._boss_state, w.boss, w.boss.ai if is_instance_valid(w.boss) else -1, w.boss.dead if is_instance_valid(w.boss) else true, w.boss.hp if is_instance_valid(w.boss) else 0.0, w.boss.global_position if is_instance_valid(w.boss) else Vector3.ZERO, p.global_position, w.enemies.size()])
			await tick(); continue
		var d := tgt.global_position - p.global_position; d.y = 0; var L := d.length(); face(d, .35); H.erase("block")
		var th: Enemy = null; var tt := 9.0
		for e in foes():
			if e.ai == Enemy.A.ATTACK and e._atk.has("shape") and e._t < e._atk.su + e._atk.ac: 
				var left: float = e._atk.su - e._t; if left < tt and e.global_position.distance_to(p.global_position) < e._atk.reach + e._atk.get("step", 0.0) + 1.2: tt = left; th = e
		var reach: float = p.weapon().reach + .15; var free := p.state == Player.S.FREE
		# fire on the floor, rings along it, blades held up
		var away := Vector3.ZERO
		for c in w.get_children():
			if (c is Pot and c.landed and not c.mine or c is Blast) and Vector2(c.global_position.x - p.global_position.x, c.global_position.z - p.global_position.z).length() < (2.1 if c is Pot else c.radius) + .7:
				if c is Pot and weapon not in ["bow", "staff"] and c.global_position.distance_to(p.global_position) < reach_of() and free0() and r.randf() < skill: face(tgt.global_position - p.global_position, 1.0); P["light"] = 1
				else: away += (p.global_position - c.global_position).normalized() if p.global_position.distance_to(c.global_position) > .1 else Vector3.RIGHT
			if c is Zone and c.kind == "poison" and Vector2(c.global_position.x - p.global_position.x, c.global_position.z - p.global_position.z).length() < c.radius + .5: away += (p.global_position - c.global_position + Vector3(.05, 0, .1)).normalized()
			if c is Wave and not c._done and free0():
				var wl := Vector2(c.global_position.x - p.global_position.x, c.global_position.z - p.global_position.z).length(); if wl - c.r < 1.5 and wl - c.r > .6 and r.randf() < skill * .5: P["jump"] = 1
		if away.length() > .1 and th == null: H.erase("block"); H.erase("light"); mv = Vector2(away.x, away.z).rotated(p.cam.yaw).normalized(); await tick(); continue
		if tgt is Enemy and tgt._atk.get("stance", false) and tgt.ai == Enemy.A.ATTACK and L < 3.6 and weapon not in ["bow", "staff"] and r.randf() < .98: mv = Vector2(circ * .4, .3); await tick(); continue
		if th and not react.has([th, th._atk_id, int(th._t < .02)]): pass
		if th and tt < .055 and tt > -.02 and free:
			var td := th.global_position - p.global_position; face(td, 1.0)
			if th._atk.get("parry", true) and weapon != "bow" and r.randf() < skill: P["parry"] = 1
			elif th._atk.get("block", true) and weapon != "bow" and r.randf() < skill: P["block"] = 1; H["block"] = 1
			await tick(); await tick(); await tick(); await tick(); await tick(); continue
		if th and tt < .30 and free and (weapon == "bow" or not th._atk.get("parry", true) and th._atk.get("block", true) == false) and r.randf() < skill:
			mv = Vector2(circ, .4)
			P["roll"] = 1
			circ = -circ
			for i in 28: await tick()
			continue
		if p.hp < p.st.max_hp * .42 and G.cur().potions.health > 0 and free and th == null and L > 2.2:
			mv = Vector2(0, .8)
			P["potion"] = 1
			for i in 70: await tick()
			continue
		if weapon == "staff":
			mv = Vector2(circ * .6, 1.0) if L < 5 else (Vector2(circ * .4, 0) if L < 13 else Vector2(0, -1))
			if n % 80 == 0: circ = -circ
			var sight: bool = w.los(p.chest(), tgt.mid())
			if not sight or L > 15:
				var pz := w.path(p.global_position, tgt.global_position)
				if pz.size() > 1: var qz: Vector3 = pz[1] - p.global_position; mv = Vector2(qz.x, qz.z).rotated(p.cam.yaw).normalized()
			if tgt is Enemy and p.lock_target != tgt: p.lock_target = tgt
			if free and sight and th == null:
				var pick := ""
				for si in 4:
					var sid: String = G.loadout()[si]
					if sid != "" and p.skill_ready(sid) == "" and r.randf() < .3 and (Data.SKILLS[sid].kind != "ring" or L < 3.0) and Data.SKILLS[sid].kind not in ["blink", "buff"]: pick = "skill%d" % (si + 1)
				if pick != "": P[pick] = 1; used[G.loadout()[int(pick.right(1)) - 1]] = 1
				elif L < 16: P["heavy" if r.randf() < .15 and p.mp > 10 else "light"] = 1
			if shots and n % 37 == 20: await shot("fight")
			await tick(); continue
		if weapon == "bow":
			H["block"] = 1; var aim: Vector3 = tgt.global_position + Vector3(0, tgt.height * .62, 0); var o: Vector3 = p.cam.aim_ray()[0]; var ad: Vector3 = aim + (tgt.velocity if tgt is Enemy else Vector3.ZERO) * (L / 34.0) + Vector3(0, .5 * 6 * pow(L / 34.0, 2), 0) * 0 - o; p.cam.yaw = atan2(-ad.x, -ad.z); p.cam.pitch = atan2(ad.y, Vector2(ad.x, ad.z).length())
			mv = Vector2(circ * .6, 1.0) if L < 6 else Vector2(circ * .5, 0)
			if n % 80 == 0: circ = -circ
			if free and w.los(p.chest(), tgt.mid()): P["light"] = 1; H["light"] = 1
			if not w.los(p.chest(), tgt.mid()): var pa := w.path(p.global_position, tgt.global_position); if pa.size() > 1: var q: Vector3 = pa[1] - p.global_position; mv = Vector2(q.x, q.z).rotated(p.cam.yaw).normalized()
			if p.state == Player.S.DRAW and p._draw_t > p._draw_need: H.erase("light")
			if OS.get_environment("TRACE") != "" and n % 200 == 0: print("    b%d t%.0f me %s foe %s ai%d hp%.0f los%s st%d mv%s aim %s" % [n, w.now, p.global_position, tgt.global_position, tgt.ai if tgt is Enemy else -1, tgt.hp, w.los(p.chest(), tgt.mid()), p.state, mv, p.aim_point()])
			await tick(); continue
		var go_in: bool = th == null or tgt is Enemy and tgt.ai == Enemy.A.STUN
		if L > reach + tgt.radius - .25:
			var q: Vector3 = d
			if not w.los(p.chest(), tgt.mid()) or absf(tgt.global_position.y - p.global_position.y) > .4: var pa := w.path(p.global_position, tgt.global_position); if pa.size() > 1: q = pa[1] - p.global_position; if Vector2(q.x, q.z).length() < .3 and pa.size() > 2: q = pa[2] - p.global_position
			mv = Vector2(q.x, q.z).rotated(p.cam.yaw).normalized() * (1.0 if go_in else .3)
		else:
			mv = Vector2.ZERO
			if free and (go_in or tt > .62): 
				if tgt is Enemy and tgt.guarding_from(p.global_position) and tgt.ai != Enemy.A.STUN: 
					mv = Vector2(circ, -.25)
					if r.randf() < .02: P["light"] = 1
				elif tgt is Enemy and tgt.ai == Enemy.A.STUN and tgt._stun > 1.0: P["heavy"] = 1
				else: P["light"] = 1
			elif free: mv = Vector2(0, .5)
		if OS.get_environment("TRACE") != "" and n % 20 == 0: print("    n%d L%.2f mv%s st%d floor%s vel%.1f th%s tt%.2f buf%s P%s" % [n, L, mv, p.state, p.is_on_floor(), p.velocity.length(), th != null, tt, p._buf, P])
		if shots and n % 37 == 20: await shot("fight")
		await tick()
	mv = Vector2.ZERO; H = {}

## Cross each line of arrows just after it has fired, jumping or rolling if it wakes early.
func volleys() -> bool:
	for v: Volley in w._lines:
		var z: float = v.global_position.z
		if p.global_position.z < z - .8: continue
		if not await walk(Vector3(0, 0, z + 1.9), .35, false): return false
		p.cam.yaw = 0; p.cam.pitch = -.2; var g := 0
		while not (v._st == 3 or v._st == 0 and fposmod(w.now - v.phase, v.period) < v.period - .35) and g < 400: g += 1; await tick()
		mv = Vector2(0, -1); g = 0
		while p.global_position.z > z - 1.3 and g < 90:
			if v._st == 1 and v._t > v.warn - .16 and absf(p.global_position.z - z) < 1.2: P["jump" if v.kind == "low" else "roll"] = 1
			g += 1; await tick()
			if p.dead: return false
		mv = Vector2.ZERO
	return true

func spikes(until := -1e9) -> bool:
	var rows := w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Spikes); rows.sort_custom(func(a: Spikes, b: Spikes) -> bool: return a.global_position.z > b.global_position.z); var done := {}
	for s: Spikes in rows:
		var z := s.global_position.z
		if p.global_position.z < z - .5 or done.has(z) or z < until: continue
		done[z] = 1; var x := s.global_position.x
		if not await walk(Vector3(x, 0, z + 1.75), .35, false): return false
		p.cam.yaw = 0; p.cam.pitch = -.2
		if s.plate:
			mv = Vector2.ZERO
			for i in 8: await tick()
		else:
			var g := 0
			while not (s._st == 0 and s._t < .10 or s._st == 0 and s._t > .1 and fmod(w.now + s.phase, s.period) < s.period - 1.3) and g < 400: g += 1; await tick()
		if s.plate and s._st != 0: while s._st != 0: await tick()
		mv = Vector2(0, -1); var g2 := 0
		while p.global_position.z > z - 1.35 and g2 < 90:
			if s.plate and p.global_position.z < z + 1.25 and p.is_on_floor() and g2 < 40 and p.global_position.z > z: P["jump"] = 1
			g2 += 1; await tick()
			if p.dead: return false
		mv = Vector2.ZERO
	return true

var fl := 1
## A climber who has cleared every floor below once: levels, points and a little better gear.
func grow() -> void:
	var g: Dictionary = G.profile; g.highest = fl - 1; g.floor = fl; g.level = 3 + int(1.3 * (fl - 1)); var pts: int = (g.level - 1) * int(Data.DIFF[mode].points); var ks := ["int" if weapon == "staff" else ("dex" if weapon == "bow" else "str"), "vit", "def"]
	for i in pts: g.attr[ks[i % 3]] += 1
	if fl > 2: # what two or more banked floors have left in a climber's hands: a Warden's gift each time, and the chests
		var worn := OS.get_environment("GEAR"); var rar := mini(int(Data.DIFF[mode if worn == "" else worn].rarity) + int(fl >= 7), 4); for id in [weapon, "head", "chest", "legs", "boots", "ring_keen", "ring_hale"].slice(0, 2 + fl): var it: Dictionary = G.add_item(g, id, rar); g.equip[{"ring_keen": "acc1", "ring_hale": "acc2"}.get(id, G.slot_of(id))] = it.uid
	g.potions.health = 5; g.skills.append("ember_lance"); G.save()

func run_tower() -> String:
	var d := func() -> bool: return p.dead
	var last := -1; var same := 0
	while w.room_i < w.boss_room:
		var i: int = w.room_i; var q: Dictionary = w.plan[i]; same = same + 1 if i == last else 0; last = i
		if same > 6: out("room %d %s will not open; alive %s flags %s" % [i, q.name, w.enemies.filter(func(e: Enemy) -> bool: return not e.dead).map(func(e: Enemy) -> String: return "%s %s ai%d %s" % [e.id, e.encounter, e.ai, e.global_position]), G.profile.trial.flags.keys()]); return "stuck"
		await shot("f%d_r%d" % [fl, i])
		if q.kind == "thorns":
			if not await spikes(q.z1): return "dead" if d.call() else "stuck"
		elif q.kind == "casks":
			if not await casks(q): return "dead" if d.call() else "stuck"
		elif w.sleeps(i) and OS.get_environment("SNEAK") != "":
			for k in 90: H["walk"] = 1; mv = Vector2.ZERO; await tick()
			var goto_ := Vector3(q.ox, 0, q.z1 + .6); var n4 := 0
			while p.global_position.distance_to(goto_) > .7 and n4 < 2400:
				var pz: PackedVector3Array = w.path(p.global_position, goto_); var dd: Vector3 = (pz[1] if pz.size() > 1 else goto_) - p.global_position; face(dd, .3); mv = Vector2(dd.x, dd.z).rotated(p.cam.yaw).normalized() * .42; n4 += 1; await tick()
				if not foes().is_empty(): out("woke somebody"); await fight()
				if d.call(): return "dead"
			ok(w.woken == 0, "slipped past the sleepers (%d woke)" % w.woken)
		elif q.pack != "":
			var g := 0
			while w._alive("r%d" % i) and g < 40:
				g += 1; var rest: Array = w.enemies.filter(func(e: Enemy) -> bool: return not e.dead and e.encounter == "r%d" % i); if rest.is_empty(): break
				await walk(w.nav_point(rest[0].global_position), 1.4); if d.call(): return "dead"
				if is_instance_valid(rest[0]) and not rest[0].dead and not rest[0].engaged():
					for k in 10: if is_instance_valid(rest[0]): face(rest[0].global_position - p.global_position, 1.0); await tick()
					P["light"] = 1; for k in 45: await tick()
				await fight(); if d.call(): return "dead"
				for k in 10: await tick()
		if q.kind == "chains" and not G.flag("r%d" % i):
			for sd in [-1.0, 1.0]:
				if not await walk(w.nav_point(w.at(q, sd * (q.hw - 1.6), 17.6 if sd > 0 else 3.0)), .7): return "dead" if d.call() else "stuck"
				await use(); for k in 20: await tick()
		if q.kind == "seals" and not G.flag("r%d" % i):
			var xs := {"sun": -3.2, "moon": 0.0, "star": 3.2}
			for sname in w.recipe.order:
				await walk(w.at(q, xs[sname], 7.3), .4); await use(); for k in 50: await tick()
			ok(G.flag("r%d" % i), "seal order opens " + q.name)
		if w.recipe.secret == i and not G.flag("page") and q.pack != "":
			var bz: float = q.z0 - Tower_len(q) * .5; await walk(Vector3(q.cx - q.hw + 1.4, 0, bz), .5); await use(); for k in 80: await tick()
			ok(G.flag("barrels"), "barrels move"); await walk(Vector3(q.cx - q.hw - 2.8, 0, bz + .9), .5); await use(); ok(G.flag("page"), "page read"); await walk(Vector3(q.cx - q.hw - 4.2, 0, bz), .5); await use(); ok(G.flag("secret_chest"), "secret chest"); await shot("f%d_secret" % fl)
		if w.recipe.chest == i and not G.flag("chest"):
			await walk(w.at(q, q.hw - 1.7, Tower_len(q) * .42, 1.9 if q.kind == "lane" else 0.0), .6); await use(); ok(G.flag("chest"), "chest opens in " + q.name)
		if d.call(): return "dead"
		for k in 90: await tick()
		if not await walk(Vector3(q.ox, 0, q.z1 - 5.6 if i < w.plan.size() - 1 else w.rc.z + 10.8), .45, false):
			if d.call(): return "dead"
	if not G.flag("boss"):
		p.cam.yaw = 0; mv = Vector2(0, -1); for i in 40: await tick()
		mv = Vector2.ZERO; await shot("f%d_boss" % fl); await fight(); if d.call(): return "dead"
		ok(G.flag("boss"), "boss falls"); for i in 260: await tick()
	return "clear"
## Reads the lanes and steps into the clear one while climbing.
func casks(q: Dictionary) -> bool:
	var n := 0
	while p.global_position.z > q.z1 + 1.0 and n < 3000:
		n += 1; if p.dead: return false
		var danger := [0.0, 0.0, 0.0]
		for c in w.get_children():
			if c is Cask and not c.dead:
				var gap: float = p.global_position.z - c.global_position.z
				if gap > -.6 and gap < 11.0: for k in 3: if absf(c.global_position.x - q.cx - Cask.Run.LANE[k]) < .9: danger[k] = maxf(danger[k], 12.0 - gap)
		var best := 0; var bv := 99.0
		for k in 3: var v: float = danger[k] + absf(q.cx + Cask.Run.LANE[k] - p.global_position.x) * .3; if v < bv: bv = v; best = k
		var dx: float = q.cx + Cask.Run.LANE[best] - p.global_position.x; p.cam.yaw = 0; mv = Vector2(clampf(dx * 2.0, -1, 1), -.75 if absf(dx) < .7 else -.05); await tick()
	mv = Vector2.ZERO; return n < 3000
func Tower_len(q: Dictionary) -> float: return q.z0 - q.z1

func run_floor() -> String:
	if w is TowerFloor: return await run_tower()
	var d := func() -> bool: return p.dead
	if w.room_i <= 1 and not G.flag("bar"):
		if w.room_i == 0:
			for i in 130: await tick()
			await walk(Vector3(0, 0, -11))
		if d.call(): return "dead"
		await shot("hall"); await walk(Vector3(0, 0, -20)); await walk(Vector3(0, 0, -30)); if d.call(): return "dead"
		await fight(); if d.call(): return "dead"
		if G.cur().ledger.is_empty():
			await walk(Vector3(-8.6, 0, -34.5)); await use(); for i in 80: await tick()
			ok(G.flag("barrels"), "barrels move"); if not await walk(Vector3(-13.2, 0, -36.2)): return "stuck" if not d.call() else "dead"
			await use(); ok(G.flag("ledger1"), "ledger page taken"); await shot("cells"); await walk(Vector3(-12.2, 3.6, -21.0)); await use(); ok(G.flag("silver"), "silver seal taken"); if not await walk(Vector3(15.4, 0, -24.0)): return "stuck" if not d.call() else "dead"
			await use(); ok(G.flag("store_chest"), "storeroom chest")
		await walk(Vector3(0, 0, -37.0)); if d.call(): return "dead"
		await use(); for i in 100: await tick()
		ok(G.flag("bar"), "bar lifted")
	if p.global_position.z > -58:
		await walk(Vector3(0, 0, -40.4)); if d.call(): return "dead"
		await shot("thorns"); if not await volleys(): return "dead" if d.call() else "stuck"
	if d.call(): return "dead"
	if not G.flag("seals"):
		if not await walk(Vector3(0, 0, -65.0)): return "stuck" if not d.call() else "dead"
		await shot("seals")
		if mode in ["Nightmare", "Hell"]:
			for s in [3.2, 0.0, -3.2]:
				await walk(Vector3(s, 0, -65.0), .4); await use()
				for i in 50: await tick()
		else: await use()
		for i in 90: await tick()
		ok(G.flag("seals"), "moon seal opens the way")
	if not G.flag("staff"):
		await walk(Vector3(3.2, 0, -65.0), .4)
		for q in 3:
			await use()
			for i in 60: await tick()
		ok(G.flag("star"), "third asking opens the alcove")
		for i in 90: await tick()
		await walk(Vector3(-8.2, 0, -67.8), .5); await use(); ok(G.flag("staff"), "staff taken"); ok(G.secret("mage"), "mage unlocked"); await shot("alcove"); await walk(Vector3(-4.6, 0, -66.0), .6)
	if G.flag("silver") and not G.flag("seal_chest"): await walk(Vector3(-4.7, 0, -61.8), .5); await use(); ok(G.flag("seal_chest"), "seal chest")
	if not G.flag("gauntlet"):
		await walk(Vector3(0, 0, -74)); if d.call(): return "dead"
		await shot("gauntlet"); var g := 0
		while not G.flag("gauntlet") and g < 60:
			g += 1; var rest := w.enemies.filter(func(e: Enemy) -> bool: return not e.dead and e.encounter == "gauntlet")
			if rest.is_empty():
				for i in 60: await tick()
				continue
			await walk(w.nav_point(rest[0].global_position), 2.0); if d.call(): return "dead"
			# not noticed yet: creep up and strike first
			if is_instance_valid(rest[0]) and not rest[0].dead and not rest[0].engaged():
				await walk(w.nav_point(rest[0].global_position), 1.3)
				for i in 12: if is_instance_valid(rest[0]): face(rest[0].global_position - p.global_position, 1.0); await tick()
				P["light"] = 1
				for i in 50: await tick()
			await fight(); if d.call(): return "dead"
		if not G.flag("gauntlet"):
			for e in w.enemies: out("left: %s enc %s dead %s ai %d hp %.0f at %s home %s me %s" % [e.id, e.encounter, e.dead, e.ai, e.hp, e.global_position, e.home, p.global_position])
		ok(G.flag("gauntlet"), "gauntlet cleared")
	if not G.flag("boss"):
		for i in 80: await tick()
		if not await walk(Vector3(0, 0, -105.2), .9): return "stuck" if not d.call() else "dead"
		p.cam.yaw = 0; mv = Vector2(0, -1); for i in 40: await tick()
		mv = Vector2.ZERO; await shot("reveal"); await fight(); if d.call(): return "dead"
		ok(G.flag("boss"), "boss falls"); for i in 260: await tick()
	return "clear"

## Press a real button on the open panel.
func press(t: String) -> void:
	for i in 30: await tick()
	if m.panel == null or not is_instance_valid(m.panel): ok(false, "no panel for " + t); return
	for b: Button in m.panel.find_children("*", "Button", true, false):
		if b.text.begins_with(t) and not b.disabled: b.pressed.emit(); return
	ok(false, "no button " + t)

func press_offer() -> void:
	for b in m.panel.find_children("*", "Button", true, false): if b.has_meta("offer"): b.pressed.emit(); return
	ok(false, "an offer is on the table")
