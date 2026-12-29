class_name Growth
extends RefCounted
## What Aldermere puts up because somebody is getting somewhere. Everything here follows from how many floors are done.
## The city is built anew after each climb, so nothing has to change while you look at it.

const STATUE := Vector3(5.4, 0, 28.0); const TURN := -.30
const PALE := Color("dcc496"); const POLE := Color("a77b4c"); const PLANK := Color("c79a62"); const CLOTH := Color("2f5fa8"); const TRIM := Color("e8c25a")
const PLAQUE := ["A block of stone. A note is tied round it with string: \"For whoever it is. Do not sit on this.\"",
	"It is a pair of boots. The plaque says: \"TO WHOEVER IT IS. Paid for by the floor.\"",
	"It has reached the knees. There is a good deal of sky left over it. Somebody has put flowers in the left boot."]

static func floors() -> int: return int(Game.profile.highest) if Game.has_profile() else 0
static func words(n: int) -> String: return PLAQUE[n] if n < PLAQUE.size() else "Every floor, it is a little more of somebody. It is beginning to look like you, and the mason says he has not noticed."

static func build(town: Town) -> void:
	var n := floors(); town.kit.begin("growth"); _statue(town, n); _drawer(town)
	if n >= 1: _banner(town, n)
	if n >= 2: _wine(town)

## A statue of you, one floor's worth at a time.
static func _statue(town: Town, n: int) -> void:
	var t := TownMesh.new(); var b := Basis(Vector3.UP, 0)
	if n == 0:
		t.box(Vector3(0, .12, 0), Vector3(1.9, .12, 1.5), POLE, b); t.box(Vector3(0, .86, 0), Vector3(1.25, 1.4, 1.1), PALE, Basis(Vector3.UP, .08)); t.box(Vector3(0, .95, .565), Vector3(1.3, .035, .03), Color("b08a4e"), Basis(Vector3.UP, .08)); t.box(Vector3(.12, .82, .60), Vector3(.34, .24, .015), Color("fbf3df"), Basis(Vector3.UP, .08) * Basis(Vector3.BACK, .1))
	else:
		t.box(Vector3(0, .15, 0), Vector3(2.1, .3, 2.1), PALE.darkened(.10)); t.box(Vector3(0, .70, 0), Vector3(1.6, .8, 1.6), PALE); t.box(Vector3(0, 1.14, 0), Vector3(1.8, .10, 1.8), PALE.lightened(.05)); t.box(Vector3(0, .72, .81), Vector3(.9, .42, .03), Color("b98a3a"))
		for s in [-1.0, 1.0]: # boots, then the leg up to the knee
			var x: float = .27 * s; var f := Vector3(x, 1.19, .06 if s < 0 else -.12)
			t.box(f + Vector3(0, .05, .10), Vector3(.30, .10, .78), PALE.darkened(.08)); t.box(f + Vector3(0, .19, .10), Vector3(.27, .20, .70), PALE); t.ball(f + Vector3(0, .17, .42), Vector3(.135, .14, .16), PALE, 9, 6)
			t.cone(f + Vector3(0, .24, -.08), .165, .19, .62, PALE, 10); t.cone(f + Vector3(0, .84, -.08), .225, .235, .11, PALE.lightened(.05), 10)
			for k in 3: t.box(f + Vector3(0, .32 + k * .07, .22 - k * .045), Vector3(.17, .025, .03), PALE.darkened(.22))
			if n >= 2: t.cone(f + Vector3(0, .95, -.06), .175, .20, .62, PALE, 10); t.ball(f + Vector3(0, 1.62, 0), Vector3(.20, .19, .20), PALE.lightened(.04), 9, 6); t.box(f + Vector3(0, 1.25, .13), Vector3(.10, .5, .05), PALE.lightened(.07))
			if n >= 3: t.cone(f + Vector3(0, 1.70, -.03), .19, .24, minf(.22 * (n - 2), .8), PALE, 10)
		if n == 2: for k in 3: t.box(Vector3(-.31 + k * .04, 2.18, .02), Vector3(.012, .26, .012), Color("5f8f4a"), Basis(Vector3.BACK, .2 * (k - 1))); t.ball(Vector3(-.31 + (k - 1) * .09, 2.32, .02), Vector3.ONE * .045, [Color("e86f8f"), Color("fff0bd"), Color("7fa8e8")][k], 6, 4)
		var h := 1.9 + .75 * mini(n, 4) # the scaffold is always a little higher than the work
		for x in [-1.25, 1.25]: for z in [-1.2, .2]: t.box(Vector3(x, h / 2, z), Vector3(.09, h, .09), POLE)
		for x in [-1.25, 1.25]: t.box(Vector3(x, h - .5, -.5), Vector3(.07, .07, 1.5), POLE)
		t.box(Vector3(0, h - .5, -1.2), Vector3(2.6, .07, .07), POLE); t.box(Vector3(0, h - .43, -1.02), Vector3(2.7, .05, .5), PLANK); t.box(Vector3(0, h * .42, -1.2), Vector3(2.75, .07, .06), POLE, Basis(Vector3.BACK, .5))
		for k in int(h / .32): t.box(Vector3(1.38, .25 + k * .32, -.5), Vector3(.05, .05, .42), POLE)
		for z in [-.72, -.28]: t.box(Vector3(1.38, h / 2 - .1, z), Vector3(.06, h, .06), POLE)
		t.cone(Vector3(-.9, h - .40, -1.02), .13, .15, .22, Color("8a8f98"), 9)      # a bucket
	var m := t.done(); town._furn(m, STATUE, TURN, Vector3(2.7, 2.2, 2.6) if n else Vector3(1.9, 1.6, 1.5)); var fw := Vector3(sin(TURN), 0, cos(TURN))
	town._use(STATUE + fw * 1.9, "Look at the stone" if n == 0 else "Look at the statue", func() -> void: town.line.emit("", words(n)), 1.9)
	if n: var l := town.kit.sign_text("TO WHOEVER IT IS", STATUE + fw * .84 + Vector3(0, .74, 0), rad_to_deg(TURN), 26, Color(.20, .12, .04), 260); l.visibility_range_end = 25

## Over the avenue, from roof to roof, in the city's blue. They have left room for more figures.
static func _banner(town: Town, n: int) -> void:
	var t := TownMesh.new(); var y := 6.0; var z := 69.2; var w := 6.6
	for s in [-1.0, 1.0]: t.box(Vector3(s * 7.6, 3.6, z), Vector3(.16, 7.2, .16), POLE); t.ball(Vector3(s * 7.6, 7.3, z), Vector3.ONE * .16, TRIM, 8, 5); town._post(Vector3(s * 7.6, 0, z), .1, 7.2)
	var seg := 14; var sag := func(u: float) -> float: return y - .5 * (1.0 - u * u)
	for i in seg:
		var u0 := -1.0 + 2.0 * i / seg; var u1 := -1.0 + 2.0 * (i + 1) / seg
		for q in [[0.0, 1.15, CLOTH, 0.0], [.0, .10, TRIM, .012], [1.05, .10, TRIM, .012]]:
			for side in [1.0, -1.0]: var a := Vector3(u0 * w, sag.call(u0) - q[0], z + q[3] * side); var b := Vector3(u1 * w, sag.call(u1) - q[0], z + q[3] * side); t.quad(a, b, b - Vector3(0, q[1], 0), a - Vector3(0, q[1], 0), q[2], Vector3(0, 0, side))
	for s in [-1.0, 1.0]: t.box(Vector3(s * 7.1, y + .18, z), Vector3(1.1, .03, .03), POLE, Basis(Vector3.BACK, .35 * s))
	town._mesh(t.done())
	for side in [1.0, -1.0]: var l := town.kit.sign_text("%d DOWN    %d TO GO" % [n, 100 - n], Vector3(0, y - 1.03, z + .05 * side), 0 if side > 0 else 180, 230, Color(1, .95, .80), 4000); l.font = preload("res://assets/fonts/sys.ttf"); l.shaded = false

## What ran out of the Cellars, sold by the cup.
static func _wine(town: Town) -> void:
	var at := Vector3(-7.4, 0, 108.4); var t := TownMesh.new()
	for k in [[-.55, .42, 0], [.55, .42, 0], [0, 1.16, 0]]: # three casks on their sides
		var r := .40; var c := Vector3(k[0] * .82, k[1], 0)
		for j in 12: var a := TAU * j / 12.0; t.box(c + Vector3(cos(a) * r, sin(a) * r, 0), Vector3(.06, .22, 1.05), PLANK.darkened(.12 + .05 * (j % 3)), Basis(Vector3.BACK, a))
		for z in [-.36, .36]: for j in 12: var a := TAU * j / 12.0; t.box(c + Vector3(cos(a) * (r + .035), sin(a) * (r + .035), z), Vector3(.025, .24, .07), Color("4c4f57"), Basis(Vector3.BACK, a))
		for z in [-.46, .46]: t.cone(c + Vector3(0, -r + .02, z), .30, .30, .02, PLANK, 8); t.box(c + Vector3(0, 0, z), Vector3(.62, .62, .03), PLANK, Basis(Vector3.BACK, .4))
	t.box(Vector3(1.55, .42, 0), Vector3(.8, .84, 1.0), POLE); t.box(Vector3(1.55, .87, 0), Vector3(.92, .06, 1.12), PLANK)
	for j in 5: t.cone(Vector3(1.32 + .22 * (j % 3), .90, -.3 + .28 * int(j / 2.0)), .05, .06, .13, Color("d8d2c4"), 8)
	town._furn(t.done(), at, PI / 2, Vector3(3.4, 1.4, 1.2), Vector3(.4, 0, 0)); town._sign("Tower Wine", at + Vector3(.75, 1.75, -.5), 90, 54); town._use(at + Vector3(1.4, 0, -1.2), "Taste the Tower wine", func() -> void: Sfx.at("slosh", at, -4); town.line.emit("Perpetua Dunn, wine merchant", "First cup is free. What do you taste? Everybody says stairs."), 1.6)

## Sabine Wort's table, and the drawer of letters that nobody came for.
const DRAWER := Vector3(12.0, 0, 25.4)
static func _drawer(town: Town) -> void:
	var t := TownMesh.new(); t.box(Vector3(0, .76, 0), Vector3(1.15, .06, .62), PLANK); t.box(Vector3(0, .64, 0), Vector3(1.0, .18, .52), POLE); t.box(Vector3(.12, .64, .30), Vector3(.52, .13, .10), PLANK.lightened(.08)); t.ball(Vector3(.12, .64, .36), Vector3.ONE * .025, TRIM, 6, 4)
	for x in [-.48, .48]: for z in [-.23, .23]: t.box(Vector3(x, .30, z), Vector3(.07, .60, .07), POLE)
	for i in 4: t.box(Vector3(-.32 + i * .02, .80 + i * .012, .02), Vector3(.24, .010, .30), Color("fbf3df").darkened(.03 * i), Basis(Vector3.UP, i * .23)); t.box(Vector3(.02 + i * .07, .725, .30), Vector3(.05, .07, .02), Color("f1e6cc").darkened(.05 * (i % 2)), Basis(Vector3.RIGHT, .3))
	t.cone(Vector3(.40, .79, -.12), .05, .04, .09, Color("2c3350"), 8); t.box(Vector3(.42, .95, -.12), Vector3(.012, .24, .03), Color("f4f0e6"), Basis(Vector3.BACK, -.35))
	var yaw := .35; var fw := Vector3(sin(yaw), 0, cos(yaw)); town._furn(t.done(), DRAWER, yaw, Vector3(1.2, .85, .7)); var k := [randi() % Pages.DRAWER.size()]
	town._use(DRAWER + fw * .9, "Look in the drawer", func() -> void: var l: Array = Pages.DRAWER[k[0] % Pages.DRAWER.size()]; k[0] += 1; town.line.emit(l[0], l[1]), 1.7)
