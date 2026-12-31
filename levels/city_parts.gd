class_name CityParts
extends Floor1
## The pieces a city is assembled from: ramparts, a castle, shops you can walk into, and furniture.

const WALL_R := 152.0
const WALL_H := 9.0
const STONE := Color("e7e0d2")
const SLATE := Color("4a6f9c")

var hours: Hours
var _sun: DirectionalLight3D
## The weather of the place: Aldermere's own, unless the city says otherwise.
func climate(day: int, hour: float) -> String: return Hours.forecast(day, hour)
## Where the rain does not reach: [centre x, z, half width, half depth], turn.
func more_roofs() -> Array: return []

static func at(r: float, a: float, y := 0.0) -> Vector3: return Vector3(sin(a) * r, y, cos(a) * r)

func _mesh(m: Mesh, mat: Material = null, p := Vector3.ZERO, shadow := true, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.position = p; mi.rotation.y = yaw
	if mat: mi.material_override = mat
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.room.add_child(mi); return mi
func _multi(m: Mesh, xs: Array, shadow := true) -> MultiMeshInstance3D:
	if xs.is_empty(): return null
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = xs.size()
	for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.room.add_child(mi); return mi
## Furniture: solid as drawn for whoever touches it, a plain block for whoever walks past it.
func _furn(m: Mesh, p: Vector3, yaw: float, block: Vector3, at_ := Vector3.ZERO) -> MeshInstance3D:
	kit.fine(m, Transform3D(Basis(Vector3.UP, yaw), p))
	if block.y >= 2.0 and block.x > 2.5: kit.view(m, Transform3D(Basis(Vector3.UP, yaw), p))
	kit.plan(p + Basis(Vector3.UP, yaw) * at_ + Vector3(0, block.y / 2, 0), block, Vector3(0, yaw, 0)); return _mesh(m, null, p, true, yaw)
## A trunk or a post: round, slim, and nothing to snag on.
func _post(p: Vector3, r: float, h: float) -> void: var c := CylinderShape3D.new(); c.radius = r; c.height = h; kit.fine_shape(c, p + Vector3(0, h / 2, 0)); kit.plan(p + Vector3(0, h / 2, 0), Vector3(r * 2 + .1, h, r * 2 + .1))
func _solid(p: Vector3, s: Vector3, yaw := 0.0) -> void: kit.col_box(p, s, Vector3(0, yaw, 0))

## Everything that will never move is welded into a few large pieces per district, so the city costs hundreds of draws instead of thousands.
func _weld() -> void:
	var sets := {}; var gone_: Array = []
	for room in kit.rooms:
		for g in room.get_children():
			if not g is MeshInstance3D or g.get_child_count() > 0 or not g.visible or g.mesh == null or g.get_script() != null or g.has_meta("spin") or g.has_meta("stir") or g.has_meta("keep") or g.name.begins_with("Echo"): continue
			var c := Vector2i(floori(g.position.x / 40.0), floori(g.position.z / 40.0)); var solid := true
			for s in g.mesh.get_surface_count(): var m: Material = g.material_override if g.material_override else g.mesh.surface_get_material(s); if m == null or m is ShaderMaterial and m != TownMesh.mat() or m is BaseMaterial3D and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: solid = false
			if not solid: continue
			for s in g.mesh.get_surface_count():
				var m: Material = g.material_override if g.material_override else g.mesh.surface_get_material(s); var f: int = g.mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TANGENT) if g.mesh is ArrayMesh else 1; var k := [m, g.cast_shadow, g.visibility_range_end, c, f]
				if not sets.has(k): sets[k] = []
				sets[k].append([g, s])
			gone_.append(g)
	var before := gone_.size(); var parent: Node3D = kit.rooms[0]; var made := 0
	for k in sets:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Vector3((k[3].x + .5) * 40.0, 0, (k[3].y + .5) * 40.0)
		for q in sets[k]: var g: MeshInstance3D = q[0]; st.append_from(g.mesh, q[1], Transform3D(Basis(), -o) * g.transform)
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = k[0]; mi.cast_shadow = k[1]; mi.visibility_range_end = k[2] + 24.0 if k[2] > 0 else 0.0; mi.position = o; parent.add_child(mi); made += 1
	for g in gone_: g.free()
	set_meta("weld", [before, made])

# ================================================================ sky and sun
func _environment() -> void:
	amb = "amb_town"; env = WorldEnvironment.new(); var e := Environment.new(); var q := int(Settings.v.quality); var gm := float(Settings.v.gamma)
	var sm := ShaderMaterial.new(); sm.shader = preload("res://assets/sky.gdshader"); var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.66, .78, 1.0); e.ambient_light_energy = .52 * gm; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.0 * gm; e.tonemap_white = 4.0
	e.glow_enabled = q > 0; e.glow_intensity = .35; e.glow_bloom = .02; e.glow_hdr_threshold = 1.1
	e.fog_enabled = true; e.fog_light_color = Color(.66, .82, 1.0); e.fog_density = .00042; e.fog_sky_affect = 0.0; e.fog_light_energy = 1.0; e.fog_aerial_perspective = 0.0
	if q >= 1: e.ssao_enabled = true; e.ssao_radius = 1.4; e.ssao_intensity = 1.4; e.ssao_light_affect = .1
	e.adjustment_enabled = true; e.adjustment_contrast = 1.10 if Settings.v.contrast else 1.02; e.adjustment_saturation = 1.12
	env.environment = e; add_child(env)
	_sun = DirectionalLight3D.new(); _sun.light_color = Color(1, .95, .84); _sun.light_energy = 1.35; _sun.rotation_degrees = Vector3(-48, 28, 0); _sun.shadow_enabled = true; _sun.directional_shadow_max_distance = [60.0, 85.0, 120.0][q]; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; _sun.directional_shadow_split_1 = .09; _sun.directional_shadow_split_2 = .24; _sun.directional_shadow_split_3 = .52; _sun.directional_shadow_blend_splits = q > 0; _sun.shadow_bias = .05; _sun.shadow_normal_bias = 3.2; _sun.shadow_blur = 1.0; RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][q], false); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q]); _sun.light_angular_distance = 0.0; add_child(_sun)

# ================================================================ the wall
func _ramparts() -> void:
	kit.begin("walls"); var N := 64; var L := TAU * WALL_R / N; var body := []; var top := []
	for i in N: var a := TAU * i / N; body.append(Transform3D(Basis(Vector3.UP, a), at(WALL_R, a, WALL_H / 2))); top.append(Transform3D(Basis(Vector3.UP, a), at(WALL_R, a, WALL_H)))
	var bm := BoxMesh.new(); bm.size = Vector3(L + .25, WALL_H, 4.4); bm.material = Kit.variant("wall", "rampart", func(m: StandardMaterial3D) -> void: m.uv1_scale = Vector3.ONE * .20; m.albedo_color = Color(1.0, .97, .92)); _multi(bm, body)
	var t := TownMesh.new(); t.box(Vector3(0, .06, 0), Vector3(L + .3, .14, 4.8), Color("b9b2a4")); for k in 7: t.box(Vector3(-L / 2 + (k + .5) * L / 7, .135, 0), Vector3(.05, .012, 4.2), Color("978f80"))
	t.box(Vector3(0, .75, 2.1), Vector3(L + .2, 1.3, .5), STONE.darkened(.03)); t.box(Vector3(0, .55, -2.2), Vector3(L + .1, .10, .12), TownMesh.WOOD); t.box(Vector3(0, .98, -2.2), Vector3(L + .1, .10, .12), TownMesh.WOOD); t.box(Vector3(0, -.45, 0), Vector3(L + .3, .3, 4.9), Color("dcb75c"))
	for k in 5: t.box(Vector3(-L / 2 + (k + .5) * L / 5, 1.75, 2.1), Vector3(L / 10, .8, .55), STONE); t.box(Vector3(-L / 2 + (k + .5) * L / 5, .52, -2.2), Vector3(.12, 1.04, .12), TownMesh.WOOD)
	t.box(Vector3(0, -WALL_H * .5, -2.35), Vector3(1.5, WALL_H, .5), STONE.darkened(.06)); _multi(t.done(), top)
	for i in N:
		var a := TAU * i / N; var b := Basis(Vector3.UP, a); _solid(at(WALL_R, a, WALL_H / 2), Vector3(L + .3, WALL_H, 4.4), a); _solid(at(WALL_R + 2.1, a, WALL_H + 1.6), Vector3(L + .3, 3.2, .5), a); _solid(at(WALL_R + 2.0, a, WALL_H + 6), Vector3(L + .3, 9, .2), a)
		_solid(at(WALL_R + 9.0, a, 14), Vector3(L * 1.15, 40, 14), a)      # and behind it, nothing but more wall
		var s := wrapf(a, 0, PI / 2) - PI / 4     # the inner rail opens where the stairs arrive
		for k in 4:
			var x := -L / 2 + (k + .5) * L / 4; var ang := s + x / WALL_R
			if ang * WALL_R > 6.0 and ang * WALL_R < 11.4: continue
			_solid(b * Vector3(x, 0, WALL_R - 2.2) + Vector3(0, WALL_H + .6, 0), Vector3(L / 4 + .1, 1.2, .16), a)
		if false: print(b)
	# towers stand outside, so the walk behind them stays clear
	var tw := []; for i in 8: tw.append(Transform3D(Basis(), at(WALL_R + 8.4, TAU * (i + .5) / 8)))
	_multi(TownMesh.keep_tower(17, 5.8, SLATE), tw); var gt := []
	for i in 4: for s in [-1.0, 1.0]: gt.append(Transform3D(Basis(), at(WALL_R + 6.6, PI / 2 * i + s * 9.5 / WALL_R)))
	_multi(TownMesh.keep_tower(20, 4.4, Color("b5544a")), gt)
	for i in [0, 1, 3]: _city_gate(PI / 2 * i, ["South Gate", "East Gate", "", "West Gate"][i])
	for i in 4: _wall_stairs(PI / 4 + PI / 2 * i)

func _city_gate(a: float, n: String) -> void:
	var b := Basis(Vector3.UP, a); var c := at(WALL_R - 2.2, a); var t := TownMesh.new(); var g := Color("dcb75c")
	for s in [-1.0, 1.0]: t.box(Vector3(s * 5.0, 5.2, -.6), Vector3(2.2, 10.4, 1.6), STONE); t.box(Vector3(s * 5.0, 10.6, -.6), Vector3(2.6, .5, 2.0), g); t.box(Vector3(s * 5.0, .4, -.6), Vector3(2.6, .8, 2.0), STONE.darkened(.12))
	for i in 14: var q := PI * (i + .5) / 14; t.box(Vector3(cos(q) * 3.7, 4.6 + sin(q) * 3.7, -.5), Vector3(.8, .95, 1.4), STONE if i % 2 else STONE.darkened(.08), Basis(Vector3.BACK, q))
	t.box(Vector3(0, 11.2, -.5), Vector3(12.8, 1.2, 1.8), STONE); t.box(Vector3(0, 11.95, -.5), Vector3(13.2, .3, 2.2), g)
	for s in [-1.0, 1.0]: # oak leaves, banded with iron
		for k in 5: t.box(Vector3(s * (.36 + k * .68), 3.5 + (.0 if k > 3 else 1.6 - k * k * .16), -.16), Vector3(.66, 7.0 + (0.0 if k > 3 else 3.2 - k * k * .32), .3), TownMesh.WOOD if k % 2 else TownMesh.WOOD.darkened(.12))
		for y in [1.2, 3.6, 6.0]: t.box(Vector3(s * 1.75, y, -.34), Vector3(3.3, .28, .1), Color("3c3f4a"))
		t.blob(Vector3(s * .5, 3.0, -.45), .16, g)
	_mesh(t.done(), null, c, true, a); _solid(c + b * Vector3(0, 5, -.4), Vector3(12.6, 10, 1.8), a)
	_sign(n.to_upper(), c + b * Vector3(0, 11.2, -1.45), rad_to_deg(a) + 180, 200)
	for s in [-1.0, 1.0]: kit.prop("banner_blue", c + b * Vector3(s * 8.4, 8.4, -.30), rad_to_deg(a) + 180, Vector3.ONE * 1.6)

func _wall_stairs(a: float) -> void:
	# climbs along the inner face, from the open end of a side avenue up to the walk
	var b := Basis(Vector3.UP, a); var r := WALL_R - 3.6; var n := 50; var x0 := -9.5; var x1 := 7.4; var t := TownMesh.new()
	for i in n: var y := WALL_H * (i + 1) / n; var x := lerpf(x0, x1, (i + .5) / n); t.box(Vector3(x, y / 2, 0), Vector3((x1 - x0) / n + .02, y, 2.6), STONE if i % 2 else STONE.darkened(.05))
	t.box(Vector3(x1 + 1.7, WALL_H / 2, 0), Vector3(3.5, WALL_H, 2.6), STONE)
	var L := Vector2(x1 - x0, WALL_H).length(); var g := atan2(WALL_H, x1 - x0); t.box(Vector3((x0 + x1) / 2, WALL_H / 2 + 1.0, -1.3), Vector3(L, .12, .12), TownMesh.WOOD, Basis(Vector3.BACK, g))
	for i in 7: var f := (i + .5) / 7; t.box(Vector3(lerpf(x0, x1, f), WALL_H * f + .5, -1.3), Vector3(.12, 1.1, .12), TownMesh.WOOD)
	t.box(Vector3(x1 + 1.7, WALL_H + 1.0, -1.3), Vector3(3.5, .12, .12), TownMesh.WOOD); t.box(Vector3(x1 + 3.4, WALL_H + 1.0, 0), Vector3(.12, .12, 2.6), TownMesh.WOOD); for z in [-1.3, 1.2]: t.box(Vector3(x1 + 3.4, WALL_H + .5, z), Vector3(.12, 1.1, .12), TownMesh.WOOD)
	_mesh(t.done(), null, at(r, a), true, a); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(L + .3, .5, 2.6); cs.shape = bx; cs.basis = b * Basis(Vector3.BACK, g); cs.position = at(r, a) + b * Vector3((x0 + x1) / 2 - .12, WALL_H / 2 - .20, 0); kit.body.add_child(cs)
	_solid(at(r, a) + b * Vector3(x1 + 1.7, WALL_H / 2, 0), Vector3(3.5, WALL_H, 2.6), a); _solid(at(r, a) + b * Vector3(x1 + 3.45, WALL_H + .7, 0), Vector3(.14, 1.4, 2.8), a); _solid(at(r, a) + b * Vector3(x1 + 1.7, WALL_H + .7, -1.36), Vector3(3.5, 1.4, .14), a)
	var rl := CollisionShape3D.new(); var rb := BoxShape3D.new(); rb.size = Vector3(L, 1.5, .14); rl.shape = rb; rl.basis = cs.basis; rl.position = at(r, a) + b * Vector3((x0 + x1) / 2, WALL_H / 2 + .55, -1.36); kit.body.add_child(rl)
	# solid under the flight, in steps, so nobody walks through it
	for i in 6: var f := (i + .5) / 6; var h := WALL_H * i / 6.0; if h > .6: _solid(at(r, a) + b * Vector3(lerpf(x0, x1, f), h / 2 - .2, 0), Vector3((x1 - x0) / 6, h - .4, 2.5), a)

# ================================================================ shops with an inside
var real_front := false              ## the realistic kit draws the buildings of the avenue; see levels/slice/avenue.gd
var real_props: Array = []           ## [kind, places] of street furniture left for it to draw
var doors := {}                      ## place name -> {out, door, spots, yaw}: what the townsfolk need to visit it
## A building whose ground floor can be entered. Local +Z is the street side.
func _shop(id: String, title: String, c: Vector3, yaw: float, w: float, d: float, roof: Color, wall: Color, floors := 1, awning := Color.TRANSPARENT) -> Dictionary:
	var b := Basis(Vector3.UP, yaw); var t := TownMesh.new(); var h := 3.7; var hw := w / 2; var hd := d / 2; var th := .34; var plaster := wall; var inner := Color("ecd9b6"); var beam := TownMesh.WOOD; var dx := StreetPlan.door_x(w); var dw := StreetPlan.DOOR.x; var dh := StreetPlan.DOOR.y
	var win := StreetPlan.shop_windows(w); var sill := StreetPlan.SILL; var head := StreetPlan.HEAD
	var piece := func(x0: float, x1: float, y0: float, y1: float, hit := true) -> void:
		if x1 - x0 < .02: return
		t.box(Vector3((x0 + x1) / 2, (y0 + y1) / 2, hd - th / 2), Vector3(x1 - x0, y1 - y0, th), plaster); t.box(Vector3((x0 + x1) / 2, (y0 + y1) / 2, hd - th - .02), Vector3(x1 - x0, y1 - y0, .04), inner)
		if hit: _solid(c + b * Vector3((x0 + x1) / 2, 0, hd - th / 2) + Vector3(0, (y0 + y1) / 2, 0), Vector3(x1 - x0, y1 - y0, th), yaw)
	piece.call(-hw, dx - dw / 2, 0, h); piece.call(dx - dw / 2, dx + dw / 2, dh, h); var x := dx + dw / 2
	for q in win:
		piece.call(x, q[0], 0, h); piece.call(q[0], q[1], 0, sill); piece.call(q[0], q[1], head, h); _solid(c + b * Vector3((q[0] + q[1]) / 2, (sill + head) / 2, hd - th / 2), Vector3(q[1] - q[0], head - sill, .1), yaw); x = q[1]
		t.box(Vector3((q[0] + q[1]) / 2, sill, hd + .06), Vector3(q[1] - q[0] + .3, .12, .5), beam); t.box(Vector3((q[0] + q[1]) / 2, head, hd), Vector3(q[1] - q[0] + .3, .14, .42), beam); var nb := maxi(2, int((q[1] - q[0]) / .9)); for i in nb + 1: t.box(Vector3(lerpf(q[0], q[1], float(i) / nb), (sill + head) / 2, hd - .1), Vector3(.07, head - sill, .07), beam)
		t.box(Vector3((q[0] + q[1]) / 2, lerpf(sill, head, .66), hd - .1), Vector3(q[1] - q[0], .06, .06), beam)
	piece.call(x, hw, 0, h)
	for s in [-1.0, 1.0]: t.box(Vector3(s * (hw - th / 2), h / 2, 0), Vector3(th, h, d), plaster); t.box(Vector3(s * (hw - th - .02), h / 2, 0), Vector3(.04, h, d - th * 2), inner); _solid(c + b * Vector3(s * (hw - th / 2), h / 2, 0), Vector3(th, h, d), yaw); t.box(Vector3(s * (hw - .02), h / 2, hd - .02), Vector3(.3, h, .3), beam); t.box(Vector3(s * (hw - .02), h / 2, -hd + .02), Vector3(.3, h, .3), beam)
	t.box(Vector3(0, h / 2, -hd + th / 2), Vector3(w, h, th), plaster); t.box(Vector3(0, h / 2, -hd + th + .02), Vector3(w - th * 2, h, .04), inner); _solid(c + b * Vector3(0, h / 2, -hd + th / 2), Vector3(w, h, th), yaw)
	t.box(Vector3(0, h + .05, 0), Vector3(w + .3, .3, d + .3), beam); _solid(c + Vector3(0, h + .1, 0), Vector3(w, .3, d), yaw); _solid(c + Vector3(0, h + 3, 0), Vector3(w, 6, d), yaw)
	for i in int(w / 1.6): t.box(Vector3(-hw + .8 + i * 1.6, h - .16, 0), Vector3(.18, .20, d - .6), beam.darkened(.15))
	for s in [dx - dw / 2 - .08, dx + dw / 2 + .08]: t.box(Vector3(s, dh / 2, hd), Vector3(.18, dh, .5), beam)
	t.box(Vector3(dx, dh + .08, hd), Vector3(dw + .4, .2, .5), beam); t.box(Vector3(dx, .05, hd + .4), Vector3(dw + .5, .10, .9), STONE)
	t.box(Vector3(dx - dw / 2 - .02, dh / 2 + .03, hd - .92), Vector3(.09, dh - .1, 1.5), Color("8a4a30"), Basis(Vector3.UP, .10)) # the door, standing open
	for i in int(d / .5): t.box(Vector3(0, .015, -hd + .25 + i * .5), Vector3(w - .5, .03, .47), Color("b98a5c") if i % 2 else Color("ad7f53"))
	if awning.a > 0:
		var n := int((w - 3.2) / .6); for i in n: var x0 := dx + dw / 2 + .4 + i * .6; if x0 + .6 > hw: break; var col := awning if i % 2 else Color("fbf6ea"); t.quad(Vector3(x0, 3.25, hd), Vector3(x0 + .6, 3.25, hd), Vector3(x0 + .6, 2.78, hd + 1.35), Vector3(x0, 2.78, hd + 1.35), col, Vector3.UP); t.quad(Vector3(x0, 3.23, hd), Vector3(x0 + .6, 3.23, hd), Vector3(x0 + .6, 2.76, hd + 1.35), Vector3(x0, 2.76, hd + 1.35), col.darkened(.22), Vector3.DOWN); t.tri(Vector3(x0, 2.78, hd + 1.35), Vector3(x0 + .6, 2.78, hd + 1.35), Vector3(x0 + .3, 2.55, hd + 1.36), col, Vector3.BACK)
	# sign bracket and board
	var sx := dx + dw / 2 + .35; t.box(Vector3(sx, 3.5, hd + .75), Vector3(.07, .07, 1.5), Color("33363f")); t.box(Vector3(sx, 3.02, hd + .85), Vector3(.09, .82, 1.0), Color("6b4630")); t.box(Vector3(sx, 3.02, hd + .85), Vector3(.10, .70, .88), Color("f3e6c8")); for z in [.5, 1.2]: t.box(Vector3(sx, 3.45, hd + z), Vector3(.02, .1, .02), Color("33363f"))
	t.raise_house(w - .1, d - .1, floors, roof, wall, true, hash(id) % 900 + 7, h + .2)
	if not real_front: _mesh(t.done(), null, c, true, yaw).set_meta("shell", true)
	if not real_front: var fl := minf(w - 3.6, title.length() * .30 + .8); kit.box("wood", c + b * Vector3(.95, 3.32, hd + .04), Vector3(fl, .62, .08), false, Vector3(0, yaw, 0)); _sign(title.to_upper(), c + b * Vector3(.95, 3.32, hd + .10), rad_to_deg(yaw), 100)
	kit.light(c + Vector3(0, 2.9, 0), Color(1, .86, .62), 1.5, maxf(w, d) * .95, false, false)
	for s in [-1.0, 1.0]: _lantern(c + b * Vector3(s * hw * .5, h - .55, -.2))
	doors[id] = {"out": c + b * Vector3(dx, 0, hd + 2.0), "door": c + b * Vector3(dx, 0, hd - 1.6), "yaw": yaw, "spots": [], "c": c, "b": b, "w": w, "d": d, "name": title}; return doors[id]
## Painted lettering that can be read from across the street.
func _sign(t: String, p: Vector3, yaw: float, size := 100, col := Color(1.0, .88, .52)) -> void:
	var l := kit.sign_text(t, p, yaw, size, col, 4000); l.font = preload("res://assets/fonts/sys.ttf"); l.shaded = false; l.outline_size = 16; l.outline_modulate = Color(.12, .07, .03); l.visibility_range_end = 70
func _lantern(p: Vector3) -> void: var t := TownMesh.new(); t.box(Vector3.ZERO, Vector3(.16, .22, .16), Color("fff0bd")); t.cone(Vector3(0, .11, 0), .14, .02, .12, Color("39404f"), 4, false, PI / 4); t.box(Vector3(0, .36, 0), Vector3(.02, .3, .02), Color("39404f")); _mesh(t.done(), null, p, false)
## What stands inside a shop is only drawn, and never casts sunlight shadows, for someone near enough to see in.
func _indoors() -> void:
	for g in kit.room.get_children():
		if not g is GeometryInstance3D or g.has_meta("shell"): continue
		for id in doors:
			var s: Dictionary = doors[id]; var l: Vector3 = s.b.inverse() * (g.position - s.c)
			if absf(l.x) < s.w / 2 - .1 and absf(l.z) < s.d / 2 - .1 and l.y < 3.7: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 38.0; break
## Furniture placed in a shop's own coordinates.
func _in(s: Dictionary, p: Vector3) -> Vector3: return s.c + s.b * p
func _counter(s: Dictionary, p: Vector3, L: float, yaw := 0.0, col := Color("8a5a38")) -> void:
	var t := TownMesh.new(); t.box(Vector3(0, .5, 0), Vector3(L, 1.0, .62), col); t.box(Vector3(0, 1.04, 0), Vector3(L + .16, .09, .80), col.lightened(.16)); for i in int(L / .8): t.box(Vector3(-L / 2 + .4 + i * .8, .5, .32), Vector3(.62, .72, .03), col.lightened(.08))
	_furn(t.done(), _in(s, p), s.yaw + yaw, Vector3(L + .1, 1.1, .76))
func _shelf(s: Dictionary, p: Vector3, L: float, yaw: float, fill: Callable, rows := 3) -> void:
	var t := TownMesh.new(); for x in [-L / 2, L / 2]: t.box(Vector3(x, 1.1, 0), Vector3(.07, 2.2, .36), TownMesh.WOOD)
	for r in rows: var y := .35 + r * 1.75 / rows; t.box(Vector3(0, y, 0), Vector3(L, .05, .36), TownMesh.WOOD.lightened(.1)); fill.call(t, y + .03, L)
	t.box(Vector3(0, 1.1, -.17), Vector3(L, 2.2, .03), TownMesh.WOOD.darkened(.1)); _furn(t.done(), _in(s, p), s.yaw + yaw, Vector3(L, 2.2, .4))
static func bottles(t: TownMesh, y: float, L: float) -> void:
	var cols := [Color("d9493f"), Color("4d86e6"), Color("58b85a"), Color("f0b83c"), Color("a45ad0"), Color("f3f0e6")]; var n := int(L / .19)
	for i in n: var x := -L / 2 + .14 + i * .19; var c: Color = cols[(i * 5 + int(y * 7)) % 6]; t.cone(Vector3(x, y, .02), .065, .055, .15 + (i % 3) * .03, c, 7); t.cone(Vector3(x, y + .15 + (i % 3) * .03, .02), .022, .022, .07, c.lightened(.3), 6); t.box(Vector3(x, y + .24 + (i % 3) * .03, .02), Vector3(.04, .03, .04), Color("8a5a38"))
static func goods(t: TownMesh, y: float, L: float) -> void:
	var cols := [Color("c9a877"), Color("8a5a38"), Color("b5544a"), Color("5f7f86"), Color("e2c065")]; var n := int(L / .36)
	for i in n:
		var x := -L / 2 + .22 + i * .36; var c: Color = cols[(i * 3 + int(y * 11)) % 5]
		var k := (i + int(y * 5)) % 3
		if k == 0: t.box(Vector3(x, y + .12, 0), Vector3(.27, .24, .26), c)
		elif k == 1: t.cone(Vector3(x, y, 0), .11, .13, .24, c, 8)
		else: t.blob(Vector3(x, y + .12, 0), .15, c, 7)
static func loaves(t: TownMesh, y: float, L: float) -> void: for i in int(L / .3): t.blob(Vector3(-L / 2 + .18 + i * .3, y + .08, .02 * (i % 2)), .13, [Color("d99a4e"), Color("c47f38"), Color("e8bd78")][i % 3], 7)
func _table(s: Dictionary, p: Vector3) -> void:
	var t := TownMesh.new(); t.cone(Vector3.ZERO, .30, .10, .70, TownMesh.WOOD, 8); t.cone(Vector3(0, .70, 0), .68, .68, .07, TownMesh.WOOD.lightened(.14), 14); t.cone(Vector3(.2, .77, .1), .07, .08, .15, Color("c9a877"), 8); t.cone(Vector3(-.22, .77, -.15), .07, .08, .15, Color("c9a877"), 8); t.box(Vector3(.05, .80, -.25), Vector3(.22, .03, .22), Color("efe9dc")); t.blob(Vector3(.05, .85, -.25), .09, Color("c47f38"), 6); _furn(t.done(), _in(s, p), s.yaw, Vector3(1.0, .8, 1.0))

# ================================================================ the castle
const CZ := -97.0                     ## front wall of the castle
func _castle() -> void:
	kit.begin("castle"); var t := TownMesh.new(); var blue := SLATE; var g := Color("dcb75c"); var s0 := STONE.lightened(.10); var x := 30.0; var zb := -146.0; var h := 8.5
	var ww := Kit.variant("wall", "castle", func(m: StandardMaterial3D) -> void: m.uv1_scale = Vector3.ONE * .24; m.albedo_color = Color(1.12, 1.10, 1.08))
	var run := func(a: Vector2, b: Vector2) -> void:
		var L := a.distance_to(b); var c := (a + b) / 2; var yaw := atan2(-(b - a).y, (b - a).x); var m := kit.box("wall", Vector3(c.x, h / 2, c.y), Vector3(L, h, 2.4), true, Vector3(0, yaw, 0)); m.material_override = ww; var bb := Basis(Vector3.UP, yaw)
		t.box(Vector3(c.x, h + .2, c.y), Vector3(L, .4, 2.9), g, bb); var n := int(L / 1.8); for i in n: for z in [-1.15, 1.15]: t.box(Vector3(c.x, h + .85, c.y) + bb * Vector3(-L / 2 + (i + .5) * L / n, 0, z), Vector3(L / n * .55, .9, .45), s0, bb)
	run.call(Vector2(-x, CZ), Vector2(-4.2, CZ)); run.call(Vector2(4.2, CZ), Vector2(x, CZ)); run.call(Vector2(-x, CZ), Vector2(-x, zb)); run.call(Vector2(x, CZ), Vector2(x, zb)); var over := kit.box("wall", Vector3(0, h - .9, CZ), Vector3(8.6, 1.8, 2.4), true); over.material_override = ww; t.box(Vector3(0, h + .2, CZ), Vector3(8.6, .4, 2.9), g)
	for i in 12: var q := PI * (i + .5) / 12; t.box(Vector3(cos(q) * 4.0, 3.4 + sin(q) * 3.4, CZ), Vector3(.9, 1.0, 2.8), s0 if i % 2 else s0.darkened(.07), Basis(Vector3.BACK, q))
	for q in [[-x, CZ, 15.0, 3.6], [x, CZ, 15.0, 3.6], [-6.8, CZ, 17.0, 2.9], [6.8, CZ, 17.0, 2.9]]: _mesh(TownMesh.keep_tower(q[2], q[3], blue), null, Vector3(q[0], 0, q[1])); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = q[3] * 1.1; cy.height = 16; cs.shape = cy; cs.position = Vector3(q[0], 8, q[1]); kit.body.add_child(cs)
	for s in [-1.0, 1.0]: kit.prop("banner_blue", Vector3(s * 14.5, 7.4, CZ + 1.28), 0, Vector3.ONE * 1.7); kit.prop("banner_blue", Vector3(s * 22.5, 7.4, CZ + 1.28), 0, Vector3.ONE * 1.7)
	# courtyard
	var pave := kit.box("floor", Vector3(0, -.19, -121), Vector3(58, .4, 48), false); pave.material_override = Kit.variant("floor", "court", func(m: StandardMaterial3D) -> void: m.albedo_color = Color(1.04, 1.02, 1.0); m.uv1_scale = Vector3.ONE * .26); kit.runner(0, -96.0, -110.6, 3.4)
	for s in [-1.0, 1.0]:
		_furn(TownMesh.fountain(), Vector3(s * 15.5, 0, -104.5), 0, Vector3(6.4, 2, 6.4))
		for z in [-100.6, -108.8]: _mesh(TownMesh.tree(Color("6fae52")), null, Vector3(s * 24.5, 0, z)); _post(Vector3(s * 24.5, 0, z), .22, 3)
	# the keep, with a hall inside
	var kx := 17.0; var z0 := -112.0; var z1 := -140.0; var kh := 15.0
	for s in [-1.0, 1.0]: var m := kit.box("wall", Vector3(s * (kx - .6), kh / 2, (z0 + z1) / 2), Vector3(1.2, kh, z0 - z1)); m.material_override = ww; m = kit.box("wall", Vector3(s * (kx + 2.3) / 2, kh / 2, z0 - .6), Vector3(kx - 2.3, kh, 1.2)); m.material_override = ww
	var bk := kit.box("wall", Vector3(0, kh / 2, z1 + .6), Vector3(kx * 2, kh, 1.2)); bk.material_override = ww; var lt := kit.box("wall", Vector3(0, (kh + 5.2) / 2, z0 - .6), Vector3(4.7, kh - 5.2, 1.2)); lt.material_override = ww
	t.box(Vector3(0, kh + .3, (z0 + z1) / 2), Vector3(kx * 2 + 1.4, .6, z0 - z1 + 1.4), g); var rf := blue
	for s in [-1.0, 1.0]: t.quad(Vector3(s * (kx + .9), kh + .5, z0 + .9), Vector3(s * (kx + .9), kh + .5, z1 - .9), Vector3(0, kh + 11.5, z1 - .9), Vector3(0, kh + 11.5, z0 + .9), rf if s > 0 else rf.darkened(.07), Vector3(s, 1, 0)); for k in range(1, 9): var f := k / 9.0; t.box(Vector3(s * lerpf(kx + .9, 0, f), lerpf(kh + .5, kh + 11.5, f) + .06, (z0 + z1) / 2), Vector3(.16, .12, z0 - z1 + 1.8), rf.darkened(.25))
	for z in [z0, z1]: t.tri(Vector3(-kx, kh + .5, z), Vector3(kx, kh + .5, z), Vector3(0, kh + 11.2, z), s0, Vector3(0, 0, z - (z0 + z1) / 2))
	t.cone(Vector3(0, kh + 4.4, z0 + .06), 2.1, 2.1, .01, g, 20) if false else null
	for q in [[0, kh + 4.6, 3.0, 4.2], [-9.5, 10.0, 1.9, 3.6], [9.5, 10.0, 1.9, 3.6], [-9.5, 3.4, 1.9, 3.4], [9.5, 3.4, 1.9, 3.4]]: t.box(Vector3(q[0], q[1], z0 + .06), Vector3(q[2] + .5, q[3] + .5, .3), s0); t.box(Vector3(q[0], q[1], z0 + .2), Vector3(q[2], q[3], .12), Color("4f86bd")); t.box(Vector3(q[0], q[1], z0 + .28), Vector3(.12, q[3], .06), g); t.box(Vector3(q[0], q[1], z0 + .28), Vector3(q[2], .12, .06), g)
	for i in 14: var q := PI * (i + .5) / 14; t.box(Vector3(cos(q) * 2.7, 3.0 + sin(q) * 2.5, z0 + .1), Vector3(.62, .72, .8), g if i % 2 else s0, Basis(Vector3.BACK, q))
	for s in [-1.0, 1.0]: t.box(Vector3(s * 2.75, 1.6, z0 + .1), Vector3(.7, 3.2, .8), s0)
	for q in [[-kx - 2.6, z0 - 1.5, 26.0, 3.4], [kx + 2.6, z0 - 1.5, 26.0, 3.4], [-kx - 3.0, z1 - .5, 34.0, 3.8], [kx + 3.0, z1 - .5, 34.0, 3.8]]: _mesh(TownMesh.keep_tower(q[2], q[3], blue), null, Vector3(q[0], 0, q[1])); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = q[3] * 1.05; cy.height = 20; cs.shape = cy; cs.position = Vector3(q[0], 10, q[1]); kit.body.add_child(cs)
	_mesh(TownMesh.keep_tower(46, 4.6, blue), null, Vector3(0, 0, z1 - 5.4)); _mesh(t.done())
	_hall_inside(kx, z0, z1)
	_sign("CASTLE ALDERMERE", Vector3(0, h - .9, CZ + 1.26), 0, 150)

func _hall_inside(kx: float, z0: float, z1: float) -> void:
	kit.begin("great_hall"); var a := z0 - 1.2; var b := z1 + 1.2; var x := kx - 1.2; var fl := kit.box("floor", Vector3(0, -.022, (a + b) / 2), Vector3(x * 2, .06, a - b), false); fl.material_override = Kit.variant("floor", "hall", func(m: StandardMaterial3D) -> void: m.albedo_color = Color(.80, .83, .92); m.uv1_scale = Vector3.ONE * .30)
	kit.box("vault", Vector3(0, 9.2, (a + b) / 2), Vector3(x * 2, .3, a - b), true); kit.runner(0, z0 + .4, b + 5.4, 3.0)
	var t := TownMesh.new(); var g := Color("dcb75c"); var s0 := STONE.lightened(.10)
	for s in [-1.0, 1.0]:
		for i in 4: var z := lerpf(a - 3.0, b + 5.0, i / 3.0); t.cone(Vector3(s * 9.2, 0, z), .85, .85, .5, s0.darkened(.1), 12); t.cone(Vector3(s * 9.2, .5, z), .62, .56, 7.2, s0, 12); t.cone(Vector3(s * 9.2, 7.7, z), .56, 1.0, 1.0, s0, 12); t.cone(Vector3(s * 9.2, 7.5, z), .66, .66, .2, g, 12); _solid(Vector3(s * 9.2, 3, z), Vector3(1.3, 6, 1.3)); if i < 3: kit.window(Vector3(s * (x - .04), 2.6, z - 3.0), -90.0 * s, 2.0, 4.6, .9)
		t.box(Vector3(s * (x - .06), .7, (a + b) / 2), Vector3(.12, 1.3, a - b), Color("5a76b0")); t.box(Vector3(s * (x - .09), 1.4, (a + b) / 2), Vector3(.18, .1, a - b), g)
		for i in 3: kit.prop("banner_blue", Vector3(s * 5.2, 8.4, lerpf(a - 5, b + 7, i / 2.0)), 0, Vector3.ONE * 1.3)
	# dais and throne
	for i in 3: var w := 11.0 - i * 1.6; t.box(Vector3(0, .12 + i * .2, b + 3.0 - i * .5), Vector3(w, .24, 6.0 - i * 1.0), s0.darkened(.04 * i))
	_solid(Vector3(0, .26, b + 2.2), Vector3(8.2, .56, 4.2)); _solid(Vector3(0, .12, b + 2.8), Vector3(11, .22, 5.8)); var tz := b + 1.5
	t.box(Vector3(0, .88, tz), Vector3(1.3, .52, 1.0), Color("2f4f9a")); t.box(Vector3(0, 2.35, tz - .45), Vector3(1.5, 3.4, .22), g); t.box(Vector3(0, 2.2, tz - .32), Vector3(1.1, 2.4, .1), Color("2f55b8")); t.cone(Vector3(0, 4.0, tz - .45), .42, .02, .9, g, 4, false, PI / 4); for s in [-1.0, 1.0]: t.box(Vector3(s * .74, 1.65, tz + .05), Vector3(.2, .3, 1.1), g); t.cone(Vector3(s * .74, 4.0, tz - .45), .12, .02, .7, g, 6)
	_solid(Vector3(0, 1.6, tz), Vector3(1.7, 3.2, 1.1)); _mesh(t.done())
	for z in [lerpf(a, b, .3), lerpf(a, b, .68)]: kit.prop("chandelier", Vector3(0, 8.2, z), 0, Vector3.ONE * 1.6); kit.light(Vector3(0, 6.6, z), Color(1, .90, .72), 2.2, 15, false, false)
	var rg := kit.prop("ring", Vector3(0, 6.6, b + .12), 0, Vector3.ONE * 1.5); rg.rotation_degrees.x = 90
