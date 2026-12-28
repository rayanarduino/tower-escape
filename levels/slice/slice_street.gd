class_name SliceStreet
extends Floor1
## Forty metres of South Avenue, rebuilt to look real. Same footprints, heights and street width as the town; the player, goblins and rules are the game's own.
## Left of the street is west (x < 0), the Tower stands north at the origin, as in the town.

const Z0 := 70.0; const Z1 := 111.0      ## how far you can walk
const PRESETS := ["Laptop", "Medium", "High"]
## [wall, roof, door, shutters, awning colours or none, floors above the shop]
const STYLE := {
	"mara": ["plaster_white", "roof_red", "door_green", "door_green", ["cloth_blue", "cloth_cream"], 1], "potion": ["plaster_sage", "roof_green", "door", "door", ["cloth_green", "cloth_cream"], 1], "bakery": ["plaster_ochre", "roof_red", "door", "door_blue", ["cloth_gold", "cloth_cream"], 1],
	"inn": ["plaster_white", "roof_red", "door", "door_green", [], 2], "smith": ["rubble", "roof_slate", "door", "", [], 1], "armor": ["plaster_rose", "roof_slate", "door_blue", "door_blue", ["cloth_red", "cloth_cream"], 1], "guild": ["plaster_sky", "roof_plum", "door", "door", [], 2]}
const EXTRA := [["plaster_ochre", "roof_red", "door", "door_green", [], 2], ["plaster_rose", "roof_slate", "door_blue", "door_blue", [], 2], ["plaster_white", "roof_green", "door_green", "door", [], 2]]
var foes := true; var preset := 1; var _sun: DirectionalLight3D; var _back := 0.0

func _build() -> void:
	mode = "Normal"; safe = false; rng.seed = 5; kit.begin("slice"); kit.col_box(Vector3(0, -2, 90), Vector3(120, 4, 140)); depth = -3.0
	_ground(); var i := 0
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/slice/street.json")): _house(s, i); i += 1
	_gaps(); _things(); _north(); _south()
	for x: float in [-8.55, 8.55]: kit.col_box(Vector3(x * 1.06, 6, 90), Vector3(.9, 12, 60))
	kit.col_box(Vector3(0, 6, Z0 - .5), Vector3(24, 12, 1)); kit.col_box(Vector3(0, 6, Z1 + .5), Vector3(24, 12, 1))
func spawn_at(_r: int) -> Vector3: return Vector3(0, 0, 107)
func boss_id() -> String: return ""
func room_name(_i: int) -> String: return "South Avenue"
func first_goal() -> String: return "Try the realistic street"
func goal() -> Variant: return null
func tense() -> bool: return true
func _visibility(_all := false) -> void: pass
func _progress() -> void: pass
func _boss_flow(_dt: float) -> void: pass
func _breathe(_dt: float) -> void: pass
func _music(_dt: float) -> void: Sfx.music("hub")
func bake_nav(root: Node3D) -> void: nav_area = AABB(Vector3(-9, -1, Z0), Vector3(18, 4, Z1 - Z0)); super(root)
func _ready() -> void:
	super(); cam.cam.far = 900.0
	for l in cam.cam.get_children(): if l is OmniLight3D: l.light_energy *= .12       # the painted rim light belongs to the drawn style
	set_foes(foes)
	for id in ["goblin", "weak", "warrior", "archer", "bomber"]: Looks.make(id).free()      # nothing to load in the middle of a fight

# ================================================================ light
func _environment() -> void:
	amb = "amb_town"; env = WorldEnvironment.new(); env.environment = Environment.new(); add_child(env); _sun = DirectionalLight3D.new(); add_child(_sun); look(preset)
## Three qualities. FSR 2 and TAA both smooth over time, so only one of them is ever on.
func look(q: int) -> void:
	preset = q; var e := env.environment; var sm: PanoramaSkyMaterial
	if e.sky == null: sm = PanoramaSkyMaterial.new(); sm.panorama = load("res://assets/slice/sky_day.webp"); sm.energy_multiplier = 1.0; e.sky = Sky.new(); e.sky.sky_material = sm; e.sky.radiance_size = Sky.RADIANCE_SIZE_256; e.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.background_energy_multiplier = 2.0; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 1.0; e.ambient_light_energy = 1.0; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = .92; e.adjustment_enabled = true; e.adjustment_saturation = 1.14; e.adjustment_contrast = 1.06
	e.ssao_enabled = true; e.ssao_radius = 1.6; e.ssao_intensity = 2.2; e.ssao_power = 1.6; e.ssao_light_affect = .08; e.ssil_enabled = q == 2; e.ssil_intensity = .8
	e.ssr_enabled = q == 2; e.ssr_max_steps = 48; e.sdfgi_enabled = q >= 1; e.sdfgi_use_occlusion = true; e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = .25; e.sdfgi_bounce_feedback = .45; e.sdfgi_energy = 1.0; e.sdfgi_read_sky_light = true; RenderingServer.gi_set_use_half_resolution(q < 2)
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], q < 2, .5, 2, 50, 300)
	e.glow_enabled = true; e.glow_intensity = .30; e.glow_bloom = .02; e.glow_hdr_threshold = 1.3; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true; e.fog_light_color = Color(.70, .80, .92); e.fog_light_energy = 1.0; e.fog_density = .0009; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = .35; e.fog_sun_scatter = .12
	e.volumetric_fog_enabled = q == 2; e.volumetric_fog_density = .0045; e.volumetric_fog_albedo = Color(.95, .96, 1.0); e.volumetric_fog_anisotropy = .55; e.volumetric_fog_length = 70.0; e.volumetric_fog_ambient_inject = .25
	_sun.rotation_degrees = Vector3(-48, 28, 0); _sun.light_color = Color(1.0, .945, .855); _sun.light_energy = 3.1; _sun.light_angular_distance = .53 if q == 2 else 0.0; _sun.shadow_enabled = true; _sun.shadow_bias = .04; _sun.shadow_normal_bias = 1.4; _sun.shadow_blur = 1.0; _sun.directional_shadow_max_distance = [55.0, 80.0, 120.0][q]; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sun.directional_shadow_split_1 = .07; _sun.directional_shadow_split_2 = .20; _sun.directional_shadow_split_3 = .48; _sun.directional_shadow_blend_splits = q > 0
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][q], q < 2); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	var fx_ := is_inside_tree() and get_viewport() is Window
	if fx_: var v := get_viewport(); v.msaa_3d = Viewport.MSAA_DISABLED; v.scaling_3d_mode = [Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2, Viewport.SCALING_3D_MODE_BILINEAR][q]; v.scaling_3d_scale = [.67, .67, 1.0][q]; v.use_taa = q != 1; v.fsr_sharpness = .3; v.mesh_lod_threshold = [3.0, 1.5, 1.0][q]
## Puts back what the rest of the game uses.
static func restore(v: Viewport) -> void: v.use_taa = false; v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.mesh_lod_threshold = 1.0; v.msaa_3d = Viewport.MSAA_2X; RenderingServer.gi_set_use_half_resolution(false)

# ================================================================ building
func _put(k: SliceKit, far := 0.0, shadow := true) -> MeshInstance3D: var m := k.done(far, shadow); kit.room.add_child(m); return m
func _rr(s: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = 900 + s; return r
func _ground() -> void:
	var k := SliceKit.new(); k.clean = func(p: Vector3) -> float: return clampf(1.0 - .75 * smoothstep(5.6, 8.4, absf(p.x)), 0.0, 1.0)
	var xs := [-8.7, -7.4, -6.95, -4, 0, 4, 6.95, 7.4, 8.7]
	for z in range(60, 152, 4):
		for i in xs.size() - 1:
			if i in [1, 6]: continue
			var m := "slab" if i in [0, 7] else "paving"; k.quad(m, Vector3(xs[i], 0.0, z), Vector3(xs[i + 1], 0.0, z), Vector3(xs[i + 1], 0.0, z + 4), Vector3(xs[i], 0.0, z + 4), [1.0, 1.0, 1.0, 1.0] if m == "paving" else ([.55, 1.0, 1.0, .55] if i == 0 else [1.0, .55, .55, 1.0]), Vector3.UP)
		for s: float in [-1.0, 1.0]: # the gutter: a shallow run of stone either side
			k.quad("trim", Vector3(s * 6.95, 0, z), Vector3(s * 7.17, -.035, z), Vector3(s * 7.17, -.035, z + 4), Vector3(s * 6.95, 0, z + 4), [1, .6, .6, 1], Vector3(-s * .15, 1, 0).normalized()); k.quad("trim", Vector3(s * 7.17, -.035, z), Vector3(s * 7.4, 0, z), Vector3(s * 7.4, 0, z + 4), Vector3(s * 7.17, -.035, z + 4), [.6, 1, 1, .6], Vector3(s * .15, 1, 0).normalized())
	k.quad("slab", Vector3(-46, -.02, 17), Vector3(46, -.02, 17), Vector3(46, -.02, 60), Vector3(-46, -.02, 60), [1, 1, 1, 1], Vector3.UP); _put(k, 0, false)
	k = SliceKit.new(); for s: float in [-1.0, 1.0]: k.quad("slab", Vector3(s * 8.7, -.03, 56), Vector3(s * 44, -.03, 56), Vector3(s * 44, -.03, 152), Vector3(s * 8.7, -.03, 152), [1, 1, 1, 1], Vector3.UP)
	_put(k, 0, false)

## One building from one footprint: shop below, timbered rooms above, tiled roof with dormers and a chimney.
func _house(s: Dictionary, idx: int) -> void:
	var st: Array = STYLE.get(s.id, EXTRA[idx % EXTRA.size()]); var r := _rr(idx); var w: float = s.w; var d: float = s.d; var hw := w / 2; var c := Vector3(s.x, 0, s.z); var near: bool = s.z < 118
	var k := SliceKit.new(); k.xf = Transform3D(Basis(Vector3.UP, s.yaw), c); var h := 3.7; var up := 2.95; var fl: int = st[5]; var z := d / 2; var wall: String = st[0]; var dx := -hw + 1.9; var dw := 1.5; var dh := 2.55
	# ---- the ground floor, with the same door and window places as the town
	var wins: Array = []; if s.shop: wins = [[dx + dw / 2 + .8, hw - .8]] if w < 13 else [[dx + dw / 2 + .8, dx + dw / 2 + 4.6], [hw - 5.4, hw - 1.0]]
	var holes: Array = [[dx - dw / 2, 0.0, dx + dw / 2, dh]]; for q in wins: holes.append([q[0], .95, q[1], 2.72])
	if not s.shop: for x in [hw * .15, hw * .68]: holes.append([x - .5, 1.15, x + .5, 2.45])
	var foot := .85; var low := holes.map(func(q: Array) -> Array: return [q[0], q[1], q[2], q[3]]); k.wall("ashlar" if wall != "rubble" else "rubble", -hw, 0, hw, foot, z + .05, low.filter(func(q: Array) -> bool: return q[1] < foot), .36, false); k.wall(wall, -hw, foot, hw, h, z, low.map(func(q: Array) -> Array: return [q[0], maxf(q[1], foot), q[2], q[3]]))
	for x in [[-hw, dx - dw / 2], [dx + dw / 2, hw]]: k.box("trim", Vector3((x[0] + x[1]) / 2, foot + .02, z + .06), Vector3(x[1] - x[0], .10, .16), .02)
	for q: float in [-1.0, 1.0]: for y in 9: var L := .52 if y % 2 else .34; k.box("trim", Vector3(q * (hw - L / 2 + .02), .22 + y * .42, z + .025), Vector3(L, .40, .13), .02)      # corner stones
	k.door(dx, dw, dh, z, st[2], (.0 if s.id != "mara" else -.0))
	for q in wins: k.shopfront(q[0], q[1], .95, 2.72, z, r, _goods.bind(s.id))
	if not s.shop: for x in [hw * .15, hw * .68]: k.window(x, 1.15, 1.0, 1.3, z, "timber", st[3], false, r)
	if not (st[4] as Array).is_empty(): k.awning(wins[0][0] - .25, wins[-1][1] + .25, 3.42, z + .05, st[4][0], st[4][1])
	# ---- floors above, each leaning out over the one below on carved beam ends
	var jet := .0; var y0 := h; var n := maxi(2, roundi(w / 2.7))
	for f in fl:
		jet += .32; var y1 := y0 + up; var zf := z + jet; k.box("timber", Vector3(0, y0 - .06, zf - .20), Vector3(w + .16, .26, .46), .025, 0)
		for i in n * 2 + 1: var x := lerpf(-hw + .14, hw - .14, i / float(n * 2)); k.box("timber", Vector3(x, y0 - .27, zf - .22), Vector3(.17, .20, .52), .03, 2)
		k.quad("planks", Vector3(-hw, y0 - .18, zf - .42), Vector3(hw, y0 - .18, zf - .42), Vector3(hw, y0 - .18, z - .1), Vector3(-hw, y0 - .18, z - .1), [.6, .6, .3, .3], Vector3.DOWN)
		var wh := 1.35; var ww := .98; var hs := []; var cs := []; for i in n: var x := lerpf(-hw, hw, (i + .5) / n); cs.append(x); hs.append([x - ww / 2, y0 + .92, x + ww / 2, y0 + .92 + wh])
		var body := wall if wall != "rubble" else "plaster_white"; k.wall(body, -hw, y0, hw, y1, zf, hs); var posts := [-hw + .09]; for i in range(1, n): posts.append(lerpf(-hw, hw, float(i) / n))
		posts.append(hw - .09); k.frame(-hw, hw, y0, y1, zf, posts); for i in n: k.window(cs[i], y0 + .92, ww, wh, zf, "timber", st[3], (i + f + idx) % 2 == 0 and near, r)
		for q: float in [-1.0, 1.0]: # side walls of the upper floor
			k.quad(body, Vector3(q * hw, y0, zf), Vector3(q * hw, y0, -z), Vector3(q * hw, y1, -z), Vector3(q * hw, y1, zf), [.8, .8, .6, .6], Vector3(q, 0, 0)); k.box("timber", Vector3(q * (hw + .03), y0 + .10, jet / 2), Vector3(.09, .21, d + jet), .014, 2); k.box("timber", Vector3(q * (hw + .03), y1 - .10, jet / 2), Vector3(.09, .21, d + jet), .014, 2)
			for i in 4: k.box("timber", Vector3(q * (hw + .025), (y0 + y1) / 2, lerpf(-z + .1, zf - .09, i / 3.0)), Vector3(.08, up - .4, .17), .014, 1)
		k.quad(body, Vector3(-hw, y0, -z), Vector3(hw, y0, -z), Vector3(hw, y1, -z), Vector3(-hw, y1, -z), [1, 1, .6, .6], Vector3.FORWARD); y0 = y1
	for q: float in [-1.0, 1.0]: k.quad(wall, Vector3(q * hw, 0, z), Vector3(q * hw, 0, -z), Vector3(q * hw, h, -z), Vector3(q * hw, h, z), [.7, .7, .9, .9], Vector3(q, 0, 0))
	k.quad(wall, Vector3(-hw, 0, -z), Vector3(hw, 0, -z), Vector3(hw, h, -z), Vector3(-hw, h, -z), [1, 1, 1, 1], Vector3.FORWARD)
	# ---- roof
	var base := k.xf; k.xf = base * Transform3D(Basis(), Vector3(0, 0, jet / 2)); var dd := d + jet; var rise := dd * .46; k.roof(w, dd, y0, rise, st[1]); k.chimney(Vector3(hw * (.55 if idx % 2 else -.5), y0 + rise * .55, -dd * .14), rise * .75)
	var nd := 2 if w > 12 else 1
	for i in nd: # dormers with their own little roofs
		var x := lerpf(-hw, hw, (i + 1.0) / (nd + 1)) + (.6 if nd == 1 else 0.0); var zz := dd * .29; var yy := y0 + rise * (1.0 - zz / (dd / 2)) - .10; k.wall("plaster_white", x - .75, yy, x + .75, yy + 1.45, zz + .55, [[x - .42, yy + .28, x + .42, yy + 1.22]], .2, false); k.window(x, yy + .28, .84, .94, zz + .55, "timber", "", false, r)
		for q: float in [-1.0, 1.0]: k.quad("plaster_white", Vector3(x + q * .75, yy, zz + .55), Vector3(x + q * .75, yy, zz - 1.3), Vector3(x + q * .75, yy + 1.45, zz - 1.3), Vector3(x + q * .75, yy + 1.45, zz + .55), [.7, .7, .7, .7], Vector3(q, 0, 0)); k.box("timber", Vector3(x + q * .70, yy + .72, zz + .57), Vector3(.12, 1.45, .10), .012, 1)
		var o := k.xf; k.xf = o * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, zz - .75)); k.roof(2.7, 1.5, yy + 1.42, .70, st[1], .24, .12); k.xf = o
	k.xf = base
	if s.shop: k.sign_(Vector3(dx - dw / 2 - .42, 3.0, z + .02))
	kit.col_box(c + Vector3(0, (y0 + 1) / 2, 0), Vector3(w, y0 + 1, d + .3), Vector3(0, s.yaw, 0)); _put(k)
	if s.shop: # the name, painted on a board over the window
		var b := Basis(Vector3.UP, s.yaw); var q: Array = wins[0]; var bx: float = (q[0] + q[1]) / 2; var sk := SliceKit.new(); sk.xf = k.xf; sk.box("door", Vector3(bx, 3.26, z + .12), Vector3(minf(q[1] - q[0], 4.2), .40, .06), .02, 0); _put(sk, 60)
		var t := Label3D.new(); t.text = s.name; t.font = load("res://assets/fonts/display.ttf") if ResourceLoader.exists("res://assets/fonts/display.ttf") else UI.font("display"); t.font_size = 64; t.outline_size = 0; t.pixel_size = .0042; t.modulate = Color(.80, .62, .30); t.shaded = true; t.position = c + b * Vector3(bx, 3.26, z + .155); t.rotation.y = s.yaw; t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS; t.visibility_range_end = 45; kit.room.add_child(t)

func _goods(k: SliceKit, x0: float, x1: float, y0: float, z: float, d: float, r: RandomNumberGenerator, id: String) -> void:
	for y: float in [0.0, .575, 1.075]:
		var x := x0 + .25; while x < x1 - .2:
			var p := Vector3(x, y0 + y, z - (.55 if y == 0.0 else d - .16)); var s := r.randf_range(.7, 1.1)
			match id:
				"potion": k.lathe(["glass", "brass", "roof_green"][r.randi() % 3], p, [[.05 * s, 0.0], [.07 * s, .03], [.075 * s, .10 * s], [.03 * s, .17 * s], [.026 * s, .23 * s], [.035 * s, .24 * s], [0.0, .24 * s]], 10)
				"bakery": k.lathe("plaster_ochre", p, [[.04, 0.0], [.12 * s, .02], [.125 * s, .07], [.07 * s, .12 * s], [0.0, .13 * s]], 10)
				"smith", "armor": k.lathe(["steel", "iron", "brass"][r.randi() % 3] if SliceKit.DEFS.has("steel") else "iron", p, [[.09 * s, 0.0], [.11 * s, .05], [.10 * s, .16 * s], [.05 * s, .22 * s], [0.0, .24 * s]], 12)
				_: k.box(["planks", "cloth_blue", "cloth_red", "sack", "door_green"][r.randi() % 5], p + Vector3(0, .09 * s, 0), Vector3(.17, .18, .15) * s, .012, -1, Basis(Vector3.UP, r.randf_range(-.4, .4)))
			x += r.randf_range(.24, .42)
	var g := OmniLight3D.new(); g.light_color = Color(1, .72, .42); g.light_energy = 1.6; g.omni_range = 3.2; g.omni_attenuation = 1.4; g.position = k.xf * Vector3((x0 + x1) / 2, y0 + 1.5, z - .95); g.distance_fade_enabled = true; g.distance_fade_begin = 28; g.distance_fade_length = 8; kit.room.add_child(g)

## Garden walls and gates close the gaps between the houses; trees lean over them.
func _gaps() -> void:
	var r := _rr(40)
	for q in [[-1, 80.75, 82.75], [-1, 93.25, 95.25], [-1, 104.75, 106.0], [1, 81.75, 83.25], [1, 93.75, 96.0], [1, 110.0, 111.3], [-1, 69.0, 70.25], [1, 69.0, 70.25]]:
		var k := SliceKit.new(); var x: float = q[0] * 9.3; var m: float = (q[1] + q[2]) / 2; var L: float = q[2] - q[1]; k.box("rubble", Vector3(x, 1.25, m), Vector3(.42, 2.5, L), .02); k.box("trim", Vector3(x, 2.56, m), Vector3(.58, .13, L), .03); if L > 1.7: k.bush("leaves", Vector3(x - q[0] * .1, 2.5, m), Vector3(.42, .5, L * .5), 90, .36, r, .3); k.bush("leaves_dark", Vector3(x - q[0] * .24, 1.7, m + .3), Vector3(.12, .8, L * .36), 60, .30, r, .2)
		_put(k); kit.col_box(Vector3(x, 2, m), Vector3(.6, 4, L))
	for q in [[-15.5, 81.8, 8.5], [15.6, 82.4, 8.0], [-16, 94.4, 9.0], [16.5, 94.9, 9.5]]: var k := SliceKit.new(); k.tree(Vector3(q[0], 0, q[1]), q[2], r); _put(k)

func _things() -> void:
	var r := _rr(7); var k := SliceKit.new()
	for q in [[-7.7, 79.6, 1.0], [-7.3, 80.5, .92], [-8.0, 80.7, 1.0], [7.8, 92.2, 1.05], [7.5, 93.2, .95], [7.9, 71.4, 1.0]]: k.barrel(Vector3(q[0], 0, q[1]), q[2]); kit.col_box(Vector3(q[0], .5, q[1]), Vector3(.6, 1.0, .6))
	for q in [[7.85, 81.9, .95, .1], [7.75, 80.9, .75, -.2], [7.8, 81.8, .62, .4, .95], [-7.9, 104.9, .85, .15], [-7.6, 105.9, .65, -.3]]: k.crate(Vector3(q[0], q[4] if q.size() > 4 else 0.0, q[1]), Vector3(1.0, .95, .95) * q[2], q[3]); kit.col_box(Vector3(q[0], .5, q[1]), Vector3(.9, 1.0, .9))
	for q in [[-7.9, 98.9], [-7.55, 99.4], [-7.95, 99.6], [7.7, 73.0], [7.95, 73.6]]: k.sack(Vector3(q[0], 0, q[1]), r, 1.05)
	for q in [[-7.5, 72.4, 0], [-7.6, 91.8, 1], [7.6, 86.2, 1], [7.5, 97.4, 0], [-7.6, 96.2, 1], [7.6, 109.2, 1]]: k.planter(Vector3(q[0], 0, q[1]), r, q[2] == 0); kit.col_box(Vector3(q[0], .5, q[1]), Vector3(.8, 1.0, .8))
	_put(k)
	k = SliceKit.new(); k.stall(Vector3(6.6, 0, 99.6), -PI / 2, "cloth_red", "cloth_cream", r); kit.col_box(Vector3(6.6, 1, 99.6), Vector3(1.3, 2, 3.0)); k.cart(Vector3(-6.2, 0, 84.6), .35, r); kit.col_box(Vector3(-6.2, .6, 84.6), Vector3(1.6, 1.2, 2.4), Vector3(0, .35, 0)); _put(k)
	for z: float in [77.8, 90.3, 102.8]: for x: float in [-6.6, 6.6]: k = SliceKit.new(); k.lamp(Vector3(x, 0, z)); _put(k, 90); kit.col_box(Vector3(x, 1.5, z), Vector3(.36, 3, .36))
	# bunting across the street, as in the town
	k = SliceKit.new(); var cols := ["cloth_blue", "cloth_cream", "cloth_red", "cloth_gold"]
	for q in [[77.0, 7.4], [87.5, 7.7], [99.0, 7.3]]:
		var pts := PackedVector3Array(); for i in 25: var u := i / 24.0; pts.append(Vector3(lerpf(-8.4, 8.4, u), q[1] - 1.1 * sin(u * PI) + .5 * u, q[0] + sin(u * 3.0) * .4))
		k.tube("sack", pts, .009, 5)
		for i in 24:
			var a := pts[i].lerp(pts[i + 1], .12); var b := pts[i].lerp(pts[i + 1], .88); var tip := (a + b) / 2 + Vector3(0, -.52, r.randf_range(-.14, .14)); var m: String = cols[i % 4]
			for s: float in [1.0, -1.0]: var t := k.st(m); var n := (b - a).cross(tip - a).normalized() * s; var f := (b - a).cross(tip - a).dot(n) < 0.0; for v: Array in ([[a, Vector2(0, 0)], [b, Vector2(.5, 0)], [tip, Vector2(.25, .5)]] if f else [[a, Vector2(0, 0)], [tip, Vector2(.25, .5)], [b, Vector2(.5, 0)]]): k.vert(t, v[0] + n * .002, n, v[1], 1.0, 1.0)
	_put(k, 0)

## What closes the view: the plaza arcade and the Tower itself, at their true places and sizes.
func _north() -> void:
	var k := SliceKit.new(); k.clean = func(p: Vector3) -> float: return .72 + .28 * smoothstep(0, 60, p.y)
	var y := 0.0; var rad := 17.0
	for i in 12:
		var h: float = 30.0 if i else 24.0; var r1: float = rad * .955; k.lathe("ashlar_big", Vector3(0, y, 0), [[rad, 0.0], [r1, h]], 64); k.lathe("trim", Vector3(0, y + h - 1.7, 0), [[r1 + .1, -.6], [r1 + .5, 0.0], [r1 + 1.3, 1.0], [r1 + 1.4, 1.2], [r1 + 1.4, 1.9], [r1 + .9, 2.0], [r1 + .7, 2.7], [r1 - .2, 2.75]], 64)
		var n := 12 if i % 2 == 0 else 8
		for j in n:
			var a := TAU * (j + .5) / n; if absf(wrapf(a, -PI, PI)) < .3 and i == 0: continue
			if absf(wrapf(a, -PI, PI)) > PI * .62: continue
			var o := k.xf; var rr := lerpf(rad, r1, .5); var wh := h * .40; var ww := 1.5 if n == 12 else 2.1; k.xf = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * rr, y + h * .28, cos(a) * rr)); k.box("trim", Vector3(-ww / 2 - .22, wh / 2, .05), Vector3(.44, wh, .7), .05); k.box("trim", Vector3(ww / 2 + .22, wh / 2, .05), Vector3(.44, wh, .7), .05); k.box("trim", Vector3(0, -.2, .1), Vector3(ww + 1.3, .4, .9), .06)
			for q in 7: var t0 := PI * q / 7; var t1 := PI * (q + 1) / 7; var cc := (t0 + t1) / 2; k.box("trim", Vector3(cos(cc) * (ww / 2 + .22), wh + sin(cc) * (ww / 2 + .22), .05), Vector3(.46, (ww / 2 + .45) * PI / 7 + .03, .7), .04, -1, Basis(Vector3.BACK, cc))
			k.quad("glass", Vector3(-ww / 2, 0, .02), Vector3(ww / 2, 0, .02), Vector3(ww / 2, wh + ww * .3, .02), Vector3(-ww / 2, wh + ww * .3, .02), [1, 1, 1, 1], Vector3.BACK); for q in 4: k.box("iron", Vector3(0, wh * (q + 1) / 5.0, .06), Vector3(ww, .08, .08), .01)
			k.box("iron", Vector3(0, wh / 2, .06), Vector3(.08, wh, .08), .01); k.xf = o
		if i < 4: for j in 8: var a := TAU * j / 8 + PI / 8; if absf(wrapf(a, -PI, PI)) < PI * .62: var b := Basis(Vector3.UP, a); k.box("ashlar_big", b * Vector3(0, 0, rad + .4) + Vector3(0, y + h * .42, 0), Vector3(1.9, h * .84, 2.4), .12, -1, b); k.box("trim", b * Vector3(0, 0, rad + .5) + Vector3(0, y + h * .85, 0), Vector3(2.3, .5, 2.8), .10, -1, b); k.lathe("roof_green", b * Vector3(0, 0, rad + .5) + Vector3(0, y + h * .86, 0), [[1.3, 0.0], [.05, 5.6], [0.0, 5.7]], 8)
		y += h; rad = r1
	# the great door
	for s: float in [-1.0, 1.0]: k.box("trim", Vector3(s * 4.5, 4.6, 17.4), Vector3(1.7, 9.2, 2.4), .10); k.box("ashlar_big", Vector3(s * 3.5, 2.8, 17.3), Vector3(.8, 5.6, 2.0), .06); k.lathe("roof_green", Vector3(s * 4.5, 9.3, 17.4), [[1.35, 0.0], [.04, 4.6], [0.0, 4.7]], 8)
	for i in 14: var c := PI * (i + .5) / 14; k.box("trim", Vector3(cos(c) * 3.7, 5.6 + sin(c) * 3.7, 17.3), Vector3(.95, .92, 2.1), .05, -1, Basis(Vector3.BACK, c))
	_put(k)
	var pm := ShaderMaterial.new(); pm.shader = preload("res://assets/portal.gdshader"); var pq := QuadMesh.new(); pq.size = Vector2(7.2, 9.2); _mesh_(pq, pm, Vector3(0, 4.6, 17.1))
	# arcade round the plaza, quay wall and canal
	k = SliceKit.new(); var N := 48; var R := 46.0; var w := TAU * R / N
	for i in N:
		var a := TAU * i / N; if absf(wrapf(a, -PI, PI)) > 1.15 or i % 12 == 0: continue
		var o := k.xf; k.xf = Transform3D(Basis(Vector3.UP, a), CityParts.at(R, a)); for s: float in [-.5, .5]: k.box("trim", Vector3(s * w, .3, 0), Vector3(1.15, .6, 1.35), .05); k.lathe("ashlar", Vector3(s * w, .6, 0), [[.40, 0.0], [.44, .1], [.36, .2], [.33, 3.1], [.42, 3.25], [.50, 3.4]], 14); k.box("trim", Vector3(s * w, 4.1, 0), Vector3(1.0, .25, 1.2), .04)
		var W := w / 2 - .48; for q in 9: var c := PI * (q + .5) / 9; k.box("trim", Vector3(cos(c) * (W + .18), 4.2 + sin(c) * (W * .72 + .18), 0), Vector3(.40, W * PI / 9 + .06, 1.0), .03, -1, Basis(Vector3.BACK, c))
		k.wall("ashlar", -w / 2, 4.2, w / 2, 7.0, .45, [[-W, 4.2, W, 4.2 + W * .55]], .9, false); k.box("trim", Vector3(0, 7.1, 0), Vector3(w + .05, .28, 1.5), .05); k.box("trim", Vector3(0, 7.65, .5), Vector3(w, .12, .22), .03); for q in 6: k.lathe("trim", Vector3(-w / 2 + (q + .5) * w / 6, 7.22, .5), [[.09, 0.0], [.06, .06], [.10, .16], [.05, .32], [.08, .38]], 8)
		k.xf = o
	for s: float in [-1.0, 1.0]: # gate piers where the avenue comes in, and the bridge
		k.box("ashlar", Vector3(s * 4.3, 4.6, R), Vector3(2.0, 9.2, 2.0), .06); k.box("trim", Vector3(s * 4.3, 9.3, R), Vector3(2.5, .4, 2.5), .06); k.lathe("roof_green", Vector3(s * 4.3, 9.5, R), [[1.35, 0.0], [.05, 4.4], [0.0, 4.5]], 8); k.box("ashlar", Vector3(s * 4.0, .5, 54.8), Vector3(.5, 1.0, 9.6), .05); k.box("trim", Vector3(s * 4.0, 1.05, 54.8), Vector3(.66, .14, 9.8), .04)
		k.box("ashlar", Vector3(s * 26, .5, 60.0), Vector3(43, 1.0, .5), .04); k.box("trim", Vector3(s * 26, 1.05, 60.0), Vector3(43, .14, .68), .04)
	_put(k); var r := _rr(90)
	for q in [[-11, 64, 6.5], [11, 64.5, 6.8], [-9, 41, 7.5], [10, 40, 7.2], [-22, 63, 8], [23, 63, 7.6]]: k = SliceKit.new(); k.tree(Vector3(q[0], 0, q[1]), q[2], r); _put(k)
func _mesh_(m: Mesh, mt: Material, p: Vector3) -> void: var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mt; mi.position = p; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kit.room.add_child(mi)
## South: the city wall and its gate.
func _south() -> void:
	var k := SliceKit.new(); k.wall("ashlar_big", -46, 0, 46, 9, 150, [[-3.6, 0, 3.6, 5.2]], 3.0, false); k.xf = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 300)); k.wall("ashlar_big", -46, 0, 46, 9, 150, [[-3.6, 0, 3.6, 5.2]], 3.0, false); k.box("trim", Vector3(0, 9.05, 150), Vector3(92, .3, .9), .05); for i in 46: k.box("ashlar", Vector3(-45 + i * 2.0, 9.8, 149.9), Vector3(1.15, 1.3, .6), .05)
	for s: float in [-1.0, 1.0]: k.lathe("ashlar_big", Vector3(s * 6.6, 0, 150), [[3.1, 0.0], [2.8, 1.5], [2.75, 12.0], [3.2, 12.6], [3.2, 13.6]], 28); k.lathe("roof_slate", Vector3(s * 6.6, 13.5, 150), [[3.6, 0.0], [.1, 6.5], [0.0, 6.6]], 28)
	_put(k)

# ================================================================ goblins to fight
func set_foes(yes: bool) -> void:
	foes = yes; for e in enemies.duplicate(): enemies.erase(e); e.queue_free()
	if yes: _wave_in()
func _wave_in() -> void:
	for q in [["goblin", Vector3(-1.6, 0, 92.5)], ["weak", Vector3(2.4, 0, 88.0)], ["warrior", Vector3(.4, 0, 80.5)]]: spawn(q[0], q[1], 0.0, "slice")
func _process(dt: float) -> void:
	super(dt); if not foes or player == null or player.dead: return
	if enemies.any(func(e: Enemy) -> bool: return not e.dead): _back = 0.0; return
	_back += dt; if _back > 7.0: _back = 0.0; for e in enemies.duplicate(): enemies.erase(e); e.queue_free()
	if _back == 0.0: player.hp = player.st.max_hp; player.hp_changed.emit(); _wave_in()
