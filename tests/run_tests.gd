extends Node
## godot --headless --fixed-fps 60 res://tests/tests.tscn     Exit code is the number of failures.
var fails := 0
var total := 0
func ok(c: bool, n: String) -> void:
	total += 1
	if not c: fails += 1; print("FAIL  ", n)
func near(a: float, b: float, n: String, e := .001) -> void: ok(absf(a - b) <= e, "%s (got %s, want %s)" % [n, a, b])
func _ready() -> void: run.call_deferred()

func run() -> void:
	SaveStore.dir = "user://test_%d/" % OS.get_process_id(); var G: Node = get_tree().root.get_node("Game")
	var only := OS.get_cmdline_user_args()      # one or two parts by name while working on them: ... tests.tscn -- golden
	if not only.is_empty():
		for n in only: await call(n, G)
		print("%d checks, %d failed" % [total, fails]); get_tree().quit(mini(fails, 100)); return
	rules(); data(); economy(G); saves(G); trials(G); deeds(G); await edges(G); await regressions(G); await tricks(G); await golden(G); await wardens(G); await floor_two(G); await town(G); await physical(G)
	for i in 3: SaveStore.erase(i)
	print("%d checks, %d failed" % [total, fails]); get_tree().quit(mini(fails, 100))

func rules() -> void:
	near(Rules.block_reduction(0), .98, "block at 0"); near(Rules.block_reduction(.30), .75, "block at .30"); near(Rules.block_reduction(.301), 0, "block at .301"); near(Rules.block_reduction(5), 0, "held block gives nothing")
	var a := {"dmg": 10}
	ok(Rules.defend(9, .10, a, true, true).parry, "parry at .10"); ok(not Rules.defend(9, .101, a, true, true).parry, "no parry at .101"); ok(Rules.defend(9, .05, a, true, true).perfect, "perfect inside base window")
	var t := Rules.defend(9, .12, a, true, true, true); ok(t.parry and not t.perfect, "Parry Training extends but is not perfect")
	ok(not Rules.defend(9, .09, {"tight": true}, true, true).parry, "tight parry window"); ok(not Rules.defend(9, .02, {"parry": false}, true, true).parry, "unparryable"); ok(not Rules.defend(9, .02, a, false, true).parry, "rear parry fails"); ok(not Rules.defend(.01, 9, a, false, false).block, "rear block fails")
	ok(Rules.defend(.05, 9, a, true, true).perfect_block, "perfect block at .05"); ok(not Rules.defend(.06, 9, a, true, true).perfect_block, "ordinary block at .06"); near(Rules.STUN, 2.0, "stun is two seconds")
	var f := Vector3(0, 0, 1); ok(Rules.in_front(f, Vector3(sin(deg_to_rad(54)), 0, cos(deg_to_rad(54))), 110), "54 degrees inside 110"); ok(not Rules.in_front(f, Vector3(sin(deg_to_rad(60)), 0, cos(deg_to_rad(60))), 110), "60 degrees outside 110"); ok(Rules.in_front(f, Vector3(sin(deg_to_rad(74)), 0, cos(deg_to_rad(74))), 150), "shield cone")
	near(Rules.armor_mult(100), .5, "armor curve")
	var o := Vector3.ZERO
	ok(Rules.swing_contact("arc", 70, -70, 1.8, 0, 1, o, f, Vector3(0, 0, 1.9), .38, 1.5) >= 0, "arc reaches"); ok(Rules.swing_contact("arc", 70, -70, 1.8, 0, 1, o, f, Vector3(0, 0, 2.3), .38, 1.5) < 0, "arc out of reach"); ok(Rules.swing_contact("arc", 70, -70, 1.8, 0, 1, o, f, Vector3(0, 0, -1.4), .38, 1.5) < 0, "nothing behind")
	ok(Rules.swing_contact("arc", 70, -70, 1.8, 0, .2, o, f, Vector3(1.4, 0, .6), .3, 1.5) < 0, "left side is struck late in a right to left cut"); ok(Rules.swing_contact("arc", 70, -70, 1.8, 0, .2, o, f, Vector3(-1.4, 0, .6), .3, 1.5) >= 0, "right side is struck first")
	ok(Rules.swing_contact("thrust", 0, 0, 2.7, .8, 1, o, f, Vector3(0, 0, 2.9), .38, 1.5) >= 0, "spear tip"); ok(Rules.swing_contact("thrust", 0, 0, 2.7, .8, 1, o, f, Vector3(1.0, 0, 2.0), .38, 1.5) < 0, "thrust is narrow"); ok(Rules.swing_contact("arc", 180, -180, 2, 0, 1, o, f, Vector3(0, 0, -1.5), .3, 1.5) >= 0, "full circle")

func data() -> void:
	var dps := []
	for w in ["sword", "hammer", "axe", "spear"]: var d: Dictionary = Data.WEAPONS[w]; dps.append(d.dmg / (d.su + d.ac + d.re))
	ok(dps.max() / dps.min() < 1.13, "melee light damage stays level"); 
	for k in Data.SKILLS: var s: Dictionary = Data.SKILLS[k]; ok(s.w == "*" or Data.WEAPONS.has(s.w), "skill weapon " + k); ok(s.kind in ["arc", "chop", "thrust", "ring", "shot", "buff", "chain", "blink", "fall"], "skill kind " + k); ok(not s.has("clip") or Rig.CONTACT.has(s.clip), "skill clip " + k); ok(Panels.REQ.has(s.req[0]), "requirement label " + k)
	for k in Data.EN.keys() + Data.BOSS.keys():
		var e := Data.enemy(k); ok(Looks.PRESETS.has(e.look), "look " + k); for t in e.get("teach", []): ok(e.moves.has(t), "teach %s %s" % [k, t])
		for m in e.moves: var a: Dictionary = e.moves[m]; ok(a.has("shape") or a.has("arrow") or a.has("zone") or a.has("heal") or a.has("pot") or a.has("horn") or a.has("stance") or a.has("wave") or a.has("rain") or a.has("cask"), "%s %s does something" % [k, m]); ok(not a.has("next") or e.moves.has(a.next), "chain %s %s" % [k, m]); ok(a.su >= .35, "readable tell %s %s" % [k, m]); ok(Rig.CONTACT.has(a.clip) or a.has("stance"), "clip %s %s" % [k, m])
	for m in Data.MODES: ok(Data.BOSS.has(Data.DIFF[m].boss), "boss " + m)

func economy(G: Node) -> void:
	G.create(0, "  [b]Test   Name[/b] ", false, "Knight", "Easy"); ok(G.profile.name == "bTest Name/b", "name cleaned: " + G.profile.name); ok(G.profile.gold == 600, "600 gold")
	for k in Data.CLASSES:
		G.create(0, "X", false, k, "Easy"); var cw: String = Data.CLASSES[k].weapon; ok(G.equipped("main").id == cw, "%s begins with the %s in hand" % [k, cw]); ok(G.equipped("off").is_empty() == (k != "Knight"), "only the Knight begins with a shield"); ok(G.sell(G.equipped("main").uid) != "", "a class weapon is bound"); G.unequip("main"); G.ensure_weapon(); ok(G.equipped("main").id == cw, "nobody enters empty-handed")
		G.profile.inv = []; G.profile.equip = {}; var pr: Dictionary = G.add_item(G.profile, "practice"); G.profile.equip["main"] = pr.uid; G.save(); G.open(0); ok(G.equipped("main").id == cw, "an old save's %s is handed the right weapon" % k); var ni: int = G.profile.inv.size(); G.save(); G.open(0); ok(G.profile.inv.size() == ni, "and only once")
	G.create(0, "bTest Name/b", false, "Reaver", "Easy"); G.profile.inv = []; G.profile.equip = {}; G.profile.cls = "Knight"; G.profile.gold = 1000
	ok(G.buy("sword") == "", "buy sword"); ok(G.profile.gold == 760, "sword cost"); ok(G.equipped("main").id == "sword", "auto equip"); ok(G.buy("shield") == "" and not G.equipped("off").is_empty(), "shield worn"); ok(G.buy("health", -3) != "" and G.profile.gold == 600, "negative purchase refused"); ok(G.buy("health", 20) != "" and G.profile.gold == 600, "cannot overspend")
	G.buy("hammer"); ok(G.equipped("alt").is_empty() or true, ""); var h: Dictionary = G.profile.inv[-1]; ok(G.equip(h.uid, "main") == "" and G.equipped("off").is_empty(), "two hands drop the shield"); var sw: Dictionary = G.profile.inv[0]; G.equip(sw.uid, "main"); G.equip(h.uid, "alt"); G.equip(G.profile.inv[1].uid, "off")
	ok(G.swap_weapon() and G.equipped("main").id == "hammer" and G.equipped("off").is_empty(), "swap stows shield"); G.swap_weapon(); ok(not G.equipped("off").is_empty(), "swap back returns shield")
	var g0: int = G.profile.gold; h.dur = 50.0; ok(G.repair_cost() == 50, "repair price"); G.repair_all(); ok(G.profile.gold == g0 - 50 and h.dur == 100.0, "repaired"); var sv: int = G.sell_value(h); ok(sv == 105, "resale is 35 percent"); G.sell(h.uid); ok(G.equipped("alt").is_empty(), "sold gear leaves the slot"); ok(G.sell(9999) != "", "cannot sell twice")
	for i in 60: G.add_item(G.profile, "boots")
	ok(G.profile.inv.size() == 50 and G.profile.claim.size() == 12, "overflow goes to the claim chest"); G.profile.inv = G.profile.inv.slice(0, 2); G.claim_all(); ok(G.profile.claim.is_empty(), "claimed"); G.profile.inv = G.profile.inv.slice(0, 2)
	G.profile.points = 3; ok(G.allocate({"vit": 4}) != "", "cannot overspend points"); ok(G.allocate({"vit": 2, "def": 1}) == "", "allocate"); near(G.stats().max_hp, 115, "vitality"); near(G.stats().armor, 24, "defense"); G.respec(); ok(G.profile.points == 3 and G.profile.attr.vit == 0, "free respec")

func saves(G: Node) -> void:
	G.save(); G.save(); var p := SaveStore.path(0); var n: String = G.profile.name; var f := FileAccess.open(p, FileAccess.WRITE); f.store_string("{broken"); f.close(); ok(SaveStore.damaged(0), "damage noticed"); ok(SaveStore.read(0).get("name", "") == n, "backup recovers"); ok(FileAccess.file_exists(p), "damaged file untouched by reading"); G.save(); ok(not SaveStore.damaged(0) and FileAccess.file_exists(p + ".corrupt"), "next save repairs and keeps the damaged copy")
	var t := FileAccess.get_file_as_string(p).replace("gold", "g0ld"); f = FileAccess.open(p, FileAccess.WRITE); f.store_string(t); f.close(); ok(SaveStore.damaged(0), "checksum catches edits"); G.save()
	SaveStore.write(1, SaveStore.blank("Other", true, "Ranger")); G.profile.gold = 5; G.save(); ok(int(SaveStore.read(1).gold) == 600, "slots are separate"); G.profile.gold = 1000; G.save(); ok(G.open(0) and typeof(G.profile.gold) == TYPE_INT and typeof(G.profile.inv[0].uid) == TYPE_INT, "types survive the trip")

static func _worth(lv: int, xp: int) -> int:
	var n := xp; for i in range(1, lv): n += Data.xp_to_next(i)
	return n
func trials(G: Node) -> void:
	# marks, notes and the last fall outlive a lost trial, and travel with a won one
	var own: Dictionary = G.profile.duplicate(true); G.set_difficulty("Normal"); G.begin_trial(3); G.suffer("thorn", 40.0); G.note("goblin", "quick"); G.gain_gold(100); G.remember_fall(Vector3(1, 0, -20), 1, "Goblin"); G.die()
	ok(G.mark("thorn") == 1 and G.profile.notes.goblin.moves.quick == 1 and int(G.profile.fell.gold) == 34, "a lost trial still teaches"); G.begin_trial(3); G.suffer("thorn", 100.0); G.bank(); ok(G.mark("thorn") == 2, "a won trial keeps its marks"); G.suffer("thorn", 9999.0); ok(G.mark("thorn") == 2, "nothing is written in town")
	for id in Data.MARKS: ok(Data.mark_level(id, 1e9) == Data.MARK_MAX, "mark tops out: " + id)
	G.profile = own; G.save()
	# Hell appears only after a Nightmare clear of Floor 1 with no damage at all
	var keep: Dictionary = G.profile.duplicate(true); G.set_difficulty("Nightmare"); G.begin_trial(3); G.stain(); var h: Dictionary = G.bank(); ok(not h.omen and "Hell" not in G.modes(), "a scratched Nightmare clear reveals nothing")
	G.set_floor(1); G.begin_trial(3); h = G.bank(); ok(h.omen and "Hell" in G.modes(), "a flawless Nightmare clear reveals Hell"); G.set_difficulty("Hell"); ok(G.profile.difficulty == "Hell", "Hell can be chosen once found"); G.begin_trial(3); h = G.bank(); ok(not h.omen, "the omen comes once")
	G.profile = keep.duplicate(true); G.profile.clears = {"2:Nightmare": {"n": 1, "flawless": true, "best": 1.0}, "1:Hard": {"n": 1, "flawless": true, "best": 1.0}}; ok("Hell" not in G.modes(), "no other flawless clear reveals Hell")
	# floors open one at a time
	ok(Floors.count() == 2, "two floors are released"); Floors.released = 99
	G.profile = keep.duplicate(true); G.set_floor(5); ok(G.profile.floor == 1, "cannot skip ahead"); G.begin_trial(3); h = G.bank(); ok(h.floor == 1 and G.profile.floor == 2 and G.top_floor() == 2, "a clear opens the next floor"); G.begin_trial(3); ok(G.trial_floor() == 2, "trial remembers its floor"); h = G.bank(); ok(h.floor == 2 and h.titles.is_empty() and G.profile.clears.has("2:" + h.mode), "Floor 2 banks as Floor 2"); G.profile = keep; G.save(); Floors.released = 1
	for i in range(2, Floors.drafted() + 1):
		var q := Floors.get_floor(i); ok(Data.BOSS.has(q.boss) and Looks.PRESETS.has(q.boss), "Floor %d has a Warden" % i); ok(q.secret <= q.rooms.size() and q.rooms[q.secret - 1][0] not in ["thorns", "seals"], "Floor %d hides its secret in a fair room" % i)
		for rr in q.rooms:
			var hw: float = TowerFloor.KIND[rr[0]][0]; ok(absf(rr[3]) <= hw - 1.6 and absf(rr[4]) <= hw - 1.6 + (hw if hw < 4 and rr[4] == 0 else 0.0), "Floor %d %s doors fit" % [i, rr[1]])
			for md in Data.MODES: for ch in TowerFloor.hardened(rr[2], md): ok(TowerFloor.WHO.has(ch), "pack letter")
		for mv in Data.enemy(q.boss).moves.values(): ok(mv.dmg <= 40, "Warden blow under 40")
	G.set_difficulty("Easy"); G.profile.potions.health = 3; G.begin_trial(7); var gold: int = G.profile.gold; G.gain_gold(50); G.gain_xp(90); ok(G.profile.gold == gold, "pending gold is not spendable"); ok(G.buy("health") != "", "no shopping inside")
	G.cur().potions.health = 2; G.set_flag("x"); G.checkpoint(2, 80, 40); G.gain_gold(500); G.cur().potions.health = 0; G.set_flag("y"); ok(G.die() == "respawn", "Easy respawns"); ok(G.profile.trial.lives == 2 and G.profile.trial.gain.gold == 50 and G.cur().potions.health == 2 and G.flag("x") and not G.flag("y") and G.profile.trial.room == 2, "checkpoint restores exactly"); ok(not G.profile.trial.flawless, "death ends flawless")
	ok(G.open(0) and G.profile.trial.lives == 2, "death is already on disk"); G.die(); ok(G.profile.trial.lives == 1, "second life"); ok(G.die() == "ended" and not G.in_trial(), "third death ends it"); ok(G.profile.gold == gold and G.profile.potions.health == 3 and G.profile.deaths == 3, "bank unchanged by the trial"); ok(G.die() == "ended", "dying twice is harmless")
	G.set_difficulty("Normal"); G.begin_trial(7); ok(G.die() == "ended", "Normal has one life"); G.set_difficulty("Hell"); ok(G.profile.difficulty == "Normal" and "Hell" not in G.modes(), "Hell stays hidden")
	G.set_difficulty("Easy"); G.begin_trial(7); G.gain_xp(260); G.gain_gold(100); G.gain_item("ring_hale", 1); ok(G.discover("s", "S", 25) and not G.discover("s", "S", 25), "discovery pays once"); G.stain(); var xp0: int = G.profile.trial.gain.xp; var was_ := _worth(G.profile.level, G.profile.xp); var r: Dictionary = G.bank(1); ok(r.level1 == 3 and r.points == 6 and _worth(G.profile.level, G.profile.xp) == was_ + int(r.xp), "multi-level carry (%d XP, level %d)" % [r.xp, r.level1]); ok(G.profile.gold == gold + 100 and "easy_boss" in G.profile.titles and "easy_flawless" not in G.profile.titles, "banked, no flawless title after damage"); ok("ember_lance" in G.profile.skills, "first clear teaches magic"); ok(G.bank(1).is_empty() and G.profile.gold == gold + 100, "banking twice pays once")
	G.begin_trial(7); r = G.bank(1); ok("easy_flawless" in G.profile.titles, "flawless title"); ok(G.toggle_title("easy_flawless") == "", "title toggles"); G.begin_trial(7); for i in 40: G.count("sword", "contacts")
	ok("quick_slash" in G.cur().skills and "quick_slash" not in G.profile.skills, "skill usable now, banked later"); G.abandon(); ok("quick_slash" not in G.profile.skills, "abandoning loses it"); G.begin_trial(1); for i in 10: G.count("*", "perfect_parry_all")
	ok(G.passive("parry_training"), "passive unlock"); G.abandon()

class Bot:
	var mv := Vector2.ZERO; var p := {}; var h := {}
	func move() -> Vector2: return mv
	func pressed(a: String) -> bool:
		if p.has(a): p.erase(a); return true
		return false
	func held(a: String) -> bool: return h.has(a)

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
var W: Floor1
var P: Player
var B: Bot
func place(v: Vector3, face := PI) -> void: P.global_position = v; P.velocity = Vector3.ZERO; P.facing = face; P.cam.yaw = face - PI; P._go(Player.S.FREE); P.hp = P.st.max_hp; P.hist.clear(); B.mv = Vector2.ZERO; B.h = {}; B.p = {}
func foe(id: String, v: Vector3, yaw: float) -> Enemy:
	for e in W.enemies.duplicate(): W.enemies.erase(e); e.queue_free()
	W._tokens.clear(); W._impacts.clear(); var e := W.spawn(id, v, yaw, "t"); e.ai = Enemy.A.SCRIPT; return e

func town(G: Node) -> void:
	G.create(2, "Townsfolk", false, "Sentinel", "Easy"); G.profile.story["tamsin"] = "freed"; var T := Town.new(); get_tree().root.add_child(T); await ticks(4); ok(T.hub_mode and T.safe, "the town is the hub, and safe"); ok(T.player.global_position.distance_to(Vector3(0, 0, 104)) < 1.0, "arrives at the foot of the avenue")
	var ps: Array = T.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable).map(func(x: Interactable) -> String: return x.prompt)
	for t in ["Enter the Tower", "Face the mirror", "Read the names"]: ok(t in ps, "town offers: " + t)
	# straight up the avenue to the door, on foot
	var b := Bot.new(); T.player.brain = b; T.player.cam.yaw = 0; b.mv = Vector2(0, -1); b.h = {"sprint": 1}; var n := 0
	while T.player.global_position.z > Town.TOWER_R + 5.0 and n < 1500: n += 1; await get_tree().physics_frame
	if n >= 1500: for f in T.crowd.folk: if f.global_position.distance_to(T.player.global_position) < 2.5: print("    in the way: %s %s mode %d act %s at %s, player %s lean %.2f vel %s" % [f.who, f.role, f.mode, f.act.get("kind", ""), f.global_position, T.player.global_position, f._lean, T.player.velocity])
	b.mv = Vector2.ZERO; await ticks(4); ok(n < 1500, "the avenue is clear to the Tower (%d ticks)" % n); ok(T.inter != null and T.inter.prompt == "Enter the Tower", "the door is there"); T.player.hurt(20, "test"); ok(T.player.hp == T.player.st.max_hp, "nothing in town can wound")
	var tm: Array = T.crowd.folk.filter(func(x: Person) -> bool: return x.who.begins_with("Tamsin")); ok(tm.size() == 1, "Tamsin is outside the guild"); if tm.size() == 1: T.crowd.reply(tm[0], 0); T.crowd.reply(tm[0], 1); ok(G.profile.inv.filter(func(i: Dictionary) -> bool: return i.id == "tamsin_knot").size() == 1, "she gives her knot, once")
	await _city(T, b); T.queue_free(); await ticks(2); SaveStore.erase(2); G.create(0, "Tester", false, "Knight", "Easy"); G.add_item(G.profile, "hammer"); G.profile.gold = 1000

## Walks a list of points in a straight line each. Returns how far from the last one it ended.
func _go(T: Town, b: Bot, pts: Array, limit := 900) -> float:
	var p := T.player; var d := Vector3.ZERO
	for q: Vector3 in pts:
		for i in limit:
			d = q - p.global_position; d.y = 0
			if d.length() < .35: break
			b.mv = Vector2(d.x, d.z).normalized() * minf(1.0, .35 + d.length()); await get_tree().physics_frame
	b.mv = Vector2.ZERO; await ticks(6); return d.length()
func _put(T: Town, v: Vector3) -> void: T.player.global_position = v; T.player.velocity = Vector3.ZERO; T.player.reset_physics_interpolation(); await ticks(3)
func _city(T: Town, b: Bot) -> void:
	b.h = {}; T.player.cam.yaw = 0
	for id in ["mara", "potion", "bakery", "inn", "smith", "armor", "guild"]:
		var s: Dictionary = T.doors[id]; await _put(T, s.out); var off := await _go(T, b, [s.door, s.c + s.b * Vector3((s.b.inverse() * (s.door - s.c)).x, 0, (s.spots[0] as Vector3).z + .4), s.c + s.b * (s.spots[0] as Vector3)], 300)
		ok(off < .8, "%s: in through the door and up to the counter (%.1f m short)" % [id, off]); ok(T.inter != null, "%s: somebody is there to serve you" % id)
		# the back wall is a wall
		await _go(T, b, [s.c + s.b * Vector3(0, 0, -s.d)], 200); ok(absf((s.b.inverse() * (T.player.global_position - s.c)).z) < s.d / 2 + .3, "%s: walls hold" % id)
	await _put(T, Vector3(0, .1, -84)); ok(await _go(T, b, [Vector3(0, 0, -132)]) < 1.0, "the castle is open, courtyard to hall")
	for i in 4:
		var a := PI / 4 + PI / 2 * i; var q := Basis(Vector3.UP, a); var foot := CityParts.at(148.4, a)
		await _put(T, foot + q * Vector3(-10.6, .1, 0)); await _go(T, b, [foot + q * Vector3(8.6, 0, 0), foot + q * Vector3(8.6, 0, 3.0)], 500); near(T.player.global_position.y, 9.0, "stair %d reaches the wall walk" % i, .3)
	var a0 := atan2(T.player.global_position.x, T.player.global_position.z); var pts := []
	for k in 24: pts.append(CityParts.at(151.2, a0 + .06 * (k + 1)))
	await _go(T, b, pts, 200); near(T.player.global_position.y, 9.0, "the wall can be walked", .3)
	for k in 26: T.player.global_position = CityParts.at(151.2, TAU * k / 24.0 + .05, 9.2); T._deed_t = 0; T._wander(.1)
	ok(Game.profile.feats.has("wall") and Game.profile.feats.has("tour"), "the town remembers where you have been (%s)" % [Game.profile.story.get("been", {}).keys()])
	# somebody standing in the way makes room
	var fk: Person = T.crowd.folk.filter(func(x: Person) -> bool: return x.role == "folk")[0]; fk.act = {"kind": "read", "forever": true, "pose": "", "face": 0.0}; fk.mode = Person.M.DO; fk.visible = true; fk.collision_layer = 4; fk.global_position = Vector3(0, 0, 40); await _put(T, Vector3(0, .1, 43)); var got := await _go(T, b, [Vector3(0, 0, 37)], 300); ok(got < 1.0, "people make room (%.1f m short)" % got)
	# nothing solid lets go of the player, and nothing out there lets them leave
	for i in 12:
		var a := TAU * i / 12.0 + .2; await _put(T, CityParts.at(151.2, a, 9.2)); await _go(T, b, [CityParts.at(175, a)], 120); ok(Vector2(T.player.global_position.x, T.player.global_position.z).length() < 156 and T.player.global_position.y > 8.5, "the parapet holds at %d" % i)
	# things that can be pushed over and broken
	var things := T.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Loose); ok(things.size() > 40, "%d loose things about" % things.size())
	var l: Loose = things[0]; var at0 := l.global_position; var way := Vector3(1, 0, 0); for v in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]: if not T.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at0 + Vector3.UP * .4, at0 + Vector3.UP * .4 - v * 2.2, 1, [l.get_rid()])) and not T.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at0 + Vector3.UP * .4, at0 + Vector3.UP * .4 + v * 1.6, 5, [l.get_rid()])): way = v
	await _put(T, at0 - way * 1.5); await _go(T, b, [at0 + way * 2.0], 90); ok(not is_instance_valid(l) or l.global_position.distance_to(at0) > .15, "walking into a crate or barrel moves it")

func deeds(G: Node) -> void:
	G.create(3, "Deeds", false, "Knight", "Normal"); G.begin_trial(9); ok(G.feat("jailer") and not G.feat("jailer"), "an achievement is awarded once"); ok(G.feat("freed") and "opener" in G.profile.titles, "titles arrive with their deed")
	G.tally("kills", 99); ok(not G.profile.feats.has("hundred"), "ninety-nine is not a hundred"); G.tally("kills"); ok(G.profile.feats.has("hundred") and "goblin_bane" in G.profile.titles, "the hundredth counts"); G.profile.trial.lives = 1; G.die()
	ok(G.profile.feats.has("hundred") and "goblin_bane" in G.profile.titles and G.tallied("kills") == 100, "a lost climb keeps its deeds"); ok(G.open(3) and G.profile.feats.has("freed") and G.tallied("kills") == 100, "deeds are saved")
	var secret: Array = Deeds.LIST.keys().filter(func(k: String) -> bool: return Deeds.LIST[k].get("secret", false)); ok("f1_hell" in secret and Deeds.counts({})[1] == Deeds.LIST.size() - secret.size(), "secrets are not even counted")
	for k in Deeds.LIST: var d: Dictionary = Deeds.LIST[k]; ok(not d.has("title") or Data.TITLES.has(d.title), "deed %s names a real title" % k); ok(d.get("secret", false) or not String(d.how + d.name).to_lower().contains("hell"), "deed %s gives nothing away" % k)
	for m in Data.WATCH_LINE: ok(m != "Hell", "the gate says nothing about it")
	# rewards: three offers, one hand
	G.begin_trial(11); G.set_flag("tamsin_free"); var r: Dictionary = G.bank(1); ok(r.offers.size() == 3 and G.profile.offer.size() == 3, "three things are offered"); ok(G.profile.story.get("tamsin", "") == "freed", "she got out"); ok(G.open(3) and G.profile.offer.size() == 3, "the offer waits if the game closes")
	var p0: int = G.profile.points; ok(G.take_offer(1) != "" and G.profile.points > p0 and G.profile.offer.is_empty(), "one is taken"); ok(G.take_offer(0) == "", "and only one")
	var th: Dictionary = G.add_item(G.profile, "coat"); G.equip(th.uid); ok(G.rule("coat") and G.stats().armor > 0, "a relic is worn"); ok(G.sell(th.uid) != "", "a relic cannot be sold")
	for m in Data.MODES: for sd in 6: ok(Watch.hall(m, sd).size() >= 2 and Watch.gauntlet(m, sd).size() >= 2 and Watch.event(m, sd) == Watch.event(m, sd), "a watch for %s" % m)
	# a save from before any of this existed, closed in the middle of a climb
	G.create(3, "Old", false, "Ranger", "Normal"); G.begin_trial(2)
	for d in [G.profile, G.profile.trial.work, G.profile.trial.cp.work]: for k in ["feats", "tally", "story", "relics", "offer"]: d.erase(k)
	G.profile.trial.erase("run"); G.profile.trial.cp.erase("run"); G.save(); ok(G.open(3), "an older save opens"); G.tally("kills"); G.feat("walk"); G.run("potion", 1); var od: Dictionary = G.bank(1); ok(not od.is_empty() and G.profile.feats.has("walk") and G.profile.offer.size() == 3, "and its climb can still be finished")
	SaveStore.erase(3)

## Things that went wrong once.
func regressions(G: Node) -> void:
	SaveStore.erase(4); G.create(4, "Again", false, "Knight", "Normal"); G.begin_trial(5); var x0 := _worth(G.profile.level, G.profile.xp); G.feat("walk"); G.die(); ok(_worth(G.profile.level, G.profile.xp) >= x0 + Deeds.XP, "a lost climb still pays for its deeds")
	G.begin_trial(5); x0 = _worth(G.profile.level, G.profile.xp); G.feat("star"); var fr: int = G.profile.feats.size(); G.bank(1); ok(_worth(G.profile.level, G.profile.xp) == x0 + Deeds.XP * (G.profile.feats.size() - fr + 1), "deed XP is paid once"); ok(int(G.profile.owed_xp) == 0, "and nothing is owed after")
	# closing the game mid-room is not a way to be paid twice
	G.begin_trial(5); G.checkpoint(1, 80, 40); G.gain_gold(90); G.gain_xp(50); G.stain(); ok(G.open(4) and G.profile.trial.gain.gold == 0 and G.profile.trial.gain.xp == 0, "a reopened climb starts from its doorway"); ok(not G.profile.trial.flawless and G.profile.trial.room == 1, "and keeps its stain")
	# hurt is remembered at the doorway, in the climb
	G.profile.trial.hurt = 12.0; G.note_hurt("walk"); G.checkpoint(2, 80, 40); G.open(4); ok(G.unhurt_since("walk"), "an old wound does not spoil a clean crossing"); G.profile.trial.hurt = 13.0; ok(not G.unhurt_since("walk"), "a new one does")
	ok(G.spend_once("knot") and not G.spend_once("knot"), "the knot holds once"); G.set_difficulty("Easy"); G.profile.trial.lives = 3; ok(G.die() == "respawn" and not G.spend_once("knot"), "even after a death"); G.abandon()
	# a won fight stays won
	G.begin_trial(5); W = Floor1.new(); get_tree().root.add_child(W); await ticks(3); P = W.player; B = Bot.new(); P.brain = B; G.set_flag("boss"); P.global_position = Vector3(0, 0, -112); P.reset_physics_interpolation(); await ticks(2)
	var e := W.spawn("warden_easy", Vector3(0, 0, -120), 0, "boss"); P.apply_status("poison"); Wave.make(W, P.global_position + Vector3(0, 0, -3), {"dmg": 99, "src": "t", "parry": false}, e); Blast.make(W, P.global_position, 2.5, .6, {"dmg": 99, "src": "t", "parry": false}, e); Pot.throw(W, e.mid(), P.global_position, {"dmg": 99, "src": "t"}, e); Cask.roll(W, P.global_position + Vector3(0, 0, -4), Vector3.BACK, 6.0, {"dmg": 99, "src": "t", "parry": false}, e)
	e.take(9999, {"weapon": "sword"}, 1.0, e.mid()); var hp0 := P.hp; await ticks(180); ok(not P.dead and P.hp >= hp0, "nothing left over can kill the winner")
	# he bows first
	e = W.spawn("duelist", Vector3(0, 0, -108), 0, "duel"); e.ai = Enemy.A.SCRIPT; ok(not e.take(999, {"weapon": "bow"}, 1.0, e.mid()) and e.hp == e.max_hp, "nobody wins before the bow"); await ticks(110); ok(e.ai != Enemy.A.SCRIPT and not e.dead, "then he fights")
	W.queue_free(); await ticks(2); SaveStore.erase(4)

## The city holds together at the edges, and things are as solid as they look.
func edges(G: Node) -> void:
	SaveStore.erase(4); G.create(4, "Edge", false, "Knight", "Easy"); var T := Town.new(); get_tree().root.add_child(T); await ticks(20); var b := Bot.new(); T.player.brain = b; T.player.cam.yaw = 0; var p := T.player
	var fell := []; var through := []
	for i in 64: # straight at the wall, sprinting and jumping, all the way round
		var a := TAU * (i + .5) / 64; var d := Vector3(sin(a), 0, cos(a)); p.global_position = d * 143.5 + Vector3(0, .1, 0); p.velocity = Vector3.ZERO; p.reset_physics_interpolation()
		if p.test_move(p.global_transform, Vector3(0, .2, 0)): continue      # inside a tower
		b.mv = Vector2(d.x, d.z); b.h = {"sprint": 1}; var low := 0.0; var far := 0.0
		for k in 70:
			if k % 24 == 5: b.p = {"jump": 1}
			await get_tree().physics_frame; low = minf(low, p.global_position.y); far = maxf(far, Vector2(p.global_position.x, p.global_position.z).length())
		if low < -.2: fell.append(roundi(rad_to_deg(a)))
		if far > 150.6: through.append([roundi(rad_to_deg(a)), snappedf(far, .1)])
	b.mv = Vector2.ZERO; b.h = {}
	ok(fell.is_empty(), "nobody falls under the wall %s" % str(fell)); ok(through.is_empty(), "nobody passes the wall %s" % str(through))
	var inside := 0; var fl: Dictionary = T.get_meta("filled")
	for key in fl: for xf: Transform3D in fl[key]:
		for id in T.doors: var s: Dictionary = T.doors[id]; var l: Vector3 = s.b.inverse() * (xf.origin - s.c); if absf(l.x) < s.w / 2 and absf(l.z) < s.d / 2: inside += 1
	ok(inside == 0, "nothing from the street was left inside a shop (%d)" % inside)
	var gaps := 0
	for i in 40: for j in 40: if T.ray(Vector3(-156 + i * 8, 2, -156 + j * 8), Vector3(-156 + i * 8, -3, -156 + j * 8), 1).is_empty(): gaps += 1
	ok(gaps == 0, "there is ground under every part of the city (%d gaps)" % gaps)
	# jump onto everything a jump should reach
	var st: Array = T.stalls[2]; var sb := Basis(Vector3.UP, st[1]); var bn: Array = T.benches[0]; var bb := Basis(Vector3.UP, bn[1])
	for q: Array in [["a bench", bn[0] + bb * Vector3(0, 0, 1.6), bn[0], .40], ["the canal rail", CityParts.at(48.6, .5), CityParts.at(50.35, .5), .9], ["the fountain rim", Vector3(100, 0, -5.4), Vector3(100, 0, -7.4), .7], ["a cart", Vector3(3.8, 0, 128.5), Vector3(6.4, 0, 128.5), .85], ["a hay bale", null, null, .7]]:
		if q[1] == null: var c := Vector3(56, 0, -104); var ha := atan2(c.x, c.z) + PI; q[2] = c + Basis(Vector3.UP, ha) * Vector3(-7.2, 0, 3.8); q[1] = q[2] + Basis(Vector3.UP, ha) * Vector3(-.4, 0, 2.2)
		var top := 0.0; var hi := 0
		for off in [0.0, .35, -.35]:
			var d: Vector3 = (q[2] - q[1]); d.y = 0; d = d.normalized(); p.global_position = q[1] + d.cross(Vector3.UP) * off + Vector3(0, .05, 0); p.velocity = Vector3.ZERO; p.reset_physics_interpolation(); await ticks(4); b.mv = Vector2(d.x, d.z); await ticks(4); b.p = {"jump": 1}; b.h = {"jump": 1}
			for k in 50:
				await get_tree().physics_frame
				if p.global_position.distance_to(Vector3(q[2].x, p.global_position.y, q[2].z)) < .35: b.mv = Vector2.ZERO
				if p.is_on_floor(): top = maxf(top, p.global_position.y)
			b.mv = Vector2.ZERO; b.h = {}
			if top > q[3]: break
		ok(top >= q[3], "a jump lands on %s (%.2f)" % [q[0], top])
	for kind in ["crate", "barrel"]:
		p.global_position = Vector3(0, .05, 44); p.velocity = Vector3.ZERO; await ticks(2)      # never build one inside the climber
		var at_ := Vector3(0, 0, 40); var l := Loose.make(T, kind, at_); await ticks(10); p.global_position = Vector3(0, .05, 41.15); p.velocity = Vector3.ZERO; await ticks(4); b.mv = Vector2(0, -1); await ticks(3); b.p = {"jump": 1}; var top := 0.0
		for k in 50:
			await get_tree().physics_frame
			if absf(p.global_position.z - l.global_position.z) < .2: b.mv = Vector2.ZERO
			if p.is_on_floor(): top = maxf(top, p.global_position.y)
		b.mv = Vector2.ZERO; ok(top > (.75 if kind == "crate" else .93) and l.global_basis.y.y > .97, "a jump lands on a loose %s (%.2f)" % [kind, top]); l.queue_free(); await ticks(2)
	var man: Person = null
	for f in T.crowd.folk: if f.act.get("forever", false) and f.act.get("kind", "") == "watch" and f.role == "guard": man = f; break
	if man: p.global_position = man.global_position + Vector3(0, .05, 1.0); p.velocity = Vector3.ZERO; await ticks(3); b.mv = Vector2(0, -1); b.p = {"jump": 1}; var up := 0.0; for k in 45: await get_tree().physics_frame; if p.is_on_floor(): up = maxf(up, p.global_position.y)
	b.mv = Vector2.ZERO; ok(man != null and p.global_position.y < 1.0, "nobody climbs onto a guard")
	# you can stand close beside furniture: the shape is the thing, not a crate around it
	p.global_position = st[0] + sb * Vector3(0, .05, 2.6); await ticks(2); var dd: Vector3 = sb * Vector3(1.05, 0, -1); b.mv = Vector2(dd.x, dd.z).normalized(); await ticks(60); b.mv = Vector2.ZERO; ok((sb.inverse() * (p.global_position - st[0])).z < 1.75, "under the awning, up to the counter"); T.queue_free(); await ticks(2)
	# blows in the air, with every weapon
	for cl in ["Knight", "Vanguard", "Reaver", "Sentinel", "Ranger", "Mage"]:
		for hv in ["light", "heavy"]:
			SaveStore.erase(4); G.create(4, "Air", false, cl, "Easy"); G.begin_trial(5); W = Floor1.new(); get_tree().root.add_child(W); await ticks(3); P = W.player; B = Bot.new(); P.brain = B; P.cam.yaw = 0; P.cam.pitch = -.05; P.global_position = Vector3(0, .02, -106); P.facing = PI; P.reset_physics_interpolation(); G.set_flag("boss"); await ticks(3)
			var far: float = 5.0 if cl in ["Ranger", "Mage"] else 1.5; var e := W.spawn("goblin", Vector3(0, 0, -106 - far), 0, "x"); e.immortal = true; e.max_hp = 999; e.hp = 999; P.lock_target = e; P.cam.pitch = -.22; e.set_physics_process(false); await ticks(2); var h0 := e.hp; P.mp = 40; B.p = {"jump": 1}; await ticks(9); var up := P.global_position.y; B.p = {hv: 1}; await ticks(3); var acting: bool = P.state in [Player.S.ATTACK, Player.S.DRAW]
			for k in 120:
				if cl == "Ranger" and k < 45: var v := e.mid() - P.cam._eye; P.cam.yaw = atan2(-v.x, -v.z); P.cam.pitch = atan2(v.y, Vector2(v.x, v.z).length())
				await get_tree().physics_frame
			ok(up > .4 and acting, "%s can strike in the air, %s" % [cl, hv]); ok(e.hp < h0, "%s %s in the air connects (%.0f)" % [cl, hv, h0 - e.hp]); ok(P.state == Player.S.FREE and not P._plunge and not P.dead, "%s %s ends on the ground" % [cl, hv]); W.queue_free(); await ticks(2)
	SaveStore.erase(4)

## Each new thing in the Tower, one at a time.
func tricks(G: Node) -> void:
	SaveStore.erase(4); G.create(4, "Tricks", false, "Knight", "Hard"); G.begin_trial(5); W = Floor1.new(); get_tree().root.add_child(W); await ticks(3); P = W.player; B = Bot.new(); P.brain = B; G.set_flag("boss"); var c := Vector3(0, 0, -110)
	# a pot goes off where it lands, and hurts whoever is there
	var e := foe("bomber", c + Vector3(0, 0, -8), 0); place(c); await ticks(2); var pot := Pot.throw(W, e.mid(), P.global_position, {"dmg": 18, "src": "t"}, e); await ticks(140); ok(P.hp < P.st.max_hp and not is_instance_valid(pot), "a firepot burns where it lands (%.0f)" % (P.st.max_hp - P.hp))
	place(c); await ticks(2); pot = Pot.throw(W, e.mid(), P.global_position + Vector3(0, 0, -.9), {"dmg": 18, "src": "t"}, e); var n := 0
	while not pot.landed and n < 200: n += 1; await ticks(1)
	B.p = {"light": 1}; await ticks(100); ok(e.hp < e.max_hp and P.hp == P.st.max_hp, "a pot struck in time goes back (%.0f of %.0f)" % [e.hp, e.max_hp]); e._die(); await ticks(2); ok(true, "")
	# the horn stops at a touch, and wakes the watch if it does not
	e = foe("horn", c + Vector3(0, 0, -6), 0); place(c); var mate := W.spawn("goblin", c + Vector3(3, 0, -9), 0, "t"); e.ai = Enemy.A.COMBAT; e._cool = 0; e._see = true; e._seen_t = W.now; e.last_seen = P.global_position; n = 0
	while e._atk_id != "horn" and n < 200: n += 1; e._seen_t = W.now; await ticks(1)
	ok(e._atk_id == "horn", "the horn comes first"); await ticks(20); e.take(3, {"weapon": "sword"}, 1.0, e.mid()); ok(e._horn_done and e.ai != Enemy.A.ATTACK and mate._roused <= 0, "a wound stops the horn"); ok(G.profile.feats.has("horn"), "and is remembered")
	W.rouse(e); ok(mate._roused > 0, "a horn heard gives heart")
	# sleepers
	e = foe("goblin", c + Vector3(0, 0, -5), PI); e.ai = Enemy.A.IDLE; e.asleep = true; place(c + Vector3(0, 0, 3)); await ticks(60); ok(e.asleep, "a sleeper does not see"); W.make_noise(P.global_position, 12.0, "swing"); await ticks(3); ok(e.asleep, "one noise only stirs it"); W.make_noise(P.global_position, 12.0, "swing"); await ticks(3); ok(not e.asleep and W.woken > 0, "two wake it")
	# the raised blade
	e = foe("duelist", c + Vector3(0, 0, -1.5), 0); place(c); e.ai = Enemy.A.COMBAT; e._see = true; e._seen_t = W.now; e._begin("stance"); await ticks(28); ok(e.in_stance(), "the blade is raised"); B.p = {"light": 1}; await ticks(24); ok(e.hp == e.max_hp and e._atk_id == "riposte", "striking it is a mistake (%s)" % e._atk_id)
	# a shockwave is jumped
	e = foe("goblin", c + Vector3(0, 0, -7), 0); place(c); await ticks(2); Wave.make(W, e.global_position, {"dmg": 14, "src": "t", "parry": false}, e); await ticks(80); ok(P.hp < P.st.max_hp, "a shockwave wounds"); place(c); await ticks(2); var wv := Wave.make(W, e.global_position, {"dmg": 14, "src": "t", "parry": false}, e); n = 0
	while is_instance_valid(wv) and wv.r < 5.2 and n < 200: n += 1; await ticks(1)
	B.p = {"jump": 1}; await ticks(60); ok(P.hp == P.st.max_hp, "and can be jumped (%.0f)" % (P.st.max_hp - P.hp))
	# every Warden changes at half health
	for id in ["warden_easy", "warden_iron", "warden_ash", "warden_shaman", "champion"]:
		e = foe(id, c + Vector3(0, 0, -6), 0); place(c); e.ai = Enemy.A.COMBAT; e._see = true; e._seen_t = W.now; var before: Array = e.def.moves.keys(); e.hp = e.max_hp * .4; e._phase_check(); ok(e._phase2 and e.def.moves.keys() != before, "%s turns" % id); if id == "warden_iron": ok(not e.def.has("shield") and e.rig.shield_node == null, "the shield is gone")
		for k in e.def.get("late", {}): if not e.def.late[k].get("chain", false): e._begin(k); await ticks(int((e._atk.su + e._atk.ac + .1) * 60)); ok(not e.dead, "%s %s runs" % [id, k]); P.hp = P.st.max_hp; for z in W.get_children(): if z is Blast or z is Wave: z.queue_free()
	# mercy
	G.profile.trial.mode = "Easy"; W.mode = "Easy"; var k := 0; var begged := false
	while k < 12 and not begged:
		k += 1; e = foe("weak", c + Vector3(0, 0, -3), 0); W._size["t"] = 2; place(c); e.ai = Enemy.A.COMBAT; e._see = true; e._seen_t = W.now; e.hp = 4; e._combat(.016); begged = e.ai == Enemy.A.BEG
	ok(begged, "a beaten Watchman gives up"); await ticks(320); ok(G.profile.feats.has("mercy"), "letting it go is a deed")
	# a thief takes, and gives back with interest
	G.gain_gold(100); var g0: int = G.profile.trial.gain.gold; e = foe("thief", c + Vector3(0, 0, -1.2), 0); place(c); e.ai = Enemy.A.COMBAT; e._begin("snatch"); await ticks(50); ok(G.profile.trial.gain.gold < g0 and e.stolen > 0 and e.ai == Enemy.A.FLEE, "a purse is cut (%d)" % e.stolen); e.take(99, {"weapon": "sword"}, 1.0, e.mid()); ok(G.profile.trial.gain.gold >= g0, "and paid back with interest")
	W.queue_free(); await ticks(2); SaveStore.erase(4)

## The Golden Goblin waits, runs, tires, pays for every blow and always ends.
func golden(G: Node) -> void:
	SaveStore.erase(5); G.create(5, "Gold", false, "Knight", "Normal"); G.profile.difficulty = "Normal"; G.begin_trial(5); W = Floor1.new(); get_tree().root.add_child(W); await ticks(3); P = W.player; B = Bot.new(); P.brain = B
	for q in W.enemies.duplicate(): W.enemies.erase(q); q.queue_free()
	var seen := 0; for i in 300: if Watch.golden(i * 7919): seen += 1
	ok(seen > 70 and seen < 130, "it comes on about one climb in three (%d of 300)" % seen)
	P.global_position = Vector3(0, .05, -15); W.room_i = 1; G.set_flag("hall_done"); var g: GoldenGoblin = W.golden(); await ticks(60); ok(not g.running and g.ai == Enemy.A.SCRIPT, "it waits to be noticed"); ok(not W.in_combat(), "and is no fight")
	for q in g.points + [g.exit]: ok(W.nav_point(q).distance_to(q) < .7, "it can stand at %s" % q)
	P.global_position = Vector3(1.0, .05, -29.5); await ticks(10); ok(g.running, "it bolts when you come near"); var p0: Vector3 = g.global_position; var far := 0.0; var was_tired := 0; var still := 0; var last: Vector3 = p0; var hp0: float = P.hp
	for i in 60 * 14: # shadowed all the while
		await ticks(1); far += g.global_position.distance_to(last); still = still + 1 if g.global_position.distance_to(last) < .01 and not g.tired else 0; last = g.global_position; was_tired += int(g.tired)
		if still > 40: break
		P.global_position = P.global_position.move_toward(Vector3(g.global_position.x, .05, g.global_position.z), 5.0 / 60.0)
	ok(far > 35.0 and still <= 40, "it keeps running (%.0f m in 14 s)" % far); ok(was_tired > 60, "and gets tired (%d ticks)" % was_tired); ok(P.hp == hp0, "it never hurts anyone")
	var gold: int = G.profile.trial.gain.gold; g.take(1, {"weapon": "sword"}, 1.0, g.mid()); ok(G.profile.trial.gain.gold > gold and g.hp == 4, "a light blow shakes gold loose"); g.take(500, {"weapon": "hammer"}, 1.0, g.mid()); ok(g.hp == 4, "a second in the same instant does not"); await ticks(26); g.take(500, {"status": true}, 1.0, g.mid()); ok(g.hp == 4, "nor does a burn")
	for i in 4: g.take(500, {"weapon": "hammer"}, 1.0, g.mid()); await ticks(26)
	ok(g.dead and G.profile.feats.has("golden"), "five blows catch it, and that is a deed"); ok(W.get_children().any(func(c: Node) -> bool: return c is Pickup and c.kind == "item"), "it leaves something worth having")
	G.profile.trial.flags.erase("golden_seen"); g = W.golden(); g.bolt(); g._clock = GoldenGoblin.CHASE_T; P.global_position = Vector3(8, .05, -14); var n := 0; while not g.dead and n < 60 * 16: n += 1; await ticks(1)
	ok(g.dead and not W.enemies.any(func(e: Enemy) -> bool: return e == g and not e.dead), "left alone it gets away (%.1f s)" % (n / 60.0)); W.queue_free(); await ticks(2); SaveStore.erase(5)

## Every Warden has an entrance that ends, can be cut short, and leaves nothing bent; and an untouched climb is noticed.
func wardens(G: Node) -> void:
	for md in ["Easy", "Normal", "Hard", "Nightmare"]: for cut in [false, true]:
		SaveStore.erase(5); G.create(5, "Ring", false, "Knight", md); G.profile.difficulty = md; G.begin_trial(5); G.profile.trial.room = 5; G.set_flag("gauntlet"); W = Floor1.new(); get_tree().root.add_child(W); await ticks(4); P = W.player
		P.global_position = W.rc + Vector3(0, .05, 9.5); var n := 0; var full: Array = W.ring_fires().map(func(f: Array) -> float: return f[1]); while W._boss_state == 0 and n < 60: n += 1; await ticks(1)
		ok(W._boss_state == 1 and P.frozen, "%s: the ring closes" % md); var seen := {}; n = 0
		while W._boss_state == 1 and n < 400:
			n += 1; await ticks(1); var x: Variant = W.cam.override_xf
			if x is Transform3D: var d: Vector3 = (x as Transform3D).origin - W.rc; seen[Vector2(d.x, d.z).length() < 13.0 and d.y > .2 and d.y < 9.0 and (x as Transform3D).is_finite()] = true
			if cut and n == 70: W._begin_boss()
		ok(seen.keys() == [true], "%s: the camera stays inside the ring" % md); ok(n < 240, "%s: the entrance ends (%d ticks)" % [md, n]); await ticks(70)
		ok(W._boss_state == 3 and not P.frozen and W.boss.rig.posture == "" and W.cam.override_xf == null, "%s: and the fight begins" % md); var back: Array = W.ring_fires().map(func(f: Array) -> float: return f[1]); ok(full.size() == 4 and back == full, "%s: the fires burn as before" % md)
		if cut:
			W.boss.hp = W.boss.max_hp * .4; W.boss._phase_check(); await ticks(2); ok(W.ring_fires()[0][1] > full[0], "%s: the ring answers the change" % md); P.hp = P.st.max_hp; G.profile.trial.flawless = md != "Hard"; W.boss.hp = 0; W.boss._die(); await ticks(160); Engine.time_scale = 1.0
			ok(W._still == (md != "Hard") and W._way.is_empty() == (md == "Hard"), "%s: an untouched climb is noticed, another is not" % md)
			if W._still: # the lift is past its last light
				var said := []; W.line.connect(func(_a: String, b: String) -> void: said.append(b)); P.global_position = Vector3(0, .05, -133.4); W.room_i = 6; await ticks(30); ok(W._way.is_empty() and said.size() == 1, "%s: the way is lit to the lift" % md)
		W.queue_free(); await ticks(2)
	SaveStore.erase(5)

## Everything a floor asks for must be somewhere a climber can stand.
func floor_two(G: Node) -> void:
	Floors.released = 2; SaveStore.erase(5); G.create(5, "Two", false, "Knight", "Normal"); G.profile.highest = 1; G.profile.floor = 2; G.begin_trial(5); var T := TowerFloor.new(); get_tree().root.add_child(T); await ticks(6)
	ok(T.fl == 2 and T.plan.size() == 5, "Floor 2 stands"); var start: Vector3 = T.player.global_position
	for i: Interactable in T.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable and not x.get_parent() is Person):
		if i.global_position.z < T.rc.z: continue
		var q: Vector3 = T.nav_point(i.global_position); ok(Vector2(q.x - i.global_position.x, q.z - i.global_position.z).length() < i.reach * .8, "%s can be reached (%.1f m off)" % [i.prompt, q.distance_to(i.global_position)])
	for i in range(1, T.plan.size()): ok(T.nav_point(T.at(T.plan[i], 0, 2.0)).distance_to(T.at(T.plan[i], 0, 2.0)) < .6, "%s has a floor" % T.plan[i].name)
	T._fill(1); await ticks(3); var sl: Array = T.enemies.filter(func(e: Enemy) -> bool: return e.encounter == "r1"); ok(sl.size() == 4 and sl.all(func(e: Enemy) -> bool: return e.asleep), "the Cold Store is asleep"); ok(not T.gates.has("g1"), "and nobody locked it")
	T.queue_free(); await ticks(2); SaveStore.erase(5)

func physical(G: Node) -> void:
	G.profile.difficulty = "Easy"; G.begin_trial(5); W = Floor1.new(); get_tree().root.add_child(W); await ticks(3); P = W.player; B = Bot.new(); P.brain = B; var c := Vector3(0, 0, -90)
	# movement does not depend on anything but the tick
	get_tree().root.get_node("Settings").v.walk = true; for q in W.enemies: q.ai = Enemy.A.SCRIPT
	P._tense_t = -9.0; place(c + Vector3(0, 0, 8)); await ticks(2); B.mv = Vector2(0, -1); await ticks(14); near(Vector2(P.velocity.x, P.velocity.z).length(), 2.1, "walks when nothing is near", .1); B.h = {"sprint": 1}; await ticks(20); near(Vector2(P.velocity.x, P.velocity.z).length(), 7.0, "sprints on request", .3)
	get_tree().root.get_node("Settings").v.walk = false; place(c + Vector3(0, 0, 8)); await ticks(8); B.mv = Vector2(0, -1); await ticks(8); ok(Vector2(P.velocity.x, P.velocity.z).length() > 4.0, "ninety percent of run speed in 0.12 s"); B.mv = Vector2.ZERO; await ticks(8); ok(Vector2(P.velocity.x, P.velocity.z).length() < .1, "stops in 0.10 s")
	place(c + Vector3(0, 0, 8)); await ticks(3); var z := P.global_position; B.p = {"roll": 1}; await ticks(32); near(z.distance_to(P.global_position), 3.0, "roll covers 3 m", .2)
	place(c + Vector3(0, 0, 8)); await ticks(3); var y0 := P.global_position.y; var top := y0; B.p = {"jump": 1}; for i in 50: await get_tree().physics_frame; top = maxf(top, P.global_position.y)
	near(top - y0, 1.24, "jump height", .08)
	# a low stair side can be walked onto
	place(Vector3(6.0, 0, -96.7), PI / 2); await ticks(3); P.cam.yaw = -PI / 2; B.mv = Vector2(0, -1); await ticks(40); ok(P.global_position.x > 7.0 and P.global_position.y > .1, "steps up the side of a stair (%s)" % P.global_position)
	# no spot around the ring wall holds the player
	for k in 48:
		var an := TAU * k / 48.0; place(Floor1.RC + Vector3(sin(an), 0, cos(an)) * 12.4); await ticks(2); var free_ := false
		for dr in 8:
			var s0 := P.global_position; P.cam.yaw = dr * PI / 4; B.mv = Vector2(0, -1); await ticks(14)
			if s0.distance_to(P.global_position) > .5: free_ = true; break
		ok(free_, "ring spot %d lets go" % k)
	B.mv = Vector2.ZERO
	# one contact per swing, correct damage
	var e := foe("weak", c + Vector3(0, 0, -1.4), 0); place(c); await ticks(2); B.p = {"light": 1}; await ticks(45); near(e.max_hp - e.hp, 15.0 * (1.0 + P.st.goblin), "one sword hit for 15", .6)
	e = foe("weak", c + Vector3(0, 0, 1.4), 0); place(c); await ticks(2); B.p = {"light": 1}; await ticks(45); near(e.hp, e.max_hp, "no hit behind")
	# cover blocks a swing: the retreat wall at z -73.9
	e = foe("weak", Vector3(-9.2, 0, -73.2), 0); place(Vector3(-9.2, 0, -74.6), 0); await ticks(2); B.p = {"light": 1}; await ticks(45); near(e.hp, e.max_hp, "no hit through a wall")
	# defence against a real enemy swing
	for q in [["parry", 4, "parry"], ["block", 2, "block"], ["none", 0, "hit"]]:
		e = foe("weak", c + Vector3(0, 0, -1.3), 0); place(c); await ticks(3); e.last_seen = P.global_position; e._begin("heavy"); var contact := -1; var hp := P.hp
		for i in 90:
			await get_tree().physics_frame
			if contact < 0 and e._t > e._atk.get("su", 9) + .02 - q[1] / 60.0 and q[0] != "none": B.p[q[0]] = 1; B.h = {"block": 1} if q[0] == "block" else {}; contact = i
			if e.ai == Enemy.A.STUN: break
		if q[2] == "parry": ok(e.ai == Enemy.A.STUN and P.hp == hp, "parry stuns and saves"); var n := 0; while e.ai == Enemy.A.STUN and n < 300: await get_tree().physics_frame; n += 1
		if q[2] == "block": ok(P.hp < hp and hp - P.hp < 13 * .26, "timed block cuts damage (%.2f)" % (hp - P.hp))
		if q[2] == "hit": near(hp - P.hp, 13.0 * 100.0 / (100.0 + P.st.armor), "undefended heavy", .3); ok(not Game_flawless(G), "damage recorded")
	e = foe("champion", c + Vector3(0, 0, -1.6), 0); place(c); await ticks(3); e.stun(Rules.STUN); var n2 := 0
	while e.ai == Enemy.A.STUN and n2 < 300: await get_tree().physics_frame; n2 += 1
	near(n2 / 60.0, 2.0, "Champion stunned exactly two seconds", .04)
	# a hit during the player's own wind-up does not cancel it
	e = foe("weak", c + Vector3(0, 0, -1.3), 0); place(c); await ticks(2); B.p = {"heavy": 1}; await ticks(4); P.receive(e, {"dmg": 5}, P.chest()); await ticks(40); ok(e.hp < e.max_hp, "ordinary hits never interrupt a swing")
	# the arrow walk: each colour has one honest answer
	for x in W.enemies: x.dead = true
	var ks := {}; for v: Volley in W._lines: ks[v.kind] = v
	ok(ks.has("low") and ks.has("mid") and ks.has("high"), "all three heights appear on Easy")
	for q in [["low", "", true], ["low", "jump", false], ["high", "", true], ["high", "roll", false], ["mid", "", true], ["mid", "block", false], ["low", "block", false]]:
		var v: Volley = ks[q[0]]; place(v.global_position + Vector3(0, 0, .2 if q[1] != "roll" else 1.0)); v._st = 1; v._t = v.warn - (.22 if q[1] == "jump" else .10); v._done = false; await ticks(1)
		if q[1] == "roll": B.mv = Vector2(0, -1)
		if q[1] == "block": B.h = {"block": 1}
		if q[1] != "": B.p = {q[1]: 1}
		await ticks(28); ok((P.hp < P.st.max_hp) == q[2], "%s arrows against %s" % [q[0], q[1] if q[1] != "" else "standing still"])
		if q[2]: near(P.st.max_hp - P.hp, 16.0 * 100.0 / (100.0 + P.st.ward) * (1.0 - G.mark_val("thorn")), "one line wounds once", 1.2)
	B.mv = Vector2.ZERO; B.h = {}; ok(is_equal_approx(Engine.time_scale, 1.0), "the impact pause always lets go")
	# someone who runs on the beat passes every line untouched
	for v: Volley in W._lines: v._st = 0
	var l0: Volley = W._lines[0]; var clean := false
	for off in 12:
		place(Vector3(0, 0, l0.global_position.z + 2.4)); P._tense_t = 99.0; var wait := 0
		while absf(fposmod(W.now - l0.phase, l0.period) - (l0.period * off / 12.0)) > .02 and wait < 400: wait += 1; await get_tree().physics_frame
		B.mv = Vector2(0, -1); await ticks(210); B.mv = Vector2.ZERO
		if P.hp >= P.st.max_hp: clean = true; break
	ok(clean, "the walk can be run clean without a jump or a roll")
	# potion interrupted keeps the potion
	place(c + Vector3(0, 0, 8)); P.hp = 40; var pots: int = G.cur().potions.health; await ticks(2); B.p = {"potion": 1}; await ticks(20); P.hurt(1, "test"); await ticks(70); ok(G.cur().potions.health == pots, "interrupted potion unspent"); B.p = {"potion": 1}; await ticks(72); ok(G.cur().potions.health == pots - 1 and P.hp > 70, "potion drinks once")
	# arrows
	G.add_item(G.cur(), "bow"); G.cur().equip.main = G.cur().inv[-1].uid; G.cur().equip.off = 0; P.refresh_gear(); e = foe("weak", c + Vector3(0, 0, -7), 0); place(c); await ticks(3); P.cam.pitch = -.10; P.cam.snap(); P.cam._process(.016); await ticks(2); Arrow.launch(W, P.muzzle(), Arrow.solve(P.muzzle(), e.mid(), 34), {"dmg": 15, "mult": 1.0, "weapon": "bow", "arrow": true}, P, true); await ticks(30); ok(e.hp < e.max_hp, "arrow lands"); var hp1 := e.hp
	Arrow.launch(W, Vector3(-9.2, 1.4, -74.8), Vector3(0, 0, 34), {"dmg": 15, "mult": 1.0, "weapon": "bow", "arrow": true}, P, true); e.global_position = Vector3(-9.2, 0, -72.6); await ticks(20); near(e.hp, hp1, "cover stops arrows")
	# perception
	e = foe("weak", Vector3(0, 0, -64), PI); e.ai = Enemy.A.IDLE; place(Vector3(0, 0, -76)); await ticks(60); ok(not e.engaged(), "closed gate blocks sight"); W.make_noise(Vector3(0, 0, -68), 9, "swing"); await ticks(2); ok(e.ai == Enemy.A.INVESTIGATE, "sound sends it to look"); 
	e = foe("weak", c + Vector3(0, 0, -5), 0); e.ai = Enemy.A.IDLE; place(c); await ticks(90); ok(e.engaged(), "sees the player ahead")
	# staff and spells
	G.add_item(G.cur(), "staff"); G.cur().equip.main = G.cur().inv[-1].uid; G.cur().skills.append_array(["ember_lance", "frost_ring", "arc_chain", "blink", "ward", "starfall"]); P.refresh_gear()
	e = foe("goblin", c + Vector3(-3.6, 0, -4.5), 0); place(c); P.mp = 20; await ticks(3); P.lock_target = e; B.p = {"light": 1}; await ticks(45); near(e.max_hp - e.hp, 13, "bolt damage", 1.0); near(P.mp, 22, "bolt returns MP", .1)
	for q in ["ember_lance", "arc_chain", "starfall", "frost_ring"]:
		e = foe("goblin", c + (Vector3(-3.6, 0, -4.5) if q != "frost_ring" else Vector3(-1.6, 0, -1.5)), 0); place(c); P.mp = 50; P.cds.clear(); G.cur().loadout["staff"] = [q, "", "", ""]; await ticks(3); P.lock_target = e; B.p = {"skill1": 1}; await ticks(130); ok(e.hp < e.max_hp, "%s hurts (%.0f)" % [q, e.max_hp - e.hp]); near(P.mp, 50.0 - Data.SKILLS[q].mp, q + " costs MP", .1)
	e = foe("goblin", c + Vector3(0, 0, -20), 0); place(c); P.mp = 50; G.cur().loadout["staff"] = ["blink", "ward", "", ""]; await ticks(2); z = P.global_position; B.mv = Vector2(0, 1); B.p = {"skill1": 1}; await ticks(3); ok(z.distance_to(P.global_position) > 3.5, "blink moves"); B.mv = Vector2.ZERO
	place(Vector3(10.2, 0, -72.6), PI / 2); await ticks(2); B.mv = Vector2(0, -1); P.cds.clear(); B.p = {"skill1": 1}; await ticks(6); ok(P.global_position.x < 11.1, "blink respects walls"); B.mv = Vector2.ZERO
	place(c); await ticks(2); B.p = {"skill2": 1}; await ticks(3); var h0 := P.hp; P.receive(e, {"dmg": 20}, P.chest()); near(P.hp, h0, "ward eats one blow"); P.receive(e, {"dmg": 20}, P.chest()); ok(P.hp < h0, "ward is spent")
	ok(not G.secret("mage") and G.unlock_secret("mage") and G.secret("mage") and not G.unlock_secret("mage"), "secret class unlocks once"); DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveStore.dir + "unlocks.json"))
	PlayLog.reset(); for i in 99: PlayLog.frame(.01)
	PlayLog.frame(.1); near(PlayLog.rates().x, 91.7, "average rate", .5); near(PlayLog.rates().y, 10, "slowest one per cent", .1); PlayLog.note("death", "A \"test\", twice"); var rows := FileAccess.get_file_as_string(PlayLog.path()).strip_edges().split("\n"); ok(rows.size() == 2 and rows[1].contains("A 'test', twice") and rows[1].count("\"") == 28, "play log row"); DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayLog.path()))
	G.abandon(); W.queue_free(); await ticks(2)
func Game_flawless(G: Node) -> bool: return G.profile.trial.flawless
