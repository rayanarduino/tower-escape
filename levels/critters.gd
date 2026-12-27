class_name Critters
extends Node3D
## Ducks on the water, hens in the yards, cats on the steps, doves on the plaza. A few boxes each and a very small mind.
var _l: Array = []; var _t := 0.0; var town: Town
static func _body(k: String, v: int) -> ArrayMesh:
	var t := TownMesh.new()
	match k:
		"duck":
			var c: Color = [Color("f7f3ea"), Color("a98a64"), Color("5f7f6a")][v % 3]; t.blob(Vector3(0, .10, 0), .17, c, 7); t.box(Vector3(0, .16, -.17), Vector3(.10, .07, .12), c.darkened(.06), Basis(Vector3.RIGHT, .5)); t.cone(Vector3(0, .16, .12), .05, .045, .16, c, 6); t.blob(Vector3(0, .36, .14), .075, Color("3f7a5a") if v % 3 == 2 else c, 6); t.box(Vector3(0, .345, .235), Vector3(.05, .025, .09), Color("f0a83c"))
		"hen":
			var c: Color = [Color("c9743c"), Color("f7f3ea"), Color("5a3a2a")][v % 3]; t.blob(Vector3(0, .24, 0), .16, c, 7); t.box(Vector3(0, .36, -.15), Vector3(.04, .20, .14), c.darkened(.15)); t.blob(Vector3(0, .42, .12), .075, c, 6); t.box(Vector3(0, .50, .12), Vector3(.02, .07, .08), Color("d9493f")); t.box(Vector3(0, .41, .21), Vector3(.03, .03, .06), Color("f0a83c")); for s in [-.05, .05]: t.box(Vector3(s, .06, 0), Vector3(.018, .13, .018), Color("e9b13f"))
		"cat":
			var c: Color = [Color("d98a4a"), Color("3a3a42"), Color("e7e0d2")][v % 3]; t.box(Vector3(0, .22, 0), Vector3(.13, .15, .38), c); t.blob(Vector3(0, .34, .22), .10, c, 7); for s in [-.055, .055]: t.cone(Vector3(s, .40, .22), .035, .0, .07, c, 4); for z in [-.14, .14]: t.box(Vector3(s, .08, z), Vector3(.04, .16, .04), c.darkened(.08))
			t.box(Vector3(0, .36, -.24), Vector3(.035, .30, .035), c.darkened(.08), Basis(Vector3.RIGHT, -.35))
		"dove":
			var c: Color = [Color("cfd6de"), Color("f7f3ea"), Color("8f9aa8")][v % 3]; t.blob(Vector3(0, .11, 0), .09, c, 6); t.box(Vector3(0, .12, -.12), Vector3(.07, .02, .12), c.darkened(.1)); t.blob(Vector3(0, .21, .07), .045, c.darkened(.08), 5); t.box(Vector3(0, .205, .12), Vector3(.02, .02, .04), Color("5a4a3a"))
	return t.done()
func fill(t: Town, f: CityFill) -> void:
	town = t; var rr := f.rr; var ms := {}
	for q in [["duck", 18], ["dove", 26], ["cat", 9], ["hen", 20]]:
		for v in 3: ms[q[0] + str(v)] = _body(q[0], v)
		for i in q[1]:
			var p := Vector3.ZERO; var g := rr.randf() * TAU
			match q[0]:
				"duck": p = CityParts.at(rr.randf_range(53.0, 56.6), g, -1.12)
				"dove": var c: Array = [Vector3(9, 0, 30), Vector3(-12, 0, 34), Vector3(-34, 0, -6), Vector3(100, 0, 3), Vector3(-84, 0, 4)]; p = c[i % 5] + CityParts.at(rr.randf_range(.4, 3.0), g)
				"cat": var h: Array = t.homes[rr.randi() % t.homes.size()]; p = h[0] + Basis(Vector3.UP, h[1]) * Vector3(1.1, 0, .2)
				"hen":
					var cs: Array = f._sets.get(["coop", 0], []); if cs.is_empty(): continue
					p = (cs[i % cs.size()] as Transform3D) * Vector3(rr.randf_range(-1.2, 1.2), 0, rr.randf_range(.9, 1.9))
			var m := MeshInstance3D.new(); m.mesh = ms[q[0] + str(i % 3)]; m.position = p; m.rotation.y = g; m.visibility_range_end = 46; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("keep", true); add_child(m); _l.append({"n": m, "k": q[0], "h": p, "g": p, "t": rr.randf() * 5, "s": rr.randf_range(.6, 1.2), "fly": 0.0, "a": g})
func _process(dt: float) -> void:
	_t += dt; if town.player == null: return
	var pp := town.player.global_position; var fr := Engine.get_process_frames()
	for i in _l.size():
		var c: Dictionary = _l[i]; var n: MeshInstance3D = c.n; var d := n.global_position.distance_to(pp)
		if d > 46.0 or (d > 20.0 and (fr + i) % 3): continue
		var k: float = dt * (3.0 if d > 20.0 else 1.0); c.t -= k
		if c.k == "duck":
			c.a += k * .018 * c.s; var r := Vector2(c.h.x, c.h.z).length(); n.position = CityParts.at(r + sin(_t * .3 + i) * .5, c.a, -1.12 + sin(_t * 1.6 + i) * .015); n.rotation.y = c.a + PI / 2 + sin(_t * .3 + i) * .2; continue
		if c.k == "dove" and d < 3.0 and c.fly <= 0: c.fly = 3.6; var away := (n.global_position - pp); away.y = 0; c.g = c.h + away.normalized() * 5.0; Sfx.at("cloth", n.global_position, -14, 1.8)
		if c.fly > 0:
			c.fly -= k; var u: float = 1.0 - c.fly / 3.6; n.position = n.position.lerp(Vector3(c.g.x, sin(PI * u) * 4.2, c.g.z), 1.0 - exp(-3.0 * k)); n.rotation.z = sin(_t * 30.0) * .5; if c.fly <= 0: n.rotation.z = 0; n.position.y = c.h.y; c.h = Vector3(n.position.x, c.h.y, n.position.z)
			continue
		if c.k in ["hen", "cat"] and d < 1.5: var away := n.global_position - pp; away.y = 0; c.g = n.position + away.normalized() * 1.6; c.t = 2.0
		elif c.t <= 0: c.t = randf_range(1.5, 6.0); c.g = c.h + CityParts.at(randf_range(.2, 1.1), randf() * TAU)
		var to: Vector3 = c.g - n.position; to.y = 0; var L := to.length()
		if L > .06: n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), 1.0 - exp(-8.0 * k)); n.position += to.normalized() * minf(L, k * (2.4 if d < 2.2 else .55)); n.position.y = c.h.y + absf(sin(_t * 11.0 + i)) * .025
		elif c.k != "cat": n.rotation.x = maxf(0.0, sin(_t * 2.2 + i * 1.7)) * .5     # pecking
