class_name CityFill
extends RefCounted
## Fills every bare stretch of Aldermere. Each quarter has a trade, and each thing keeps clear of doors, lanes and the people who use them.
var t: Town; var rr := RandomNumberGenerator.new()
var _sets := {}                      ## [kind, variant] -> transforms
var _used := {}                      ## grid cell -> [[x, z, radius]]
const CELL := 6.0
## kind: [keep-clear radius, block for route planning, touch it?, drawn within metres]
const KIND := {
	"crates": [1.1, Vector3(1.9, 1.4, 1.0), 90], "barrels": [.9, Vector3(1.5, .9, 1.4), 90], "sacks": [.9, Vector3(1.4, .7, 1.2), 80], "wood": [1.3, Vector3(2.4, 1.2, 1.1), 100], "planter": [1.0, Vector3(1.8, .6, .7), 90], "urn": [.55, Vector3(.9, .8, .9), 80],
	"garden": [2.5, Vector3(4.2, .8, 3.0), 120], "line": [2.2, Vector3(4.4, 2.0, .8), 110], "dye": [2.3, Vector3(4.2, 2.2, 2.0), 130], "shed": [2.3, Vector3(4.0, 2.4, 2.4), 150], "tent": [2.1, Vector3(3.0, 1.8, 3.2), 150], "butt": [.8, Vector3(1.2, 1.6, .5), 90],
	"wagon": [1.7, Vector3(1.9, 1.4, 2.8), 110], "barrow": [.9, Vector3(.9, .8, 1.8), 80], "trough": [1.1, Vector3(1.9, .6, .7), 80], "table": [1.35, Vector3(2.2, .8, 2.2), 80], "sprig": [.45, Vector3(.7, .5, .7), 55], "hive": [.6, Vector3(.8, .9, .8), 80], "coop": [1.6, Vector3(1.7, 1.4, 1.6), 90],
	"stone": [.8, Vector3(.7, .9, 1.2), 90], "statue": [1.1, Vector3(1.6, 3, 1.6), 200], "board": [1.0, Vector3(1.8, 2, .4), 90], "arbor": [1.9, Vector3(3.0, 2.4, 2.0), 120], "hedge": [1.3, Vector3(2.4, 1.0, .8), 120], "bed": [1.9, Vector3(3.6, .4, 1.6), 120], "flag": [.3, Vector3(.3, 5, .3), 200],
	"saw": [1.6, Vector3(2.6, 1, 2.4), 90], "net": [1.6, Vector3(3.0, 1.8, .4), 90], "fish": [1.1, Vector3(1.8, 1, .9), 90],
}
const SPREAD := {"crates": 3, "barrels": 1, "sacks": 1, "wood": 2, "planter": 4, "urn": 4, "sprig": 3, "garden": 6, "line": 4, "dye": 4, "shed": 3, "tent": 3, "butt": 2, "wagon": 3, "barrow": 3, "stone": 4, "statue": 2, "board": 1, "arbor": 2, "bed": 4, "flag": 3}

func run(town: Town) -> void:
	t = town; rr.seed = 90; _survey(); t.kit.begin("fill")
	_landmarks(); _squares(); _plaza(); _wall_street(); _avenues(); _rings(); _quay(); _pockets(); _build()
	_canal(); _critters()

# ---------------------------------------------------------------- what is already there
func _mark(x: float, z: float, r: float) -> void:
	var k := Vector2i(floori(x / CELL), floori(z / CELL)); if not _used.has(k): _used[k] = []
	_used[k].append(Vector3(x, z, r))
func _block(c: Vector3, w: float, d: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw); var nx := maxi(1, ceili(w / 1.6)); var nz := maxi(1, ceili(d / 1.6))
	for i in nx: for j in nz: var p := c + b * Vector3(-w / 2 + (i + .5) * w / nx, 0, -d / 2 + (j + .5) * d / nz); _mark(p.x, p.z, maxf(w / nx, d / nz) * .62)
func _survey() -> void:
	for room in t.kit.rooms:
		for b in room.get_children():
			if b is Loose: _mark(b.position.x, b.position.z, .6); continue
			if not b is StaticBody3D or b.collision_layer & 65 == 0: continue
			for c in b.get_children():
				if not c is CollisionShape3D or not c.shape is BoxShape3D: continue
				var s: Vector3 = c.shape.size; if s.x > 60 or c.position.y - s.y / 2 > 2.2: continue
				_block(c.position, s.x, s.z, c.rotation.y)
	for h in t.homes: var b := Basis(Vector3.UP, h[1]); for k in 3: var p: Vector3 = h[0] + b * Vector3(0, 0, k * .7); _mark(p.x, p.z, .9)
	for id in t.doors: _block(t.doors[id].c, t.doors[id].w, t.doors[id].d, t.doors[id].yaw)      # nobody stacks crates on a shop floor
	for id in t.doors: var d: Dictionary = t.doors[id]; for k in 5: var p: Vector3 = d.door.lerp(d.out, .5 + k * .35); _mark(p.x, p.z, 1.3)
	for q in t.stalls: var b := Basis(Vector3.UP, q[1]); for x in [-1, 0, 1]: var p: Vector3 = q[0] + b * Vector3(x, 0, 1.8); _mark(p.x, p.z, .9)
	for q in t.benches: var p: Vector3 = q[0] + Basis(Vector3.UP, q[1]) * Vector3(0, 0, .8); _mark(p.x, p.z, .8)
	for q in [Vector3(-26, 0, 22), Vector3(-54, 0, -99)]: _mark(q.x, q.z, 8.5)
## Is there room here, clear of the lanes people walk and of everything already placed?
func room(p: Vector3, r: float) -> bool:
	var L := Vector2(p.x, p.z).length()
	if L > 149.6 - r * .4 or L < 20.5 + r: return false
	for lane in Streets.RINGS: if absf(L - lane) < r + .85: return false
	if absf(L - 54.8) < 5.4 + r: return false
	for i in 8:
		var d := Vector3(sin(TAU * i / 8), 0, cos(TAU * i / 8)); var along := p.dot(d); if along > 0 and absf(p.cross(d).y) < r + (2.6 if i % 2 == 0 else 1.5): return false
	if absf(p.x) < 31.5 and p.z < -95.0: return false
	var k := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for i in range(-1, 2): for j in range(-1, 2):
		for q: Vector3 in _used.get(k + Vector2i(i, j), []): if Vector2(q.x - p.x, q.y - p.z).length() < q.z + r: return false
	return true
func put(k: String, p: Vector3, yaw: float, force := false) -> bool:
	var r: float = KIND[k][0]
	if not force and not room(p, r): return false
	_mark(p.x, p.z, r); var key := [k, rr.randi() % int(SPREAD.get(k, 1))]; if not _sets.has(key): _sets[key] = []
	_sets[key].append(Transform3D(Basis(Vector3.UP, yaw), p)); return true
func any(ks: Array, p: Vector3, yaw: float) -> bool: return put(ks[rr.randi() % ks.size()], p, yaw)
func at(r: float, a: float, y := 0.0) -> Vector3: return CityParts.at(r, a, y)

# ---------------------------------------------------------------- quarters
## What people do in each eighth of the city, starting from the south and going toward the east.
const TRADE := [
	["wagon", "crates", "sacks", "barrels", "shed", "crates", "barrow"], ["garden", "coop", "hive", "barrow", "garden", "shed", "trough"], ["wood", "saw", "shed", "wood", "crates", "barrow"], ["wagon", "sacks", "barrels", "shed", "trough", "crates"],
	["hedge", "urn", "bed", "hedge", "flag"], ["tent", "butt", "crates", "tent", "barrels", "flag", "wood"], ["dye", "line", "barrels", "dye", "shed", "line"], ["garden", "arbor", "hive", "line", "bed", "coop", "barrow"]]
func trade(a: float) -> Array: return TRADE[posmod(roundi(a / (TAU / 8)), 8)]
func _wall_street() -> void:
	var a := 0.0
	while a < TAU: # against the wall
		var ks := trade(a); var k: String = ks[rr.randi() % ks.size()]; if k in ["garden", "bed", "hedge", "tent"] and rr.randf() < .3: k = ["crates", "barrels", "wood", "barrow"][rr.randi() % 4]
		var p := at(148.4 if k in ["crates", "barrels", "sacks", "butt", "flag", "hedge", "hive", "barrow", "urn", "trough"] else 147.9, a); var near_gate := false; var near_stair := absf(wrapf(a - PI / 4, -PI / 4, PI / 4)) * 150 < 14.5
		for i in 4: if absf(wrapf(a - PI / 2 * i, -PI, PI)) * 150 < 9.5: near_gate = true
		if not near_gate and not near_stair and not _hit(p, KIND[k][0] * .8): put(k, p, a + PI + (PI / 2 if k in ["wagon", "barrow"] else 0.0), true)
		a += (KIND[k][0] * 2.0 + rr.randf_range(.3, 1.4)) / 148.0
	a = 0.0
	while a < TAU: # and behind the last row of houses
		var ks := trade(a); any(ks if rr.randf() < .5 else ["garden", "line", "wood", "planter", "barrels", "coop"], at(141.7 - rr.randf() * .8, a), a); a += rr.randf_range(2.6, 4.6) / 141.0
func _hit(p: Vector3, r: float) -> bool:
	var k := Vector2i(floori(p.x / CELL), floori(p.z / CELL)); var wall := Vector2(p.x, p.z).length()
	for i in range(-1, 2): for j in range(-1, 2):
		for q: Vector3 in _used.get(k + Vector2i(i, j), []): if Vector2(q.x, q.y).length() < wall + .9 and Vector2(q.x - p.x, q.y - p.z).length() < q.z + r: return true
	return false
func _avenues() -> void:
	for i in 8:
		var a := TAU * i / 8; var b := Basis(Vector3.UP, a); var r := 64.0
		while r < 142.0:
			for s in [-1.0, 1.0]:
				var side: float = s * rr.randf_range(5.9, 6.9) if i % 2 == 0 else s * rr.randf_range(4.6, 6.8); var p: Vector3 = b * Vector3(side, 0, r)
				if i == 4: any(["urn", "hedge", "flag", "bed"], p, a + PI / 2 * s)
				else: any(["planter", "planter", "urn", "barrels", "table", "crates", "planter", "sacks", "board"] if i % 2 == 0 else ["planter", "urn", "planter", "hedge", "table", "barrels"], p, a + PI / 2 * -s)
			r += rr.randf_range(2.4, 4.2)
func _rings() -> void:
	for r: float in [90.3, 117.3]:
		for s in [-1.0, 1.0]:
			var a := 0.0
			while a < TAU:
				var ks := trade(a); any(["planter", "urn", "barrels", "planter", "table", "crates", "trough", "sacks"] if rr.randf() < .6 else ks, at(r + s * rr.randf_range(3.0, 4.0), a), a + (PI if s > 0 else 0.0)); a += rr.randf_range(2.0, 4.4) / r
		# washing and pennants across the lane
		var tm := TownMesh.new(); var cols := [Color("d9574a"), Color("f3c44f"), Color("4d86c6"), Color("f7f3ea"), Color("6fae52")]
		for i in 40:
			var a := TAU * (i + .5) / 40; if absf(wrapf(a, -PI / 8, PI / 8)) * r < 13.0: continue
			var u := at(r - 4.9, a, 5.6); var v := at(r + 4.9, a + .03, 5.7); var cloth := i % 3 == 0
			for k in 12:
				var f0 := k / 12.0; var f1 := (k + 1) / 12.0; var p := u.lerp(v, f0) - Vector3(0, sin(PI * f0) * .8, 0); var q := u.lerp(v, f1) - Vector3(0, sin(PI * f1) * .8, 0); var c: Color = cols[(k + i) % 5]
				for up in [-1.0, 1.0]:
					var n: Vector3 = (q - p).cross(Vector3.UP).normalized() * up; tm.quad(p, q, q - Vector3(0, .03, 0), p - Vector3(0, .03, 0), Color("6b5240"), n)
					if not cloth: tm.tri(p.lerp(q, .1), p.lerp(q, .9), (p + q) / 2 - Vector3(0, .55, 0), c, n)
					elif k % 2 and k < 11: tm.quad(p, q, q - Vector3(0, .8 + (k % 3) * .2, 0), p - Vector3(0, .8 + (k % 3) * .2, 0), c.lightened(.2), n)
		t._mesh(tm.done(), null, Vector3.ZERO, false)
func _quay() -> void:
	var a := 0.0
	while a < TAU:
		any(["net", "fish", "barrels", "crates", "planter", "urn", "planter", "table"], at(61.9, a), a); any(["planter", "crates", "barrels", "urn", "table", "sacks"], at(68.4, a + .02), a + PI); a += rr.randf_range(3.4, 6.0) / 62.0
func _plaza() -> void:
	for i in 8:
		var a := TAU * (i + .5) / 8; put("statue", at(33.0, a), a + PI); for s in [-1.0, 1.0]: put("bed", at(33.0, a + s * .13), a + s * .13); put("urn", at(31.8, a + s * .22), a)
	for i in 32: var a := TAU * (i + .5) / 32; any(["bed", "planter", "urn"], at(43.2, a), a)
	for i in 4: var a := PI / 2 * i; for s in [-1.0, 1.0]: for r in [25.0, 31.0, 37.0]: put("flag", at(r, a) + Basis(Vector3.UP, a) * Vector3(s * 4.4, 0, 0), a + (PI if s > 0 else 0.0), true)
	for q in [[24.6, .62], [24.6, -.62], [36.0, .95], [36.0, 2.2], [36.0, -2.2], [25.0, 2.6], [25.0, -2.6]]: var p := at(q[0], q[1]); if room(p, 1.9): _mark(p.x, p.z, 1.9); t._stall(p, q[1] + PI, [Color("d9574a"), Color("4d86c6"), Color("e9b13f"), Color("6fae52")][rr.randi() % 4])
	for i in 60: any(["planter", "urn", "table", "board"], at(rr.randf_range(24.6, 44.0), rr.randf() * TAU), rr.randf() * TAU)

func _squares() -> void:
	# south-east: the clock square and its flower market
	var c := Vector3(72, 0, 72); for i in 5: var a := TAU * i / 5 + .5; var p := c + at(11.5, a); if room(p, 1.8): _mark(p.x, p.z, 1.9); t._stall(p, a + PI, [Color("e2607a"), Color("8f7ae0"), Color("f2c14e")][i % 3])
	for i in 12: var a := TAU * i / 12; any(["bed", "planter", "urn", "bed"], c + at(7.0 + (i % 3) * 2.6, a), a)
	# south-west: the orchard
	c = Vector3(-74, 0, 76); for i in 5: for j in 4: var p := c + Vector3(-9 + i * 4.5, 0, -8 + j * 5.0); if room(p, 1.0): _mark(p.x, p.z, 1.0); t._tree(p, i * 3 + j, 1.0)
	for i in 14: any(["hive", "garden", "arbor", "barrow", "crates"], c + at(rr.randf_range(4, 14), rr.randf() * TAU), rr.randf() * TAU)
	# west: the temple's quiet ground
	for s in [-1.0, 1.0]: for i in 7: for j in 3: put("stone", Vector3(-116 + i * 2.6, 0, s * (12.5 + j * 2.7)), 0.0 if s < 0 else PI)
	for i in 10: any(["bed", "urn", "hedge", "arbor"], Vector3(-84, 0, 0) + at(rr.randf_range(6, 13), rr.randf() * TAU), rr.randf() * TAU)
	# east: the rest of the market
	c = Vector3(100, 0, 0); for i in 16: var a := TAU * i / 16; any(["crates", "barrels", "sacks", "wagon", "table"], c + at(rr.randf_range(17.5, 24.0), a), a)
	for i in 4: var p := c + Vector3(-9.0 + i * 6.0, 0, 5.2); if room(p, 1.8): _mark(p.x, p.z, 2.0); t._stall(p, 0.0 if i % 2 else PI, [Color("3f9a94"), Color("b05a8c"), Color("d9574a"), Color("4d86c6")][i])
	# north-west: the watch drills here
	for i in 5: put("tent", Vector3(-84 + i * 4.8, 0, -116 - i * 3.4), .7)
	for i in 5: put("butt", Vector3(-66 + i * 2.1, 0, -126), 0.0)
	for i in 16: any(["barrels", "crates", "wood", "flag", "table"], Vector3(-66, 0, -112) + at(rr.randf_range(3, 20), rr.randf() * TAU), rr.randf() * TAU)

func _set_piece(m: Mesh, p: Vector3, yaw: float, block: Vector3, r: float) -> MeshInstance3D:
	_mark(p.x, p.z, r); _block(p, block.x, block.z, yaw); t.map_boxes.append([p, block.x, block.z, [yaw, Color("b98a5c")]]); return t._furn(m, p, yaw, block)
func _landmarks() -> void:
	# a windmill on the north-east side, turning
	var p := Vector3(76, 0, -92)
	if true:
		_set_piece(FillMesh.mill(), p, atan2(-p.x, -p.z), Vector3(8.0, 11, 8.0), 5.4); var s := MeshInstance3D.new(); s.mesh = FillMesh.sails(); s.set_meta("spin", .5); t.kit.room.add_child(s); var yaw := atan2(-p.x, -p.z); s.position = p + Basis(Vector3.UP, yaw) * Vector3(0, 10.6, 4.2); s.rotation.y = yaw; t._sails = s
	_set_piece(FillMesh.clock(), Vector3(72, 0, 72) + Vector3(-3.6, 0, 7.8), PI * 1.25, Vector3(5, 13, 5), 3.6)
	_set_piece(FillMesh.stage_(), Vector3(41, 0, -101), 5.5, Vector3(9, 6, 5), 5.4); for i in 3: for j in 3: var q := Vector3(41, 0, -101) + Basis(Vector3.UP, 5.5) * Vector3(-3 + j * 3, 0, 6.5 + i * 2.2); if room(q, 1.0): _mark(q.x, q.z, 1.1); t._bench(q, 5.5 + PI)
	_set_piece(FillMesh.granary(), Vector3(-95, 0, 78), PI / 2, Vector3(8, 7, 6), 5.4)
	for i in 4: var a := PI / 4 + PI / 2 * i; var m := FillMesh.gate_arch([Color("4d6cae"), Color("6f9a83"), Color("b5544a"), Color("8a5a62")][i]); var g := at(69.4, a); t._mesh(m, null, g, true, a); for s in [-1.0, 1.0]: var q := g + Basis(Vector3.UP, a) * Vector3(s * 5.4, 0, 0); t._post(q, .6, 5.2); _mark(q.x, q.z, .8)
	for i in 4: t._sign(["Clock Square", "Mill Quarter", "The Green", "The Orchard"][i].to_upper(), at(68.0, PI / 4 + PI / 2 * i, 7.0) + Vector3.ZERO, rad_to_deg(PI / 4 + PI / 2 * i) + 180, 110); t._sign(["Clock Square", "Mill Quarter", "The Green", "The Orchard"][i].to_upper(), at(69.6, PI / 4 + PI / 2 * i, 7.0), rad_to_deg(PI / 4 + PI / 2 * i), 110)

## Whatever is still bare after all that.
func _pockets() -> void:
	for i in 5200:
		var a := rr.randf() * TAU; var p := at(sqrt(rr.randf_range(62.0 * 62.0, 147.0 * 147.0)), a)
		if room(p, 3.4): t._tree(p, rr.randi() % 6, rr.randf_range(1.1, 1.5)); _mark(p.x, p.z, .9); var y := rr.randf() * TAU; for k in 4: any(["planter", "bed", "table", "arbor", "garden"], p + at(2.9, y + k * PI / 2), y + k * PI / 2)
		elif room(p, 2.5): any(["garden", "line", "arbor", "shed", "wagon"], p, a + (PI if rr.randf() < .5 else 0.0))
		elif room(p, 1.4): any(["planter", "barrels", "crates", "barrow", "wood", "sacks", "trough"], p, a + PI / 2 * (rr.randi() % 4))
		elif i % 2 and room(p, .7): any(["urn", "urn", "hive"] if roundi(a / (TAU / 8)) in [1, 7] else ["urn", "sprig"], p, a)

func _build() -> void:
	var q := int(Settings.v.quality)
	for key in _sets:
		var k: String = key[0]; var m := FillMesh.make(k, key[1]); var d: Array = KIND[k]
		if t.real_front and RealAvenue.SWAP.has(k): # the avenue draws these itself, from scans; its own solids go with them
			var here := func(xf: Transform3D) -> bool: return RealAvenue.AREA.has_point(Vector2(xf.origin.x, xf.origin.z))
			t.real_props.append([k, _sets[key].filter(here)]); _sets[key] = _sets[key].filter(func(xf: Transform3D) -> bool: return not here.call(xf)); if _sets[key].is_empty(): continue
		var by := {}    # in patches, so what is out of sight is not drawn
		for xf: Transform3D in _sets[key]:
			var c := Vector2i(floori(xf.origin.x / 50.0), floori(xf.origin.z / 50.0))
			if not by.has(c): by[c] = []
			by[c].append(xf)
		for c in by:
			var o := Vector3((c.x + .5) * 50.0, 0, (c.y + .5) * 50.0); var xs := []; for xf: Transform3D in by[c]: xs.append(Transform3D(xf.basis, xf.origin - o))
			var mi := t._multi(m, xs, d[0] > .85 and q > 0); mi.position = o; mi.visibility_range_end = float(d[2]) * [.7, .9, 1.1][q] + 36.0
		for xf: Transform3D in _sets[key]:
			if k == "flag": t._post(xf.origin, .10, 5.0); continue
			t.kit.fine(m, xf)
			if k in ["shed", "tent", "arbor", "dye"]: t.kit.view(m, xf)
			t.kit.plan(xf.origin + Vector3(0, d[1].y / 2, 0), d[1], Vector3(0, xf.basis.get_euler().y, 0))
	t.set_meta("filled", _sets)

# ---------------------------------------------------------------- water and small lives
func _canal() -> void:
	var by := [[], [], [], []]
	for i in 26:
		var a := TAU * (i + rr.randf() * .5) / 26; if absf(wrapf(a, -PI / 4, PI / 4)) * 55 < 7.5: continue
		by[i % 4].append(Transform3D(Basis(Vector3.UP, a + PI / 2 + rr.randf_range(-.12, .12)), at(57.4 if i % 2 else 52.3, a, -1.16)))
	for v in 4: t._multi(FillMesh.make("boat", v), by[v])
func _critters() -> void:
	var cr := Critters.new(); t.kit.room.add_child(cr); cr.fill(t, self)
