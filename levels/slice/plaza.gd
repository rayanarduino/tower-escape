class_name RealPlaza
extends RefCounted
## The plaza round the Tower in the realistic look; made by RealAvenue, after the town is built and welded. Every shape the town made keeps its place, and is given a scanned surface to suit its paint. Paving and trees are new.

## The open places in the new look: [middle, how far, how far trees are replaced].
const PLACES := [[Vector2(0, 0), 50.4, 62.0], [Vector2(100, 0), 25.0, 27.0]]
static func inside(p: Vector3, out := 1) -> bool:
	var q := Vector2(p.x, p.z); for a_ in PLACES: if q.distance_to(a_[0]) < a_[out]: return true
	return false
var a: RealAvenue; var kit: StreetKit; var town: Town

func build(av: RealAvenue) -> void:
	a = av; kit = av.kit; town = av.town; _paving(); _surfaces(); _trees()

## Which scan a paint stands for, and how it is toned. Lit panes, lamps and glass answer to the hour and stay as they are.
static func scan(c: Color) -> Array:
	if c.a < .95: return []
	var h := c.h; var s := c.s; var v := c.v
	if s > .35 and h > .08 and h < .16 and v > .7: return ["plaster", Color("e0b45a")]         # gilding: as metal it goes to mud in the shade
	if h > .22 and h < .45 and s > .25: return ["leaf", c]                                    # hedges and leaves
	if s < .28 and v > .55: return ["plaster", Color(c.r, c.g, c.b).lerp(Color("fbf3e2"), .5)]   # pale stone, dressed smooth: the rough kind looks like broken plaster on anything small
	if s < .25: return ["stone" if v > .3 else "metal", c]
	if h < .12 and s > .3 and v < .72: return ["plank", c.lightened(.12)]
	if h < .06 and v >= .72 or h > .45 and h < .75: return ["cloth", c]                        # flags, awnings, petals
	return []

func _paving() -> void:
	var m := KitMesh.new(); var warm := Color("ddd2bf"); var cool := Color("bfb5a6"); var blue := Color("8fa9c4"); var N := 72
	# bands: worn slabs where people stand, setts between, and the blue ring the town has always had
	for q in [[15.0, 22.0, "slab", warm, 3], [22.5, 27.4, "cobble", cool, 2], [27.7, 30.7, "cobble", blue, 1], [31.0, 44.0, "slab", warm, 5], [44.5, 50.6, "cobble", cool, 3]]:
		if q[2] == "slab": _flags(m, q[0], q[1], q[3]); continue
		var steps: int = q[4]
		for i in N:
			var p := Vector3(sin(TAU * i / N), 0, cos(TAU * i / N)); var r := Vector3(sin(TAU * (i + 1) / N), 0, cos(TAU * (i + 1) / N))
			for j in steps: var r0 := lerpf(q[0], q[1], float(j) / steps); var r1 := lerpf(q[0], q[1], float(j + 1) / steps); m.quad(q[2], p * r0, r * r0, r * r1, p * r1, Vector3.UP, q[3], [.93, .93, .93, .93])
	for r: float in [22.25, 27.55, 30.85, 44.25]:      # curbs of cut stone where the bands meet
		var n := int(TAU * r / 1.1)
		for i in n: var g := TAU * (i + .5) / n; m.block("slab", Vector3(sin(g) * r, -.035, cos(g) * r), Vector3(TAU * r / n - .012, .10, .42 if r != 27.55 and r != 30.85 else .30), kit._vary(Color("d9cfbd"), .06), .012, .85, Basis(Vector3.UP, g))
	kit._show(m, Transform3D(Basis(), Vector3(0, .008, 0)), false, false)
	# the market: flags in rings round the middle, with a curb of cut stone at the edge
	m = KitMesh.new(); _flags(m, 0.6, 22.0, warm); var n2 := 120
	for i in n2: var g := TAU * (i + .5) / n2; m.block("slab", Vector3(sin(g) * 22.2, -.035, cos(g) * 22.2), Vector3(TAU * 22.2 / n2 - .012, .10, .42), kit._vary(Color("d9cfbd"), .06), .012, .85, Basis(Vector3.UP, g))
	kit._show(m, Transform3D(Basis(), Vector3(100, .02, 0)), false, false)

## Flagstones in rings, each cut to its place, a finger's breadth apart, with the joint dark between them.
func _flags(m: KitMesh, r0: float, r1: float, col: Color) -> void:
	var rows := roundi((r1 - r0) / 1.15); var wide := (r1 - r0) / rows; var up := Vector3.UP; var gap := .011; var N := 72
	for i in N: var p := Vector3(sin(TAU * i / N), -.012, cos(TAU * i / N)); var r := Vector3(sin(TAU * (i + 1) / N), -.012, cos(TAU * (i + 1) / N)); m.quad("cobble", Vector3(p.x * r0, p.y, p.z * r0), Vector3(r.x * r0, r.y, r.z * r0), Vector3(r.x * r1, r.y, r.z * r1), Vector3(p.x * r1, p.y, p.z * r1), up, col.darkened(.45), [.6, .6, .6, .6])
	for j in rows:
		var a := r0 + j * wide + gap; var b := a + wide - gap * 2; var at := kit.rng.randf() * TAU; var end := at + TAU; var mean := 1.45 / ((a + b) / 2)
		while at < end - .0001:
			var L := mean * kit.rng.randf_range(.72, 1.3); if end - at - L < mean * .6: L = end - at
			var g := gap / a; var p := Vector3(sin(at + g), 0, cos(at + g)); var r := Vector3(sin(at + L - g), 0, cos(at + L - g)); var y := Vector3(0, kit.rng.randf_range(-.003, .003), 0); var w := kit.rng.randf_range(.84, .97)
			m.quad("slab", p * a + y, r * a + y, r * b + y, p * b + y, up, kit._vary(col, .10), [w, w, w, w], p.cross(up).rotated(up, kit.rng.randi() % 4 * PI / 2)); at += L

## Everything welded together within the plaza, sorted again by paint. What reaches past the edge is cut there and the rest is left to the town.
func _surfaces() -> void:
	var tm := TownMesh.mat()
	for room in town.kit.rooms:
		for g in room.get_children():
			if g is MeshInstance3D and g.mesh != null and g.get_child_count() == 0 and _near(g):
				var mat: Material = g.material_override if g.material_override else g.mesh.surface_get_material(0)
				if mat == tm: _recut(g)
			elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh.surface_get_material(0) == tm:
				_split(g)
## A set of equal things: those inside the plaza get the new surface, those outside keep the old one.
func _split(g: MultiMeshInstance3D) -> void:
	var mm := g.multimesh; var sides := [[], []]
	for i in mm.instance_count: var x := mm.get_instance_transform(i); var p: Vector3 = g.transform * x.origin; sides[0 if inside(p) else 1].append(x)
	if sides[0].is_empty(): return
	var new_ := _dress(mm.mesh, Transform3D(), false)[0] as Mesh; if new_ == null or new_ == mm.mesh: return
	if sides[1].is_empty(): mm.mesh = new_; return
	for q in [[new_, sides[0], a], [mm.mesh, sides[1], g.get_parent()]]:
		var o := MultiMesh.new(); o.transform_format = MultiMesh.TRANSFORM_3D; o.mesh = q[0]; o.instance_count = q[1].size(); for i in q[1].size(): o.set_instance_transform(i, q[1][i])
		var n := MultiMeshInstance3D.new(); n.multimesh = o; n.transform = g.transform; n.cast_shadow = g.cast_shadow; n.visibility_range_end = g.visibility_range_end; q[2].add_child(n)
	g.visible = false
func _near(g: MeshInstance3D) -> bool:
	var b := g.transform * g.get_aabb(); for q in PLACES: if Vector2(clampf(q[0].x, b.position.x, b.end.x), clampf(q[0].y, b.position.z, b.end.z)).distance_to(q[0]) < q[1]: return true
	return false
func _recut(g: MeshInstance3D) -> void:
	var o := _dress(g.mesh, g.transform, true); if o[0] == null: return
	var i := MeshInstance3D.new(); i.mesh = o[0]; i.cast_shadow = g.cast_shadow; i.visibility_range_end = g.visibility_range_end; i.transform = Transform3D(Basis(), g.position); i.layers = 1 | StreetKit.WEAR; a.add_child(i)
	if o[1] == null: g.visible = false
	else: g.mesh = o[1]; g.material_override = null
## The mesh again in scans, and whatever could not be: outside the plaza, or lit from within.
func _dress(src: Mesh, at: Transform3D, cut: bool) -> Array:
	var m := KitMesh.new(); var rest := SurfaceTool.new(); rest.begin(Mesh.PRIMITIVE_TRIANGLES); var left := 0; var made := 0; var org := at.origin
	for s in src.get_surface_count():
		var d := src.surface_get_arrays(s); var vs: PackedVector3Array = d[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = d[Mesh.ARRAY_NORMAL]; var cs: PackedColorArray = d[Mesh.ARRAY_COLOR] if d[Mesh.ARRAY_COLOR] != null else PackedColorArray(); var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size())); var seen := {}
		for t in range(0, ix.size(), 3):
			var i := ix[t]; var j := ix[t + 1]; var k := ix[t + 2]; var c: Color = cs[i] if not cs.is_empty() else Color.WHITE; var key := c.to_rgba32(); if not seen.has(key): seen[key] = scan(c)
			var q: Array = seen[key]; var b := at.basis; var p0 := b * vs[i]; var p1 := b * vs[j]; var p2 := b * vs[k]; var mid := (p0 + p1 + p2) / 3 + org
			if q.is_empty() or cut and not inside(mid):
				for x in [i, j, k]: rest.set_color(cs[x] if not cs.is_empty() else Color.WHITE); rest.set_normal(ns[x]); rest.add_vertex(vs[x])
				left += 1; continue
			made += 1; _tri(m, q[0], [p0, p1, p2], [b * ns[i], b * ns[j], b * ns[k]], q[1], org)
	if made == 0: return [null, src]
	if left > 0: rest.set_material(TownMesh.mat())
	if not cut:
		var all := m.done(kit._mats); if left > 0: rest.commit(all); all.surface_set_material(all.get_surface_count() - 1, TownMesh.mat())
		return [all, null]
	return [m.done(kit._mats), rest.commit() if left > 0 else null]
## One triangle, with its picture laid on from the side it faces, and dirt where rain splashes.
func _tri(m: KitMesh, k: String, p: Array, n: Array, col: Color, org: Vector3) -> void:
	var o := m._of(k); var f: Vector3 = (n[0] + n[1] + n[2]).normalized(); var u := (Vector3.UP.cross(f) if absf(f.y) < .8 else Vector3.RIGHT).normalized(); u = (u - f * u.dot(f)).normalized(); var v := f.cross(u); var z: float = KitMesh.SIZE[k]
	var n0: int = o[0].size(); o[6].append_array([n0, n0 + 1, n0 + 2])
	for i in 3:
		var q: Vector3 = p[i]; var w := q + org; var clean := 1.0 if k == "leaf" or k == "cloth" else clampf(.72 + w.y * .35, .72, .97)
		o[0].append(q); o[1].append(n[i]); o[2].append_array([u.x, u.y, u.z, 1.0]); o[3].append(Color(col, clean)); o[4].append(Vector2(w.dot(u), -w.dot(v)) / z); o[5].append(Vector2.ZERO)

## Trunk, boughs and leaves, in three sorts, near and far.
func _trees() -> void:
	var by := [[], [], []]
	for e in town.real_props: if e[0] == "tree": by[e[2] % 3].append_array(e[1])
	for s in 3:
		if by[s].is_empty(): continue
		var green: Color = [Color("5c8a3c"), Color("7a9c44"), Color("d99aae")][s]; var near := _tree(s, green, false); var far := _tree(s, green, true); var shade := _tree(s, green, true)
		var nm := near.done(kit._mats); var fm := far.done(kit._mats); var sm := shade.shade(["timber", "leaf"])
		for x: Transform3D in by[s]:
			for q in [[nm, "slice_near"], [fm, "slice_far"], [sm, ""]]:
				var i := MeshInstance3D.new(); i.mesh = q[0]; i.transform = x; i.custom_aabb = AABB(Vector3(-2.6, 0, -2.6), Vector3(5.2, 5.8, 5.2)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if q[1] != "" else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; if q[1] != "": i.add_to_group(q[1])
				a.add_child(i)
func _tree(sort: int, green: Color, far: bool) -> KitMesh:
	var m := KitMesh.new(); m.plain = far; var r := RandomNumberGenerator.new(); r.seed = 70 + sort; var bark := Color("6d5a48"); var top := Vector3(r.randf_range(-.1, .1), 2.3, r.randf_range(-.1, .1)); kit._m = m
	m.tube("timber", Vector3.ZERO, Vector3(0, .35, 0), .25, bark, Vector3.RIGHT, 0, TAU, 10, .6, false, .17); m.tube("timber", Vector3(0, .35, 0), top, .17, bark, Vector3.RIGHT, 0, TAU, 10, .8, false, .12)
	var heads := [Vector3(0, 3.5, 0)]; for i in 6: var g := TAU * (i + r.randf() * .6) / 6; heads.append(Vector3(cos(g) * r.randf_range(.85, 1.25), r.randf_range(2.7, 3.7), sin(g) * r.randf_range(.85, 1.25)))
	heads.append(Vector3(.1, 4.4, -.1))
	var was := kit.rng.state; kit.rng.seed = 5 + sort
	for h: Vector3 in heads:
		m.tube("timber", top - Vector3(0, .25, 0), h, .075, bark, Vector3.RIGHT, 0, TAU, 6, .8, false, .025); var R := r.randf_range(.85, 1.1); var dark := green.darkened(.22)
		for i in 5: for j in 8: # a dark heart, so that the sky does not show through
			var f := func(x: int, y: int) -> Vector3: var e := PI * (float(y) / 5 - .5); var g := TAU * x / 8; return h + Vector3(cos(g) * cos(e), sin(e) * .85, sin(g) * cos(e)) * R * .62
			var p0: Vector3 = f.call(j, i); m.quad("leaf", p0, f.call(j + 1, i), f.call(j + 1, i + 1), f.call(j, i + 1), (p0 - h).normalized() + Vector3(0, .01, 0), dark, [1.0, 1.0, 1.0, 1.0])
		for i in (40 if far else 175):
			var d := Vector3(r.randf_range(-1, 1), r.randf_range(-.75, 1), r.randf_range(-1, 1)).normalized(); kit._leaf(h + d * Vector3(1, .85, 1) * R * r.randf_range(.62, .95), (d + Vector3(0, .15, 0)).normalized(), (r.randf_range(.5, .7) if far else r.randf_range(.24, .36)), kit._vary(green.lightened(.10 * maxf(0, d.y)), .22))
	kit.rng.state = was; return m
