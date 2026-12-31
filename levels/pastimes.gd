class_name Pastimes
extends Node3D
## Things to do in Aldermere that are not the Tower: the wall race, the captain's ladder, fishing in the canal, dice at the inn. Results live in story.play.
var town: Town
static func book() -> Dictionary: return Game.profile.story.get_or_add("play", {}) if Game.has_profile() else {}
## Prizes are paid once each, so the city never becomes the best place to earn gold.
static func prize(key: String, gold: int, words: String) -> void:
	var b := book()
	if b.has(key): return
	b[key] = 1; Game.profile.gold = int(Game.profile.gold) + gold; Game.changed.emit(); Game.save(); Sfx.ui("coin"); Game.notice.emit("%s  +%d gold" % [words, gold], "gold")

func setup(t: Town) -> void:
	town = t; _race_setup(); _ladder_setup(); _fish_setup(); _board_setup()
	var s: Dictionary = t.doors.inn; t._use(t._in(s, Vector3(5.2, 0, 3.4)), "Play dice with Tam", func() -> void: t.ask.emit("dice"), 1.6)
func _process(dt: float) -> void:
	if town.player == null: return
	_race_tick(dt); _ladder_tick(); _fish_tick(dt)

## The notice board, on the way from the south bridge to the Tower.
const BOARD := Vector3(-6.6, 0, 35.2)
func _board_setup() -> void:
	var t := TownMesh.new(); var wd := TownMesh.WOOD; for x in [-1.35, 1.35]: t.box(Vector3(x, 1.2, 0), Vector3(.14, 2.4, .14), wd)
	t.box(Vector3(0, 1.55, 0), Vector3(2.7, 1.45, .08), wd.lightened(.22)); t.quad(Vector3(-1.65, 2.42, .42), Vector3(1.65, 2.42, .42), Vector3(1.65, 2.72, 0), Vector3(-1.65, 2.72, 0), Color("b5544a"), Vector3(0, 1, 1)); t.quad(Vector3(-1.65, 2.42, -.42), Vector3(1.65, 2.42, -.42), Vector3(1.65, 2.72, 0), Vector3(-1.65, 2.72, 0), Color("a8483f"), Vector3(0, 1, -1))
	for i in 11: var c := Vector3(-1.08 + (i % 4) * .70 + sin(i * 2.7) * .07, 2.0 - int(i / 4.0) * .44 + cos(i * 1.9) * .04, .05); t.box(c, Vector3(.42 + sin(i * 4.0) * .07, .34, .012), [Color("fbf3df"), Color("efe0ae"), Color("f4e8cf")][i % 3], Basis(Vector3.BACK, sin(i * 3.0) * .09)); t.ball(c + Vector3(0, .13, .015), Vector3(.018, .018, .014), Color("b8402f"))
	var m := MeshInstance3D.new(); m.mesh = t.done(); var at_ := town.crowd.spot(BOARD, 1.0) if town.crowd and town.crowd.ready_ else BOARD; m.position = at_; m.rotation.y = .18; add_child(m); town._solid(at_ + Vector3(0, 1.2, 0), Vector3(2.9, 2.4, .3), .18)
	town._use(at_ + Vector3(.2, 0, 1.1), "Read the notice board", func() -> void: town.ask.emit("board"), 1.9, self)

# ---------------------------------------------------------------- the wall race
const WALK_R := 151.4; const WALK_Y := 9.08; const POSTS := 16; const START := .16
const MEDALS := [[150.0, "gold", 80], [172.0, "silver", 50], [210.0, "bronze", 30]]
var _go: Interactable; var _hoop: MeshInstance3D; var _next := -1; var _time := 0.0; var _way := 1.0; var _off := 0.0; var _clock: Label3D
static func post_at(i: int, way: float) -> Vector3: return CityParts.at(WALK_R, START + way * TAU * i / POSTS, WALK_Y)
func _race_setup() -> void:
	_go = town._use(post_at(0, 1.0), "", _race_start, 2.2, self); _hoop = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.25; tm.outer_radius = 1.38; tm.rings = 28; tm.ring_segments = 6; tm.material = Fx.glow(Color(1, .78, .25), .9); _hoop.mesh = tm; _hoop.visible = false; _hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_hoop); _race_words()
	var t := TownMesh.new(); t.cone(Vector3.ZERO, .05, .04, 2.6, TownMesh.WOOD, 6); for i in 6: t.quad(Vector3(.05 + i * .16, 2.5 - (i % 2) * .02, 0), Vector3(.21 + i * .16, 2.5 - ((i + 1) % 2) * .02, 0), Vector3(.21 + i * .16, 1.95, 0), Vector3(.05 + i * .16, 1.95, 0), Color("f3ecdc") if i % 2 else Color("26304a"), Vector3.BACK); t.quad(Vector3(.05 + i * .16, 2.5, -.01), Vector3(.21 + i * .16, 2.5, -.01), Vector3(.21 + i * .16, 1.95, -.01), Vector3(.05 + i * .16, 1.95, -.01), Color("26304a") if i % 2 else Color("f3ecdc"), Vector3.FORWARD)
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = CityParts.at(WALK_R + 1.05, START, WALK_Y); m.rotation.y = START + PI / 2; add_child(m)
func _race_words() -> void: var best := float(book().get("race", 0.0)); _go.prompt = "Race once round the wall" + ("   (best %s)" % clock_words(best) if best > 0 else "")
static func clock_words(t: float) -> String: return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]
func _race_start() -> void:
	_next = 1; _time = 0; _way = 0.0; _off = 0; _go.enabled = false; Sfx.ui("bell"); town.objective.emit("Once round the wall, either way"); Game.notice.emit("Go! Bronze %s, silver %s, gold %s" % [clock_words(MEDALS[2][0]), clock_words(MEDALS[1][0]), clock_words(MEDALS[0][0])], "gold")
func _race_stop(words: String) -> void: _next = -1; _hoop.visible = false; _go.enabled = true; _race_words(); Game.notice.emit(words, ""); town.jobs_changed()
func _race_tick(dt: float) -> void:
	if _next < 0: return
	_time += dt; var p := town.player.global_position
	if _way == 0.0: # whichever way you set off is the right way
		for w in [1.0, -1.0]: if p.distance_to(post_at(1, w)) < p.distance_to(post_at(1, -w)) - 5.0: _way = w
	var goal := post_at(_next % POSTS, _way if _way != 0.0 else 1.0); _hoop.visible = _way != 0.0; _hoop.global_position = goal + Vector3(0, 1.35, 0); _hoop.rotation = Vector3(PI / 2, 0, 0); _hoop.basis = Basis(Vector3.UP, atan2(goal.x, goal.z) + PI / 2) * Basis(Vector3.RIGHT, PI / 2)
	if _way != 0.0 and Vector2(p.x - goal.x, p.z - goal.z).length() < 3.2 and absf(p.y - WALK_Y) < 3.5:
		if _next == POSTS: _race_done(); return
		_next += 1; Sfx.ui("ui_click", 0); if _next % 4 == 1: Game.notice.emit("%s   %d of %d" % [clock_words(_time), _next - 1, POSTS], "")
	_off = _off + dt if p.y < WALK_Y - 3.0 else 0.0; if _off > 2.0: _race_stop("You are off the wall. The race is over, and somebody up there is laughing.")
func _race_done() -> void:
	var best := float(book().get("race", 0.0)); var t := _time; if best <= 0 or t < best: book()["race"] = snappedf(t, .1)
	Sfx.ui("title"); Game.save(); var said := "Round the wall in %s." % clock_words(t) + ("  Your best yet." if best > 0 and t < best else ""); _race_stop(said)
	for m in MEDALS: if t <= m[0]: prize("race_" + m[1], m[2], "A %s ribbon from the wall guards." % m[1])

# ---------------------------------------------------------------- the captain's ladder
const RUNGS := [["weak", "a runt", 15], ["goblin", "a raider", 25], ["horn", "a hornblower", 30], ["warrior", "a shield goblin", 45], ["brute", "a brute", 65], ["duelist", "an old blade", 90]]
const TOUCHES := 3
var _bell: Interactable; var _foe: Enemy; var _hp := 0.0; var _struck := 0; var _rung := 0; var _hooked := false
func _ladder_setup() -> void: _bell = town._use(Vector3(-20.0, 0, 25.6), "", _ladder_start, 2.0, self); _ladder_words()
func _ladder_words() -> void: var n := mini(int(book().get("ladder", 0)), RUNGS.size()); _bell.prompt = "The captain's ladder: fight the frame of %s" % RUNGS[n][1] if n < RUNGS.size() else "The captain's ladder: fight the last frame again"
func _ladder_start() -> void:
	if town._spar and is_instance_valid(town._spar): town._toggle_spar()
	if not _hooked: _hooked = true; town.player.event.connect(func(k: String, t: String) -> void: if k == "bad" and t.begins_with("Struck"): _struck += 1)
	_rung = mini(int(book().get("ladder", 0)), RUNGS.size() - 1); _struck = 0; _foe = town.spawn(RUNGS[_rung][0], Vector3(-28.0, 0, 22), PI / 2, "spar"); _foe.immortal = true; _foe.display = "Frame of %s" % RUNGS[_rung][1]; _foe.call_deferred("alert", true); town._spar = _foe; _foe.hp = _foe.max_hp - .5; _hp = _foe.hp; _bell.enabled = false; Sfx.ui("bell")
	Game.notice.emit("Beat it before it touches you %s times." % ["", "one", "two", "three"][TOUCHES], "gold")
func _ladder_tick() -> void:
	if _foe == null: return
	if not is_instance_valid(_foe): _foe = null; _bell.enabled = true; return
	var beaten := _foe.hp > _hp + .2; _hp = _foe.hp # a frame that has been beaten mends itself at once
	if town.player.global_position.distance_to(Vector3(-26, 0, 22)) > 15.0: _ladder_end("You walk away. The frame bows, a little.")
	elif beaten:
		var n := int(book().get("ladder", 0)); if _rung >= n: book()["ladder"] = _rung + 1
		_ladder_end("The frame of %s goes down." % RUNGS[_rung][1]); prize("rung%d" % _rung, RUNGS[_rung][2], "Rung %d of %d." % [_rung + 1, RUNGS.size()])
	elif _struck >= TOUCHES: _ladder_end("Three touches. The captain does not say anything, which is worse.")
func _ladder_end(words: String) -> void: town.enemies.erase(_foe); town._spar = null; _foe.queue_free(); _foe = null; _bell.enabled = true; _ladder_words(); Game.save(); Game.notice.emit(words, "")

# ---------------------------------------------------------------- fishing
## name, weight in the draw, when, smallest and largest in centimetres, gold for the first one
const FISH := [["Gate Perch", 5, "day", 14, 32, 6], ["Bell Minnow", 5, "", 4, 9, 4], ["Quay Bream", 4, "evening", 20, 45, 10], ["Lantern Eel", 5, "night", 40, 96, 18], ["Rain Trout", 6, "rain", 25, 58, 18], ["Mist Pike", 5, "mist", 45, 110, 24], ["Snow Char", 6, "snow", 22, 50, 24], ["Dawn Roach", 5, "dawn", 12, 28, 10], ["Somebody's Boot", 2, "", 26, 31, 2], ["Grandfather Carp", 1, "", 88, 131, 60]]
var _line_in := false; var _bite := 0.0; var _wait := 0.0; var _bob: Node3D; var _rod: Interactable; var _spot := Vector3.ZERO; var _rods: Array = []
static func at_hour(part: String, weather: String) -> Array: return FISH.filter(func(f: Array) -> bool: return f[2] == "" or f[2] == part or f[2] == weather)
static func draw(part: String, weather: String, r: float) -> Array:
	var from := at_hour(part, weather); var sum := 0.0; for f in from: sum += f[1]
	var x := r * sum
	for f in from:
		x -= f[1]
		if x <= 0: return f
	return from[-1]
func _fish_setup() -> void:
	for a in [-.42, 1.15, 2.7, -2.2]: var i := town._use(CityParts.at(60.4, a), "Fish in the canal", func() -> void: pass, 1.7, self); i.used.connect(_fish_use.bind(i)); _rods.append(i); i.set_meta("a", a)
	for i in _rods: # a rod and a bucket mark the place
		var t := TownMesh.new(); t.box(Vector3(0, .95, -.25), Vector3(.035, 1.9, .035), TownMesh.WOOD.lightened(.2), Basis(Vector3.RIGHT, -.35)); t.cone(Vector3(.35, 0, .1), .15, .19, .34, Color("7f93a0"), 9); var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = CityParts.at(60.1, i.get_meta("a") + .018); m.rotation.y = i.get_meta("a"); add_child(m)
	_bob = Node3D.new(); var bm := MeshInstance3D.new(); var bt := TownMesh.new(); bt.ball(Vector3.ZERO, Vector3(.09, .09, .09), Color("d8432f")); bt.ball(Vector3(0, .09, 0), Vector3(.06, .07, .06), Color("f6f0e2")); bt.box(Vector3(0, .30, 0), Vector3(.03, .40, .03), Color("f6f0e2")); bt.box(Vector3(.09, .44, 0), Vector3(.18, .13, .02), Color("d8432f")); bm.mesh = bt.done(); _bob.add_child(bm); _bob.visible = false; add_child(_bob)
func _fish_use(i: Interactable) -> void:
	if not _line_in: _line_in = true; _rod = i; _spot = CityParts.at(52.2, float(i.get_meta("a")) - .065) + Vector3(0, -1.04, 0); _bob.visible = true; _bob.position = _spot; _wait = randf_range(3.0, 8.0); _bite = 0; i.prompt = "Wait for it..."; Sfx.at("slosh", _spot, -8, 1.5); return
	if _bite <= 0: _fish_end("Too soon. The canal keeps its fish."); return
	var f := draw(town.hours.part(), town.hours.weather, randf()); var cm := roundi(lerpf(f[3], f[4], pow(randf(), 1.6))); var log_: Dictionary = book().get_or_add("fish", {}); var old: Array = log_.get(f[0], [0, 0]); log_[f[0]] = [int(old[0]) + 1, maxi(int(old[1]), cm)]
	Sfx.at("slosh", _spot, 0, 1.2); town.fx(_spot + Vector3(0, .3, 0), "frost"); _fish_end("%s, %d cm.%s" % [f[0], cm, "  Your longest yet." if int(old[0]) > 0 and cm > int(old[1]) else ("" if int(old[0]) > 0 else "  New!")]); Game.save()
	if int(old[0]) == 0: prize("fish_" + f[0], f[5], "Odo Finnery shakes your hand.")
	if log_.size() >= FISH.size(): prize("fish_all", 150, "Every fish in the canal, and the boot.")
func _fish_end(words: String) -> void: _line_in = false; _bob.visible = false; _rod.prompt = "Fish in the canal"; Game.notice.emit(words, "")
func _fish_tick(dt: float) -> void:
	if not _line_in: return
	if town.player.global_position.distance_to(_rod.global_position) > 3.4: _fish_end("You leave the rod where you found it."); return
	var t := Time.get_ticks_msec() * .001
	if _bite > 0:
		_bite -= dt; _bob.position = _spot + Vector3(0, -.12 + sin(t * 26.0) * .06, 0); if _bite <= 0: _fish_end("Gone. It will tell the others.")
	else:
		_wait -= dt; _bob.position = _spot + Vector3(0, sin(t * 2.0) * .02, 0); if _wait <= 0: _bite = 1.1; _rod.prompt = "Now! Pull it in"; Sfx.at("slosh", _spot, 2, 1.0); town.fx(_spot, "frost")

# ---------------------------------------------------------------- dice: climb as high as you dare, a one and you fall
const TAM_STOPS := 17
static func tam(roll: Callable) -> int:
	var s := 0
	while s < TAM_STOPS:
		var d: int = roll.call(); if d == 1: return 0
		s += d
	return s
## What is won or lost on a stake: Tam keeps it when you are level, unless you both fell.
static func settle(you: int, him: int, stake: int) -> int: return stake if you > him else (0 if you == 0 and him == 0 else -stake)
