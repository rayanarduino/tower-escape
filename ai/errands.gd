class_name ErrandsLive
extends Node3D
## The small jobs of core/jobs.gd, out in the street: the marks over people who want a word, the things to look at, and where the pointer points.
var town: Town
var _t := 0.0; var _marks := {}; var _thing: Node3D; var _thing_for := ""; var _cloth := ""

static var _gem: ArrayMesh
static func gem() -> ArrayMesh:
	if _gem == null:
		var t := TownMesh.new(); var g := Color("ffcf4a"); for i in 4: var a := TAU * i / 4; var b := TAU * (i + 1) / 4; var p := Vector3(cos(a), 0, sin(a)) * .085; var q := Vector3(cos(b), 0, sin(b)) * .085; t.tri(p, q, Vector3(0, .15, 0), g, (p + q) + Vector3(0, .1, 0)); t.tri(p, q, Vector3(0, -.15, 0), g.darkened(.2), (p + q) - Vector3(0, .1, 0))
		_gem = t.st.commit(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _gem.surface_set_material(0, m)
	return _gem
func setup(t: Town) -> void: town = t; refresh()
func person(who: String) -> Person:
	for p in town.crowd.folk: if p.who == who: return p
	return null
## Call after any change to the jobs.
func refresh() -> void:
	_t = 0; var want := ""
	for id in Jobs.current(): if Jobs.step(id).has("find") and not Jobs.LIST[id].has("town"): want = id; if id == Jobs.tracked(): break
	if want != _thing_for:
		_thing_for = want; if _thing: _thing.queue_free(); _thing = null
		if want != "": _place(want)
	var h := Jobs.state("hearing"); if h.begins_with("=") and _door_as != h: _door_as = h; _door(h)
	var c := Jobs.state("cloth"); if c.begins_with("=") and _cloth != c: _cloth = c; _hang({"=blue": Color("3f74c8"), "=gold": Color("e6b23c"), "=red": Color("c8433a")}[c])
func _place(id: String) -> void:
	var f: Array = Jobs.step(id).find; var at: Vector3 = town.crowd.spot(f[0], .5); _thing = Node3D.new(); add_child(_thing); _thing.position = at; _thing.rotation_degrees.y = f[2] if f.size() > 2 else 0.0; var m := MeshInstance3D.new(); m.mesh = thing(f[1]); _thing.add_child(m)
	var g := MeshInstance3D.new(); g.mesh = gem(); g.position.y = 1.5; g.name = "Gem"; _thing.add_child(g); var u := Interactable.new(); u.prompt = "Look closer"; u.reach = 2.4; _thing.add_child(u); u.used.connect(func() -> void: town.ask.emit("job_" + id))
static func thing(k: String) -> ArrayMesh:
	var t := TownMesh.new(); var w := TownMesh.WOOD
	match k:
		"sacks":
			for q in [[0, .26, 0, .34], [.5, .22, .2, .28], [.1, .55, .1, .24]]: t.blob(Vector3(q[0], q[1], q[2]), q[3], Color("a88a5c"), 8)
			for i in 5: t.box(Vector3(-.3 + i * .14, .08, .46), Vector3(.05, .02, .5), Color("6b4630"), Basis(Vector3.UP, sin(i * 2.0) * .5))
		"lamp":
			t.box(Vector3(.3, 1.1, 0), Vector3(.05, 2.3, .05), w, Basis(Vector3.BACK, .16)); t.cone(Vector3(.12, 2.18, 0), .06, .10, .34, Color("b9d0dc"), 7); t.blob(Vector3(.10, 2.12, .03), .10, Color("9cc0d2"), 6); t.box(Vector3(.5, .12, 0), Vector3(.5, .24, .4), w.lightened(.1))
		"book":
			t.box(Vector3(0, .45, 0), Vector3(.7, .9, .5), w); t.box(Vector3(0, .93, 0), Vector3(.8, .06, .6), w.darkened(.1)); for s in [-1.0, 1.0]: t.box(Vector3(s * .15, .99, 0), Vector3(.29, .05, .40), Color("f3ead0"), Basis(Vector3.BACK, s * .12)); t.box(Vector3(0, .965, 0), Vector3(.64, .02, .44), Color("7a2f2a"))
		"nest": # a small boat pulled up on the quay, and its new owner
			var hull := Color("5f86a8"); var rim := w.lightened(.15); var pts := [[-1.55, .10], [-1.1, .42], [-.4, .60], [.4, .60], [1.0, .46], [1.75, .04]]
			for i in 5:
				var a: Array = pts[i]; var b: Array = pts[i + 1]; t.quad(Vector3(a[0], .16, -a[1] * .8), Vector3(b[0], .16, -b[1] * .8), Vector3(b[0], .16, b[1] * .8), Vector3(a[0], .16, a[1] * .8), w, Vector3.UP)
				for z in [-1.0, 1.0]:
					var lo := Vector3(a[0] * .9, .03, a[1] * .55 * z); var lo2 := Vector3(b[0] * .9, .03, b[1] * .55 * z); var hi := Vector3(a[0], .56, a[1] * z); var hi2 := Vector3(b[0], .56 + (.12 if i == 4 else 0.0), b[1] * z)
					t.quad(lo, lo2, hi2, hi, hull if i % 2 else hull.lightened(.05), Vector3(0, 0, z)); t.quad(hi, hi2, lo2, lo, w.lightened(.1), Vector3(0, 0, -z)); var mid := (hi + hi2) / 2; t.box(mid, Vector3(hi.distance_to(hi2) + .04, .06, .08), rim, Basis(Vector3.UP, -atan2(hi2.z - hi.z, hi2.x - hi.x)))
			t.box(Vector3(.95, .42, 0), Vector3(.26, .05, .84), rim); t.box(Vector3(-1.0, .42, 0), Vector3(.24, .05, .80), rim); t.box(Vector3(.4, .64, .1), Vector3(2.3, .05, .06), w.lightened(.25), Basis(Vector3.UP, .22)); t.box(Vector3(1.55, .64, -.16), Vector3(.45, .04, .18), w.lightened(.25), Basis(Vector3.UP, .22))
			for i in 16: var a := TAU * i / 16; t.box(Vector3(cos(a) * .34, .30 + sin(i * 2.3) * .03, sin(a) * .34), Vector3(.30, .12, .11), Color("c9a75e").darkened(.12 * (i % 3)), Basis(Vector3.UP, -a + PI / 2 + sin(i) * .3))
			t.ball(Vector3(0, .50, 0), Vector3(.27, .17, .19), Color("9a744e")); t.ball(Vector3(-.27, .56, 0), Vector3(.10, .06, .07), Color("7d5c3c")); t.ball(Vector3(.21, .66, 0), Vector3(.06, .13, .06), Color("8a6a4a")); t.ball(Vector3(.24, .79, 0), Vector3(.095, .085, .08), Color("4c8a5c")); t.box(Vector3(.36, .775, 0), Vector3(.13, .03, .07), Color("eeb23a")); for z in [-1.0, 1.0]: t.ball(Vector3(.29, .815, .062 * z), Vector3(.016, .018, .012), Color("141414")); t.ball(Vector3(0, .52, .17 * z), Vector3(.19, .10, .04), Color("7d5c3c"))
		"posy":
			for i in 7: var a := i * 2.4; var p := Vector3(cos(a) * .10, .34 + (i % 3) * .03, sin(a) * .10); t.box(p * Vector3(.5, .5, .5), Vector3(.018, .34, .018), Color("4f8a48"), Basis(Vector3.BACK, -cos(a) * .3) * Basis(Vector3.RIGHT, sin(a) * .3)); t.blob(p, .065, Color("f5c52e"), 6)
			t.box(Vector3(0, .15, 0), Vector3(.09, .05, .09), Color("2f5fc0")); t.box(Vector3(0, .02, 0), Vector3(.5, .04, .3), STONE)
		"sling":
			t.quad(Vector3(-.35, .03, -.2), Vector3(.3, .03, -.25), Vector3(.35, .03, .25), Vector3(-.3, .03, .2), Color("f1ead8"), Vector3.UP); t.box(Vector3(0, .06, 0), Vector3(.44, .05, .30), Color("e8dfca"), Basis(Vector3.UP, .2)); t.box(Vector3(.62, .05, .05), Vector3(.07, .03, .85), w.lightened(.25), Basis(Vector3.UP, .5)); t.box(Vector3(.50, .06, -.17), Vector3(.26, .04, .06), w.lightened(.1), Basis(Vector3.UP, .5)); t.box(Vector3(0, .095, .02), Vector3(.24, .01, .16), Color("fbf6e6"), Basis(Vector3.UP, -.2))
		"chair": # square to the Tower, with a cushion that used to be a shirt
			for x in [-.21, .21]: t.box(Vector3(x, .23, .20), Vector3(.05, .46, .05), w); t.box(Vector3(x, .50, -.21), Vector3(.05, 1.0, .05), w)
			t.box(Vector3(0, .47, 0), Vector3(.50, .05, .48), w.lightened(.12)); for i in 3: t.box(Vector3(0, .66 + i * .14, -.21), Vector3(.40, .06, .03), w.lightened(.12)); t.box(Vector3(0, .17, .20), Vector3(.40, .035, .035), w)
			t.ball(Vector3(0, .525, .01), Vector3(.22, .05, .20), Color("dfe6ee"), 10, 6); for i in 3: t.ball(Vector3(-.08 + i * .08, .574, .01), Vector3(.014, .008, .014), Color("6d7f96"), 6, 4)
		"steps": # four rungs, a little carpet, and one careful owner
			for i in 4:
				var y := .13 * (i + 1); var z := .36 - i * .24; t.box(Vector3(0, y, z), Vector3(.62, .05, .24), w.lightened(.22)); t.box(Vector3(0, y + .03, z), Vector3(.40, .02, .25), Color("a8433c")); for x in [-.18, .18]: t.box(Vector3(x, y + .032, z), Vector3(.03, .02, .25), Color("e3bf62"))
				for x in [-.27, .27]: t.box(Vector3(x, y / 2, z), Vector3(.05, y, .06), w)
			for x in [-.32, .32]: t.box(Vector3(x, .28, 0), Vector3(.04, .10, 1.10), w, Basis(Vector3.RIGHT, .50))
		"moss":
			for i in 14: var a := i * 2.4; var r := sqrt(i / 14.0) * .75; t.blob(Vector3(cos(a) * r, .02, sin(a) * r * .6), .10 + (i % 4) * .035, Color("4f7f3a").lightened(.05 * (i % 5)), 6)
			t.box(Vector3(.1, .05, -.42), Vector3(1.5, .16, .3), STONE.darkened(.15)); for i in 5: t.box(Vector3(-.4 + i * .22, .16, -.1 + (i % 2) * .2), Vector3(.012, .16, .012), Color("8fb85a")); t.blob(Vector3(-.4 + i * .22, .25, -.1 + (i % 2) * .2), .022, Color("d8e08a"), 5)
	return t.done()
const STONE := Color("b9b2a4")
## Who stands at the Tower door, now that you have said who should.
var _door_as := ""
func _door(how: String) -> void:
	var t := TownMesh.new(); var w := TownMesh.WOOD; var at := Vector3(4.6, 0, 24.2); var who := []
	match how:
		"=guard":
			for x in [-9.2, 0.0]: t.cone(Vector3(x, 0, 0), .16, .10, .95, Color("565b66"), 8); t.cone(Vector3(x, .95, 0), .16, .30, .22, Color("6a6f7c"), 9); t.blob(Vector3(x, 1.22, 0), .17, Color("ffb04a"), 7)
			t.box(Vector3(1.3, .9, 0), Vector3(.10, 1.8, .10), w); t.box(Vector3(1.3, 1.45, .06), Vector3(.95, .60, .05), w.lightened(.25)); for i in 3: t.box(Vector3(1.3, 1.60 - i * .15, .09), Vector3(.66 - i * .12, .045, .01), Color("4a3524"))
			who = [["guard", "Guard Perrin, of the door", false, Vector3(3.2, 0, 23.6), 0.0, "watch", ""], ["guard", "Guard Isolde, of the door", true, Vector3(-3.2, 0, 23.6), 0.0, "watch", ""]]
		"=lamp":
			t.box(Vector3(0, .45, 0), Vector3(1.9, .08, .5), w.lightened(.1)); for x in [-.8, .8]: t.box(Vector3(x, .22, 0), Vector3(.10, .44, .44), w)
			t.cone(Vector3(-1.35, 0, 0), .06, .04, 2.3, Color("4a4f5c"), 7); t.box(Vector3(-1.35, 2.42, 0), Vector3(.30, .06, .30), Color("4a4f5c")); t.blob(Vector3(-1.35, 2.24, 0), .15, Color("ffe08a"), 7); t.box(Vector3(1.4, .95, 0), Vector3(.09, 1.9, .09), w)
			for i in 3: t.cone(Vector3(1.4 + (.16 if i % 2 else -.16), 1.62 - i * .28, .08), .17, .16, .03, [Color("5a4632"), Color("7b3f36"), Color("44566a")][i], 10); t.cone(Vector3(1.4 + (.16 if i % 2 else -.16), 1.65 - i * .28, .08), .10, .08, .13, [Color("5a4632"), Color("7b3f36"), Color("44566a")][i], 9)
			var l := OmniLight3D.new(); l.light_color = Color(1, .80, .48); l.omni_range = 8.0; l.light_energy = 1.3; l.position = at + Vector3(-1.35, 2.2, .2); l.distance_fade_enabled = true; l.distance_fade_begin = 45; l.distance_fade_length = 12; add_child(l)
			who = [["priest", "Sister Linnet, with the lamp", true, at + Vector3(-.4, 0, .75), .2, "watch", "fold"]]
		"=table":
			t.box(Vector3(0, .82, 0), Vector3(1.9, .08, .8), w.lightened(.12)); for x in [-.85, .85]: for z in [-.32, .32]: t.box(Vector3(x, .40, z), Vector3(.09, .80, .09), w)
			for i in 3: t.box(Vector3(-.55 + i * .16, .875 + i * .012, .02 * i), Vector3(.30, .015, .22), Color("fbf3df"), Basis(Vector3.UP, i * .3)); t.cone(Vector3(.35, .86, 0), .09, .09, .12, Color("f4f0e6"), 10); t.box(Vector3(.70, .88, .1), Vector3(.07, .03, .42), Color("6b4630"), Basis(Vector3.UP, .4))
			for i in 4: t.box(Vector3(2.0 + i * .34, .11 * (i + 1), 0), Vector3(.34, .22 * (i + 1), .9), w.lightened(.05 * i))
			var hired := Jobs.state("forged") == "=hire"; who = [["folk", "Hanna, who tests" if hired else "Clerk Rowan, who tests", true, at + Vector3(0, 0, -.75), 0.0, "serve", "serve"]]
		_: return
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = at; add_child(m); if how != "=guard": town._solid(at + Vector3(0, .5, 0), Vector3(2.0, 1.0, .7), 0.0)
	for q in who: var p := town.crowd._add(q[0], q[1], q[2], q[3], q[4]); p.home = q[3]; town.crowd._post(p, q[5], q[6])
## The cloth for people who come back, on a pole outside the Guild.
func _hang(c: Color) -> void:
	var s: Dictionary = town.doors.guild; var t := TownMesh.new(); t.cone(Vector3.ZERO, .07, .05, 5.2, TownMesh.WOOD, 7); t.box(Vector3(0, 5.0, .55), Vector3(.05, .05, 1.2), TownMesh.WOOD); t.blob(Vector3(0, 5.26, 0), .10, Color("dcb75c"), 7)
	for i in 6: var y := 4.96 - i * .42; var z := sin(i * .9) * .05; var z2 := sin((i + 1) * .9) * .05; for x in [.012, -.012]: t.quad(Vector3(x + z, y, .12), Vector3(x + z, y, 1.05), Vector3(x + z2, y - .42, 1.05), Vector3(x + z2, y - .42, .12), c if i % 6 != 4 else c.lightened(.35), Vector3(signf(x), 0, 0))
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = town.crowd.spot(s.out + s.b * Vector3(2.6, 0, -.2), .3); m.rotation.y = s.yaw; add_child(m)

## Where the followed job wants you to go, or nothing. People who are asleep are wherever their door is.
func goal() -> Variant:
	var id := Jobs.tracked(); if id == "": return null
	var s := Jobs.step(id); if s.has("find") and Jobs.LIST[id].has("town"): return town.road_to(Jobs.LIST[id].town)
	if s.has("find"): return _thing.global_position + Vector3(0, 1.2, 0) if _thing and _thing_for == id else null
	var p: Person = person(s.at); return p.global_position + Vector3(0, 1.6, 0) if p else (town.road_to(Jobs.LIST[id].town) if Jobs.LIST[id].has("town") else null)
func words() -> String:
	var id := Jobs.tracked(); if id == "": return ""
	var s := Jobs.step(id); var p: Person = person(s.at) if s.has("at") else null; return s.goal + ("  (asleep until morning)" if p and p.mode == Person.M.INSIDE and town.hours.part() == "night" else "")
func _process(dt: float) -> void:
	_t -= dt; var spin := Time.get_ticks_msec() * .0015
	if _thing: _thing.get_node("Gem").rotation.y = spin
	for who in _marks: _marks[who].rotation.y = spin
	if _t > 0 or not town.crowd.ready_: return
	_t = 1.0; if Jobs.tracked() != _thing_for and Jobs.tracked() != "" and Jobs.step(Jobs.tracked()).has("find") and not Jobs.LIST[Jobs.tracked()].has("town"): refresh()
	for p in town.crowd.folk:
		var on: bool = p.mode != Person.M.INSIDE and Jobs.with(p.who) != ""
		if on and not _marks.has(p.who): var g := MeshInstance3D.new(); g.mesh = gem(); g.position.y = 2.15 if not p.child else 1.55; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 45; p.add_child(g); _marks[p.who] = g
		elif not on and _marks.has(p.who): _marks[p.who].queue_free(); _marks.erase(p.who)
