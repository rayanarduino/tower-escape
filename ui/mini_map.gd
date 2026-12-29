class_name MiniMap
extends Control
## The round map in the corner, and the big one in the menu. In town it is drawn once from the real streets; in the Tower it fills in as you walk.
const R := 84.0
var w: Floor1; var big := false; var zoom := 1.0
static var _tex: Dictionary = {}     ## town map picture, kept between visits
static var _seen: Dictionary = {}    ## rooms walked, by climb
static var SPAN := 316.0             ## metres across the town picture

static func key() -> String: return "%s:%s" % [Game.slot, Game.profile.trial.seed] if Game.in_trial() else "town"
func _init(world: Floor1 = null, large := false) -> void: w = world; big = large; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = false
func _process(_dt: float) -> void:
	if not is_instance_valid(w) or w.player == null: return
	if not w.hub_mode: _walk()
	if not big or Engine.get_process_frames() % 6 == 0: queue_redraw()

## A room is on the map once you have set foot in it, and not before. Secret rooms keep their secret.
## On the large map a click sets a pin, and a click on the pin takes it away.
func _gui_input(e: InputEvent) -> void:
	if not big or not w is CityParts or not (e is InputEventMouseButton) or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	var v: Vector2 = (e.position - size / 2) / (minf(size.x, size.y) / wide()); if v.length() > wide() * .47: return
	var p := Vector3(v.x, 0, v.y); var t: Variant = w; t.set_pin(null if t.pin != null and t.pin.distance_to(p) < 7.0 else p); queue_redraw(); accept_event()
func _walk() -> void:
	var k := key()
	if not _seen.has(k): _seen = {k: {}}
	var p := Vector2(w.player.global_position.x, w.player.global_position.z); var s: Dictionary = _seen[k]
	for i in w.kit.map_rects.size(): if not s.has(i) and (w.kit.map_rects[i] as Rect2).grow(.3).has_point(p): s[i] = true

func _draw() -> void:
	if not is_instance_valid(w) or w.player == null: return
	if w is SliceStreet: return
	if w.hub_mode: _town()
	else: _tower()

## Turns a place in the world into a place on the little map: up is wherever the camera looks.
func _to(p: Vector3, scale_: float) -> Vector2:
	var d := Vector2(p.x - w.player.global_position.x, p.z - w.player.global_position.z); return d.rotated(w.cam.yaw) * scale_
func _town() -> void:
	var t: Texture2D = _tex.get(place()); var c := size / 2; var px := R * 2.0 / 110.0 * zoom       # 110 m across
	if big:
		var S := minf(size.x, size.y); if t: draw_texture_rect(t, Rect2(c - Vector2(S, S) / 2, Vector2(S, S)), false)
		var k := S / wide(); for q in marks(): _icon(c + Vector2(q[1].x, q[1].z) * k, q[0], 1.15)
		var f := UI.font("ui_bold")
		for q in (w.map_names if w is FarCity else names()): var at: Vector2 = c + q[1] * k; var tw := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; draw_string_outline(f, at - Vector2(tw / 2, -5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(.05, .04, .03, .85)); draw_string(f, at - Vector2(tw / 2, -5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.BONE)
		var tn: Variant = w; var people: Array = w.folk if w is FarCity else (tn.crowd.folk if tn.crowd and tn.crowd.ready_ else [])
		for fp in people: if fp.who != "" and Jobs.with(fp.who) != "" and fp.visible: var gp := c + Vector2(fp.global_position.x, fp.global_position.z) * k; for q in [[7.0, Color(.05, .04, .03, .9)], [5.0, UI.GOLD]]: draw_colored_polygon(PackedVector2Array([gp + Vector2(0, -q[0] * 1.3), gp + Vector2(q[0], 0), gp + Vector2(0, q[0] * 1.3), gp + Vector2(-q[0], 0)]), q[1])
		if tn.pin != null: var pn := c + Vector2(tn.pin.x, tn.pin.z) * k; draw_circle(pn, 13, Color(1, .32, .22, .25)); draw_line(pn, pn + Vector2(0, -20), Color(.98, .95, .88), 2.5, true); draw_circle(pn + Vector2(0, -21), 6.5, Color(1, .32, .22)); draw_circle(pn + Vector2(0, -21), 2.4, Color.WHITE)
		var pp := w.player.global_position; _me(c + Vector2(pp.x, pp.z) * k, PI - w.player.facing, 1.3); return
	draw_circle(c, R + 3, Color(.03, .028, .025, .85))
	if t: # a disc cut from the picture
		var n := 40; var pts := PackedVector2Array(); var uv := PackedVector2Array(); var o := Vector2(w.player.global_position.x, w.player.global_position.z)
		for i in n: var v := Vector2.from_angle(TAU * i / n) * R; pts.append(c + v); uv.append((o + (v / px).rotated(-w.cam.yaw)) / wide() + Vector2(.5, .5))
		draw_colored_polygon(pts, Color.WHITE, uv, t)
	for q in marks():
		var v := _to(q[1], px); if v.length() < R - 6: _icon(c + v, q[0], .82)
	_finish(c, px)
func _tower() -> void:
	var c := size / 2; var s: Dictionary = _seen.get(key(), {}); var px := R * 2.0 / 46.0 * zoom; var o := Vector2(w.player.global_position.x, w.player.global_position.z); var rot := w.cam.yaw; var lim := R
	if big: # fit everything seen, north up
		var box := Rect2(o, Vector2.ZERO); for i in s: box = box.merge(w.kit.map_rects[i])
		box = box.grow(3.0); px = minf(size.x / box.size.x, size.y / box.size.y); o = box.get_center(); rot = 0.0; lim = 1e9
	else: draw_circle(c, R + 3, Color(.03, .028, .025, .85))
	for pass_ in 2:
		for i in s:
			var r: Rect2 = w.kit.map_rects[i]; r = r.grow(.35 if pass_ == 0 else 0.0); var pg := PackedVector2Array()
			for q in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]: pg.append((q - o).rotated(rot) * px)
			if not big: pg = _clip(pg, lim)
			if pg.size() > 2:
				var moved := PackedVector2Array(); for v in pg: moved.append(c + v)
				draw_colored_polygon(moved, Color(.93, .80, .42, .9) if pass_ == 0 else Color(.24, .225, .21))
	if _uses.is_empty() or Engine.get_process_frames() % 40 == 0: _uses = w.kit.find_children("*", "Interactable", true, false)
	_uses = _uses.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	for u: Interactable in _uses:
		if not u.enabled or not _in_seen(u.global_position, s): continue
		var v := (Vector2(u.global_position.x, u.global_position.z) - o).rotated(rot) * px; if v.length() < lim - 5: draw_circle(c + v, 3.0, Color("8fd0ff"))
	for e in w.enemies:
		if not is_instance_valid(e) or e.dead or not e.aware(): continue
		var v := (Vector2(e.global_position.x, e.global_position.z) - o).rotated(rot) * px; if v.length() < lim - 4: draw_circle(c + v, 5.5 if e.boss else 3.6, Color(.05, .02, .02)); draw_circle(c + v, 4.4 if e.boss else 2.7, Color("ff5a48"))
	if big: var m := (Vector2(w.player.global_position.x, w.player.global_position.z) - o) * px; _me(c + m, PI - w.player.facing, 1.3); return
	_finish(c, px)
var _uses: Array = []
func _in_seen(p: Vector3, s: Dictionary) -> bool:
	for i in s: if (w.kit.map_rects[i] as Rect2).grow(.6).has_point(Vector2(p.x, p.z)): return true
	return false
## Keeps a shape inside the round window.
func _clip(pg: PackedVector2Array, lim: float) -> PackedVector2Array:
	if _disc.is_empty(): for i in 40: _disc.append(Vector2.from_angle(TAU * i / 40) * lim)
	var o := Geometry2D.intersect_polygons(pg, _disc); return tidy(o[0]) if not o.is_empty() else PackedVector2Array()
## Drops doubled corners, and slivers too thin to be a shape at all.
static func tidy(pg: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var area := 0.0
	for v in pg: if o.is_empty() or o[-1].distance_to(v) > .4: o.append(v)
	if o.size() > 1 and o[0].distance_to(o[-1]) <= .4: o.remove_at(o.size() - 1)
	for i in o.size(): area += o[i].cross(o[(i + 1) % o.size()])
	return o if o.size() > 2 and absf(area) > 3.0 else PackedVector2Array()
static var _disc := PackedVector2Array()

func _finish(c: Vector2, px: float) -> void:
	var g: Variant = w.goal()
	if g != null and Settings.v.marker:
		var v := _to(g, px); var out := v.length() > R - 9; if out: v = v.normalized() * (R - 9)
		var at := c + v; for q in [[7.5, Color(.05, .04, .03, .9)], [5.5, UI.EMBER]]: draw_colored_polygon(PackedVector2Array([at + Vector2(0, -q[0]), at + Vector2(q[0], 0), at + Vector2(0, q[0]), at + Vector2(-q[0], 0)]), q[1])
	draw_arc(c, R + 2, 0, TAU, 64, Color(UI.EMBER, .85), 2.0, true); draw_arc(c, R + 5.5, 0, TAU, 64, Color(.03, .028, .025, .7), 2.0, true)
	var nv := Vector2(0, -1).rotated(w.cam.yaw) * (R + 2); draw_circle(c + nv, 9, Color(.03, .028, .025, .95)); draw_arc(c + nv, 9, 0, TAU, 20, Color(UI.EMBER, .8), 1.3, true); draw_string(UI.font("ui_bold"), c + nv + Vector2(-10, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 13, UI.BONE)
	_me(c, w.cam.yaw + PI - w.player.facing, 1.0)
## You: an arrow that points where you face.
func _me(at: Vector2, a: float, k: float) -> void:
	var f := Vector2(0, -1).rotated(a); var s := f.orthogonal()
	for q in [[1.35, Color(.03, .03, .05, .95)], [1.0, Color.WHITE]]: var m: float = q[0] * k; draw_colored_polygon(PackedVector2Array([at + f * 9 * m, at + s * 6 * m - f * 6 * m, at - f * 2.5 * m, at - s * 6 * m - f * 6 * m]), q[1])

# ---------------------------------------------------------------- places
func place() -> String: return w.key if w is FarCity else "town"
func wide() -> float: return w.span if w is FarCity else SPAN
func marks() -> Array: return w.map_icons if w is FarCity else places(w as Town)
static func places(t: Town) -> Array:
	var o: Array = [["tower", Vector3(0, 0, Town.TOWER_R + 2)], ["mirror", Vector3(24, 0, 30)], ["yard", Vector3(-26, 0, 22)]]
	o.append(["board", Pastimes.BOARD]); o.append(["stage", Mummers.AT])
	for id in ["mara", "potion", "bakery", "inn", "smith", "armor", "guild"]: if t.doors.has(id): o.append([id, t.doors[id].c])
	return o
static func names() -> Array: return [["The Tower", Vector2(0, -6)], ["Castle Aldermere", Vector2(0, -122)], ["Market Square", Vector2(100, 8)], ["Temple of the Wish", Vector2(-106, 0)], ["The Green", Vector2(-72, -72)], ["Clock Square", Vector2(74, 78)], ["The Orchard", Vector2(-76, 82)], ["Mill Quarter", Vector2(76, -82)], ["South Gate", Vector2(0, 144)], ["City Watch", Vector2(-58, -110)], ["Stables", Vector2(56, -110)]]
const LEGEND := [["tower", "The Tower Door"], ["smith", "The Cinder Anvil: buy, sell and repair"], ["armor", "Hale and Daughter: armor"], ["mara", "Mara's Stores: weapons and supplies"], ["potion", "The Green Bottle: potions"], ["bakery", "Pell's Bakery: a meal before a climb"], ["inn", "The Last Lantern: meals"], ["guild", "Climbers' Guild: your record"], ["mirror", "The Mirror: strengths and titles"], ["yard", "Training yard"], ["board", "Notice board"], ["stage", "The players' stage"]]
func _icon(at: Vector2, k: String, s: float) -> void: icon(self, at, k, s)
static func icon(ci: CanvasItem, at: Vector2, k: String, s: float) -> void:
	var col: Color = {"tower": Color("4f9dff"), "smith": Color("e07a3c"), "armor": Color("9fb4c8"), "potion": Color("58b85a"), "bakery": Color("e2a04a"), "inn": Color("c98a3a"), "guild": Color("8f6ad0"), "mara": Color("4d86c6"), "mirror": Color("7cc6f2"), "yard": Color("c9a24e")}.get(k, UI.EMBER)
	ci.draw_circle(at, 10.5 * s, Color(.04, .035, .03, .95)); ci.draw_circle(at, 9.0 * s, col.darkened(.25)); var i := Color(1, .98, .92); var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * s
	match k:
		"tower": ci.draw_colored_polygon(PackedVector2Array([p.call(-3.5, 6), p.call(-3, -3), p.call(0, -7), p.call(3, -3), p.call(3.5, 6)]), i)
		"smith": ci.draw_rect(Rect2(p.call(-5, -3.5), Vector2(10, 3.4) * s), i); ci.draw_rect(Rect2(p.call(-1.6, 0), Vector2(3.2, 3) * s), i); ci.draw_rect(Rect2(p.call(-4, 3), Vector2(8, 2.2) * s), i)
		"armor": ci.draw_colored_polygon(PackedVector2Array([p.call(-4.6, -5), p.call(4.6, -5), p.call(4.2, 1.5), p.call(0, 6), p.call(-4.2, 1.5)]), i)
		"potion": ci.draw_circle(p.call(0, 2), 4.2 * s, i); ci.draw_rect(Rect2(p.call(-1.5, -6), Vector2(3, 5) * s), i)
		"bakery": ci.draw_circle(p.call(-2.6, .6), 3.2 * s, i); ci.draw_circle(p.call(2.6, .6), 3.2 * s, i); ci.draw_rect(Rect2(p.call(-3, -2.6), Vector2(6, 6.4) * s), i)
		"inn": ci.draw_rect(Rect2(p.call(-4, -4), Vector2(6, 9) * s), i); ci.draw_arc(p.call(2.4, .4), 2.6 * s, -PI / 2, PI / 2, 10, i, 1.6 * s)
		"guild": ci.draw_colored_polygon(PackedVector2Array([p.call(-3.6, -6), p.call(3.6, -6), p.call(3.6, 6), p.call(0, 3), p.call(-3.6, 6)]), i)
		"mara": ci.draw_circle(p.call(0, 1.6), 4.4 * s, i); ci.draw_colored_polygon(PackedVector2Array([p.call(-3, -5.6), p.call(3, -5.6), p.call(1.4, -2), p.call(-1.4, -2)]), i)
		"mirror": ci.draw_arc(at, 4.4 * s, 0, TAU, 20, i, 1.8 * s); ci.draw_line(p.call(-1.6, 1.8), p.call(1.8, -1.8), i, 1.3 * s)
		"board": ci.draw_rect(Rect2(p.call(-5, -5), Vector2(10, 7) * s), i); ci.draw_line(p.call(-3.4, 2), p.call(-3.4, 6), i, 1.6 * s); ci.draw_line(p.call(3.4, 2), p.call(3.4, 6), i, 1.6 * s)
		"stage": ci.draw_arc(p.call(0, -1), 4.6 * s, 0, PI, 14, i, 2.0 * s); ci.draw_circle(p.call(-2.6, -3.4), 1.3 * s, i); ci.draw_circle(p.call(2.6, -3.4), 1.3 * s, i)
		"yard": ci.draw_line(p.call(-4.4, 4.4), p.call(4.4, -4.4), i, 2 * s); ci.draw_line(p.call(4.4, 4.4), p.call(-4.4, -4.4), i, 2 * s)

# ---------------------------------------------------------------- the town picture
## Painted once from what was really built.
static func paint(t: CityParts) -> void:
	var id: String = t.key if t is FarCity else "town"
	if _tex.has(id) and is_instance_valid(_tex.get("vp_" + id)): return
	var vp := SubViewport.new(); vp.size = Vector2i(1024, 1024); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.transparent_bg = false; var c := Paper.new(); c.t = t; c.size = Vector2(1024, 1024); vp.add_child(c); t.add_child(vp); _tex[id] = vp.get_texture(); _tex["vp_" + id] = vp
class Paper extends Control:
	var t: CityParts
	func _draw() -> void:
		if t is FarCity: draw_rect(Rect2(0, 0, 1024, 1024), t.map_ground()); t.paint_map(self, 1024.0 / t.span, Vector2(512, 512)); return
		var k := 1024.0 / MiniMap.SPAN; var c := Vector2(512, 512); draw_rect(Rect2(0, 0, 1024, 1024), Color("7f9a5c")); draw_circle(c, 156 * k, Color("6f675c")); draw_circle(c, 150 * k, Color("c9bfa8")); draw_circle(c, Town.WATER[1] * k, Color("4f9ad0")); draw_circle(c, Town.WATER[0] * k, Color("ddd3bd")); draw_arc(c, 29.2 * k, 0, TAU, 64, Color("8fb0d0"), 2.4 * k)
		for i in 8: var d := Vector2(sin(TAU * i / 8), cos(TAU * i / 8)); draw_line(c + d * ((60.0 if i % 2 else 22.0) * k), c + d * 148 * k, Color("e4dbc6"), (9.0 if i % 2 else 14.0) * k)
		for r: float in [90.3, 117.3]: draw_arc(c, r * k, 0, TAU, 96, Color("ddd3bd"), 6.0 * k)
		draw_circle(c + Vector2(100, 0) * k, 22 * k, Color("eadfc2")); draw_circle(c + Vector2(-72, -72) * k, 18.5 * k, Color("8fb868")); draw_circle(c + Vector2(-84, 0) * k, 14 * k, Color("eadfc2")); draw_circle(c + Vector2(-79, 79) * k, 4.6 * k, Color("8fb868"))
		draw_circle(c + Vector2(-79, -65) * k, 4.8 * k, Color("4f9ad0"))
		draw_rect(Rect2(c + Vector2(-30, -146) * k, Vector2(60, 49) * k), Color("cfc8ba")); draw_rect(Rect2(c + Vector2(-30, -146) * k, Vector2(60, 49) * k), Color("8a8274"), false, 2.2 * k); draw_rect(Rect2(c + Vector2(-17, -140) * k, Vector2(34, 28) * k), Color("4a6f9c")); draw_rect(Rect2(c + Vector2(-4, -98) * k, Vector2(8, 3) * k), Color("e4dbc6"))
		for q in t.map_boxes: _box(q[0], q[1], q[2], q[3], k)
		for q in t.map_trees: draw_circle(c + Vector2(q.x, q.z) * k, 1.6 * k, Color("5f8f48"))
		draw_circle(c, 17 * k, Color("f2ead8")); draw_circle(c, 13 * k, Color("8fa4c4")); draw_arc(c, 17 * k, 0, TAU, 48, Color("dcb75c"), 1.6 * k)
		for i in 4: var a := PI / 2 * i; draw_circle(c + Vector2(sin(a), cos(a)) * 151 * k, 4.6 * k, Color("8a5a38") if i != 2 else Color("6f675c"))
	func _box(p: Vector3, w_: float, d: float, yaw_col: Array, k: float) -> void:
		var pg := PackedVector2Array(); for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: var v := Basis(Vector3.UP, yaw_col[0]) * Vector3(q.x * w_ / 2, 0, q.y * d / 2); pg.append(Vector2(512, 512) + Vector2(p.x + v.x, p.z + v.z) * k)
		draw_colored_polygon(pg, (yaw_col[1] as Color).lerp(Color("9a8a74"), .25)); pg.append(pg[0]); draw_polyline(pg, Color(.25, .2, .16, .7), 1.2)
