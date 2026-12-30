class_name FarCity
extends CityParts
## What the cities outside share: people, paths, shops, errands, a map, a clock and the road home.

var key := ""
var span := 240.0                     ## metres across the big map
var nodes: Array[Vector3] = []; var links: Array = []      ## where people walk
var folk: Array[Villager] = []
var calls := {}                       ## what somebody says as you come past
var keepers := {}                     ## store -> who stands behind the counter
var spots := {}                       ## names of places, for errands
var pin: Variant = null
var home_road := Vector3.ZERO         ## where the road to Aldermere begins
var arrive_at := Vector3.ZERO; var arrive_yaw := 0.0
var map_rects: Array = []             ## [Rect2, colour] drawn under the houses
var map_boxes: Array = []; var map_names: Array = []; var map_icons: Array = []
var bed := ["The inn", "A room, a bed, a door that shuts."]
func map_ground() -> Color: return Color("4f8fae")
var _lamps: Array = []; var _far_t := 0.0; var _thing: Node3D; var _thing_for := ""; var _look := 0; var _shade: ColorRect

func spawn_at(_r: int) -> Vector3: return arrive_at
func boss_id() -> String: return ""
func room_name(_i: int) -> String: return Roads.CITY[key].name
func first_goal() -> String: return "Look around %s" % Roads.CITY[key].name
func tense() -> bool: return true
func in_combat() -> bool: return false
func start_trial() -> void: pass
func _visibility(_all := false) -> void: pass
func _progress() -> void: pass
func _boss_flow(_dt: float) -> void: pass
func _music(_dt: float) -> void: Sfx.music("hub")
func _breathe(_dt: float) -> void: pass
func bake_nav(root: Node3D) -> void: nav_area = AABB(arrive_at - Vector3(4, 1, 4), Vector3(8, 3, 8)); super(root)
func _ready() -> void:
	super(); player.facing = arrive_yaw; cam.yaw = arrive_yaw + PI; cam.snap(); jobs_changed.call_deferred()
func _build() -> void:
	mode = "Easy"; rng.seed = 77; _raise(); _weld(); hours = Hours.new(); add_child(hours); hours.setup(self); hours.posts(_lamps); _people()
func _raise() -> void: pass
func _people() -> void: pass

# ================================================================ pieces
const WHITE := Color("f4efe4")
## Planks laid across a rectangle, solid, with a beam round the edge.
func deck(x0: float, x1: float, z0: float, z1: float, along_x := false, y := 0.0, col := Color("a5825c")) -> void:
	var t := TownMesh.new(); var L := (z1 - z0) if not along_x else (x1 - x0); var W := (x1 - x0) if not along_x else (z1 - z0); var n := maxi(1, roundi(L / .62)); var s := L / n; var parts := maxi(1, roundi(W / 7.0)); var pw := W / parts; var r := RandomNumberGenerator.new(); r.seed = hash([x0, z0])
	for i in n:
		for k in parts:
			var c := col.darkened(r.randf() * .09).lerp(Color("9a958a"), r.randf() * .16); var a := -W / 2 + (k + .5) * pw; var b := -L / 2 + (i + .5) * s
			var p := Vector3((x0 + x1) / 2, y - .06, (z0 + z1) / 2) + (Vector3(b, 0, a) if along_x else Vector3(a, 0, b)); t.box(p, Vector3(s - .02, .12, pw - .02) if along_x else Vector3(pw - .02, .12, s - .02), c, Basis(), 63 - 4)
	for q in [[Vector3((x0 + x1) / 2, y - .28, z0 + .1), Vector3(x1 - x0, .34, .2)], [Vector3((x0 + x1) / 2, y - .28, z1 - .1), Vector3(x1 - x0, .34, .2)], [Vector3(x0 + .1, y - .28, (z0 + z1) / 2), Vector3(.2, .34, z1 - z0)], [Vector3(x1 - .1, y - .28, (z0 + z1) / 2), Vector3(.2, .34, z1 - z0)]]: t.box(q[0], q[1], col.darkened(.42))
	t.box(Vector3((x0 + x1) / 2, y - .17, (z0 + z1) / 2), Vector3(x1 - x0 - .1, .04, z1 - z0 - .1), col.darkened(.42)); _mesh(t.done(), null); _solid(Vector3((x0 + x1) / 2, y - .3, (z0 + z1) / 2), Vector3(x1 - x0, .6, z1 - z0)); map_rects.append([Rect2(x0, z0, x1 - x0, z1 - z0), col])
## A notice board: one notice a day, round and round.
func notices(p: Vector3, yaw: float, lines: Array) -> void:
	var t := TownMesh.new(); var W := TownMesh.WOOD
	for x in [-.9, .9]: t.box(Vector3(x, 1.1, 0), Vector3(.12, 2.2, .12), W.darkened(.15))
	t.box(Vector3(0, 1.5, 0), Vector3(1.9, 1.1, .07), W); t.box(Vector3(0, 2.2, 0), Vector3(2.2, .10, .42), W.darkened(.25))
	for i in 6: t.box(Vector3(-.62 + (i % 3) * .60, 1.75 - int(i / 3.0) * .48, .05), Vector3(.40, .38 - (i % 2) * .08, .02), [Color("f1e6c8"), Color("e6d9b4"), Color("f6efdc")][i % 3], Basis(Vector3.BACK, .06 * (i % 3 - 1)))
	_furn(t.done(), p, yaw, Vector3(2.0, 2.2, .3)); _use(p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.1), "Read the notices", func() -> void: line.emit("The notice board", lines[posmod(hours.day, lines.size())]), 2.0)
## A straight flight of steps from one place to a higher one, in any direction. `a` and `b` are the middle of its two ends.
func flight(a: Vector3, b: Vector3, w: float, col := STONE) -> void:
	var d := b - a; var L := Vector2(d.x, d.z).length(); var yaw := atan2(d.x, d.z); var n := maxi(2, roundi(absf(d.y) / .19)); var t := TownMesh.new(); var bs := Basis(Vector3.UP, yaw)
	for i in n: var y := lerpf(a.y, b.y, (i + (1.0 if d.y > 0 else 0.0)) / n); var p := a + bs * Vector3(0, 0, L * (i + .5) / n); t.box(Vector3(p.x, y - .35, p.z), Vector3(w, .7, L / n + .03), col.darkened(.05 * (i % 2)), bs)
	for s in [-1.0, 1.0]: t.box((a + b) / 2 + bs * Vector3(s * (w / 2 - .06), -.30, 0), Vector3(.16, .8, d.length()), col.darkened(.14), bs * Basis(Vector3.RIGHT, -atan2(d.y, L)))
	_mesh(t.done()); var e := atan2(d.y, L); kit.col_box((a + b) / 2 + bs * (Basis(Vector3.RIGHT, -e) * Vector3(0, -.25, 0)) + Vector3(0, .05, 0), Vector3(w, .5, d.length() + .25), Vector3(-e, yaw, 0))
## Posts and two ropes. Solid enough to lean on, low enough to jump.
func rail(a: Vector3, b: Vector3, col := Color("7a5b40")) -> void:
	var L := a.distance_to(b); var n := maxi(1, roundi(L / 2.4)); var d := (b - a) / n; var yaw := atan2(d.x, d.z); var t := TownMesh.new(); var bs := Basis(Vector3.UP, yaw)
	for i in n + 1: t.box(a + d * i + Vector3(0, .5, 0), Vector3(.14, 1.08, .14), col); t.box(a + d * i + Vector3(0, 1.07, 0), Vector3(.18, .07, .18), col.lightened(.2))
	for i in n: for y in [.48, .92]: for k in 3: var f := (k + .5) / 3.0; t.box(a + d * (i + f) + Vector3(0, y - .10 * (1.0 - absf(f - .5) * 2.4), 0), Vector3(.045, .045, d.length() / 3.0 + .03), Color("d8c49a"), bs)
	_mesh(t.done(), null); var mid := (a + b) / 2; kit.plan(mid + Vector3(0, .5, 0), Vector3(.16, 1.0, L), Vector3(0, yaw, 0)); var bx := BoxShape3D.new(); bx.size = Vector3(.14, 1.0, L); kit.fine_shape(bx, mid + Vector3(0, .5, 0), yaw)
## Sand or snow: big soft patches, small ripples.
static func wild(base: Color, deep: Color, pale: Color, ripple := 1.0) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = preload("res://assets/ground_wild.gdshader"); m.set_shader_parameter("base", base); m.set_shader_parameter("deep", deep); m.set_shader_parameter("pale", pale); m.set_shader_parameter("ripple", ripple); return m
func lamp(p: Vector3) -> void: _mesh(TownMesh.lamp(), null, p); _post(p, .13, 3.4); _lamps.append(p)
func house(c: Vector3, yaw: float, w: float, d: float, floors: int, roof: Color, wall: Color, seed_: int) -> void:
	_mesh(TownMesh.house(w, d, floors, roof, wall, true, seed_), null, c, true, yaw); _solid(c + Vector3(0, floors * 1.5 + .6, 0), Vector3(w, floors * 3.0 + 1.2, d), yaw); map_boxes.append([c, w, d, yaw, roof])
func shop(id: String, title: String, c: Vector3, yaw: float, w: float, d: float, roof: Color, wall: Color, floors := 1, awning := Color.TRANSPARENT) -> Dictionary: map_boxes.append([c, w, d, yaw, roof]); map_icons.append([id.get_slice("_", 1), c, title]); return _shop(id, title, c, yaw, w, d, roof, wall, floors, awning)
func fill(k: String, v: int, p: Vector3, yaw := 0.0) -> void: _furn(FillMesh.make(k, v), p, yaw, CityFill.KIND[k][1])
func seat(p: Vector3, yaw: float) -> void: _furn(TownMesh.bench(), p, yaw, Vector3(1.9, .9, .6))
func tree(p: Vector3, col: Color, s := 1.2) -> void: _mesh(TownMesh.tree(col), null, p, true, p.x * 2.0).scale = Vector3.ONE * s; _post(p, .19 * s, 2.4 * s)
## A shape that stays separate from the weld because it will move.
func free_mesh(m: Mesh, p: Vector3, yaw := 0.0) -> MeshInstance3D: var g := _mesh(m, null, p, true, yaw); g.set_meta("keep", true); return g
## Something seen only from very far away, and never touched.
func far(m: Mesh, p: Vector3, mat: Material = null) -> MeshInstance3D: var g := _mesh(m, mat, p, false); g.set_meta("keep", true); return g
## The Tower as it looks from a day's walk away: thin, pale, and not getting any smaller.
func far_tower(p: Vector3, h: float) -> void:
	var t := TownMesh.new(); var c := Color("c9d8ee"); var r := h * .052
	t.cone(Vector3.ZERO, r * 1.25, r, h * .30, c, 20, false); t.cone(Vector3(0, h * .30, 0), r, r * .86, h * .40, c.lightened(.15), 20, false); t.cone(Vector3(0, h * .70, 0), r * .86, r * .62, h * .24, c.lightened(.25), 20); t.cone(Vector3(0, h * .94, 0), r * .5, .4, h * .12, Color("e9d9a6"), 14)
	for i in 5: t.cone(Vector3(0, h * (.16 + i * .165), 0), r * (1.55 - i * .12), r * (1.55 - i * .12), h * .006, Color("9fc4f2"), 26)
	far(t.done(), p)

# ================================================================ people
## A chain of places somebody can walk along. Places closer than a step are the same place.
func way(pts: Array) -> void:
	var last := -1
	for p: Vector3 in pts:
		var i := -1; for k in nodes.size(): if nodes[k].distance_to(p) < .8: i = k
		if i < 0: i = nodes.size(); nodes.append(p); links.append([])
		if last >= 0 and last != i and not links[last].has(i): links[last].append(i); links[i].append(last)
		last = i
func named(who: String, role: String, female: bool, idx: int, at_: Vector3, yaw: float, pose := "", call_ := []) -> Villager:
	var v := Villager.new(); v.city = self; v.who = who; v.role = role; v.idx = idx; v.rig = Outfit.person(role, idx, female); v.post = {"at": at_, "yaw": yaw, "pose": pose}; add_child(v); folk.append(v); if not call_.is_empty(): calls[who] = call_
	return v
func strollers(n: int, roles: Array, greet: Array, seed_: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_
	for i in n:
		var v := Villager.new(); v.city = self; v.role = roles[i % roles.size()]; v.idx = seed_ % 50 + i * 3; v.child = v.role == "child"; v.rig = Outfit.person("folk" if v.child else v.role, v.idx, i % 2 == 0); if v.child: v.rig.scale *= .66; v.speed = 2.1
		else: v.speed = r.randf_range(1.05, 1.5) * (.75 if v.role == "elder" else 1.0)
		if i % 7 == 3 and not v.child: Outfit.hold(v.rig, "crate"); v.rig.posture = "carry"
		v.node = r.randi() % nodes.size(); v.from = v.node; v.off = Vector3(r.randf_range(-1.2, 1.2), 0, r.randf_range(-1.2, 1.2)); v.position = nodes[v.node] + v.off; v.goal = v.position; v._wait = r.randf() * 4.0; var g := greet.duplicate(); for k in g.size(): g[k] = greet[(k + i * 3) % greet.size()]
		v.greet = g.slice(0, 4); add_child(v); folk.append(v)
func person(who: String) -> Villager:
	for v in folk: if v.who == who: return v
	return null
## The ground under somebody, near the height they are walking at.
func height_at(p: Vector3, guess: float) -> float:
	if absf(p.y - guess) < .03: return guess
	var h := ray(p + Vector3(0, 1.0, 0), p + Vector3(0, -2.2, 0), 1); return h.position.y if not h.is_empty() else guess
func met(who: String) -> void:
	var m: Dictionary = Game.profile.story.get_or_add("met", {}); m[who] = 1; if m.size() >= 20: Game.feat("talk")
func _physics_process(dt: float) -> void:
	super(dt); if player == null: return
	var pp := player.global_position; var f := Engine.get_physics_frames()
	for i in folk.size():
		var d := folk[i].global_position.distance_to(pp); var every := 1 if d < 26 else (3 if d < 60 else 10)
		if (f + i) % every == 0: folk[i].step(dt * every)
func _process(dt: float) -> void:
	super(dt); if player == null: return
	var cp := cam.cam.global_position; var fw := -cam.cam.global_basis.z; var tick := Engine.get_process_frames(); var reach: float = [55.0, 80.0, 105.0][int(Settings.v.quality)]; var spin := Time.get_ticks_msec() * .0015
	for i in folk.size():
		var v := folk[i]; var d := v.global_position - cp; var L := d.length(); v.rig.visible = L < reach; v._anim += dt; v.rig.detail(0 if L < 16 else (1 if L < 32 else 2)); if v.gem: v.gem.rotation.y = spin
		if L > reach: v._anim = 0; continue
		var every := 1 if L < 14 else (2 if L < 28 else (4 if L < 50 else 8)); if fw.dot(d) < -2.0 and L > 5: every = maxi(every, 8)
		if (tick + i) % every == 0: v.rig.advance(minf(v._anim, .25)); v._anim = 0
	if _thing: _thing.get_node("Gem").rotation.y = spin
	_far_t -= dt; if _far_t <= 0: _far_t = 1.0; _refresh()

# ================================================================ errands, the pin, the clock
func _refresh() -> void:
	for v in folk:
		if v.who == "": continue
		var on := Jobs.with(v.who) != ""
		if on and v.gem == null: v.gem = MeshInstance3D.new(); v.gem.mesh = ErrandsLive.gem(); v.gem.position.y = 2.25; v.gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(v.gem)
		if v.gem: v.gem.visible = on
	var want := ""; for id in Jobs.current(): if Jobs.LIST[id].get("town", "") == key and Jobs.step(id).has("find"): want = id; if id == Jobs.tracked(): break
	if want == _thing_for: return
	_thing_for = want; if _thing: _thing.queue_free(); _thing = null
	if want == "": return
	var f: Array = Jobs.step(want).find; _thing = Node3D.new(); _thing.position = spots[f[0]]; _thing.rotation_degrees.y = f[2] if f.size() > 2 else 0.0; add_child(_thing); var m := MeshInstance3D.new(); m.mesh = thing(f[1]); _thing.add_child(m)
	var g := MeshInstance3D.new(); g.mesh = ErrandsLive.gem(); g.position.y = 1.5; g.name = "Gem"; _thing.add_child(g); var u := Interactable.new(); u.prompt = "Look closer"; u.reach = 2.4; _thing.add_child(u); u.used.connect(func() -> void: ask.emit("job_" + want))
func thing(k: String) -> ArrayMesh: return ErrandsLive.thing(k)
func set_pin(p: Variant) -> void: pin = p; if p != null: Sfx.ui("confirm")
func goal() -> Variant:
	if pin != null: if player.global_position.distance_to(pin) < 7.0: pin = null
	if pin != null: return pin + Vector3(0, 2.0, 0)
	var id := Jobs.tracked(); if id == "": return null
	var s := Jobs.step(id); if s.has("find"): return _thing.global_position + Vector3(0, 1.2, 0) if _thing and _thing_for == id else home_road + Vector3(0, 1.6, 0)
	var v := person(s.at); return (v.global_position if v else home_road) + Vector3(0, 1.6, 0)
func jobs_changed() -> void: _far_t = 0; _refresh(); var id := Jobs.tracked(); objective.emit(Jobs.step(id).goal if id != "" else first_goal())
func sleep_until(hour: float) -> void: hours.pass_time(fposmod(hour - hours.h - .01, 24.0) + .01); jobs_changed(); Game.save(); Game.notice.emit("You slept well. It is %s." % Hours.words(hours.h), "good")
func way_home(p: Vector3) -> void: home_road = p; _use(p, "Take the road home to Aldermere", func() -> void: ask.emit("road_"), 2.8)
## Goes dark, does something, and comes back.
func blink(fn: Callable) -> void:
	if _shade == null: var l := CanvasLayer.new(); l.layer = 8; add_child(l); _shade = ColorRect.new(); _shade.color = Color(.02, .03, .05, 0); _shade.set_anchors_preset(Control.PRESET_FULL_RECT); _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_child(_shade)
	player.frozen = true; var t := create_tween(); t.tween_property(_shade, "color:a", 1.0, .28); t.tween_callback(fn); t.tween_interval(.15); t.tween_callback(func() -> void: player.frozen = false; cam.snap()); t.tween_property(_shade, "color:a", 0.0, .45)
func put(p: Vector3, yaw: float) -> void: player.global_position = p; player.velocity = Vector3.ZERO; player.facing = yaw; player.reset_physics_interpolation(); player._safe = p; player._fall_top = p.y; cam.yaw = yaw + PI

# ================================================================ the map
func place_name() -> String:
	var p := player.global_position
	for id in doors: var s: Dictionary = doors[id]; var l: Vector3 = s.b.inverse() * (p - s.c); if absf(l.x) < s.w / 2 and absf(l.z) < s.d / 2 and absf(l.y) < 4.0: return s.name
	var best := Roads.CITY[key].name as String; var bd := 24.0
	for q in map_names: var d := Vector2(p.x, p.z).distance_to(q[1]); if d < bd: bd = d; best = q[0]
	return best
func paint_map(ci: Control, k: float, c: Vector2) -> void:
	for q in map_rects: var r: Rect2 = q[0]; ci.draw_rect(Rect2(c + r.position * k, r.size * k), q[1]); ci.draw_rect(Rect2(c + r.position * k, r.size * k), Color(.2, .15, .1, .5), false, 1.5)
	for q in map_boxes:
		var pg := PackedVector2Array(); for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: var o := Basis(Vector3.UP, q[3]) * Vector3(v.x * q[1] / 2, 0, v.y * q[2] / 2); pg.append(c + Vector2(q[0].x + o.x, q[0].z + o.z) * k)
		ci.draw_colored_polygon(pg, (q[4] as Color).lerp(Color("9a8a74"), .2)); pg.append(pg[0]); ci.draw_polyline(pg, Color(.2, .15, .12, .8), 1.4)
