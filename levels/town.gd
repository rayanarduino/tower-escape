class_name Town
extends CityParts
## Aldermere: the town that grew around the foot of the Tower. The safe hub between climbs.
## The Tower stands on the origin. South is +Z. Rings outward: plaza, arcade, canal, quay, three streets, the wall.
## The castle stands against the wall to the north, the market to the east, the temple to the west, the shops along the south avenue.

const TOWER_R := 17.0
const PLAZA := 46.0
const WATER := [50.6, 59.0]
const QUAY := 67.0
const AVE := 8.4                       ## half width of an avenue
const NAME := "Aldermere"
const ROOFS := [Color("b5544a"), Color("a8483f"), Color("c26a4e"), Color("5f7f86"), Color("4f6f7c"), Color("6f9a83"), Color("8a5a62"), Color("c98456")]
const WALLS := [Color("f4ecdc"), Color("efe0c6"), Color("f7f3ea"), Color("e8d6bc"), Color("e9e2d6")]

var crowd: Crowd
var hours: Hours
var errands: ErrandsLive
var pastimes: Pastimes; var mummers: Mummers
var own_room: OwnRoom
var _rings: Array[Node3D] = []
var _sun: DirectionalLight3D
var _smith: Rig
var _sails: Node3D

func _build() -> void:
	mode = "Easy"; rng.seed = 77
	_ground(); _tower(); _arcade(); _ramparts(); _castle(); _main_street(); _market(); _temple(); _green(); _wells(); _stables(); _barracks(); _houses(); _avenue(); _yard(); _landmarks(); _loose(); Growth.build(self); CityFill.new().run(self); _chart(); _weld(); hours = Hours.new(); add_child(hours); hours.setup(self); hours.posts(_lamps); _people(); errands = ErrandsLive.new(); add_child(errands); errands.town = self; pastimes = Pastimes.new(); add_child(pastimes); pastimes.setup(self); own_room = OwnRoom.new(); add_child(own_room); own_room.setup(self); mummers = Mummers.new(); add_child(mummers); mummers.setup(self)
## Everything else worth a mark on the map.
func _chart() -> void:
	var cols := {"mara": ROOFS[0], "potion": Color("4f8a72"), "bakery": ROOFS[7], "inn": ROOFS[1], "smith": ROOFS[4], "armor": ROOFS[3], "guild": Color("5b4a86"), "barracks": SLATE}
	for id in doors: var s: Dictionary = doors[id]; map_boxes.append([s.c, s.w, s.d, [s.yaw, cols.get(id, SLATE)]])
	map_boxes.append([Vector3(-109, 0, 0), 24.0, 17.0, [0.0, Color("4f9a8c")]]); map_boxes.append([Vector3(56, 0, -104), 18.0, 7.0, [atan2(56.0, -104.0) + PI, Color("c26a4e")]])
	for q in StreetPlan.row(): map_boxes.append([q.c, q.w, q.d, [0.0, q.roof]])
	for q in stalls: map_boxes.append([q[0], 3.2, 2.4, [q[1], Color("e9b13f")]])
	MiniMap.paint(self)
func spawn_at(_r: int) -> Vector3: return Vector3(0, 0, 104)
func boss_id() -> String: return ""
func room_name(_i: int) -> String: return NAME
func first_goal() -> String: return "Go to the Tower" if Game.profile.guide_done else "Walk up the avenue to the Tower"
func tense() -> bool: return true      # people run in the open; the slow walk belongs to the dungeon
func in_combat() -> bool: return _spar != null and is_instance_valid(_spar) and _spar.engaged()
## Somebody was frightened by a drawn blade. A flurry counts once.
var frights := 0; var _fright_at := -99.0
func fuss() -> void:
	if now - _fright_at < 2.5: return
	frights = 1 if now - _fright_at > 60.0 else frights + 1; _fright_at = now
	if frights == WatchHouse.WARN: Game.notice.emit("The Watch has seen you. Put it away.", "bad")
	elif frights >= WatchHouse.FINE: frights = 0; ask.emit("fine")
## A night in the cells: out at first light, in front of the Watch.
func cells() -> void:
	Game.profile.story["cells"] = int(Game.profile.story.get("cells", 0)) + 1; hours.pass_time(fposmod(6.8 - hours.h - .01, 24.0) + .01); player.global_position = crowd.spot(Vector3(-52.0, 0, -91.5), .6); player.velocity = Vector3.ZERO; player.reset_physics_interpolation(); crowd.resettle(); jobs_changed(); Game.save(); Game.notice.emit("They give you your sword back. It is %s." % Hours.words(hours.h), "")
## A place picked on the map. It lasts until you get there.
var pin: Variant = null
func set_pin(p: Variant) -> void: pin = p; if p != null: Sfx.ui("confirm")
func goal() -> Variant:
	if pin != null: if player.global_position.distance_to(pin * Vector3(1, 0, 1)) < 7.0: pin = null
	return pin + Vector3(0, 2.0, 0) if pin != null else _errand_goal()
func _errand_goal() -> Variant: var g: Variant = errands.goal() if errands and crowd and crowd.ready_ else null; return g if g != null else Vector3(0, 2.2, TOWER_R + 3.0)
## A night at the inn: the clock jumps, and everybody is where that hour would have them.
func sleep_until(hour: float) -> void: hours.pass_time(fposmod(hour - hours.h - .01, 24.0) + .01); crowd.resettle(); jobs_changed(); Game.save(); Game.notice.emit("You slept well. It is %s." % Hours.words(hours.h), "good")
## The small jobs changed: marks, things in the street and the line at the top of the screen follow.
func jobs_changed() -> void: errands.refresh(); var s := errands.words(); objective.emit(s if s != "" else first_goal())
## A climb takes the better part of a morning. The city does not wait for you.
func start_trial() -> void: hours.pass_time(3.0); super()
func _visibility(_all := false) -> void: pass
func _progress() -> void: pass
func _boss_flow(_dt: float) -> void: pass
func _music(_dt: float) -> void: Sfx.music("hub")
func _breathe(_dt: float) -> void: pass
func bake_nav(root: Node3D) -> void: nav_area = AABB(Vector3(-40, -1, 8), Vector3(28, 4, 30)); super(root)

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

# ================================================================ ground, canal, Tower
static func ring_mesh(r0: float, r1: float, y0: float, y1: float, n := 96, a0 := 0.0, a1 := TAU, up := true) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := lerpf(a0, a1, float(i) / n); var b := lerpf(a0, a1, float(i + 1) / n); var p := Vector3(sin(a), 0, cos(a)); var q := Vector3(sin(b), 0, cos(b))
		var v := [p * r0 + Vector3(0, y0, 0), p * r1 + Vector3(0, y1, 0), q * r1 + Vector3(0, y1, 0), q * r0 + Vector3(0, y0, 0)]
		var nn := Vector3.UP if r1 - r0 > .01 else (p + q).normalized() * (1.0 if up else -1.0)
		var f: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]); var idx := [0, 1, 2, 0, 2, 3] if f.dot(nn) < 0 else [0, 2, 1, 0, 3, 2]
		for k in idx: st.set_normal(nn); st.add_vertex(v[k])
	return st.commit()

func _flat(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 1; Kit.toon(m); return m

func _ground() -> void:
	kit.begin("ground"); kit.col_box(Vector3(0, -2, 0), Vector3(400, 4, 400)); depth = -3.0      # one slab under the whole city, past the wall on every side
	var pave := Kit.variant("floor", "plaza", func(m: StandardMaterial3D) -> void: m.albedo_color = Color(1.10, 1.05, .96); m.uv1_scale = Vector3.ONE * .22)
	var cob := Kit.variant("floor", "street", func(m: StandardMaterial3D) -> void: m.albedo_color = Color(1.06, .98, .88); m.uv1_scale = Vector3.ONE * .42)
	_mesh(ring_mesh(TOWER_R - 2, WATER[0], 0, 0), pave); _mesh(ring_mesh(WATER[1], WALL_R, 0, 0), cob); var grass := _flat(Color(.50, .72, .40)); _mesh(ring_mesh(WALL_R, 260, -.3, -.3, 64), grass, Vector3.ZERO, false); _mesh(ring_mesh(260, 520, -.3, 10, 64), _flat(Color(.56, .76, .42)), Vector3.ZERO, false); _mesh(ring_mesh(520, 1500, 10, 34, 64), _flat(Color(.56, .76, .46)), Vector3.ZERO, false)
	# inlaid circles on the plaza
	var gold := _flat(Color(.93, .76, .40)); var blue := _flat(Color(.36, .56, .80))
	for q in [[22.0, 22.5, gold], [28.0, 30.4, blue], [27.4, 27.7, gold], [30.7, 31.0, gold], [44.0, 44.5, gold]]: _mesh(ring_mesh(q[0], q[1], .012, .012), q[2], Vector3.ZERO, false)
	for i in 8: var a := TAU * i / 8; var b := kit.box("gold", Vector3(sin(a) * 37.5, .004, cos(a) * 37.5), Vector3(.16, .02, 12.6), false, Vector3(0, a, 0)); b.material_override = gold; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# canal
	var wm := ShaderMaterial.new(); wm.shader = preload("res://assets/water.gdshader"); _mesh(ring_mesh(WATER[0] - .2, WATER[1] + .2, -1.1, -1.1), wm, Vector3.ZERO, false)
	_mesh(ring_mesh(WATER[0], WATER[0], -2, .02), Kit.mat("stone_world")); _mesh(ring_mesh(WATER[1], WATER[1], -2, .02, 96, 0, TAU, false), Kit.mat("stone_world"))
	for r: float in [WATER[0] - .25, WATER[1] + .25]:
		for i in 4:
			var half := 4.0 / r; var a0 := PI / 2 * i + half; var a1 := PI / 2 * (i + 1) - half
			_mesh(ring_mesh(r - .22, r + .22, 1.0, 1.0, 30, a0, a1), Kit.mat("stone_world")); _mesh(ring_mesh(r + .22, r + .22, 0, 1.0, 30, a0, a1), Kit.mat("stone_world")); _mesh(ring_mesh(r - .22, r - .22, 0, 1.0, 30, a0, a1, false), Kit.mat("stone_world"))
			for k in 16: var a := lerpf(a0, a1, (k + .5) / 16); var wr: float = r + (.27 if r < 55 else -.27); kit.col_box(Vector3(sin(a) * r, .5, cos(a) * r), Vector3((a1 - a0) / 16 * r + .1, 1.0, .46), Vector3(0, a, 0)); kit.col_box(Vector3(sin(a) * wr, 3.0, cos(a) * wr), Vector3((a1 - a0) / 16 * wr + .1, 6.0, .06), Vector3(0, a, 0))
	for i in 4: # bridges
		var a := PI / 2 * i; var b := Basis(Vector3.UP, a); var mid: float = (WATER[0] + WATER[1]) / 2; var L: float = WATER[1] - WATER[0] + 1.2
		var d := kit.box("floor", b * Vector3(0, -.24, mid), Vector3(8.4, .5, L), false, Vector3(0, a, 0)); d.material_override = pave
		for s in [-1.0, 1.0]: kit.box("stone_world", b * Vector3(s * 4.0, .5, mid), Vector3(.5, 1.0, L), true, Vector3(0, a, 0), .06); kit.col_box(b * Vector3(s * 4.0, 1.4, mid), Vector3(.5, 2.4, L), Vector3(0, a, 0))
		for s in [-1.0, 1.0]: for z in [-1.0, 1.0]: var p := b * Vector3(s * 4.0, 0, mid + z * L / 2); kit.box("stone_world", p + Vector3(0, .8, 0), Vector3(.9, 1.6, .9), true, Vector3(0, a, 0), .08); var bl := _mesh(_orb(), null, p + Vector3(0, 1.95, 0)); bl.scale = Vector3.ONE * .36
var _orbm: Mesh
func _orb() -> Mesh:
	if _orbm == null: var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 16; s.rings = 8; s.material = Kit.mat("gold"); _orbm = s
	return _orbm

func _tower() -> void:
	kit.begin("tower"); var stone := Kit.variant("wall", "tower", func(m: StandardMaterial3D) -> void: m.uv1_scale = Vector3.ONE * .13; m.albedo_color = Color(1.12, 1.10, 1.08)); var t := TownMesh.new(); var gold := Color("e3bd62"); var white := Color("f7f3ea"); var y := 0.0; var r := TOWER_R
	for i in 12:
		var h := 30.0 if i > 0 else 24.0; var r1 := r * .955; _mesh(_taper(r, r1, h, 40), stone, Vector3(0, y, 0)); var n := 12 if i % 2 == 0 else 8
		t.cone(Vector3(0, y + h - 1.6, 0), r1 + .5, r1 + 1.3, 1.0, white, 40, false); t.cone(Vector3(0, y + h - .6, 0), r1 + 1.35, r1 + 1.35, .7, gold, 40); t.cone(Vector3(0, y + h + .1, 0), r1 + .9, r1 + .6, .6, white, 40)
		for k in n:
			var a := TAU * (k + .5) / n; var b := Basis(Vector3.UP, a); var rr := lerpf(r, r1, .5); var wh := h * .42; var ww := 1.7 if n == 12 else 2.4
			if i == 0 and absf(wrapf(a, -PI, PI)) < .45: continue
			t.box(b * Vector3(0, 0, rr + .02) + Vector3(0, y + h * .5, 0), Vector3(ww + .7, wh + .7, .6), white, b); t.box(b * Vector3(0, 0, rr + .22) + Vector3(0, y + h * .5, 0), Vector3(ww, wh, .3), Color("4f86bd") if i % 3 else Color("7fc1ea"), b); t.cone(b * Vector3(0, 0, rr - .1) + Vector3(0, y + h * .5 + wh / 2 + .3, 0), ww * .62, .02, ww * 1.5, gold, 4, false, a + PI / 4)
		if i < 4:
			for k in 8: var a := TAU * k / 8 + PI / 8; var b := Basis(Vector3.UP, a); t.box(b * Vector3(0, 0, r + .4) + Vector3(0, y + h * .42, 0), Vector3(1.8, h * .84, 2.2), white, b); t.cone(b * Vector3(0, 0, r + .6) + Vector3(0, y + h * .84, 0), 1.3, .02, 6.5, gold, 4, false, a + PI / 4)
		y += h; r = r1
	_mesh(t.done())
	for i in 24: var a := TAU * i / 24; if i != 0: kit.col_box(Vector3(sin(a) * (TOWER_R - .6), 5, cos(a) * (TOWER_R - .6)), Vector3(4.8, 10, 2.4), Vector3(0, a, 0))
	# the broken ring, one gap for every hundred floors nobody has finished
	for q in [[56.0, 27.0, .12, .05], [118.0, 24.0, -.16, -.035], [196.0, 21.0, .10, .028]]:
		var rn := Node3D.new(); kit.room.add_child(rn); rn.position.y = q[0]; rn.rotation.x = q[2]; rn.set_meta("spin", q[3]); _rings.append(rn); var rt := TownMesh.new()
		for k in 60:
			if k % 12 == 0: continue
			var a := TAU * k / 60; rt.box(Vector3(sin(a) * q[1], 0, cos(a) * q[1]), Vector3(TAU * q[1] / 60 + .1, 1.5, .8), gold, Basis(Vector3.UP, a)); rt.box(Vector3(sin(a) * (q[1] - .5), 0, cos(a) * (q[1] - .5)), Vector3(TAU * q[1] / 60 + .1, .5, .5), Color("9fd8ff"), Basis(Vector3.UP, a))
		var mi := MeshInstance3D.new(); mi.mesh = rt.done(); rn.add_child(mi)
	# cloud wreath hides the top
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5); var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, .95)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.55, Color(.97, .99, 1, .65)); gt.gradient = g; gt.width = 128; gt.height = 128
	var cm := StandardMaterial3D.new(); cm.albedo_texture = gt; cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; cm.disable_fog = true; cm.billboard_keep_scale = true
	for i in 46: var a := rng.randf() * TAU; var q := QuadMesh.new(); q.size = Vector2(70, 34) * rng.randf_range(.7, 1.3); _mesh(q, cm, Vector3(sin(a) * rng.randf_range(4, 46), rng.randf_range(262, 330), cos(a) * rng.randf_range(4, 46)), false)
	# the door
	var z := TOWER_R - .4
	for i in 4: kit.box("stone_world", Vector3(0, .08 + i * .001, z + 3.6 - i * .9), Vector3(11 - i * .8, .16 + i * .0, 1.1), false, Vector3.ZERO, .04)
	var t2 := TownMesh.new(); for s in [-1.0, 1.0]: t2.box(Vector3(s * 4.5, 4.6, z + .7), Vector3(1.7, 9.2, 2.4), white); t2.box(Vector3(s * 4.5, .4, z + .7), Vector3(2.1, .8, 2.8), white.darkened(.12)); t2.box(Vector3(s * 4.5, 9.3, z + .7), Vector3(2.1, .5, 2.8), gold); t2.cone(Vector3(s * 4.5, 9.5, z + .7), 1.3, .02, 4.6, gold, 4, false, PI / 4)
	var N := 16
	for i in N:
		var a := PI * i / N; var b := PI * (i + 1) / N; var c := (a + b) / 2; t2.box(Vector3(cos(c) * 3.55, 5.6 + sin(c) * 3.55, z + .6), Vector3(.75, .95, 2.0), white if i % 2 else white.darkened(.06), Basis(Vector3.BACK, c)); t2.box(Vector3(cos(c) * 4.0, 5.6 + sin(c) * 4.0, z + .75), Vector3(.22, .95, 2.1), gold, Basis(Vector3.BACK, c))
	for s in [-1.0, 1.0]: t2.box(Vector3(s * 3.55, 2.8, z + .6), Vector3(.75, 5.6, 2.0), white.darkened(.04))
	_mesh(t2.done()); for s in [-1.0, 1.0]: kit.col_box(Vector3(s * 4.4, 4, z + .7), Vector3(2.6, 9, 2.8))
	var pm := ShaderMaterial.new(); pm.shader = preload("res://assets/portal.gdshader"); var pq := QuadMesh.new(); pq.size = Vector2(7.2, 9.2); _mesh(pq, pm, Vector3(0, 4.6, z + .5), false); kit.col_box(Vector3(0, 4, z - .2), Vector3(8, 9, 1)); kit.light(Vector3(0, 3, z + 3.5), Color(.45, .75, 1), 2.2, 13, false, false)
	_use(Vector3(0, 0, z + 2.6), "Enter the Tower", func() -> void: ask.emit("gate"), 3.4)

static func _taper(r0: float, r1: float, h: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := Vector3(sin(a), 0, cos(a)); var q := Vector3(sin(b), 0, cos(b)); var u := Vector3(0, h, 0)
		for v in [[p * r0, p], [q * r1 + u, q], [q * r0, q], [p * r0, p], [p * r1 + u, p], [q * r1 + u, q]]: st.set_normal(v[1]); st.add_vertex(v[0])
	return st.commit()

func _arcade() -> void:
	kit.begin("arcade"); var n := 48; var w := TAU * PLAZA / n; var xs := []
	for i in n:
		var a := TAU * i / n; var b := Basis(Vector3.UP, a)
		if i % 12 == 0: continue
		xs.append(Transform3D(b, b * Vector3(0, 0, PLAZA)))
		for s in [-.5, .5]: kit.col_box(b * Vector3(s * w, 1.5, PLAZA), Vector3(.9, 3.0, 1.5), Vector3(0, a, 0))
	_multi(TownMesh.bay(w, 7.2), xs)
	for i in 4: # tall gate piers where the avenues come in
		var b := Basis(Vector3.UP, PI / 2 * i); for s in [-1.0, 1.0]: var p := b * Vector3(s * 4.2, 0, PLAZA); var m := _mesh(TownMesh.spire(11, 2.0, Color("4f9a8c")), null, p); m.rotation.y = PI / 2 * i; kit.col_box(p + Vector3(0, 3, 0), Vector3(2.0, 6, 2.0), Vector3(0, PI / 2 * i, 0))

# ================================================================ houses
static func _clear_of_avenues(p: Vector2, gap: float) -> bool:
	for i in 8:
		var d := Vector2(sin(TAU * i / 8), cos(TAU * i / 8))
		if p.dot(d) > 0 and absf(p.cross(d)) < gap: return false
	return true

func _landmarks() -> void:
	kit.begin("landmarks"); var green := Color("4f9a8c")
	# a few slim bell towers between the roofs, and farms and woods beyond the wall
	for q in [[88, 28, 5.5], [92, 157, 6.0], [88, 205, 5.5], [92, 332, 6.0], [128, 62, 6.0], [128, 118, 6.0], [128, 242, 6.0], [128, 298, 6.0]]:
		var a := deg_to_rad(q[1]); var p := at(q[0], a); _mesh(TownMesh.spire(24 + q[2] * 1.4, q[2], green if int(q[1]) % 2 else Color("b5544a")), null, p, true, a + PI); _solid(p + Vector3(0, 6, 0), Vector3(q[2], 12, q[2]), a)
	var rr := RandomNumberGenerator.new(); rr.seed = 12; var woods := [[], [], []]; var fh := []
	for i in 420:
		var a := rr.randf() * TAU; var rad := rr.randf_range(178, 520)
		if absf(wrapf(a, -PI / 4, PI / 4)) < .06 and rad < 300: continue
		woods[i % 3].append(Transform3D(Basis(Vector3.UP, a * 7).scaled(Vector3.ONE * rr.randf_range(1.3, 2.6)), at(rad, a, maxf(-.3, (rad - 260) * .038))))
	for i in 3: _multi(TownMesh.tree([Color("5f9c46"), Color("78b352"), Color("4f8a48")][i]), woods[i], false)
	for i in 26: var a := rr.randf() * TAU; var rad := rr.randf_range(210, 420); fh.append(Transform3D(Basis(Vector3.UP, rr.randf() * TAU), at(rad, a, maxf(-.3, (rad - 260) * .038 - .3))))
	_multi(TownMesh.house(8, 7, 1, ROOFS[0], WALLS[1], false, 9), fh, false)
	for i in 30: var a := rr.randf() * TAU; var rad := rr.randf_range(200, 330); var f := kit.box("floor", at(rad, a, maxf(-.2, (rad - 260) * .038 + .4)), Vector3(rr.randf_range(24, 44), .1, rr.randf_range(16, 30)), false, Vector3(0, a, 0)); f.material_override = _flat([Color(.90, .80, .42), Color(.62, .78, .36), Color(.74, .62, .40)][i % 3]); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in [0, 1, 3]: var a: float = PI / 2 * i; var rd := kit.box("floor", at(WALL_R + 60, a, -.22), Vector3(8, .1, 116), false, Vector3(0, a, 0)); rd.material_override = _flat(Color(.84, .74, .58))
	# mountains
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nz := FastNoiseLite.new(); nz.seed = 5; nz.frequency = .9; nz.fractal_octaves = 4; var N := 220
	var H := func(i: int, j: int) -> Vector3:
		var a := TAU * i / N; var r := 900.0 + j * 75.0; var p := Vector2(sin(a), cos(a)); var ridge := 1.0 - absf(nz.get_noise_2d(p.x * 4.2 + j * .06, p.y * 4.2)); var up := sin(PI * clampf(j / 8.0, 0, 1)); var big := .5 + .5 * nz.get_noise_2d(p.x * 1.1 + 9, p.y * 1.1)
		return Vector3(p.x * r, 20 + up * (70 + 330 * big * ridge * ridge) + nz.get_noise_2d(i * .9, j * 1.7) * 26 * up, p.y * r)
	for i in N: for j in 8:
		var q := [H.call(i, j), H.call(i + 1, j), H.call(i + 1, j + 1), H.call(i, j + 1)]
		for tr in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector3 = q[tr[0]]; var b: Vector3 = q[tr[1]]; var c: Vector3 = q[tr[2]]; var n := (b - a).cross(c - a).normalized(); if n.y < 0: n = -n; var t := b; b = c; c = t
			var yy := (a.y + b.y + c.y) / 3; var col := Color(.50, .68, .52).lerp(Color(.52, .62, .78), smoothstep(50, 120, yy)).lerp(Color(.96, .98, 1), smoothstep(190, 235, yy + n.y * 40)); var f := (b - a).cross(c - a)
			for v in ([a, b, c] if f.y < 0 else [a, c, b]): st.set_color(col); st.set_normal(n); st.add_vertex(v)
	var mm := StandardMaterial3D.new(); mm.vertex_color_use_as_albedo = true; mm.vertex_color_is_srgb = true; mm.roughness = 1; Kit.toon(mm); _mesh(st.commit(), mm, Vector3.ZERO, false)

func _yard() -> void:
	kit.begin("yard"); var c := Vector3(-26, 0, 22)
	for q in [[0, 6.6, 13.2, 0.0], [0, -6.6, 13.2, 0.0], [-6.6, 0, 13.2, PI / 2]]: for y in [.45, .95]: kit.box("wood", c + Vector3(q[0], y, q[1]), Vector3(q[2], .12, .12), false, Vector3(0, q[3], 0)); kit.col_box(c + Vector3(q[0], .6, q[1]), Vector3(q[2], 1.2, .2), Vector3(0, q[3], 0))
	for x in [-6.6, -2.2, 2.2, 6.6]: for z in [-6.6, 6.6]: kit.box("wood", c + Vector3(x, .6, z), Vector3(.2, 1.2, .2), false)
	var sand := kit.box("floor", c + Vector3(0, .008, 0), Vector3(13, .02, 13), false); sand.material_override = _flat(Color(.93, .82, .60)); sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [-3.4, 0.0, 3.4]: var d := Dummy.new(); d.position = c + Vector3(-4.8, 0, z); d.rotation.y = PI / 2; kit.room.add_child(d); _dummies.append(d); d.hit.connect(func(a: Dictionary) -> void: _hint["hit"] = true; if a.get("arrow", false): _hint["shot"] = true)
	kit.prop("rack", c + Vector3(0, 0, -6.1), 0, Vector3(1.3, 1, 1)); kit.prop("bell", c + Vector3(6.2, 1.4, -5.6), 0, Vector3.ONE * .6); kit.box("wood", c + Vector3(6.2, .7, -5.6), Vector3(.18, 1.4, .18)); _use(c + Vector3(5.6, 0, -4.9), "Wake the sparring frame", _toggle_spar, 2.0)
	kit.sign_text("TRAINING YARD", c + Vector3(7.0, 1.5, -5.6), 90, 46, Color(.30, .26, .24))
	# the mirror and the wall of names
	var mp := Vector3(24, 0, 30); kit.box("stone_world", mp + Vector3(0, .15, 0), Vector3(4, .3, 3), true, Vector3(0, -.68, 0), .06); var mr := kit.prop("mirror", mp + Vector3(0, .3, 0), 180 - 39, Vector3.ONE * 1.35, Vector3(1.4, 2, .5)); if mr: pass
	_use(mp + Vector3(-1.3, 0, 1.6), "Face the mirror", func() -> void: ask.emit("mirror"), 2.6)
	var np := Vector3(15, 0, 38); kit.box("wall", np + Vector3(0, 1.7, 0), Vector3(5.6, 3.4, .7), true, Vector3(0, -.38, 0), .08); kit.box("gold", np + Vector3(0, 3.5, 0), Vector3(5.9, .2, .9), false, Vector3(0, -.38, 0)); var b := Basis(Vector3.UP, -.38); var y := 3.0
	for n in ["Aldric of the Ford", "Ysolde Marr", "Brother Teague", "Hob", "Orrin and Wyn", "Corisande", "Matthias Vane"]: kit.sign_text(n, np + b * Vector3(0, y, .37), rad_to_deg(-.38), 52, Color(.55, .52, .50)); kit.box("dark", np + b * Vector3(0, y, .37), Vector3(n.length() * .115, .02, .02), false, Vector3(0, -.38, .03)); y -= .27
	kit.sign_text(Game.profile.get("name", "Climber"), np + b * Vector3(0, y - .1, .38), rad_to_deg(-.38), 74, Color(.82, .58, .16)); _use(np + b * Vector3(0, 0, 1.4), "Read the names", func() -> void: ask.emit("names"), 2.4)

func _toggle_spar() -> void:
	if _spar and is_instance_valid(_spar): enemies.erase(_spar); _spar.queue_free(); _spar = null; Game.notice.emit("The frame goes still.", ""); return
	_spar = spawn("weak", Vector3(-24.5, 0, 22), PI / 2, "spar"); _spar.immortal = true; _spar.display = "Sparring frame"; _spar.call_deferred("alert", true); Game.notice.emit("The sparring frame wakes. It cannot wound you here.", "")

## Where the climber has been: each shop, the great hall, and every stretch of the wall.
var _deed_t := 0.0; var _wall := {}
func _wander(dt: float) -> void:
	_deed_t -= dt; if _deed_t > 0 or player == null or not Game.has_profile(): return
	_deed_t = .4; var p := player.global_position; var met: Dictionary = Game.profile.story.get_or_add("been", {})
	if p.y > 8.0 and Vector2(p.x, p.z).length() > 148.0:
		_wall[posmod(int(atan2(p.x, p.z) / TAU * 24.0 + 24.0), 24)] = 1; if _wall.size() >= 24: Game.feat("wall")
	elif p.y < 1.5:
		var at_ := "hall" if absf(p.x) < 11.0 and p.z < -117.0 and p.z > -139.0 else ""
		for id in ["mara", "potion", "bakery", "inn", "smith", "armor", "guild"]: var l: Vector3 = doors[id].b.inverse() * (p - doors[id].c); if absf(l.x) < doors[id].w / 2 and absf(l.z) < doors[id].d / 2 - .4: at_ = id
		if at_ != "" and not met.has(at_): met[at_] = 1; if met.size() >= 8: Game.feat("tour")
func _process(dt: float) -> void:
	super(dt); _wander(dt)
	if _sails and is_instance_valid(_sails): _sails.rotate_object_local(Vector3.BACK, dt * .45)
	for r in _rings: r.rotate_object_local(Vector3.UP, dt * float(r.get_meta("spin")))

# ================================================================ houses
## Places where the rows of houses leave room for something else: [centre, radius].
const ROOM := [[Vector2(100, 0), 25.0], [Vector2(-100, 0), 27.0], [Vector2(-72, -72), 20.0], [Vector2(72, 72), 15.0], [Vector2(-74, 76), 14.0], [Vector2(56, -104), 17.0], [Vector2(-56, -106), 17.0]]
var map_boxes: Array = []; var map_trees: Array = []
var _roofs: Array = []
var _lamps: Array = []
var homes: Array = []                ## front doors, for people to come out of
static func _taken(p: Vector2) -> bool:
	if absf(p.x) < 38 and p.y < -88 or absf(p.x) < 25.5 and p.y > 62: return true
	for q in ROOM: if p.distance_to(q[0]) < q[1]: return true
	return p.length() > 142 and absf(wrapf(atan2(p.x, p.y), -PI / 4, PI / 4)) > PI / 4 - .13
func _houses() -> void:
	kit.begin("houses"); const NV := StreetPlan.KINDS; var sets := {}; var dims := StreetPlan.kinds()
	for q in StreetPlan.houses():
		var k: int = q.kind; var p: Vector3 = q.c; var yaw: float = q.yaw; var tall: float = q.tall; var key := [k, int((atan2(p.x, p.z) + PI) / TAU * 3.99)]
		if not sets.has(key): sets[key] = []
		var b := Basis(Vector3.UP, yaw); sets[key].append(Transform3D(b.scaled_local(Vector3(1, tall, 1)), p)); var eave: float = dims[k][2] * 3.0 * tall; _solid(p + Vector3(0, eave / 2, 0), Vector3(dims[k][0] + .1, eave, dims[k][1] + .1), yaw); _roofs.append([k, tall, Transform3D(b, p)]); map_boxes.append([p, dims[k][0], dims[k][1], [yaw, ROOFS[k % ROOFS.size()]]]); homes.append([p + b * Vector3(0, 0, dims[k][1] / 2 + .9), yaw])
	var ms: Array = []; for k in NV: var d: Array = dims[k]; ms.append(TownMesh.house(d[0], d[1], d[2], ROOFS[k % ROOFS.size()], WALLS[k % WALLS.size()], int(Settings.v.quality) > 0, 100 + k))
	for q in sets: _multi(ms[q[0]], sets[q])
	var rs := {}
	for q in _roofs: # one shape for each kind and height of house
		var key := [q[0], q[1]]
		if not rs.has(key): rs[key] = TownMesh.roof_shape(ms[q[0]], dims[q[0]][2] * 3.0 - .3, q[1])
		kit.fine_shape(rs[key], q[2].origin, q[2].basis.get_euler().y)
	# the quay side is closed between houses, so nobody slips behind the rows
static func _cross(r: float) -> bool: return absf(r - 90.3) < 6.6 or absf(r - 117.3) < 6.6

# ================================================================ the south avenue
var _plots := {}
func _plot(id: String) -> Dictionary: var q: Dictionary = _plots[id]; return _shop(id, q.name, q.c, q.yaw, q.w, q.d, q.roof, q.wall, q.floors, q.awning)
func _main_street() -> void:
	kit.begin("street"); _plots = StreetPlan.shops(); var R := PI / 2
	# ---- left as you walk toward the Tower
	var s := _plot("mara"); _counter(s, Vector3(1.6, 0, -1.4), 4.6); _shelf(s, Vector3(1.4, 0, -3.95), 5.4, 0, CityParts.goods); _shelf(s, Vector3(4.65, 0, .6), 3.4, -PI / 2, CityParts.goods); _shelf(s, Vector3(-4.65, 0, -2.2), 3.2, PI / 2, CityParts.goods); s.spots = [Vector3(.4, 0, -.3), Vector3(2.6, 0, -.3)]; s["keep"] = Vector3(1.4, 0, -2.5)
	kit.prop("sacks", _in(s, Vector3(3.8, 0, 3.2)), 30); _use(_in(s, Vector3(1.4, 0, -.5)), "Trade with Mara", _talk, 2.4)
	s = _plot("potion"); _counter(s, Vector3(1.6, 0, -1.4), 4.6, 0, Color("4d6b4e")); _shelf(s, Vector3(1.4, 0, -3.95), 5.4, 0, CityParts.bottles, 4); _shelf(s, Vector3(-4.65, 0, -1.6), 4.0, PI / 2, CityParts.bottles, 4); s.spots = [Vector3(.4, 0, -.3), Vector3(2.6, 0, -.3)]; s["keep"] = Vector3(1.4, 0, -2.5); _use(_in(s, Vector3(1.4, 0, -.5)), "Trade with Odile", func() -> void: ask.emit("shop_potion"), 2.4)
	var t := TownMesh.new(); t.cone(Vector3.ZERO, .5, .62, .75, Color("3c3f4a"), 14); t.cone(Vector3(0, .72, 0), .56, .56, .02, Color("7dff9a"), 14); for i in 3: t.cone(Vector3(cos(i * 2.1) * .42, -.0, sin(i * 2.1) * .42), .05, .05, .1, Color("2b2d35"), 5)
	_furn(t.done(), _in(s, Vector3(3.7, .05, 2.0)), 0, Vector3(1.2, .9, 1.2)); kit.light(_in(s, Vector3(3.7, 1.5, 2.0)), Color(.45, 1, .55), 1.0, 4.0, false); _bubbles(_in(s, Vector3(3.7, .8, 2.0)), Color(.5, 1, .6, .5))
	s = _plot("bakery"); _counter(s, Vector3(1.4, 0, -1.2), 4.4, 0, Color("a8703f")); _shelf(s, Vector3(-1.6, 0, -3.95), 2.6, 0, CityParts.loaves); s.spots = [Vector3(.2, 0, -.1), Vector3(2.4, 0, -.1)]; s["keep"] = Vector3(1.0, 0, -2.3); _use(_in(s, Vector3(1.2, 0, -.3)), "Buy something warm", func() -> void: ask.emit("shop_bakery"), 2.4)
	t = TownMesh.new(); t.box(Vector3(0, .9, 0), Vector3(2.4, 1.8, 1.5), Color("b98a6a")); t.box(Vector3(0, 2.6, -.2), Vector3(1.2, 1.9, 1.0), Color("a87a5c")); t.box(Vector3(0, .95, .76), Vector3(1.1, .8, .06), Color("3a201a")); t.blob(Vector3(0, .80, .72), .26, Color("ff9a3c"), 7); for i in 3: t.blob(Vector3(-.3 + i * .3, 1.08, 1.0), .12, Color("d99a4e"), 6)
	_furn(t.done(), _in(s, Vector3(2.9, 0, -3.5)), s.yaw, Vector3(2.4, 2, 1.6)); kit.light(_in(s, Vector3(2.9, 1.1, -2.2)), Color(1, .6, .3), 1.1, 4.0, false)
	t = TownMesh.new(); for i in 5: t.blob(Vector3(-1.7 + i * .8, 1.18, .05), .16, [Color("d99a4e"), Color("e8bd78"), Color("c47f38")][i % 3], 8)
	_mesh(t.done(), null, _in(s, Vector3(1.4, 0, -1.2)), true, s.yaw)
	s = _plot("inn"); _counter(s, Vector3(4.6, 0, -3.0), 5.0, 0, Color("6b4630")); _shelf(s, Vector3(4.6, 0, -4.95), 5.4, 0, CityParts.bottles, 4); s.spots = [Vector3(3.4, 0, -1.9), Vector3(5.6, 0, -1.9)]; s["keep"] = Vector3(4.6, 0, -4.0); s["seats"] = []; _use(_in(s, Vector3(4.6, 0, -2.0)), "Order a meal", func() -> void: ask.emit("shop_inn"), 2.4); _use(_in(s, Vector3(-6.2, 0, 1.9)), "Take a room upstairs", func() -> void: ask.emit("rest"), 2.2)
	for q in [Vector3(-3.4, 0, -3.9), Vector3(.0, 0, -4.0), Vector3(1.6, 0, 1.9), Vector3(5.2, 0, 1.8)]:
		_table(s, q)
		for i in 3:
			var o := Vector3(sin(i * 2.1 + q.x), 0, cos(i * 2.1 + q.x)) * 1.05; _stool(_in(s, q + o)); s.seats.append([_in(s, q + o), s.yaw + atan2(-o.x, -o.z)])
	t = TownMesh.new(); t.box(Vector3(0, 1.0, 0), Vector3(2.8, 2.0, .9), Color("a59c90")); t.box(Vector3(0, 2.7, -.1), Vector3(1.8, 1.6, .7), Color("958c80")); t.box(Vector3(0, .75, .46), Vector3(1.5, 1.2, .06), Color("2a1a16")); t.box(Vector3(0, 2.05, .1), Vector3(3.1, .16, 1.2), TownMesh.WOOD); _furn(t.done(), _in(s, Vector3(-7.1, 0, -1.0)), s.yaw + PI / 2, Vector3(2.8, 2, 1.0)); kit.fire(_in(s, Vector3(-6.6, .45, -1.0)), .34); kit.light(_in(s, Vector3(-5.6, 1.0, -1.0)), Color(1, .6, .3), 1.6, 6.5, false)
	# ---- right as you walk toward the Tower
	s = _plot("smith"); _counter(s, Vector3(-1.2, 0, -.9), 2.8, 0, Color("5a4a40")); s.spots = [Vector3(-1.8, 0, .2), Vector3(-.4, 0, .2)]; s["keep"] = Vector3(2.4, 0, -.92); _use(_in(s, Vector3(-1.2, 0, 0)), "Speak with Brannoch", func() -> void: ask.emit("shop_smith"), 2.4)
	kit.prop("forge", _in(s, Vector3(3.6, 0, -3.3)), rad_to_deg(s.yaw), Vector3(1, .95, 1), Vector3(2.4, 3.2, 1.4)); kit.fire(_in(s, Vector3(3.6, 1.0, -3.0)), .42); kit.light(_in(s, Vector3(3.4, 1.5, -2.0)), Color(1, .58, .28), 2.0, 6.5, false); kit.prop("anvil", _in(s, Vector3(2.4, 0, .1)), rad_to_deg(s.yaw) + 90, Vector3.ONE, Vector3(1.2, 1.0, .6)); s["anvil"] = _in(s, Vector3(2.4, 0, .1))
	for q in [[-4.0, "w_sword"], [-3.4, "w_axe"], [-2.8, "w_sword"], [-2.2, "w_axe"], [-1.6, "w_sword"]]: var m := kit.prop(q[1], _in(s, Vector3(q[0], 1.25, -4.02))); m.rotation = Vector3(0, s.yaw, 0)
	kit.prop("w_hammer", _in(s, Vector3(-.7, .9, -4.0))).rotation.y = s.yaw; kit.prop("w_spear", _in(s, Vector3(.1, 1.0, -4.0))).rotation.y = s.yaw
	s = _plot("armor"); _counter(s, Vector3(1.6, 0, -1.4), 4.6, 0, Color("6b4630")); s.spots = [Vector3(.4, 0, -.3), Vector3(2.6, 0, -.3)]; s["keep"] = Vector3(1.4, 0, -2.5); _use(_in(s, Vector3(1.4, 0, -.5)), "Trade with Wren Hale", func() -> void: ask.emit("shop_armor"), 2.4)
	for i in 4: var m := kit.prop("w_shield", _in(s, Vector3(-.8 + i * 1.3, 2.2, -4.0))); m.rotation = Vector3(0, s.yaw, 0)
	for q in [Vector3(-3.8, 0, -2.8), Vector3(4.2, 0, 1.0)]: _armor_stand(_in(s, q), s.yaw + (.5 if q.x < 0 else -.9))
	s = _plot("guild"); _counter(s, Vector3(3.4, 0, -2.6), 5.0, 0, Color("5a3a2a")); s.spots = [Vector3(2.4, 0, -1.5), Vector3(4.4, 0, -1.5)]; s["keep"] = Vector3(3.4, 0, -3.7); _use(_in(s, Vector3(3.4, 0, -1.6)), "See your record", func() -> void: ask.emit("guild"), 2.4)
	t = TownMesh.new(); t.box(Vector3(0, 1.7, 0), Vector3(3.4, 1.7, .10), TownMesh.WOOD); t.box(Vector3(0, 1.7, .04), Vector3(3.1, 1.45, .06), Color("c9a877")); for i in 9: t.box(Vector3(-1.2 + (i % 5) * .6, 2.05 - int(i / 5.0) * .62, .09), Vector3(.40, .48, .02), Color("fbf3df") if i % 2 else Color("efe0ae"), Basis(Vector3.BACK, sin(i * 3.0) * .08))
	_mesh(t.done(), null, _in(s, Vector3(-3.6, 0, -5.0)), true, s.yaw)
	for i in 3: kit.prop("banner_blue", _in(s, Vector3(.2 + i * 2.9, 3.5, -5.05)), rad_to_deg(s.yaw), Vector3.ONE * .72)
	_table(s, Vector3(-3.0, 0, .2)); _table(s, Vector3(3.6, 0, 2.0))
	_indoors()
	# shops face each other across a street that is never empty
	for q in [[6.6, 114.5, -90, Color("d9574a")], [6.6, 121.5, -90, Color("e9b13f")]]: _stall(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]), q[3])
	for q in StreetPlan.row(): _mesh(TownMesh.house(q.w, q.d, q.floors, q.roof, q.wall, true, q.seed), null, q.c, true, q.yaw); _solid(q.c + Vector3(0, 4, 0), Vector3(q.w, 8, q.d), q.yaw)

func _stool(p: Vector3) -> void:
	var st := TownMesh.new(); st.cone(Vector3(0, .40, 0), .20, .22, .06, TownMesh.WOOD, 9)
	for k in 3: st.box(Vector3(cos(k * 2.1) * .13, .2, sin(k * 2.1) * .13), Vector3(.05, .42, .05), TownMesh.WOOD)
	var m := st.done(); _mesh(m, null, p); kit.fine(m, Transform3D(Basis(), p))
func _bed(p: Vector3, yaw: float) -> void:
	var t := TownMesh.new(); t.box(Vector3(0, .42, 0), Vector3(.9, .14, 1.9), TownMesh.WOOD); t.box(Vector3(0, .54, .1), Vector3(.86, .14, 1.6), Color("4d6cae")); t.box(Vector3(0, .58, -.75), Vector3(.7, .14, .34), Color("fbf6ea"))
	for x in [-.4, .4]: for z in [-.9, .9]: t.box(Vector3(x, .25, z), Vector3(.08, .5, .08), TownMesh.WOOD)
	_furn(t.done(), p, yaw, Vector3(.9, .8, 1.9))
func _armor_stand(p: Vector3, yaw: float) -> void:
	var r := Rig.new(); kit.room.add_child(r); r.build(false, {"tunic": Color(.35, .28, .22), "tunic_mat": "leather_brown", "skin": Color(.62, .44, .28), "armor": true, "helm": true, "bald": true}); r.position = p; r.rotation.y = yaw; r.set_process(false); r.advance(.1); _solid(p + Vector3(0, .9, 0), Vector3(.6, 1.8, .6))
func _bubbles(p: Vector3, c: Color) -> void:
	var q := CPUParticles3D.new(); q.amount = 10; q.lifetime = 1.6; q.mesh = Fx._quad(c, .10, false); q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; q.emission_sphere_radius = .32; q.gravity = Vector3(0, .5, 0); q.initial_velocity_min = .05; q.initial_velocity_max = .2; q.position = p; q.visibility_range_end = 18; kit.room.add_child(q)
var stalls: Array = []
func _stall(p: Vector3, yaw: float, c: Color) -> void:
	_furn(TownMesh.stall(c), p, yaw, Vector3(3.2, 2, 1.1), Vector3(0, 0, .55)); stalls.append([p, yaw])
var benches: Array = []
func _bench(p: Vector3, yaw: float) -> void:
	if _bm == null: _bm = TownMesh.bench()
	benches.append([p, yaw]); kit.fine(_bm, Transform3D(Basis(Vector3.UP, yaw), p)); kit.plan(p + Vector3(0, .3, 0), Vector3(1.8, .6, .5), Vector3(0, yaw, 0))
var _bm: Mesh
func _tree(p: Vector3, i: int, s := 1.2) -> void: map_trees.append(p); _mesh(TownMesh.tree([Color("6fae52"), Color("83bd5a"), Color("f0a9bd")][i % 3]), null, p, true, i * 2.0).scale = Vector3.ONE * s; _post(p, .19 * s, 2.4 * s)

# ================================================================ squares
func _market() -> void:
	kit.begin("market"); var c := Vector3(100, 0, 0); _furn(TownMesh.fountain(), c + Vector3(0, 0, -11), 0, Vector3(6.4, 2, 6.4))
	_mesh(ring_mesh(0, 22.5, .010, .010, 48), Kit.variant("floor", "plaza", func(_m: StandardMaterial3D) -> void: pass), c, false); _mesh(ring_mesh(21.6, 22.3, .02, .02, 48), _flat(Color(.93, .76, .40)), c, false)
	var cols := [Color("d9574a"), Color("4d86c6"), Color("e9b13f"), Color("6fae52"), Color("b05a8c"), Color("3f9a94")]
	for i in 6:
		for s in [-1.0, 1.0]:
			if s < 0 and i in [2, 3]: continue
			_stall(c + Vector3(-15.0 + i * 6.0, 0, s * (15.5 if i in [1, 2, 3, 4] else 12.0)), PI if s > 0 else 0.0, cols[(i + (2 if s > 0 else 0)) % 6])
	for q in [[-8.0, -7.0], [8.0, -7.0], [-9.5, 8.6], [9.5, 8.6]]: _bench(c + Vector3(q[0], 0, q[1]), PI if q[1] > 0 else 0.0)
	for i in 4: _tree(c + at(20.0, PI / 4 + PI / 2 * i), i)
	_sign("MARKET SQUARE", c + Vector3(-22.6, 3.1, 9.6), -90, 110); kit.box("wood", c + Vector3(-22.5, 3.1, 9.6), Vector3(.12, .7, 4.0), false); kit.box("wood", c + Vector3(-22.5, 1.5, 9.6), Vector3(.18, 3, .18))

func _temple() -> void:
	kit.begin("temple"); var c := Vector3(-108, 0, 0); var t := TownMesh.new(); var w := Color("fbf8f0"); var g := Color("dcb75c"); var rf := Color("4f9a8c"); var b := Basis(Vector3.UP, PI / 2)
	t.box(Vector3(0, .3, 0), Vector3(17, .6, 25), w.darkened(.08)); for i in 3: t.box(Vector3(0, .1 + i * .15, 13.6 - i * .5), Vector3(11, .2, 1.4), w.darkened(.05)); t.box(Vector3(0, 6, -1), Vector3(12, 11, 21), w); t.box(Vector3(0, 11.6, -1), Vector3(13, .5, 22), g)
	for s in [-1.0, 1.0]:
		t.quad(Vector3(s * 6.9, 11.6, 10.4), Vector3(s * 6.9, 11.6, -12.4), Vector3(0, 19.5, -12.4), Vector3(0, 19.5, 10.4), rf if s > 0 else rf.darkened(.07), Vector3(s, 1, 0)); t.box(Vector3(s * 7.2, 3.6, -1), Vector3(2.8, 6, 19), w.darkened(.02)); t.quad(Vector3(s * 8.9, 6.4, 9), Vector3(s * 8.9, 6.4, -11), Vector3(s * 5.9, 9.0, -11), Vector3(s * 5.9, 9.0, 9), rf, Vector3(s, 1, 0))
		for i in 4: t.window(Vector3(s * 8.6, 3.4, -8 + i * 4.8), Vector3(s, 0, 0), 1.2, 3.0); t.cone(Vector3(s * 5.0, .6, 11.6), .48, .42, 6.6, w, 12); t.cone(Vector3(s * 1.9, .6, 11.6), .48, .42, 6.6, w, 12) if i == 0 else null
	for z in [10.4, -12.4]: t.tri(Vector3(-6.9, 11.6, z), Vector3(6.9, 11.6, z), Vector3(0, 19.3, z), w, Vector3(0, 0, z))
	t.box(Vector3(0, 7.6, 11.4), Vector3(12.4, .8, 2.2), g); t.tri(Vector3(-6.4, 8, 12.5), Vector3(6.4, 8, 12.5), Vector3(0, 11.0, 12.5), w, Vector3.BACK); for s in [-1.0, 1.0]: t.quad(Vector3(s * 6.7, 8, 12.8), Vector3(s * 6.7, 8, 9.6), Vector3(0, 11.3, 9.6), Vector3(0, 11.3, 12.8), rf, Vector3(s, 1, 0))
	t.box(Vector3(0, 2.7, 9.56), Vector3(3.6, 4.4, .2), g); t.box(Vector3(0, 2.6, 9.66), Vector3(3.0, 4.0, .16), Color("8a5a38")); t.box(Vector3(0, 2.6, 9.76), Vector3(.08, 4.0, .06), g); _mesh(t.done(), null, c, true, PI / 2); _solid(c + Vector3(-1, 5, 0), Vector3(21, 10, 17)); _solid(c + Vector3(0, .15, 0), Vector3(28, .5, 11)); for z in [-5.0, -1.9, 1.9, 5.0]: _solid(c + Vector3(11.6, 3, z), Vector3(1, 6, 1))
	_mesh(TownMesh.spire(30, 6.5, rf), null, c + Vector3(-13.5, 0, 0)); var ring := kit.prop("ring", c + b * Vector3(0, 14.6, 10.5), 90, Vector3.ONE * 2.0); ring.rotation_degrees = Vector3(90, 90, 0)
	_mesh(ring_mesh(0, 14, .010, .010, 40), Kit.variant("floor", "plaza", func(_m: StandardMaterial3D) -> void: pass), Vector3(-84, 0, 0), false)
	for q in [[-88, 11.5, PI], [-80, 11.5, PI], [-88, -11.5, 0.0], [-80, -11.5, 0.0]]: _bench(Vector3(q[0], 0, q[1]), q[2])
	for i in 6: _tree(Vector3(-92 + (i % 3) * 8.0, 0, 14.5 if i < 3 else -14.5), i * 2, 1.3)
	_sign("TEMPLE OF THE WISH", c + Vector3(12.56, 7.62, 0), 90, 150, Color(1, .97, .86))

func _green() -> void:
	# a pond and trees on the north-west avenue
	kit.begin("green"); var c := Vector3(-72, 0, -72); _mesh(ring_mesh(0, 18.5, .012, .012, 40), _flat(Color(.52, .74, .40)), c, false); var wm := ShaderMaterial.new(); wm.shader = preload("res://assets/water.gdshader"); var pc := c + Vector3(-7, 0, 7)
	_mesh(ring_mesh(0, 4.6, .03, .03, 28), wm, pc, false); var t := TownMesh.new(); t.ring_wall(4.5, 5.1, 0, .35, STONE, 22); _furn(t.done(), pc, 0, Vector3(9.0, 1, 9.0))
	var d := Vector3(1, 0, 1).normalized(); var s := Vector3(1, 0, -1).normalized(); var path := kit.box("floor", c + Vector3(0, .016, 0), Vector3(6, .02, 37), false, Vector3(0, PI / 4, 0)); path.material_override = _flat(Color(.90, .82, .66)); path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [[13, 7], [13, -8], [4, 13], [-9, 14], [9, 12], [-14, -6], [-4, -13], [12, -13], [-13, -11]]: _tree(c + d * q[0] + s * q[1], q[0] + 20, 1.35)
	for q in [[8.0, 5.0, 1], [-4.0, 5.0, 1], [6.0, -5.0, -1]]: _bench(c + d * q[0] + s * q[1], atan2(-s.x * q[2], -s.z * q[2]))
	var fl := TownMesh.new(); var rr := RandomNumberGenerator.new(); rr.seed = 3
	for i in 90:
		var p := at(rr.randf_range(4, 17.5), rr.randf() * TAU)
		if absf(p.dot(s)) < 3.4 or (p + c).distance_to(pc) < 5.6: continue
		fl.blob(p + Vector3(0, .14, 0), .10, [Color("e2607a"), Color("f2c14e"), Color("f7f3ea"), Color("8f7ae0")][i % 4], 5); fl.box(p + Vector3(0, .06, 0), Vector3(.03, .14, .03), Color("4f8a48"))
	_mesh(fl.done(), null, c, false)

func _wells() -> void:
	kit.begin("wells")
	for q in [Vector3(72, 0, 72), Vector3(-74, 0, 76)]:
		var c: Vector3 = q; _furn(TownMesh.well(), c + (Vector3(6, 0, -6) if c.x > 0 else Vector3(-6, 0, -2)), 0, Vector3(2.2, 1.6, 2.2))
	for q in [[Vector3(66, 0, 78), 2.3], [Vector3(-80, 0, 82), 2.4], [Vector3(-66, 0, 84), -2.4]]: _bench(q[0], q[1])
	_tree(Vector3(78, 0, 78), 2, 1.5); _tree(Vector3(-82, 0, 72), 1, 1.5)
	# washing on the line
	var t := TownMesh.new(); for s in [-1.0, 1.0]: t.box(Vector3(s * 3.2, 1.1, 0), Vector3(.1, 2.2, .1), TownMesh.WOOD)
	t.box(Vector3(0, 2.1, 0), Vector3(6.4, .02, .02), Color("d8c49a")); for i in 7: t.box(Vector3(-2.6 + i * .86, 1.68, 0), Vector3(.62, .8 - (i % 3) * .14, .03), [Color("fbf6ea"), Color("4d86c6"), Color("e9b13f"), Color("d9574a")][i % 4])
	_mesh(t.done(), null, Vector3(-68, 0, 70), true, .8); for s in [-1.0, 1.0]: _solid(Vector3(-68, 1, 70) + Basis(Vector3.UP, .8) * Vector3(s * 3.2, 0, 0), Vector3(.2, 2, .2))

func _stables() -> void:
	kit.begin("stables"); var c := Vector3(56, 0, -104); var a := atan2(c.x, c.z) + PI; var b := Basis(Vector3.UP, a); var t := TownMesh.new(); var w := TownMesh.WOOD
	t.box(Vector3(0, 2.0, -4.4), Vector3(17, 4.0, .3), w.lightened(.12)); for s in [-1.0, 1.0]: t.box(Vector3(s * 8.5, 2.0, -1.6), Vector3(.3, 4.0, 5.8), w.lightened(.08)); _solid(c + b * Vector3(s * 8.5, 2, -1.6), Vector3(.4, 4, 5.8), a)
	_solid(c + b * Vector3(0, 2, -4.4), Vector3(17, 4, .4), a)
	for i in 6: var x := -8.4 + i * 3.36; t.box(Vector3(x, 1.8, 1.2), Vector3(.26, 3.6, .26), w); if i in [1, 2, 3, 4]: t.box(Vector3(x, .75, -1.6), Vector3(.14, 1.5, 5.4), w); _solid(c + b * Vector3(x, .8, -1.6), Vector3(.2, 1.6, 5.4), a)
	t.quad(Vector3(-9, 3.5, 2.2), Vector3(9, 3.5, 2.2), Vector3(9, 6.2, -2.0), Vector3(-9, 6.2, -2.0), Color("c26a4e"), Vector3(0, 1, 1)); t.quad(Vector3(-9, 3.9, -5.0), Vector3(9, 3.9, -5.0), Vector3(9, 6.2, -2.0), Vector3(-9, 6.2, -2.0), Color("b05a42"), Vector3(0, 1, -1)); t.quad(Vector3(-9, 3.46, 2.2), Vector3(9, 3.46, 2.2), Vector3(9, 6.16, -2.0), Vector3(-9, 6.16, -2.0), Color("6b3a30"), Vector3(0, -1, -1)); for s in [-1.0, 1.0]: t.tri(Vector3(s * 8.6, 3.7, 1.8), Vector3(s * 8.6, 3.9, -4.6), Vector3(s * 8.6, 6.1, -2.0), w.lightened(.1), Vector3(s, 0, 0))
	_mesh(t.done(), null, c, true, a)
	for i in 4: var p := c + b * Vector3(-6.7 + i * 3.36 + (3.36 if i > 1 else 0.0), 0, -1.9); _furn(TownMesh.horse([Color("8a5a38"), Color("d8c8ae"), Color("4a342a"), Color("a9704a")][i]), p, a, Vector3(.8, 2, 2.4))
	for q in [Vector3(-7.2, 0, 3.8), Vector3(-5.6, 0, 4.2), Vector3(-6.4, .82, 4.0)]: _furn(TownMesh.hay(), c + b * q, a + q.x, Vector3(1.3, .8, .8))
	_sign("STABLES", c + b * Vector3(0, 3.2, 2.0), rad_to_deg(a), 120); kit.box("wood", c + b * Vector3(0, 3.2, 1.9), Vector3(4.4, .7, .1), false, Vector3(0, a, 0))

func _barracks() -> void:
	kit.begin("barracks"); var c := Vector3(-56, 0, -106); var a := atan2(c.x, c.z) + PI; var b := Basis(Vector3.UP, a); var s := _shop("barracks", "City Watch", c + b * Vector3(0, 0, -4), a, 15.0, 9.0, SLATE, STONE, 1); s.spots = [Vector3(1, 0, 0), Vector3(3, 0, 1)]
	for i in 4: _bed(_in(s, Vector3(-1.4 + i * 2.2, 0, -3.0)), s.yaw)
	kit.prop("rack", _in(s, Vector3(-6.6, 0, -1.2)), rad_to_deg(s.yaw) + 90, Vector3(1.2, 1, 1), Vector3(2.2, 1.6, .5))
	for i in 3: var d := Dummy.new(); d.position = c + b * Vector3(-4 + i * 4.0, 0, 7.5); d.rotation.y = a + PI; kit.room.add_child(d); _dummies.append(d)
	for i in 2: kit.prop("banner_blue", c + b * Vector3(-3.0 + i * 6.0, 6.9, .60), rad_to_deg(a), Vector3.ONE * 1.1)

# ================================================================ street furniture
## Slides a street fixture along its street until no doorway is behind it.
func _avenue() -> void:
	kit.begin("furniture"); var lamps := []; var trees := [[], [], []]
	for i in 8: for p in StreetPlan.lamps(i): lamps.append(Transform3D(Basis(), p))
	for i in 24:
		var a := TAU * (i + .5) / 24
		if i % 2: lamps.append(Transform3D(Basis(), at(61.0, a)))
		else: trees[i / 2 % 3].append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * 1.1), at(61.2, a)))
	for i in 16: var a := TAU * (i + .5) / 16; trees[i % 3].append(Transform3D(Basis(Vector3.UP, i * 2.0).scaled(Vector3.ONE * 1.25), at(40.5, a, .3))); var pl := kit.box("stone_world", at(40.5, a, .25), Vector3(2.4, .5, 2.4), true, Vector3(0, a, 0), .08); if pl: pass
	_multi(TownMesh.lamp(), lamps); for l in lamps: _post(l.origin, .13, 3.4); _lamps.append(l.origin)
	for i in 3: _multi(TownMesh.tree([Color("6fae52"), Color("83bd5a"), Color("f0a9bd")][i]), trees[i]); for q in trees[i]: map_trees.append(q.origin); _post(q.origin, .22, 2.8)
	for i in 8: var a := TAU * (i + .25) / 8; _bench(at(35.5, a), a + PI)
	for i in [1, 2, 3, 4, 5, 6]: var a: float = TAU * (i + .36) / 8; _bench(at(67.0, a), a + PI)
	var bx := []; for q in benches: bx.append(Transform3D(Basis(Vector3.UP, q[1]), q[0]))
	_multi(TownMesh.bench(), bx)
	for q in [[6.4, 128.5, 8.0], [-6.4, 131.0, 172.0]]: var y := deg_to_rad(q[2]); _furn(TownMesh.cart(), Vector3(q[0], 0, q[1]), y, Vector3(1.9, 1.6, 2.7))
	var bt := TownMesh.new(); var cols := [Color("d9574a"), Color("f3c44f"), Color("4d86c6"), Color("f7f3ea")]
	for z in StreetPlan.BUNTING:
		for i in 22:
			var f0 := i / 22.0; var f1 := (i + 1) / 22.0; var y := func(f: float) -> float: return 7.4 - sin(PI * f) * 1.5
			var a := Vector3(-8.6 + 17.2 * f0, y.call(f0), z); var b := Vector3(-8.6 + 17.2 * f1, y.call(f1), z); bt.box((a + b) / 2, Vector3(.8, .03, .03), Color("6b5240")); var c := (a + b) / 2 - Vector3(0, .62, 0)
			for s in [-1.0, 1.0]: bt.tri(a.lerp(b, .1), b.lerp(a, .1), c, cols[i % 4], Vector3(0, 0, s))
	_mesh(bt.done(), null, Vector3.ZERO, false)
	# signposts where the avenues meet the quay
	for i in 4: var a := PI / 2 * i; _signpost(Basis(Vector3.UP, a) * Vector3(-7.4, 0, 65.0), a)
func _signpost(p: Vector3, _a: float) -> void:
	kit.box("wood", p + Vector3(0, 1.5, 0), Vector3(.16, 3.0, .16)); var k := 0
	for q in [["Shops", Vector3(0, 0, 100)], ["Market", Vector3(100, 0, 0)], ["Castle", Vector3(0, 0, -96)], ["Temple", Vector3(-100, 0, 0)]]:
		var d: Vector3 = q[1] - p; var yaw := atan2(d.x, d.z); var b := Basis(Vector3.UP, yaw); var y := 2.75 - k * .42; k += 1
		var m := kit.box("wood", p + b * Vector3(0, y, .55), Vector3(.07, .32, 1.2), false, Vector3(0, yaw, 0)); if m: pass
		for s in [-1.0, 1.0]: _sign(q[0], p + b * Vector3(s * .045, y, .55), rad_to_deg(yaw) + 90 * s, 58)

# ================================================================ things that move when you touch them
func _loose() -> void:
	kit.begin("loose"); var rr := RandomNumberGenerator.new(); rr.seed = 21
	for q in StreetPlan.LOOSE: Loose.make(self, q[2], Vector3(q[0], 0, q[1]), rr.randf() * TAU)
	for q in stalls: var b := Basis(Vector3.UP, q[1]); Loose.make(self, ["crate", "basket", "pot", "barrel"][rr.randi() % 4], q[0] + b * Vector3(2.25, 0, .3), rr.randf() * TAU); if rr.randf() < .6: Loose.make(self, ["basket", "crate"][rr.randi() % 2], q[0] + b * Vector3(-2.2, 0, -.2), rr.randf() * TAU)
	for q in [Vector3(75, 0, 69), Vector3(76, 0, 67.6), Vector3(-78, 0, 77), Vector3(48, 0, -97), Vector3(50, 0, -98), Vector3(-48, 0, -99), Vector3(-24, 0, -100), Vector3(26, 0, -114), Vector3(24.6, 0, -115)]: Loose.make(self, ["barrel", "crate", "pot"][rr.randi() % 3], q, rr.randf() * TAU)
	for i in 34: # by front doors all over town
		if homes.is_empty(): break
		var h: Array = homes[rr.randi() % homes.size()]; var b := Basis(Vector3.UP, h[1]); Loose.make(self, ["pot", "barrel", "basket", "crate"][rr.randi() % 4], h[0] + b * Vector3(1.9 if i % 2 else -1.9, 0, -.3), rr.randf() * TAU)

func _people() -> void:
	kit.begin("people"); crowd = Crowd.new(); crowd.town = self; kit.room.add_child(crowd); crowd.populate(); _mara = null
func _talk() -> void: super()
