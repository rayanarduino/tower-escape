class_name Streets
extends RefCounted
## The map in every townsperson's head: the lanes of the city as a graph, tested against the real walls once at load.
const RINGS := [22.0, 65.0, 90.3, 117.3, 144.6]
const N := 48
var star := AStar3D.new(); var _id := {}; var _n := 0; var town: Node3D
func _node(p: Vector3) -> int: star.add_point(_n, p); _n += 1; return _n - 1
func clear(a: Vector3, b: Vector3, r := .42) -> bool:
	var sp := town.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = r; q.shape = s; q.collision_mask = 17 | 64; q.transform.origin = a + Vector3(0, .95, 0); q.motion = b - a
	if not sp.intersect_shape(q, 1).is_empty(): return false
	return sp.cast_motion(q)[0] > .995
func build(t: Node3D) -> void:
	town = t
	for r in RINGS.size():
		for i in N: var p := CityParts.at(RINGS[r], TAU * i / N); if clear(p, p + Vector3(0, .01, 0), .5): _id[Vector2i(r, i)] = _node(p)
	for r in RINGS.size():
		for i in N: var a := Vector2i(r, i); var b := Vector2i(r, (i + 1) % N); if _id.has(a) and _id.has(b) and clear(star.get_point_position(_id[a]), star.get_point_position(_id[b])): star.connect_points(_id[a], _id[b])
	# avenues, with a point every few metres
	for i in 8:
		var a := TAU * i / 8; var last := -1; var rr := 22.0
		var stops: Array = [22.0, 32.0, 43.0, 54.8, 65.0, 73.0, 81.5, 90.3, 99.0, 108.0, 117.3, 126.0, 135.0, 144.6]
		for r: float in stops:
			var ring := RINGS.find(r); var k := Vector2i(ring, i * 6); var id := -1
			if ring >= 0: id = _id.get(k, -1)
			elif r < 60 and i % 2 == 1: id = -1       # only the four bridges cross the canal
			else: var p := CityParts.at(r, a); if clear(p, p + Vector3(0, .01, 0), .5): id = _node(p)
			if id >= 0 and last >= 0 and clear(star.get_point_position(last), star.get_point_position(id)): star.connect_points(last, id)
			last = id; rr = r
	# the castle: gate, court and hall
	var c: Array = [Vector3(0, 0, -90.3), Vector3(0, 0, -97), Vector3(0, 0, -104.5), Vector3(0, 0, -110), Vector3(0, 0, -115), Vector3(0, 0, -124), Vector3(0, 0, -131)]; var prev := -1
	for p in c:
		var id := _node(p)
		if prev >= 0: star.connect_points(prev, id)
		prev = id
	var g := _node(Vector3(-7.5, 0, -104.5)); star.connect_points(g, prev - 4); var g2 := _node(Vector3(7.5, 0, -104.5)); star.connect_points(g2, prev - 4)
	var gate := prev - 6; for i in _n: if i != gate and star.get_point_position(i).distance_to(c[0]) < 1.0: star.connect_points(i, gate)
	# keep only what can be reached from the south avenue
	var root := star.get_closest_point(Vector3(0, 0, 108)); var seen := {root: true}; var q := [root]
	while not q.is_empty(): var x: int = q.pop_back(); for y in star.get_point_connections(x): if not seen.has(y): seen[y] = true; q.append(y)
	for i in star.get_point_ids(): if not seen.has(i): star.remove_point(i)
## The nearest point on the streets that can actually be walked to from here.
func near(p: Vector3) -> int:
	var best := -1; var bd := 1e9
	for i in star.get_point_ids():
		var d := star.get_point_position(i).distance_to(p); if d < bd and d < 26.0 and clear(p, star.get_point_position(i), .34): bd = d; best = i
	return best
func size() -> int: return star.get_point_count()
