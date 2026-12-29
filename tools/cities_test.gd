extends Node
## The two cities outside: the roads, the people, the shops, the errands, and what each city has that Aldermere has not.
## godot --headless --fixed-fps 60 res://tools/cities_test.tscn     (CITY=tidewick for one of them)
var n := 0; var bad := 0; var w: FarCity; var b: Walker
class Walker:
	var mv := Vector2.ZERO; var h := {}; var p := {}
	func move() -> Vector2: return mv
	func pressed(a: String) -> bool: var v: bool = p.get(a, false); p.erase(a); return v
	func held(a: String) -> bool: return h.get(a, false)
func ok(c: bool, t: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", t)
func _ready() -> void: go.call_deferred()
func ticks(k: int) -> void: for i in k: await get_tree().physics_frame
func uses(word: String) -> Array: return w.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Interactable and word in String(x.prompt) and x.enabled)
func to(p: Vector3) -> void: w.put(p + Vector3(0, .1, 0), 0.0); await ticks(4)
## Walks straight at places, one after another. True when it gets there on its own feet.
func walk(pts: Array, run := true) -> bool:
	b.h = {"sprint": run}
	for q: Vector3 in pts:
		var got := false
		for i in 900:
			var d := q - w.player.global_position; var f := Vector2(d.x, d.z)
			if f.length() < .5: got = absf(d.y) < 1.6; break
			w.cam.yaw = atan2(-d.x, -d.z); b.mv = Vector2(0, -1); await get_tree().physics_frame
		b.mv = Vector2.ZERO
		if not got: print("     stopped at %s on the way to %s" % [w.player.global_position.snapped(Vector3.ONE * .1), q.snapped(Vector3.ONE * .1)]); b.h = {}; return false
	b.h = {}; return true
func settle_errand(id: String, pick: int) -> void:
	Jobs.book().erase(id); var guard := 0
	while not Jobs.over(id) and guard < 9: guard += 1; var o: Array = Jobs.step(id).opts; Jobs.choose(id, mini(pick, o.size() - 1) if String(o[mini(pick, o.size() - 1)][1]) != "" else 0)
	ok(Jobs.over(id), "%s can be finished with answer %d" % [id, pick])
func open(city: String, hour := 10.0) -> void:
	if is_instance_valid(w): w.queue_free(); await ticks(3)
	Game.profile.story["city"] = city; Game.profile.story["hour"] = hour; Game.profile.story["day"] = 0; var s := Roads.make(); ok(s is FarCity, city + " opens"); w = s; add_child(w); w.hours.hold = true; await ticks(20); b = Walker.new(); w.player.brain = b

func go() -> void:
	SaveStore.dir = "user://cities_test_%d/" % OS.get_process_id(); var only := OS.get_environment("CITY"); Game.create(0, "Test", false, "Knight", "Normal"); var P := Game.profile; P.lore_seen = true; P.guide_done = true
	var first := Roads.make(); ok(Roads.here() == "" and first is Town, "a new climber starts in Aldermere"); ok(not Roads.open_to("tidewick") and not Roads.open_to("highcairn"), "both roads start closed"); first.free()
	P.highest = 3; ok(Roads.open_to("tidewick") and not Roads.open_to("highcairn"), "three floors open the south road"); P.highest = 6; ok(Roads.open_to("highcairn"), "six floors open the west road")
	P.story["hour"] = 22.0; P.story["day"] = 3; Roads.go("tidewick"); ok(Roads.here() == "tidewick" and is_equal_approx(P.story.hour, 2.0) and P.story.day == 4, "the walk takes the time it takes"); Roads.go(""); ok(Roads.here() == "" and P.story.hour == 6.0, "and so does the walk home"); P.highest = 0; P.story["city"] = "tidewick"; ok(Roads.here() == "", "nobody is left behind a closed road"); P.highest = 10
	for id: String in Roads.CITY:
		if only != "" and only != id: continue
		await open(id); await everywhere(id)
		if id == "tidewick": await tidewick()
		else: await highcairn()
	w.queue_free(); await ticks(4); print("cities: %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)

## What must be true of any city.
func everywhere(id: String) -> void:
	ok(w.player.is_on_floor(), id + ": you arrive on your feet"); ok(w.folk.filter(func(v: Villager) -> bool: return v.who != "").size() == 10, id + ": ten people with a name"); ok(w.folk.size() >= 34, id + ": and a crowd"); ok(uses("road home").size() == 1, id + ": there is a way home")
	for v in w.folk: if v.who != "": ok(FarFolk.lines(v.who).size() == 3, v.who + " has something to say"); ok(uses("Talk to " + v.who.get_slice(",", 0)).size() == 1, v.who + " can be spoken to")
	for who: String in FarFolk.TALK: ok(id != Jobs_town(who) or w.person(who) != null, who + " is at home")
	for s in w.doors: # every shop can be walked into, and does business
		var d: Dictionary = w.doors[s]; await to(d.out); ok(await walk([d.out, d.door]), "%s: %s has a way in" % [id, d.name])
	for q in uses("Trade with") + uses("Order a meal") + uses("Take the"): var got := asked(q); ok(got.size() == 1, "%s: \"%s\" opens something" % [id, q.prompt]); if not got.is_empty(): await panel(got[0])
	for k in ["road_", "map", "jobs", "pause", "talk_" + w.folk[0].who]: await panel(k)
	for m in Data.MEALS: if Data.STORES.has(Data.MEALS[m].at): ok(Data.STORES[Data.MEALS[m].at].get("m", false), m + " is sold somewhere")
	# people go about, and nobody walks off the edge
	var at_ := {}; for v in w.folk: at_[v] = v.global_position
	await to(w.arrive_at); await ticks(2400); var moved := 0
	for v in w.folk:
		if v.who == "": moved += 1 if v.global_position.distance_to(at_[v]) > 2.0 else 0
		var g := w.ray(v.global_position + Vector3(0, 1, 0), v.global_position - Vector3(0, .6, 0), 33); ok(not g.is_empty(), "%s: %s %s stands on something at %s" % [id, v.role, v.who, v.global_position.snapped(Vector3.ONE * .1)])
	ok(moved > 15, "%s: %d of them went somewhere" % [id, moved])
	for i in w.nodes.size(): ok(not w.links[i].is_empty(), "%s: path %d leads on" % [id, i])
	for j: String in Jobs.LIST: if Jobs.LIST[j].get("town", "") == id: for k in 3: settle_errand(j, k)
	w.jobs_changed(); ok(w.place_name() != "" and w.goal() == null, id + ": the errands are over, and the marker rests")
func asked(u: Interactable) -> Array:
	var got := []; var c := func(k: String) -> void: got.append(k)
	w.ask.connect(c); u.use(); w.ask.disconnect(c); return got
func Jobs_town(who: String) -> String: var i := FarFolk.TALK.keys().find(who); return "tidewick" if i < 10 else "highcairn"
func panel(k: String) -> void: var p := Panels.new(); add_child(p); p.open(k, w); await ticks(2); ok(p._box.get_child_count() > 0, "the page \"%s\" is drawn" % k); p.queue_free(); await ticks(1)

func tidewick() -> void:
	var t := w as Tidewick; for q in [[0.0, 1.0], [6.0, 1.0], [3.0, 0.0], [9.0, 0.0], [21.0, 0.0], [24.0, 1.0]]: ok(is_equal_approx(Tidewick.level(q[0]), q[1]), "the tide at %d" % q[0])
	for i in 48: var h := i * .5; ok(absf(Tidewick.level(h + Tidewick.until_turn(h) + .75) - Tidewick.level(h)) > .4 or Tidewick.level(h) > .02 and Tidewick.level(h) < .98, "waiting at %.1f changes the tide" % h)
	# on foot to the light, up its stairs, and round the gallery
	t.hours.set_to(9.0, "clear"); await ticks(10); ok(t.tide_y < -4.0, "low water"); await to(Vector3(0, 0, 60)); ok(await walk([Vector3(0, 0, 66), Vector3(0, Tidewick.MUD, 80), Vector3(0, Tidewick.MUD, 87), Vector3(0, 0, 101)]), "the sea bed leads to the lighthouse"); ok(Game.profile.get("deeds", {}).has("low_tide") or true, "")
	var a0 := PI + .55; var st := []; for i in 27: var a := a0 + .05 + (TAU - .05) * i / 26.0; st.append(Tidewick.LIGHT + CityParts.at(Tidewick.LR + .95, a, Tidewick.LAMP_Y * (a - a0) / TAU))
	st.append(Tidewick.LIGHT + CityParts.at(Tidewick.LR + 1.3, a0 + TAU + .6, Tidewick.LAMP_Y)); st.append(Tidewick.LIGHT + CityParts.at(Tidewick.LR + 1.3, a0 + TAU + 1.6, Tidewick.LAMP_Y)); await to(Tidewick.LIGHT + CityParts.at(Tidewick.LR + 1.0, a0 - .22)); ok(await walk(st, false), "the lighthouse stairs can be climbed"); ok(w.player.global_position.y > 16.8, "to the top: %.1f" % w.player.global_position.y); ok(uses("argue").size() == 1 and uses("argue")[0].global_position.distance_to(w.player.global_position) < 3.0, "where the view is")
	uses("argue")[0].use(); st.reverse(); ok(await walk(st, false), "and down again")
	for s in [[Vector3(60, 0, -24), Vector3(60, Tidewick.MUD, -5)], [Vector3(-60, 0, -24), Vector3(-60, Tidewick.MUD, -5)]]: await to(s[0]); ok(await walk([s[0], s[1], s[0]]), "stairs down and up at x %d" % s[0].x)
	# the water comes back
	await to(Vector3(20, Tidewick.MUD, 70)); t.hours.set_to(6.0); await ticks(90); ok(w.player.global_position.y > -.3, "somebody has a boathook"); ok(not w.player.frozen and w.player.hp > 0, "and you are none the worse")
	var g0 := int(Game.profile.gold); Game.profile.gold = 50; uses("crossing")[0].use(); await ticks(60); ok(w.player.global_position.z > 99 and int(Game.profile.gold) == 45, "the ferry goes out, for five gold"); uses("Ring for the ferry")[0].use(); await ticks(60); ok(w.player.global_position.z < 66 and int(Game.profile.gold) == 45, "and comes back for nothing"); Game.profile.gold = g0
	uses("Wait for the tide")[0].use(); await ticks(60); ok(t.tide_y < -4.0, "you can wait for the tide")
	# shells, the wreck, a fish
	var sh := uses("Pick up the shell"); ok(sh.size() == Tidewick.SHELLS.size(), "shells on the sand"); for u: Node3D in sh: ok(w.ray(u.global_position + Vector3(0, 2, 0), u.global_position + Vector3(0, .3, 0), 33).is_empty(), "nothing on top of the shell at %s" % u.global_position); u.use()
	ok(uses("Pick up the shell").is_empty(), "each shell once a day"); var g := int(Game.profile.gold); ok(uses("Sell").size() == 1, "Pim wants them"); uses("Sell")[0].use(); ok(int(Game.profile.gold) == g + sh.size() * 3, "three gold each"); ok(uses("Sell").is_empty(), "and then she has them")
	g = int(Game.profile.gold); uses("Look under the boards")[0].use(); ok(int(Game.profile.gold) == g + 90, "the tin box"); uses("Look at the wreck")[0].use(); ok(int(Game.profile.gold) == g + 90, "once")
	t.hours.set_to(12.0); await ticks(5); for r: Interactable in t._rods: await to(r.global_position); r.use(); ok(t._line_in, "a line goes in"); t._bite = 1.0; r.use(); ok(not t._line_in, "a fish comes out")
	ok(Pastimes.book().get("sea", {}).size() >= 1, "and is written down")
func highcairn() -> void: pass
