class_name FillMesh
extends RefCounted
## The small things a city collects: each is one mesh, placed many times.
const W := Color("8a5a38"); const D := Color("5a3a28"); const ST := Color("cfc8ba"); const FL := [Color("e2607a"), Color("f2c14e"), Color("f7f3ea"), Color("8f7ae0"), Color("ef8a4a")]
const GREEN := Color("6fae52")

static func make(k: String, v := 0) -> ArrayMesh:
	var t := TownMesh.new(); var r := RandomNumberGenerator.new(); r.seed = hash(k) + v * 7
	match k:
		"crates":
			for q in [[-.45, .4, 0, .8], [.48, .36, .1, .72], [-.1, 1.12, .05, .64]]: _crate(t, Vector3(q[0], q[1], q[2]), q[3], r.randf() * .5)
		"barrels":
			for q in [[-.42, 0], [.42, .12], [0, -.62]]: _barrel(t, Vector3(q[0], 0, q[1]), .34, .92)
		"sacks":
			for q in [[-.4, .24, 0], [.35, .24, .1], [0, .24, -.4], [-.05, .60, -.1]]: t.blob(Vector3(q[0], q[1], q[2]), .34, Color("d8c49a").darkened(r.randf() * .12), 7)
		"wood":
			t = _lay(t, r)
		"planter":
			t.box(Vector3(0, .24, 0), Vector3(1.8, .48, .62), W.lightened(.06)); t.box(Vector3(0, .47, 0), Vector3(1.7, .04, .52), D)
			for i in 11: var p := Vector3(-.78 + i * .156, .60 + (i % 3) * .05, sin(i * 2.3) * .16); t.blob(p - Vector3(0, .06, 0), .13, GREEN.darkened(r.randf() * .15), 5); t.blob(p + Vector3(0, .08, 0), .08, FL[(i + v) % 5], 5)
		"urn":
			t.cone(Vector3.ZERO, .30, .22, .14, ST, 10); t.cone(Vector3(0, .14, 0), .14, .40, .42, ST, 10, false); t.cone(Vector3(0, .56, 0), .44, .44, .08, ST.lightened(.05), 10)
			for i in 9: var a := i * 2.4; t.blob(Vector3(cos(a) * .22, .74 + (i % 3) * .08, sin(a) * .22), .15, GREEN, 5); t.blob(Vector3(cos(a) * .26, .84 + (i % 3) * .08, sin(a) * .26), .08, FL[(i + v) % 5], 5)
		"sprig": # a pot, a pail or a basket by the wall
			if v == 0: t.cone(Vector3.ZERO, .16, .24, .34, Color("c46a44"), 8, false); for i in 4: t.blob(Vector3(cos(i * 1.6) * .1, .42 + (i % 2) * .08, sin(i * 1.6) * .1), .14, GREEN.darkened(i * .04), 4)
			elif v == 1: t.cone(Vector3.ZERO, .17, .22, .36, W, 8, false); t.cone(Vector3(0, .30, 0), .20, .20, .01, Color("58aee6"), 8)
			else: t.cone(Vector3.ZERO, .22, .30, .28, Color("d0a860"), 9, false); for i in 5: t.blob(Vector3(cos(i * 1.26) * .13, .30, sin(i * 1.26) * .13), .10, [Color("d9493f"), Color("f0a83c")][i % 2], 4)
		"garden": # a kitchen plot behind a low fence
			t.box(Vector3(0, .06, 0), Vector3(3.8, .12, 2.6), Color("7a5236"))
			for row in 4:
				for i in 8: var p := Vector3(-1.6 + i * .45, .2, -.95 + row * .62); if (row + v) % 3 == 0: t.blob(p, .19, Color("7bb04f"), 6)
				if (row + v) % 3 == 1: for i in 7: t.cone(Vector3(-1.5 + i * .5, .12, -.95 + row * .62), .13, .02, .42, Color("5f9c46"), 5)
				if (row + v) % 3 == 2: for i in 8: t.blob(Vector3(-1.6 + i * .45, .22, -.95 + row * .62), .13, [Color("e07a3c"), Color("d9493f")][v % 2], 6)
			for s in [-1.0, 1.0]:
				for i in 6: t.box(Vector3(-2.0 + i * .8, .35, s * 1.4), Vector3(.08, .7, .08), W)
				t.box(Vector3(0, .5, s * 1.4), Vector3(4.1, .07, .05), W.lightened(.08))
				if s < 0: t.box(Vector3(-2.0, .5, 0), Vector3(.05, .07, 2.8), W.lightened(.08)); t.box(Vector3(2.0, .5, 0), Vector3(.05, .07, 2.8), W.lightened(.08))
		"line": # washing
			for s in [-1.0, 1.0]: t.box(Vector3(s * 2.1, 1.1, 0), Vector3(.1, 2.2, .1), W); t.box(Vector3(s * 2.1, 2.05, 0), Vector3(.08, .08, .7), W)
			for z in [-.28, .28]:
				t.box(Vector3(0, 2.08, z), Vector3(4.2, .02, .02), Color("d8c49a")); var x := -1.85
				while x < 1.7: var w := r.randf_range(.35, .75); var h := r.randf_range(.5, 1.0); t.box(Vector3(x + w / 2, 2.05 - h / 2, z), Vector3(w, h, .03), [Color("fbf6ea"), Color("4d86c6"), Color("e9b13f"), Color("d9574a"), Color("cfe0ea")][r.randi() % 5]); x += w + .12
		"dye": # vats and long cloth
			for i in 3: var c: Color = [Color("4d6cc6"), Color("d9574a"), Color("e9b13f"), Color("8f5ac0"), Color("3f9a94")][(i + v) % 5]; t.cone(Vector3(-1.3 + i * 1.3, 0, .5), .42, .50, .72, W, 10, false); t.cone(Vector3(-1.3 + i * 1.3, .60, .5), .45, .45, .02, c, 10); t.box(Vector3(-1.3 + i * 1.3, 1.55, -.7), Vector3(1.0, 1.7, .03), c)
			for s in [-1.0, 1.0]: t.box(Vector3(s * 2.0, 1.25, -.7), Vector3(.12, 2.5, .12), W)
			t.box(Vector3(0, 2.42, -.7), Vector3(4.2, .09, .09), W)
		"shed": # a lean-to against the wall, open at the front (+Z)
			for s in [-1.7, 1.7]: t.box(Vector3(s, 1.1, 1.0), Vector3(.14, 2.2, .14), W); t.box(Vector3(s, 1.0, 0), Vector3(.10, .12, 2.0), W)
			t.quad(Vector3(-2.0, 2.15, 1.35), Vector3(2.0, 2.15, 1.35), Vector3(2.0, 3.0, -1.1), Vector3(-2.0, 3.0, -1.1), [Color("c26a4e"), Color("5f7f86"), Color("b98a4e")][v % 3], Vector3.UP); t.quad(Vector3(-2.0, 2.10, 1.35), Vector3(2.0, 2.10, 1.35), Vector3(2.0, 2.95, -1.1), Vector3(-2.0, 2.95, -1.1), D, Vector3.DOWN)
			t.box(Vector3(0, .82, -.5), Vector3(3.2, .1, .8), W.lightened(.1)); for s in [-1.45, 1.45]: t.box(Vector3(s, .4, -.5), Vector3(.1, .8, .7), W)
			for i in 5:
				if (i + v) % 2: _crate(t, Vector3(-1.2 + i * .6, 1.08, -.5), .40, .2 * i)
				else: t.cone(Vector3(-1.2 + i * .6, .87, -.5), .12, .16, .34, [Color("c46a44"), Color("5f7f86")][i % 2], 8)
			_barrel(t, Vector3(-1.2, 0, .5), .30, .8); _crate(t, Vector3(1.1, .32, .45), .62, .3)
		"tent":
			var c: Color = [Color("4d6cae"), Color("d8cba8"), Color("b5544a")][v % 3]
			for s in [-1.0, 1.0]: t.quad(Vector3(s * 1.5, 0, 1.6), Vector3(s * 1.5, 0, -1.6), Vector3(0, 2.3, -1.6), Vector3(0, 2.3, 1.6), c.darkened(.06 if s > 0 else 0.0), Vector3(s, 1, 0)); t.quad(Vector3(s * 1.46, 0, 1.58), Vector3(s * 1.46, 0, -1.58), Vector3(0, 2.26, -1.58), Vector3(0, 2.26, 1.58), c.darkened(.35), Vector3(-s, -1, 0)); t.tri(Vector3(s * 1.5, 0, 1.6), Vector3(s * .45, 0, 1.75), Vector3(0, 2.3, 1.6), c.lightened(.06), Vector3.BACK)
			t.tri(Vector3(-1.5, 0, -1.6), Vector3(1.5, 0, -1.6), Vector3(0, 2.3, -1.6), c.darkened(.12), Vector3.FORWARD); t.box(Vector3(0, 1.25, 1.62), Vector3(.08, 2.6, .08), W); t.box(Vector3(.3, 2.6, 1.62), Vector3(.6, .3, .02), Color("dcb75c"))
		"butt": # archery target
			t = _face(v)
		"wagon":
			t.box(Vector3(0, .78, 0), Vector3(1.4, .12, 2.6), W); for s in [-1.0, 1.0]: t.box(Vector3(s * .68, 1.05, 0), Vector3(.07, .46, 2.6), W.lightened(.1)); t.box(Vector3(0, 1.05, s * 1.28), Vector3(1.4, .46, .07), W.lightened(.1)); for z in [-.75, .75]: _wheel(t, Vector3(s * .82, .48, z), .48)
			for i in 6: t.blob(Vector3(-.35 + (i % 2) * .7, 1.12, -.9 + int(i / 2.0) * .85), .34, [Color("e07a3c"), Color("7bb04f"), Color("d8c49a")][v % 3], 6)
		"barrow":
			t.box(Vector3(0, .55, 0), Vector3(.7, .30, 1.0), W.lightened(.05)); _wheel(t, Vector3(0, .26, .72), .26); for s in [-1.0, 1.0]: t.box(Vector3(s * .30, .50, -.85), Vector3(.06, .06, .9), W); t.box(Vector3(s * .30, .22, -.4), Vector3(.06, .44, .06), W)
			for i in 4: t.blob(Vector3(-.15 + (i % 2) * .3, .74, -.2 + int(i / 2.0) * .4), .18, [GREEN, Color("7a5236"), Color("e2c065")][v % 3], 6)
		"trough":
			t.box(Vector3(0, .30, 0), Vector3(1.9, .60, .7), ST.darkened(.08)); t.box(Vector3(0, .605, 0), Vector3(1.66, .01, .48), Color("58aee6"))
		"table":
			t.cone(Vector3(0, .70, 0), .62, .62, .07, W.lightened(.14), 12); t.cone(Vector3.ZERO, .26, .08, .70, W, 8); t.cone(Vector3(.2, .77, .1), .07, .08, .15, Color("c9a877"), 8); t.box(Vector3(-.15, .79, -.1), Vector3(.24, .03, .24), Color("efe9dc")); t.blob(Vector3(-.15, .85, -.1), .08, Color("c47f38"), 6)
			for i in 3: var a := i * 2.1 + .4; t.cone(Vector3(cos(a) * .95, .40, sin(a) * .95), .19, .20, .06, W, 8); t.box(Vector3(cos(a) * .95, .2, sin(a) * .95), Vector3(.12, .4, .12), D)
		"hive":
			t.box(Vector3(0, .25, 0), Vector3(.7, .10, .7), W); for x in [-.25, .25]: for z in [-.25, .25]: t.box(Vector3(x, .12, z), Vector3(.07, .25, .07), W)
			for i in 4: t.cone(Vector3(0, .30 + i * .17, 0), .34 - i * .045, .32 - i * .06, .17, Color("e2b85c") if i % 2 else Color("cfa049"), 10)
		"coop":
			t.box(Vector3(0, .75, -.2), Vector3(1.6, .8, 1.0), W.lightened(.12)); for x in [-.7, .7]: for z in [-.6, .2]: t.box(Vector3(x, .18, z), Vector3(.1, .36, .1), W)
			for s in [-1.0, 1.0]: t.quad(Vector3(-.95, 1.12, -.2 + s * .75), Vector3(.95, 1.12, -.2 + s * .75), Vector3(.95, 1.62, -.2), Vector3(-.95, 1.62, -.2), Color("b5544a"), Vector3(0, 1, s))
			t.box(Vector3(0, .72, .31), Vector3(.42, .5, .03), D); t.box(Vector3(0, .32, .72), Vector3(.36, .05, .95), W, Basis(Vector3.RIGHT, .55)); t.box(Vector3(0, .01, .2), Vector3(3.0, .02, 2.6), Color("d8b36a"))
		"stone": # a grave, always with flowers
			t.box(Vector3(0, .42, 0), Vector3(.62, .84, .16), ST.darkened(r.randf() * .15)); t.cone(Vector3(0, .84, -.08), .31, .31, .001, ST, 10); t.box(Vector3(0, .05, .5), Vector3(.7, .1, 1.1), GREEN.darkened(.1)); for i in 3: t.blob(Vector3(-.18 + i * .18, .16, .22), .07, FL[(i + v) % 5], 5)
		"statue": # a climber who never came down
			t.box(Vector3(0, .5, 0), Vector3(1.5, 1.0, 1.5), ST); t.box(Vector3(0, 1.04, 0), Vector3(1.7, .12, 1.7), ST.lightened(.06)); t.box(Vector3(0, .5, .77), Vector3(.9, .4, .04), Color("dcb75c")); var g := Color("b9c4c6")
			for s in [-1.0, 1.0]: t.box(Vector3(s * .16, 1.6, 0), Vector3(.22, 1.0, .26), g); t.box(Vector3(s * .42, 2.45, .06), Vector3(.17, .75, .2), g, Basis(Vector3.BACK, s * .18))
			t.box(Vector3(0, 2.42, 0), Vector3(.62, .80, .34), g); t.box(Vector3(0, 2.0, -.06), Vector3(.72, .30, .40), g.darkened(.06)); t.blob(Vector3(0, 3.02, 0), .21, g, 8); t.box(Vector3(0, 2.2, -.24), Vector3(.7, 1.5, .06), g.darkened(.10))
			if v % 2: t.box(Vector3(-.46, 2.2, .34), Vector3(.10, 2.2, .05), g.lightened(.1)); t.box(Vector3(-.46, 3.0, .34), Vector3(.40, .08, .08), g)
			else: t.box(Vector3(.10, 1.95, .38), Vector3(.12, 1.7, .05), g.lightened(.1)); t.box(Vector3(.10, 2.55, .38), Vector3(.44, .08, .09), g)
		"board":
			for s in [-1.0, 1.0]: t.box(Vector3(s * .8, 1.05, 0), Vector3(.12, 2.1, .12), W)
			t.box(Vector3(0, 1.45, 0), Vector3(1.6, 1.0, .08), W.lightened(.1)); t.quad(Vector3(-1.0, 2.02, .3), Vector3(1.0, 2.02, .3), Vector3(1.0, 2.3, 0), Vector3(-1.0, 2.3, 0), Color("b5544a"), Vector3.UP); t.quad(Vector3(-1.0, 2.02, -.3), Vector3(1.0, 2.02, -.3), Vector3(1.0, 2.3, 0), Vector3(-1.0, 2.3, 0), Color("b5544a"), Vector3.UP)
			for i in 6: t.box(Vector3(-.58 + (i % 3) * .56, 1.66 - int(i / 3.0) * .44, .05), Vector3(.36, .36, .02), Color("fbf3df").darkened(r.randf() * .1), Basis(Vector3.BACK, r.randf_range(-.1, .1)))
		"boat":
			var c: Color = [Color("b5544a"), Color("4d86c6"), Color("e9b13f"), Color("6f9a83")][v % 4]
			for s in [-1.0, 1.0]: t.quad(Vector3(s * .30, .0, -1.4), Vector3(s * .30, .0, 1.2), Vector3(s * .62, .55, 1.3), Vector3(s * .58, .55, -1.5), c, Vector3(s, .2, 0)); t.quad(Vector3(s * .28, .06, -1.4), Vector3(s * .28, .06, 1.2), Vector3(s * .56, .54, 1.3), Vector3(s * .52, .54, -1.5), W, Vector3(-s, .2, 0)); t.quad(Vector3(s * .30, 0, 1.2), Vector3(0, .1, 2.0), Vector3(0, .72, 2.2), Vector3(s * .62, .55, 1.3), c.lightened(.06), Vector3(s, 0, 1)); t.quad(Vector3(s * .26, .06, 1.2), Vector3(0, .16, 1.9), Vector3(0, .68, 2.1), Vector3(s * .56, .54, 1.3), W, Vector3(-s, 0, -1))
			t.quad(Vector3(-.30, 0, -1.4), Vector3(.30, 0, -1.4), Vector3(.58, .55, -1.5), Vector3(-.58, .55, -1.5), c.darkened(.08), Vector3.FORWARD); t.box(Vector3(0, .05, 0), Vector3(.6, .06, 2.7), W); for z in [-.8, .4]: t.box(Vector3(0, .36, z), Vector3(1.0, .06, .26), W.lightened(.1)); t.box(Vector3(.2, .46, -.2), Vector3(.05, .05, 2.4), W.lightened(.2), Basis(Vector3.UP, .15))
		"arbor":
			for x in [-1.3, 1.3]: for z in [-.8, .8]: t.box(Vector3(x, 1.2, z), Vector3(.13, 2.4, .13), W)
			for i in 6: t.box(Vector3(-1.4 + i * .56, 2.44, 0), Vector3(.08, .08, 2.1), W.lightened(.08)); 
			for i in 22: t.blob(Vector3(r.randf_range(-1.5, 1.5), 2.5 + r.randf_range(-.12, .2), r.randf_range(-1.0, 1.0)), .24, GREEN.darkened(r.randf() * .2), 4); if i % 2: t.blob(Vector3(r.randf_range(-1.5, 1.5), 2.36 + r.randf_range(-.25, .1), r.randf_range(-1.0, 1.0)), .11, [Color("b48ae0"), Color("f0a9bd")][v % 2], 5)
		"hedge":
			t.box(Vector3(0, .5, 0), Vector3(2.4, 1.0, .7), GREEN.darkened(.18)); for i in 14: t.blob(Vector3(-1.15 + i * .177, .96 + sin(i * 2.0) * .05, sin(i * 3.1) * .2), .24, GREEN.darkened(.1 + r.randf() * .1), 5)
		"bed": # flowers behind a kerb
			t.box(Vector3(0, .12, 0), Vector3(3.6, .24, 1.6), ST); t.box(Vector3(0, .245, 0), Vector3(3.3, .02, 1.3), Color("6b4a32"))
			for i in 26: var p := Vector3(r.randf_range(-1.55, 1.55), .32, r.randf_range(-.55, .55)); t.blob(p, .12, GREEN.darkened(r.randf() * .15), 4); if i % 3 < 2: t.blob(p + Vector3(0, .13, 0), .08, FL[(int((p.x + 1.6) * 1.5) + v) % 5], 4)
		"flag":
			t.cone(Vector3.ZERO, .09, .05, 5.6, W, 6); t.blob(Vector3(0, 5.65, 0), .1, Color("dcb75c")); var c: Color = [Color("2f55b8"), Color("d9574a"), Color("e9b13f")][v % 3]; t.quad(Vector3(.05, 5.4, 0), Vector3(1.3, 5.25, .12), Vector3(1.25, 4.35, .18), Vector3(.05, 4.4, 0), c, Vector3.BACK); t.quad(Vector3(.05, 5.4, -.01), Vector3(1.3, 5.25, .11), Vector3(1.25, 4.35, .17), Vector3(.05, 4.4, -.01), c.darkened(.1), Vector3.FORWARD)
		"saw": # a carpenter's corner
			for s in [-1.0, 1.0]: for q in [-1.0, 1.0]: t.box(Vector3(s * .7, .42, q * .18), Vector3(.08, .95, .08), W, Basis(Vector3.RIGHT, q * .3))
			t.box(Vector3(0, .90, 0), Vector3(2.4, .16, .34), Color("c99a63")); for i in 5: t.box(Vector3(-.9 + i * .1, .09 + i * .10, -1.0), Vector3(2.6, .09, .30), Color("c99a63").darkened(i * .03)); t.box(Vector3(.3, 1.02, 0), Vector3(.7, .08, .04), Color("b8c0c8"))
		"net": # drying nets
			for s in [-1.0, 1.0]: t.box(Vector3(s * 1.4, .95, 0), Vector3(.1, 1.9, .1), W)
			t.box(Vector3(0, 1.82, 0), Vector3(3.0, .08, .08), W); for i in 13: t.box(Vector3(-1.3 + i * .217, 1.1, 0), Vector3(.02, 1.4, .02), Color("a89a78"))
			for i in 7: t.box(Vector3(0, .45 + i * .22, 0), Vector3(2.7, .02, .02), Color("a89a78"))
			for i in 4: t.blob(Vector3(-1.1 + i * .7, .42, .06), .10, Color("d9574a"), 6)
		"fish":
			t.box(Vector3(0, .42, 0), Vector3(1.7, .84, .8), W.lightened(.05)); t.box(Vector3(0, .86, 0), Vector3(1.8, .06, .9), Color("cfe0ea")); for i in 9: t.box(Vector3(-.7 + (i % 5) * .35, .93, -.2 + int(i / 5.0) * .36), Vector3(.10, .08, .32), Color("9fb8c8").lightened((i % 3) * .08), Basis(Vector3.UP, .2 * (i % 3)))
	return t.done()

static func _crate(t: TownMesh, c: Vector3, s: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw); t.box(c, Vector3(s, s, s), Color("a87a4e"), b); for y in [-.42, .42]: t.box(c + Vector3(0, y * s, 0), Vector3(s * 1.05, s * .12, s * 1.05), Color("8a5a38"), b)
static func _barrel(t: TownMesh, p: Vector3, r: float, h: float) -> void:
	t.cone(p, r * .84, r, h * .5, Color("96663e"), 10, false); t.cone(p + Vector3(0, h * .5, 0), r, r * .84, h * .5, Color("96663e"), 10); for y in [.16, .78]: t.cone(p + Vector3(0, h * y, 0), r * .98, r * .98, h * .06, Color("4a4d58"), 10, false)
static func _wheel(t: TownMesh, c: Vector3, r: float) -> void:
	for k in 10: var a := TAU * k / 10; t.box(c + Vector3(0, sin(a) * r * .9, cos(a) * r * .9), Vector3(.09, r * .66, .09), D, Basis(Vector3.RIGHT, -a))
	for k in 3: t.box(c, Vector3(.05, r * 1.8, .06), W, Basis(Vector3.RIGHT, TAU * k / 6))
## Firewood is stacked lying down.
static func _lay(_t: TownMesh, r: RandomNumberGenerator) -> TownMesh:
	var t := TownMesh.new()
	for row in 5: for i in 8 - row % 2: var x := -.95 + (i + (row % 2) * .5) * .26; t.box(Vector3(x, .13 + row * .23, 0), Vector3(.22, .22, 1.0), Color("a87a4e").darkened(r.randf() * .25), Basis(Vector3.BACK, .78)); t.box(Vector3(x, .13 + row * .23, .505), Vector3(.17, .17, .01), Color("e2c08c"), Basis(Vector3.BACK, .78))
	for s in [-1.0, 1.0]: t.box(Vector3(s * 1.12, .62, 0), Vector3(.09, 1.25, .09), W)
	return t
static func _face(v: int) -> TownMesh:
	var t := TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(s * .42, .7, -.05), Vector3(.09, 1.45, .09), W, Basis(Vector3.RIGHT, .12))
	var cols := [Color("e2c065"), Color("f7f3ea"), Color("4d6cae"), Color("d9493f")]
	for i in 4:
		var rr := .64 - i * .16; var z := .06 + i * .012
		for k in 14: var a := TAU * k / 14; var b := TAU * (k + 1) / 14; t.tri(Vector3(0, 1.05, z), Vector3(cos(a) * rr, 1.05 + sin(a) * rr, z), Vector3(cos(b) * rr, 1.05 + sin(b) * rr, z), cols[i], Vector3.BACK)
	t.box(Vector3(0, 1.05, 0), Vector3(.9, .9, .10), Color("c9a24e")); if v % 2: t.box(Vector3(.12, 1.16, .35), Vector3(.03, .03, .6), W)
	return t

# ---------------------------------------------------------------- larger landmarks
static func mill() -> ArrayMesh:
	var t := TownMesh.new(); t.cone(Vector3.ZERO, 4.2, 3.9, 2.4, ST, 12, false); t.cone(Vector3(0, 2.4, 0), 3.8, 2.6, 8.6, Color("f4ecdc"), 12, false); t.cone(Vector3(0, 11.0, 0), 3.0, .2, 2.8, Color("8a4a3a"), 12, false); t.cone(Vector3(0, 2.3, 0), 4.6, 4.6, .2, W, 12)
	t.box(Vector3(0, 1.2, 4.05), Vector3(1.3, 2.3, .3), D); for q in [[0, 5.4, 3.3], [0, 8.4, 2.95]]: t.box(Vector3(q[0], q[1], q[2]), Vector3(.9, 1.2, .3), Color("7fc1ea"))
	for k in 12: var a := TAU * k / 12; t.box(Vector3(sin(a) * 4.45, 2.8, cos(a) * 4.45), Vector3(.09, .9, .09), W)
	t.box(Vector3(0, 10.6, 3.2), Vector3(.5, .5, 1.6), W); return t.done()
static func sails() -> ArrayMesh:
	var t := TownMesh.new()
	for k in 4:
		var b := Basis(Vector3.BACK, TAU * k / 4); t.box(b * Vector3(0, 3.6, 0), Vector3(.18, 7.2, .14), W, b); t.box(b * Vector3(.62, 4.3, -.02), Vector3(1.1, 5.2, .04), Color("fbf6ea"), b); for i in 6: t.box(b * Vector3(.62, 1.9 + i * .96, .03), Vector3(1.2, .07, .06), W, b)
	t.blob(Vector3(0, 0, .1), .34, Color("dcb75c")); return t.done()
static func clock() -> ArrayMesh:
	var t := TownMesh.new(); var s := Color("f4ecdc"); var g := Color("dcb75c"); t.box(Vector3(0, .5, 0), Vector3(5.0, 1.0, 5.0), ST); t.box(Vector3(0, 7, 0), Vector3(3.8, 12.5, 3.8), s); for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: t.box(Vector3(x * 1.85, 7, z * 1.85), Vector3(.5, 12.8, .5), ST)
	t.box(Vector3(0, 13.5, 0), Vector3(4.6, .5, 4.6), g); t.box(Vector3(0, 15.4, 0), Vector3(3.6, 3.4, 3.6), s); t.cone(Vector3(0, 17.1, 0), 3.2, .05, 5.2, Color("4a6f9c"), 4, false, PI / 4); t.blob(Vector3(0, 22.4, 0), .3, g)
	for k in 4:
		var b := Basis(Vector3.UP, PI / 2 * k)
		for i in 20: var a := TAU * i / 20; var c := TAU * (i + 1) / 20; t.tri(b * Vector3(0, 11.2, 1.96), b * Vector3(cos(a) * 1.35, 11.2 + sin(a) * 1.35, 1.96), b * Vector3(cos(c) * 1.35, 11.2 + sin(c) * 1.35, 1.96), Color("fdf8ea"), b * Vector3.BACK); t.box(b * Vector3(cos(a) * 1.4, 11.2 + sin(a) * 1.4, 1.95), Vector3(.24, .24, .2), g, b * Basis(Vector3.BACK, a))
		t.box(b * Vector3(.22, 11.45, 2.0), Vector3(.12, .8, .05), D, b * Basis(Vector3.BACK, -.7)); t.box(b * Vector3(-.1, 11.7, 2.0), Vector3(.09, 1.1, .05), D, b * Basis(Vector3.BACK, .1)); t.box(b * Vector3(0, 15.4, 1.75), Vector3(1.5, 2.2, .3), Color("3a4458"), b); t.box(b * Vector3(0, 5.2, 1.95), Vector3(.9, 1.6, .2), Color("7fc1ea"), b)
	t.box(Vector3(0, 1.7, 1.96), Vector3(1.3, 2.4, .2), W); return t.done()
static func stage_() -> ArrayMesh:
	var t := TownMesh.new(); t.box(Vector3(0, .55, 0), Vector3(9, 1.1, 5), W); t.box(Vector3(0, 1.12, 0), Vector3(9.2, .08, 5.2), Color("c99a63")); for x in [-4.3, 4.3]: for z in [-2.2, 2.2]: t.box(Vector3(x, 3.2, z), Vector3(.24, 4.4, .24), W)
	t.box(Vector3(0, 3.1, -2.2), Vector3(8.6, 4.0, .10), Color("7a2f38")); for i in 9: t.box(Vector3(-4.0 + i, 3.1, -2.12), Vector3(.12, 4.0, .06), Color("5a1f28"))
	for s in [-1.0, 1.0]: t.quad(Vector3(-4.9, 5.3, s * 2.9), Vector3(4.9, 5.3, s * 2.9), Vector3(4.9, 7.0, 0), Vector3(-4.9, 7.0, 0), Color("4f6f7c"), Vector3(0, 1, s)); t.quad(Vector3(-4.9, 5.26, s * 2.9), Vector3(4.9, 5.26, s * 2.9), Vector3(4.9, 6.96, 0), Vector3(-4.9, 6.96, 0), D, Vector3(0, -1, -s)); t.box(Vector3(s * 3.7, 3.4, 2.1), Vector3(1.0, 3.6, .2), Color("b5384a"))
	t.box(Vector3(0, 5.0, 2.3), Vector3(8.8, .7, .16), Color("dcb75c")); for i in 3: t.box(Vector3(3.4, .18 + i * .34, 3.5 - i * .36), Vector3(1.6, .36, .4), W)
	return t.done()
static func granary() -> ArrayMesh:
	var t := TownMesh.new(); for x in [-3.2, 0, 3.2]: for z in [-2.2, 2.2]: t.cone(Vector3(x, 0, z), .38, .3, 1.0, ST, 8)
	t.box(Vector3(0, 2.9, 0), Vector3(8, 3.8, 6), Color("b98a5c")); for i in 9: t.box(Vector3(-3.9 + i * .97, 2.9, 0), Vector3(.12, 3.9, 6.1), W)
	for s in [-1.0, 1.0]: t.quad(Vector3(-4.6, 4.6, s * 3.7), Vector3(4.6, 4.6, s * 3.7), Vector3(4.6, 8.2, 0), Vector3(-4.6, 8.2, 0), Color("c98456") if s > 0 else Color("b97446"), Vector3(0, 1, s)); t.tri(Vector3(s * 4.0, 4.8, -3), Vector3(s * 4.0, 4.8, 3), Vector3(s * 4.0, 7.9, 0), Color("c99a63"), Vector3(s, 0, 0))
	t.box(Vector3(0, 2.4, 3.05), Vector3(1.8, 2.6, .12), D); for i in 4: t.box(Vector3(0, .12 + i * .25, 4.3 - i * .32), Vector3(2.0, .25, .36), W)
	return t.done()
static func gate_arch(c: Color) -> ArrayMesh:
	var t := TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(s * 5.4, 2.6, 0), Vector3(1.0, 5.2, 1.0), ST); t.box(Vector3(s * 5.4, 5.3, 0), Vector3(1.3, .3, 1.3), Color("dcb75c"))
	t.box(Vector3(0, 6.2, 0), Vector3(11.8, .5, .5), W); t.box(Vector3(0, 7.0, 0), Vector3(6.0, 1.1, .3), c); for s in [-1.0, 1.0]: t.quad(Vector3(-6.2, 6.5, s * .8), Vector3(6.2, 6.5, s * .8), Vector3(6.2, 6.9, 0), Vector3(-6.2, 6.9, 0), c.darkened(.2), Vector3.UP) if s > 0 else null
	return t.done()
