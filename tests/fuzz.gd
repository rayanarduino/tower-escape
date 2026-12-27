extends Node
## Plays the whole game badly, on purpose: random keys, random menus, quitting and coming back at any moment.
## godot --headless --fixed-fps 60 res://tests/fuzz.tscn -- SEED SECONDS CLASS MODE FLOOR
var m: Node; var G: Node; var r := RandomNumberGenerator.new(); var bad := {}; var log_: Array = []; var secs := 120.0; var held := {}
var cls := "Knight"; var mode := "Normal"; var floor_ := 1; var seen := {}; var panel_t := 0.0; var still := 0.0; var trip := 0
const HOLD := ["forward", "forward", "forward", "back", "left", "right", "sprint", "block"]
const TAP := ["light", "light", "light", "heavy", "roll", "jump", "parry", "interact", "interact", "potion", "potion_next", "swap", "lock", "lock_next", "skill1", "skill2", "skill3", "skill4", "light", "roll", "interact", "heavy", "skill1", "light", "inventory", "character", "pause"]
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func w8(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func fail(t: String) -> void:
	if not bad.has(t): bad[t] = 0; print("FAIL  ", t, "   after: ", " > ".join(log_.slice(-14)))
	bad[t] += 1
func did(t: String) -> void: log_.append(t); if log_.size() > 40: log_.pop_front()
func act(a: String, on: bool) -> void:
	var e: InputEvent = Settings.make_event(Settings.code(a)); e.pressed = on; if e is InputEventMouseButton: e.position = Vector2(4, 4)
	Input.parse_input_event(e)
func buttons(n: Node) -> Array: return n.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool: return not b.disabled and b.is_visible_in_tree() and not b.is_queued_for_deletion())
func go() -> void:
	Settings.seal()
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() > 0 else 1; secs = float(a[1]) if a.size() > 1 else 60.0; cls = a[2] if a.size() > 2 else "Knight"; mode = a[3] if a.size() > 3 else "Normal"; floor_ = int(a[4]) if a.size() > 4 else 1
	r.seed = sd; seed(sd); SaveStore.dir = "user://fuzz_%d/" % OS.get_process_id(); G = get_tree().root.get_node("Game")
	if cls == "Mage": G.unlock_secret("mage")
	G.create(0, "Fuzz", sd % 2 == 0, cls, mode); G.profile.lore_seen = r.randf() < .5; G.profile.gold = 5000; G.profile.highest = floor_ - 1; G.profile.potions = {"health": 9, "mana": 5, "full": 3}
	if floor_ > 1: G.profile.clears["1:Easy"] = {"n": 1, "flawless": false, "best": 300.0}; G.set_floor(floor_)
	for k in Data.SKILLS: if r.randf() < .5 and k not in G.profile.skills: G.profile.skills.append(k); G._auto_assign(G.profile, k)
	G.save(); G.close(); m = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); await w8(.5); m._enter(0); await w8(2.5)
	var t := 0.0; var cl := 0.0
	while t < secs:
		var d := r.randf_range(.05, .35); await w8(d); t += d; cl += d; _check(d)
		if m.stage == null:
			if m._busy: continue
			if m.title: await w8(.5); did("continue"); m._enter(0); await w8(1.6)
			continue
		if m.panel and is_instance_valid(m.panel): _menu(); continue
		if m._busy or m.stage.player == null or m.stage.player.dead: continue
		_play(cl)
		# a hand on the shoulder now and then, so the run sees more than the first room
		if cl > 9.0 and not m.stage.player.frozen: cl = 0; _nudge()
	for q in held: act(q, false)
	print("fuzz seed %d %s %s F%d: %.0f s, %d places, menus %s, %d kinds of failure" % [sd, cls, mode, floor_, t, trip, seen.keys(), bad.size()]); m.queue_free(); await w8(.3); get_tree().quit(1 if bad.size() else 0)
func _play(_cl: float) -> void:
	var p: Player = m.stage.player
	if r.randf() < .30: var a: String = HOLD[r.randi() % HOLD.size()]; held[a] = not held.get(a, false); act(a, held[a])
	elif r.randf() < .85: var a: String = TAP[r.randi() % TAP.size()]; did(a); act(a, true); (func() -> void: await w8(r.randf_range(.02, .3)); act(a, false)).call()
	else: p.cam.yaw += r.randf_range(-1.5, 1.5)
func _nudge() -> void:
	var s: Floor1 = m.stage; var p := s.player; trip += 1
	if s.hub_mode:
		if r.randf() < .35: did("gate"); m._ask("gate"); return
		var ids: Array = s.doors.keys(); var id: String = ids[r.randi() % ids.size()]; p.global_position = s.doors[id].door + Vector3(0, .1, 0); did("to " + id)
	else:
		var here: Array = s.find_children("*", "Interactable", true, false).filter(func(i: Node) -> bool: return i.enabled)
		if here.is_empty() or r.randf() < .4: did("wait"); return
		var i: Node3D = here[r.randi() % here.size()]; if i.global_position.distance_to(p.global_position) > 45: return
		p.global_position = i.global_position * Vector3(1, 0, 1) + Vector3(0, i.global_position.y - 1.0 if i.global_position.y > 2.5 else .1, 0) + Vector3(r.randf_range(-.6, .6), 0, r.randf_range(-.6, .6)); did("to " + i.prompt); (func() -> void: await w8(.15); act("interact", true); await w8(.1); act("interact", false)).call()
func _menu() -> void:
	var p: Panels = m.panel; seen[p.kind] = 1
	if p._bind_wait != "": act("light", true); act("light", false); return
	if r.randf() < .28 and p.kind not in ["gate", "clear", "ascend"]: did("esc " + p.kind); act("pause", true); act("pause", false); return
	if r.randf() < .10: p._turn(1 if r.randf() < .5 else -1); did("turn"); return
	var bs := buttons(p); if bs.is_empty(): fail("menu with nothing to press: " + p.kind); return
	var cs := p.find_children("*", "ColorRect", false, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion() and c.get_child_count() > 0); if not cs.is_empty(): bs = buttons(cs[-1])
	if bs.is_empty(): return
	var b: BaseButton = bs[r.randi() % bs.size()]; var tx: String = b.text.get_slice("\n", 0) if b is Button else ""
	if tx.contains("folder") or tx == "Run it" or tx == "Fullscreen": return
	did("%s:%s" % [p.kind, tx]); b.pressed.emit()
func _check(d: float) -> void:
	if not is_instance_valid(m.stage) or m.stage.player == null: return
	var s: Floor1 = m.stage; var p := s.player; var g := p.global_position
	if not (is_finite(g.x) and is_finite(g.y) and is_finite(g.z)): fail("position is not a number")
	if g.y < -4.0: fail("fell out of the world near %s" % (g / 10).round())
	if g.y > 60.0: fail("above the world")
	if not is_finite(p.hp) or p.hp > p.st.max_hp + .6: fail("health over the top")
	if p.mp < -.01 or p.mp > p.st.max_mp + .6: fail("MP out of range")
	if G.has_profile():
		var c: Dictionary = G.cur(); if int(c.gold) < 0 or int(G.profile.points) < 0: fail("negative money or points")
		for k in c.potions: if c.potions[k] < 0: fail("negative potions")
		for sl in c.equip: if c.equip[sl] and G.item(c.equip[sl]).is_empty(): fail("wearing something not owned: " + sl)
		if G.equipped("main").is_empty() and not s.hub_mode: fail("climbing with empty hands")
		var ids := {}; for it in c.inv: if ids.has(it.uid): fail("two items share a number")
		for it in c.inv: ids[it.uid] = 1
	var open_: bool = m.panel != null and is_instance_valid(m.panel)
	if not m._busy and get_tree().paused and not open_: still += d; if still > 1.5: fail("paused with no menu open")
	elif not m._busy and not get_tree().paused and open_ and not m.panel.is_queued_for_deletion(): still += d; if still > 1.5: fail("menu open but the game runs on: " + m.panel.kind)
	else: still = 0
	if m._busy: panel_t += d; if panel_t > 12: fail("stuck loading")
	else: panel_t = 0
	if p.dead and not open_ and not m._busy: set_meta("dead", float(get_meta("dead", 0.0)) + d); if float(get_meta("dead")) > 6: fail("dead with no way on")
	else: set_meta("dead", 0.0)
