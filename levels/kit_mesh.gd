class_name KitMesh
extends RefCounted
## Builds one mesh with a surface for each material. Texture size is real: a brick is a brick on every wall, however big the wall.
## Vertex colour carries the paint in rgb and how clean the spot is in a (1 clean, 0 filthy).

## How many metres one repeat of each scan covers. The roof is laid by hand: see StreetKit._slope.
const SIZE := {"plaster": 2.0, "timber": .9, "stone": 1.5, "roof": 2.0, "cobble": 2.0, "slab": 1.5, "plank": .9, "cloth": .8, "metal": 1.0, "glass": 1.0, "leaf": 1.0, "shade": 1.0, "clear": 1.0}
var s := {}
var indoors := false                   ## under a roof: no rain or snow on it
var plain := false                     ## the version seen from down the street: same shapes and colours, square edges and rounder numbers
var xf := Transform3D()                ## where the piece being made stands in the building

func _of(k: String) -> Array:
	if not s.has(k): s[k] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	return s[k]
## a, b, c, d go round the edge. `out` is the side it is seen from, `along` the way the grain runs, w the cleanness at each corner.
func quad(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, w := [1.0, 1.0, 1.0, 1.0], along := Vector3.ZERO, uv := [], uv2 := Vector2.ZERO) -> void:
	var o := _of(k); a = xf * a; b = xf * b; c = xf * c; d = xf * d; out = xf.basis * out; var n := (c - a).cross(d - b).normalized()
	if n.dot(out) < 0: n = -n
	var u := (xf.basis * along) if along != Vector3.ZERO else (Vector3.UP.cross(n) if absf(n.y) < .9 else xf.basis.x); u = (u - n * u.dot(n)).normalized()
	if along != Vector3.ZERO and k in ["timber", "plank"]: u = u.cross(n)     # these scans have their grain up and down the picture
	var v := n.cross(u); var z: float = SIZE[k]; var p := [a, b, c, d]
	var flip := (c - a).cross(b - a).dot(n) < 0
	var n0: int = o[0].size(); o[6].append_array([n0, n0 + 2, n0 + 1, n0, n0 + 3, n0 + 2] if flip else [n0, n0 + 1, n0 + 2, n0, n0 + 2, n0 + 3])      # four corners, two triangles
	for i in 4:
		var q: Vector3 = p[i]; o[0].append(q); o[1].append(n); o[2].append_array([u.x, u.y, u.z, 1.0]); o[3].append(Color(col, w[i])); o[4].append(uv[i] if not uv.is_empty() else Vector2(q.dot(u), -q.dot(v)) / z); o[5].append(uv2 if k in ["glass", "clear"] else Vector2(1.0 if indoors else 0.0, 0))
func tri(k: String, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color, w := [1.0, 1.0, 1.0]) -> void: quad(k, a, b, c, c, out, col, [w[0], w[1], w[2], w[2]])

## A block with its edges taken off, as anything old has. The cut edge is paler where hands and carts have rubbed it.
func block(k: String, c: Vector3, size: Vector3, col: Color, bev := .015, clean := 1.0, turn := Basis()) -> void:
	var h := size / 2; var g := Vector3.ZERO; g[size.max_axis_index()] = 1.0; g = turn * g; bev = 0.0 if plain else minf(bev, h[size.min_axis_index()] * .5); var w := [clean, clean, clean, clean]; var edge := col.lightened(.16)
	for ax in 3:
		var bx := (ax + 1) % 3; var cx := (ax + 2) % 3
		for q in [-1.0, 1.0]:
			var f := func(x: float, y: float) -> Vector3: var p := Vector3.ZERO; p[ax] = q * h[ax]; p[bx] = x * (h[bx] - bev); p[cx] = y * (h[cx] - bev); return c + turn * p
			var n := Vector3.ZERO; n[ax] = q; quad(k, f.call(-1, -1), f.call(1, -1), f.call(1, 1), f.call(-1, 1), turn * n, col, w, g if absf((turn * n).dot(g)) < .5 else Vector3.ZERO)
			if bev <= 0: continue
			for r in [-1.0, 1.0]: # the edge between this face and the next axis
				var e := func(on: bool, y: float) -> Vector3: var p := Vector3.ZERO; p[ax] = q * (h[ax] if on else h[ax] - bev); p[bx] = r * (h[bx] - bev if on else h[bx]); p[cx] = y * (h[cx] - bev); return c + turn * p
				var m := Vector3.ZERO; m[ax] = q; m[bx] = r; quad(k, e.call(true, -1), e.call(true, 1), e.call(false, 1), e.call(false, -1), turn * m, edge, w, g if absf((turn * m).dot(g)) < .5 else Vector3.ZERO)
## A beam from one point to another, so wide and so deep. `face` is the way its flat side looks.
func beam(k: String, a: Vector3, b: Vector3, wide: float, deep: float, col: Color, face := Vector3.BACK, bev := .015, clean := 1.0) -> void:
	var y := (b - a).normalized(); var x := y.cross(face).normalized(); block(k, (a + b) / 2, Vector3(wide, a.distance_to(b), deep), col, bev, clean, Basis(x, y, x.cross(y)))
## Part of a tube from one point to another: a0 to a1 round it, starting from `side`. Gutters, pipes, ridge tiles.
func tube(k: String, a: Vector3, b: Vector3, r: float, col: Color, side := Vector3.RIGHT, a0 := 0.0, a1 := TAU, n := 8, clean := 1.0, inside := false, r2 := -1.0) -> void:
	var y := (b - a).normalized(); var x := (side - y * side.dot(y)).normalized(); var z := x.cross(y); var w := [clean, clean, clean, clean]
	if r2 < 0: r2 = r
	if plain: n = maxi(3, n / 2); inside = false
	for i in n:
		var t := lerpf(a0, a1, float(i) / n); var u := lerpf(a0, a1, float(i + 1) / n); var p := x * cos(t) + z * sin(t); var q := x * cos(u) + z * sin(u)
		quad(k, a + p * r, a + q * r, b + q * r2, b + p * r2, p + q, col, w, y)
		if inside: quad(k, a + p * r * .9, a + q * r * .9, b + q * r2 * .9, b + p * r2 * .9, -p - q, col.darkened(.3), [.5, .5, .5, .5], y)

## A flat wall standing on y = y0, looking along +Z, from x0 to x1, with holes cut in it. Each hole is a Rect2 and gets the thickness of the wall round its edge.
## `dirt` says how clean the wall is at a height.
func wall(k: String, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, holes: Array, deep: float, dirt: Callable) -> void:
	var xs := [x0, x1]; var ys := [y0, y1]
	for h: Rect2 in holes: xs.append_array([h.position.x, h.end.x]); ys.append_array([h.position.y, h.end.y])
	for y in [y0 + .3, y0 + .9, y1 - .35]: ys.append(y)
	var m := ceili((x1 - x0) / 1.6); for i in range(1, m): xs.append(lerpf(x0, x1, float(i) / m))
	xs.sort(); ys.sort(); var B := Vector3.BACK
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < .001: continue
		for j in ys.size() - 1:
			if ys[j + 1] - ys[j] < .001: continue
			var mid := Vector2((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2)
			if holes.any(func(h: Rect2) -> bool: return h.has_point(mid)): continue
			var lo: float = dirt.call(ys[j]); var hi: float = dirt.call(ys[j + 1]); quad(k, Vector3(xs[i], ys[j], z), Vector3(xs[i + 1], ys[j], z), Vector3(xs[i + 1], ys[j + 1], z), Vector3(xs[i], ys[j + 1], z), B, col, [lo, lo, hi, hi])
	for h: Rect2 in holes:
		var a := h.position; var b := h.end; var w := [.8, .8, .6, .6]
		quad(k, Vector3(a.x, a.y, z), Vector3(a.x, b.y, z), Vector3(a.x, b.y, z - deep), Vector3(a.x, a.y, z - deep), Vector3.RIGHT, col, w); quad(k, Vector3(b.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, z - deep), Vector3(b.x, a.y, z - deep), Vector3.LEFT, col, w)
		quad(k, Vector3(a.x, b.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, z - deep), Vector3(a.x, b.y, z - deep), Vector3.DOWN, col, w); quad(k, Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), Vector3(b.x, a.y, z - deep), Vector3(a.x, a.y, z - deep), Vector3.UP, col, w)

func done(mats: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in s:
		if not mats.has(k): continue      # "shade" is for shadows only
		var o: Array = s[k]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = o[0]; a[Mesh.ARRAY_NORMAL] = o[1]; a[Mesh.ARRAY_TANGENT] = o[2]; a[Mesh.ARRAY_COLOR] = o[3]; a[Mesh.ARRAY_TEX_UV] = o[4]; a[Mesh.ARRAY_TEX_UV2] = o[5]; a[Mesh.ARRAY_INDEX] = o[6]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, mats[k]); m.surface_set_name(m.get_surface_count() - 1, k)
	return m
## The same shapes as one bare surface, for casting a shadow and nothing else.
func shade(only: Array) -> ArrayMesh:
	var v := PackedVector3Array(); var ix := PackedInt32Array()
	for k in only:
		if not s.has(k): continue
		var from := v.size(); v.append_array(s[k][0]); for i: int in s[k][6]: ix.append(from + i)
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = ix; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
