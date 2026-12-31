extends Node
## The fast tier: pure logic only, no levels, no bots. Runs in seconds, so run it after every small change.
##   godot --headless res://tests/fast.tscn        Exit code is the number of failures.
## Nothing here touches the player's real saves or settings files.
var fails := 0
var total := 0
func ok(c: bool, n: String) -> void:
	total += 1
	if not c: fails += 1; print("FAIL  ", n)
func _ready() -> void: run.call_deferred()

func run() -> void:
	var t0 := Time.get_ticks_msec()
	scripts(); classes(); swings(); saves(); settings(); map(); creatures(); street(); city(); play(); climbs(); board(); plays()
	print("fast: %d checks, %d failed, %d ms" % [total, fails, Time.get_ticks_msec() - t0]); get_tree().quit(mini(fails, 100))

## Every script in the project loads, including ai/ and tools/, which tools/check.gd does not visit.
func scripts() -> void:
	var todo := ["res://"]; var n := 0
	while not todo.is_empty():
		var d: String = todo.pop_back(); var da := DirAccess.open(d)
		if da == null: continue
		for sub in da.get_directories(): if not sub.begins_with("."): todo.append(d.path_join(sub))
		for f in da.get_files():
			if not f.ends_with(".gd"): continue
			var s: Script = load(d.path_join(f)); n += 1; ok(s != null and s.can_instantiate(), "script loads: " + d.path_join(f)); ok(_else_trap(FileAccess.get_file_as_string(d.path_join(f))) == "", "an else that belongs to the wrong if: %s %s" % [f, _else_trap(FileAccess.get_file_as_string(d.path_join(f)))])
	ok(n > 60, "found the scripts (%d)" % n)

## The realistic street stands on the town's own plots, and its kit keeps every outline.
func street() -> void:
	ok(StreetPlan.shops().size() == 7, "seven shops on the avenue"); ok(StreetPlan.houses() == StreetPlan.houses(), "the houses are the same every time"); ok(StreetPlan.plots(StreetScene.AREA).size() >= 9, "the test street has its buildings"); var bad := 0
	for q in StreetPlan.plots(Rect2(-150, -150, 300, 300)):
		var f := StreetKit.shape(q); var top: Dictionary = f.storeys[-1]
		if absf(top.y + top.h - f.eave) > .01 or f.storeys.size() != q.floors + (1 if q.base > 0 else 0) or f.rise <= 0: bad += 1
	ok(bad == 0, "floors reach the eaves on every plot (%d do not)" % bad)
	for p in StreetScene.PRESETS: for k in ["scale", "shadow", "soft", "splits", "far", "sdfgi", "ssao", "ssil", "ssr", "fog", "decals", "lod", "detail"]: ok(StreetScene.LOOK[p].has(k), "%s quality sets %s" % [p, k])
	var sign_ := Label3D.new(); var bark := Label3D.new(); bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; ok(Speech.fits(bark) and not Speech.fits(sign_), "speech goes to the display, signs stay in the street"); sign_.free(); bark.free(); ok(Settings.defaults.upscale == false, "smart upscaling is off until it is asked for"); ok(Settings.defaults.real_street == false, "the realistic avenue is off until it is asked for"); ok(StreetPlan.shops().values().all(func(q: Dictionary) -> bool: return RealAvenue.AREA.has_point(Vector2(q.c.x, q.c.z))), "all seven shops stand on the realistic avenue")
	var pre := ConfigFile.new(); if pre.load("res://export_presets.cfg") == OK: for sec in pre.get_sections(): if String(pre.get_value(sec, "name", "")).begins_with("Windows"): for d in ["tex", "props", "decals", "kit.gdshader"]: ok(not Array(String(pre.get_value(sec, "exclude_filter", "")).split(",")).any(func(f: String) -> bool: return ("assets/slice/" + d).match(f.strip_edges())), "%s ships %s for the realistic look" % [pre.get_value(sec, "name"), d])
	ok(RealPlaza.scan(Color("f4efe4"))[0] == "plaster" and RealPlaza.scan(Color("dcb75c"))[0] == "plaster" and RealPlaza.scan(Color("7a4f35"))[0] == "plank" and RealPlaza.scan(TownMesh.lit(Color("fff2c4"), .5)).is_empty(), "paint finds its scan, and lit panes are left alone")
	ok(RealAvenue.covers(Vector3(0, 0, 40)) and RealAvenue.covers(Vector3(-10, 0, 90)) and RealAvenue.covers(Vector3(90, 0, 0)) and not RealAvenue.covers(Vector3(-90, 0, 0)), "the realistic look keeps to the plaza, the avenue and the market")
	for k in RealAvenue.SWAP: ok(CityFill.KIND.has(k), "the town knows what %s are" % k); for q in RealAvenue.SWAP[k]: ok(ResourceLoader.exists("res://assets/slice/props/%s/%s.gltf" % [q[0], q[0]]), "a model for " + q[0])
	for p in StreetPlan.LOOSE: ok(StreetKit.MODEL.has(p[2]), "the kit has a model for a " + p[2])

## The small map never hands the engine a shape it cannot draw.
func creatures() -> void:
	for role: String in People.RANGE:
		ok(role == "golden" or Data.EN.has(role), "a post for the creatures of " + role); ok(People.RANGE[role][-1][0] == 10, role + " is held up to floor 10")
		for f in range(1, 11): ok(People.CREATURES.has(People.creature(role, f)), "%s on floor %d" % [role, f])
	for c: String in People.CREATURES: var q: Array = People.CREATURES[c]; ok(People.has("gob_" + q[0]) and People.has("gob_" + q[1]) and People.HIDES.has(q[0]) and People.HEADS.has(q[0]), "the body and clothes of " + c)
	for role in People.RANGE: for q in People.RANGE[role]: if role not in ["duelist", "golden"]: ok(MonsterWords.NOTES.has(q[1]), "the notebook describes " + q[1])
	for k in MonsterWords.CALLS: for why in ["see", "fall", "lose"]: ok(MonsterWords.CALLS[k][why].size() >= 2 and MonsterWords.CALLS[k][why].all(func(s: String) -> bool: return s.split(" ").size() <= 5), "%s, %s: two short shouts" % [k, why])
	ok(MonsterWords.notes("goblin", 1).size() == 1 and MonsterWords.notes("goblin", 10).size() == 3 and MonsterWords.notes("golden", 10).is_empty(), "notes come with the floors"); ok(MonsterWords.notes("bomber", 1, false)[0][1] == "It carries fire in a pot, and is not careful.", "the hint has to be earned"); ok(MonsterWords.kin("goblin", 9) == "orc" and MonsterWords.kin("stalker", 9) == "" and MonsterWords.kin("nobody", 1) == "", "each kind has its voice")
	for who in Folk.SKY: ok(Folk.TALK.has(who) and Folk.SKY[who].size() == 3, who + " has a word for rain, snow and night")
	ok(People.names("goblin", 1) == ["Goblin Raider"] and People.names("goblin", 10).size() == 3, "the notebook learns names on the way up")
func map() -> void:
	var mm := MiniMap.new(); var bad := 0; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 3000:
		var c := Vector2.from_angle(r.randf() * TAU) * r.randf_range(0, 130); var s := Vector2(r.randf_range(2, 60), r.randf_range(2, 60)); var pg := PackedVector2Array()
		for q in [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]: pg.append((c + q).rotated(r.randf_range(0, .001) + i))
		pg = mm._clip(pg, MiniMap.R); if pg.size() > 0 and Geometry2D.triangulate_polygon(pg).is_empty(): bad += 1
	ok(bad == 0, "every clipped room can be drawn (%d cannot)" % bad); mm.free()

func classes() -> void:
	for k in Data.CLASSES:
		var c: Dictionary = Data.CLASSES[k]; var sum := 0
		for a in c.base: sum += int(c.base[a])
		ok(sum == 64, "%s has 64 stat points (has %d)" % [k, sum]); ok(Data.WEAPONS.has(c.weapon) or Data.ITEMS.has(c.weapon), "%s starts with a real weapon (%s)" % [k, c.weapon])

## Every authored swing makes a usable path, and sampling it never fails.
func swings() -> void:
	for w in Swings.FOR: for clip in Swings.FOR[w]: ok(Swings.KEYS.has(Swings.FOR[w][clip]), "%s %s points at a real swing" % [w, clip])
	var from := [Vector3(-.2, 1.1, .4), Vector3(0, 1, 0), 0.0, 0.0, 0.0, 0.0]
	for id in Swings.KEYS:
		var p := Swings.path(id, [.30, .15, .40], from); ok(p.size() >= 2, "%s has a path" % id)
		var rising := true
		for i in range(1, p.size()): if p[i][0] <= p[i - 1][0]: rising = false
		ok(rising, "%s keys run forward in time" % id)
		for t in [0.0, .1, .3, .45, .6, .85, 2.0]:
			var o := Swings.at(p, t); ok(o.size() == 6 and (o[1] as Vector3).is_normalized() and (o[0] as Vector3).is_finite(), "%s sampled at %.2f s" % [id, t])

func saves() -> void:
	for a: Array in [["-s", "C:/x/y.gd"], ["--script", "tools/overhead.gd"], ["res://tests/fast.tscn"], ["res://tools/town_test.tscn"], ["tools\\cities_test.tscn"]]: ok(SaveStore.home(PackedStringArray(a)) != SaveStore.HOME, "%s keeps away from the player's saves" % str(a))
	ok(SaveStore.home(PackedStringArray([])) == SaveStore.HOME and SaveStore.home(PackedStringArray(["--path", ".", "--resolution", "960x540"])) == SaveStore.HOME, "playing uses the player's saves"); ok(SaveStore.dir != SaveStore.HOME, "this test does too")
	var keep := SaveStore.dir; SaveStore.dir = "user://fast_%d/" % OS.get_process_id()
	var d := SaveStore.blank("Ada", false, "Knight"); d.gold = 777
	ok(SaveStore.write(0, d), "a slot writes"); ok(int(SaveStore.read(0).get("gold", 0)) == 777, "and reads back")
	d.gold = 778; SaveStore.write(0, d); ok(FileAccess.file_exists(SaveStore.path(0) + ".bak"), "the second write keeps a backup")
	# a crash between the two renames leaves only the backup
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveStore.path(0))); ok(int(SaveStore.read(0).get("gold", 0)) == 777, "a missing slot falls back to its backup")
	# a stray temp file from a crash mid-write is ignored and then replaced
	var f := FileAccess.open(SaveStore.path(1) + ".tmp", FileAccess.WRITE); f.store_string("{half"); f.close(); ok(SaveStore.read(1).is_empty(), "a half-written temp file is not a save"); ok(SaveStore.write(1, d), "and does not block the next write")
	# old saves gain the keys added since
	var old := SaveStore.blank("Old", false, "Ranger"); old.erase("relics"); old.erase("owed_xp"); SaveStore.write(2, old); var back := SaveStore.read(2); ok(back.has("relics") and back.has("owed_xp"), "an old save is given the new keys")
	var thin := SaveStore.blank("Thin", false, "Ranger"); thin.attr.erase("agi"); thin.attr.str = 7; thin.potions.erase("mana"); thin.trial = {"work": thin.duplicate(true), "cp": {"work": thin.duplicate(true)}}; SaveStore.write(2, thin); back = SaveStore.read(2)
	ok(back.attr.has("agi") and back.potions.has("mana") and int(back.attr.str) == 7, "missing keys are added inside attributes and potions, and nothing is overwritten"); ok(back.trial.work.attr.has("agi") and back.trial.cp.work.potions.has("mana"), "also in a climb under way")
	ok(SaveStore.read(9).is_empty(), "an empty slot reads as empty")
	for i in 3: SaveStore.erase(i)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveStore.dir)); SaveStore.dir = keep

## Input map: defaults never collide, and every action a controller player needs has a button or a menu route.
## The hours of the city, and the small jobs people ask of you.
func city() -> void:
	ok(Hours.forecast(0, 12) == "clear", "the first day is clear"); var kinds := {}; for d in 64: for h in [1.0, 7.0, 13.0, 19.0]: kinds[Hours.forecast(d, h)] = 1; ok(Hours.forecast(d, h) == Hours.forecast(d, h), "weather repeats")
	ok(kinds.size() == 4, "all four kinds of weather happen: %s" % [kinds.keys()])
	ok(Hours.words(0.0) == "12:00 in the morning" and Hours.words(13.6) == "1:30 in the afternoon" and Hours.words(23.9) == "11:30 at night", "the hour in words"); var s := {}; Hours.fresh(s); ok(s.hour == 10.0 and s.day == 0, "an old save starts at ten in the morning")
	for f in range(2, 11): var wd: String = Floors.get_floor(f).boss; ok(Deeds.RELIC.has(wd), "the Warden of Floor %d leaves something" % f)
	var rules := {}
	for k: String in Deeds.RELIC.values(): var it: Dictionary = Data.ITEMS.get(k, {}); ok(it.has("rule") and not rules.has(it.get("rule", "")), "%s changes a rule of its own" % k); rules[it.get("rule", "")] = 1
	ok(Floors.mode_mult(2, "Nightmare") == 1.0 and Floors.mode_mult(3, "Normal") == 1.0 and Floors.mode_mult(3, "Nightmare") > Floors.mode_mult(3, "Hard"), "harder watches stand longer, from Floor 3")
	for f in range(3, 11): ok(Floors.hp_mult(f) > Floors.hp_mult(f - 1) and Floors.dmg_mult(f) > Floors.dmg_mult(f - 1) and Floors.warden_mult(f) > Floors.warden_mult(f - 1), "Floor %d is harder than the one below" % f)
	for sc: GDScript in [LongStair, Kitchens, BellLoft, Unlit, CandleChapel, Barracks, QuietWard, CastellansHall]: var cm := sc.get_script_constant_map(); ok(cm.MUTTER.all(func(x: Variant) -> bool: return x is String) and not "MUTTER +" in FileAccess.get_file_as_string(sc.resource_path), "%s: a Warden mutters words" % sc.resource_path.get_file())
	var known := Folk.PEOPLE.map(func(p: Dictionary) -> String: return p.n); known.append_array(FarFolk.TALK.keys()); known.append_array(["Mara", "Odile", "Pell", "Tam Orrel", "Wren Hale", "Registrar Voss", "Brannoch Vey", "Steward Alwin", "Fenn, lamplighter", "Sister Aveline", "Old Corvin", "Pim", "Wick", "Lady Iselle, Castellan of Aldermere"])
	ok(Folk.PEOPLE.size() == 30, "thirty people with a name"); for p in Folk.PEOPLE: ok(Folk.TALK.get(p.n, []).size() >= 3, p.n + " has something to say")
	ok(Folk.here(0).size() == 30 and Folk.here(1).size() == 31 and Folk.here(2).size() == 32, "newcomers arrive with the floors"); for who in Folk.LATER: ok(not Folk.find(who).is_empty() and Folk.LATER[who].size() >= 2, who + " has a story that goes on")
	for f in 7: for p in Folk.here(f): ok(not Folk.lines(p.n, f).is_empty() and Folk.lines(p.n, f).all(func(l: String) -> bool: return l != ""), "%s speaks after %d floors" % [p.n, f])
	for who in Folk.LATER: ok(Folk.LATER[who].size() == 5 and Folk.lines(who, 9)[0] == Folk.LATER[who][4], who + " has five steps, and keeps the last")
	for k: String in StreetTalk.HELLO: ok(StreetTalk.CHATS.has(k) or k == "mist", "people chat as well as greet: " + k); for c in StreetTalk.CHATS[k] if StreetTalk.CHATS.has(k) else []: ok(c.size() >= 3 and c.all(func(l: String) -> bool: return l.length() > 3 and l.length() < 70), "a chat that fits: " + str(c[0]))
	for c in StreetTalk.PLAY + StreetTalk.WATCH + StreetTalk.COUPLE + Gossip.TALK: ok(c.size() >= 3 and c.all(func(l: String) -> bool: return l.length() > 3 and l.length() < 60), "an argument that fits: " + str(c[0]))
	for f in [1, 2]:
		var got := {}; for sd in 200: got[Pages.left(f, sd)[1]] = 1
		ok(got.size() == Pages.LEFT[f].size() and Pages.left(f, 7) == Pages.left(f, 7), "every page of floor %d turns up, and stays put in a climb" % f)
	for l in Pages.DRAWER + Pages.LEFT[1] + Pages.LEFT[2]: ok(l.size() == 2 and l[1].length() < 260, "a page that fits: " + l[0])
	ok(StreetTalk.key("dawn", "clear") == "dawn" and StreetTalk.key("dawn", "rain") == "rain", "the morning has its own talk")
	ok(Folk.lines("Nan Arlen", 2)[0] == Folk.LATER["Nan Arlen"][1] and Folk.lines("Nan Arlen", 0).size() == 3, "the newest step comes first"); ok(Folk.here(2).any(func(p: Dictionary) -> bool: return p.n.begins_with("Halvard") and p.day[0] == -8.8) and Folk.PEOPLE.any(func(p: Dictionary) -> bool: return p.n.begins_with("Halvard") and p.day[0] == -4.3), "Halvard moves, once")
	for id: String in Jobs.LIST:
		var j: Dictionary = Jobs.LIST[id]; var seen := {}; var todo := [""]; ok(j.from in known and j.steps[""].at == j.from, id + " starts with somebody real")
		while not todo.is_empty():
			var k: String = todo.pop_back(); if seen.has(k): continue
			seen[k] = 1
			if k.begins_with("="): ok(j.ends.has(k) and j.after.has(k) and j.after[k][0] in known, id + k + " is remembered"); continue
			var st: Dictionary = j.steps[k]; ok(k == "" or st.has("goal"), id + "." + k + " says where to go"); ok(st.has("find") or st.at in known, id + "." + k + " can be found")
			for o in st.opts: if o[1] != "": todo.append(o[1])
		ok(seen.size() == j.steps.size() + j.ends.size(), id + " has no dead ends")
## Fishing, dice and the race, without the city around them.
func play() -> void:
	for part in ["dawn", "day", "evening", "night"]: for sky in ["clear", "rain", "mist", "snow"]: ok(Pastimes.at_hour(part, sky).size() >= 3, "something bites: %s, %s" % [part, sky])
	var got := {}; for part in ["dawn", "day", "evening", "night"]: for sky in ["clear", "rain", "mist", "snow"]: for i in 200: got[Pastimes.draw(part, sky, (i + .5) / 200.0)[0]] = 1
	ok(got.size() == Pastimes.FISH.size(), "every fish can be caught"); ok(Pastimes.draw("night", "clear", 1.0)[0] != "", "the last draw is a fish")
	ok(Pastimes.settle(10, 5, 25) == 25 and Pastimes.settle(5, 5, 25) == -25 and Pastimes.settle(0, 0, 25) == 0 and Pastimes.settle(0, 17, 5) == -5, "dice are settled"); var r := RandomNumberGenerator.new(); r.seed = 4; var sum := 0
	for i in 20000: # the best a careful player can do is about even
		var me := 0
		while me < 19:
			var d := r.randi_range(1, 6)
			if d == 1: me = 0; break
			me += d
		sum += Pastimes.settle(me, Pastimes.tam(func() -> int: return r.randi_range(1, 6)), 1)
	ok(absf(sum / 20000.0) < .09, "dice are close to fair: %.3f a game" % (sum / 20000.0)); ok(Pastimes.post_at(16, 1.0).distance_to(Pastimes.post_at(0, 1.0)) < .1, "the race ends where it began")
func board() -> void:
	var seen := {}; for d in 30: var up := Notices.up_on(d); ok(up.size() == 6 and up.all(func(t: Array) -> bool: return not t.is_empty()), "six notices on day %d" % d); for t in up: seen[t[-1][1]] = 1
	for t in Notices.THREADS: ok(seen.has(t[-1][1]), "the end of '%s' is reached" % t[0][0])
	ok(Notices.about({"name": "A"}).is_empty() and Notices.about({"name": "A", "highest": 1, "story": {"play": {"race": 150.0}}}).size() == 2, "the board knows about you"); ok(Notices.about({"name": "A", "story": {"keys": "left"}}).size() == 1, "and about the keys")
func plays() -> void:
	ok(Mummers.bill({}) == ["door"] and Mummers.bill({"deaths": 2}) == ["fall"] and Mummers.bill({"highest": 2, "deaths": 1}) == ["higher", "warden", "fall"], "the bill follows your climbs"); ok(Mummers.next({"highest": 1, "story": {"play": {"shows": ["warden"]}}}) == "warden" and Mummers.next({"highest": 1, "deaths": 1, "story": {"play": {"shows": ["warden"]}}}) == "fall", "a play you have not seen comes first")
	for k in Mummers.PLAYS: for b in Mummers.PLAYS[k].beats: ok(b.size() == 3 and b[0] in [0, 1, 2, 3] and not "{" in Mummers.words(b[1], {"name": "Ash", "cls": "Knight", "deaths": 3}), "a line of '%s' can be said" % k)
	for n in 5: ok(WatchHouse.cell(n).size() == 3 and WatchHouse.cell(n)[2].size() == 2, "somebody is in cell %d" % n)
	var g = Game.profile
	Game.profile = {"highest": 1, "story": {"jobs": {}}}; ok(not Jobs.open_to("night_window") and Jobs.open_to("hearing"), "the hearing opens after one floor"); Game.profile.highest = 2; ok(not Jobs.open_to("night_window"), "what follows needs your choice"); Jobs.book()["hearing"] = "=guard"; ok(Jobs.open_to("night_window") and not Jobs.open_to("last_lamp") and not Jobs.open_to("forged"), "and only the one you made"); Game.profile = g
## What changes from climb to climb on Floor 1.
func climbs() -> void:
	var g := 0; var odd := {}; for s in 8400: g += int(Golden.here(s)); odd[Watch.oddity(s)] = int(odd.get(Watch.oddity(s), 0)) + 1
	ok(absf(g / 8400.0 - .5) < .02, "the golden goblin is there on half of all climbs"); ok(odd.size() == 4 and odd.values().min() > 900, "every oddity happens: %s" % [odd])
	for id in Floor1.ENTER: ok(Data.BOSS.has(id), "%s is a real boss" % id); for b in Floor1.ENTER[id].beats: ok(b.size() == 6 and b[0] < 3.4 and (ResourceLoader.exists("res://assets/audio/%s.ogg" % b[1]) or Sfx.SETS.has(b[1])), "its entrance can be heard: %s" % b[1])
	ok(Golden.stage_for(1, {}) == -1 and Golden.stage_for(1, {"hall_done": true}) == 0 and Golden.stage_for(3, {"gold0": true}) == 1 and Golden.stage_for(3, {}) == -1 and Golden.stage_for(4, {"gold0": true, "gold1": true, "gauntlet": true}) == 2, "it waits for you in the right room"); ok(Golden.stage_for(1, {"hall_done": true, "gold_lost": true}) == -1 and Golden.stage_for(4, {"gold0": true, "gold1": true, "gold2": true, "gauntlet": true}) == -1, "and stays gone")
func settings() -> void:
	var S: Node = get_tree().root.get_node("Settings"); var seen := {}
	ok(S.file != S.FILE, "tests keep their own settings file, never the player's")
	for a in S.ACTIONS:
		if S.ACTIONS[a][0] == "": continue
		var c: int = S.ACTIONS[a][1]; ok(not seen.has(c), "default key for %s is not shared with %s" % [a, seen.get(c, "")]); seen[c] = a
		ok(InputMap.has_action(a), "action exists: " + a)
	for a in S.PAD: ok(a == "chord" or S.ACTIONS.has(a), "controller binding names a real action: " + a)
	var by_menu := ["map", "fullscreen", "lock_next", "skill1", "skill2", "skill3", "skill4", "forward", "back", "left", "right"]   # tabs, stick, flick or the chord reach these
	for a in S.ACTIONS: if S.ACTIONS[a][0] != "" and not a in by_menu: ok(S.PAD.has(a), "a controller can do: " + a)
	ok(S.conflict("jump", S.code("forward")) == "forward", "rebinding onto a used key names the clash")
	var was: Dictionary = S.v.duplicate(true); S.merge({"fov": 500, "deadzone": -3, "fps_cap": 60, "sens": "fast", "nonsense": 1}); ok(S.v.fov == 95 and is_equal_approx(S.v.deadzone, .05) and int(S.v.fps_cap) == 60, "numbers from an edited settings file are brought into range"); ok(S.v.sens == was.sens and not S.v.has("nonsense"), "and words where numbers belong are ignored"); S.v = was
	for k in S.RANGE: ok(S.defaults.has(k) and is_equal_approx(float(S.in_range(k, S.defaults[k])), float(S.defaults[k])), "the default for %s is inside its range" % k)
	var q = S.v.quality; S.v.quality = 7; S.apply(); ok(get_viewport().msaa_3d == Viewport.MSAA_4X, "an out-of-range quality from an edited settings file is read as High"); S.v.quality = q; S.apply()

## `if a: x; if b: y` with an `else:` on the next line: the else belongs to b, never to a. It hid three real bugs.
static func _else_trap(src: String) -> String:
	var L := src.split("\n")
	for i in L.size() - 1:
		var t := L[i].strip_edges(); var x := L[i + 1]; var y := x.strip_edges()
		if (y.begins_with("else") or y.begins_with("elif ")) and x.length() - x.lstrip("\t").length() == L[i].length() - L[i].lstrip("\t").length() and (t.begins_with("if ") or t.begins_with("elif ")):
			var j := t.rfind("; if "); if j > 0 and t.find(": ", j) > 0 and t.count("\"", 0, j) % 2 == 0: return "line %d" % (i + 1)
	return ""
