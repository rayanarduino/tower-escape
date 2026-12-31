class_name StreetScene
extends Node3D
## How the realistic street looks: its light, its three qualities, the buildings and what is seen beyond them. SliceStreet puts the player and the goblins in it.

const Z0 := 70.0                       ## the forty metres run from here, the Tower's end,
const Z1 := 110.0                      ## to here
const AREA := Rect2(-42, 66, 84, 60)   ## plots that are built: the street itself and the rows seen behind and beside it
const HDRI := "res://assets/slice/hdri/sky_day_2k.hdr"
## Which way the sun stands in the sky picture, so shadows agree with it. Measured from the brightest point of the file by tools/slice_assets.py.
const SKY_SUN := Vector2(-34.2, 47.9)      ## compass angle in the picture, height, both in degrees
const SUN_YAW := 40.0                  ## where the sun stands over the street: behind the right shoulder of someone walking to the Tower, as in the town
const FULL := Vector2i(1280, 720)
## name, eye, point looked at. The three pictures tools/slice_shots.gd takes, always the same.
const VIEWS := [["street", Vector3(1.7, 1.7, 109.5), Vector3(-1.2, 3.4, 80)], ["shopfront", Vector3(-1.6, 1.7, 93.0), Vector3(-8.7, 2.35, 87.2)], ["roofs", Vector3(-.5, 20.0, 122.0), Vector3(-1.5, 4.0, 84)]]
const PRESETS := ["laptop", "medium", "high"]
## Each quality level in one place. `scale` is what FSR 2 starts from: .59 balanced, .67 quality.
const LOOK := {
	"laptop": {"scale": .59, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "far": 60.0, "sdfgi": false, "ssao": RenderingServer.ENV_SSAO_QUALITY_LOW, "ssil": -1, "ssr": 0, "fog": 0, "decals": 25.0, "lod": 22.0, "detail": 45.0},
	"medium": {"scale": .67, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "far": 90.0, "sdfgi": false, "ssao": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "ssil": RenderingServer.ENV_SSIL_QUALITY_LOW, "ssr": 32, "fog": 0, "decals": 45.0, "lod": 30.0, "detail": 80.0},
	"high": {"scale": .67, "shadow": 8192, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "far": 130.0, "sdfgi": true, "half_gi": false, "rays": RenderingServer.ENV_SDFGI_RAY_COUNT_32, "ssao": RenderingServer.ENV_SSAO_QUALITY_HIGH, "ssil": RenderingServer.ENV_SSIL_QUALITY_HIGH, "ssr": 96, "fog": 96, "decals": 120.0, "lod": 45.0, "detail": 200.0}}

var use_kit := true                    ## off: plain blocks with the same footprints and heights
var preset := "medium"
var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var solids: Array = []                 ## what the kit put in the street that somebody could walk into: [middle, size, turn]
var _city: Node3D

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if "blocks" in OS.get_cmdline_user_args(): use_kit = false
	_light(); _ground(); rebuild(); Settings.applied.connect(_again)
func _again() -> void: set_preset(preset)      # the game's own options write to the same window; this scene writes last

# ================================================================ light and air
func _light() -> void:
	env = Environment.new(); var sk := Sky.new(); sk.radiance_size = Sky.RADIANCE_SIZE_256; sk.process_mode = Sky.PROCESS_MODE_QUALITY; var turn := 0.0; var high := 45.0
	if ResourceLoader.exists(HDRI): var pm := PanoramaSkyMaterial.new(); pm.panorama = load(HDRI); sk.sky_material = pm; turn = SUN_YAW - SKY_SUN.x; high = SKY_SUN.y
	else: var ps := ProceduralSkyMaterial.new(); ps.sky_top_color = Color(.22, .45, .80); ps.sky_horizon_color = Color(.70, .82, .93); ps.ground_horizon_color = Color(.70, .78, .84); ps.ground_bottom_color = Color(.42, .42, .40); ps.sun_angle_max = 6; sk.sky_material = ps
	env.background_mode = Environment.BG_SKY; env.sky = sk; env.sky_rotation = Vector3(0, deg_to_rad(turn), 0); env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = .84; env.tonemap_agx_contrast = 1.42; env.adjustment_enabled = true; env.adjustment_saturation = 1.15; env.background_energy_multiplier = 1.5
	env.glow_enabled = true; env.glow_intensity = .28; env.glow_bloom = .01; env.glow_hdr_threshold = 1.6
	# depth haze costs nothing and is always on; the volumetric kind is added by the better presets
	env.fog_enabled = true; env.fog_light_color = Color(.70, .82, .95); env.fog_density = .0002; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = .2; env.fog_sun_scatter = .08
	env.sdfgi_cascades = 4; env.sdfgi_min_cell_size = .3; env.sdfgi_use_occlusion = true; env.sdfgi_bounce_feedback = .45; env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.ssao_radius = 1.1; env.ssao_intensity = 2.4; env.ssao_ao_channel_affect = .6; env.ssil_radius = 4.0; env.ssil_intensity = .9
	env.ssr_fade_in = .15; env.ssr_fade_out = 2.0; env.ssr_depth_tolerance = .3
	env.volumetric_fog_density = .0002; env.volumetric_fog_albedo = Color(.96, .98, 1); env.volumetric_fog_anisotropy = .55; env.volumetric_fog_length = 90; env.volumetric_fog_ambient_inject = .15; env.volumetric_fog_sky_affect = 0.0
	world_env = WorldEnvironment.new(); world_env.environment = env; add_child(world_env)
	sun = DirectionalLight3D.new(); sun.light_color = Color(1, .945, .86); sun.light_energy = 3.2; sun.light_angular_distance = .53; sun.shadow_enabled = true; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.6; sun.shadow_blur = 1.0; sun.directional_shadow_blend_splits = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY if ResourceLoader.exists(HDRI) else DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY; sun.rotation_degrees = Vector3(-high, SUN_YAW, 0); add_child(sun)

func set_preset(n: String) -> void:
	preset = n if LOOK.has(n) else "medium"; var q: Dictionary = LOOK[preset]; var vp := get_viewport(); var RS := RenderingServer
	# FSR 2 is a temporal upscaler and smooths edges itself; Godot turns plain TAA off beside it, so TAA is asked for only when FSR 2 cannot run
	var forward := RS.get_current_rendering_method() == "forward_plus"; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if forward else Viewport.SCALING_3D_MODE_BILINEAR; vp.use_taa = false; vp.scaling_3d_scale = q.scale; vp.fsr_sharpness = .25
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_4X if preset == "laptop" else Viewport.ANISOTROPY_16X
	RS.directional_shadow_atlas_set_size(q.shadow, false); RS.directional_soft_shadow_filter_set_quality(q.soft); sun.directional_shadow_mode = q.splits; sun.directional_shadow_max_distance = q.far
	env.sdfgi_enabled = q.sdfgi; env.ssao_enabled = true; env.ssil_enabled = q.ssil >= 0; env.ssr_enabled = q.ssr > 0; env.volumetric_fog_enabled = q.fog > 0
	# SDFGI gives the truest shade, but it stutters whenever the player walks far enough to move it along: 57 ms at worst on the owner's laptop. Only high uses it. The others let a third of the open sky into the shade and add a little warmth, as if thrown back by the walls
	env.ambient_light_sky_contribution = 1.0 if q.sdfgi else .35; env.ambient_light_color = Color(.76, .72, .66); env.ambient_light_energy = 1.05 if q.sdfgi else .12; env.sdfgi_energy = 1.1; env.ssao_intensity = 2.4 if q.sdfgi else 3.0
	RS.environment_set_ssao_quality(q.ssao, preset != "high", .5, 2, 50, 200)
	if q.sdfgi: RS.gi_set_use_half_resolution(q.half_gi); RS.environment_set_sdfgi_ray_count(q.rays)
	if q.ssil >= 0: RS.environment_set_ssil_quality(q.ssil, preset != "high", .5, 4, 40, 150)
	if q.ssr > 0: env.ssr_max_steps = q.ssr; RS.environment_set_ssr_half_size(preset != "high")
	if q.fog > 0: RS.environment_set_volumetric_fog_volume_size(q.fog, 64)
	for d in get_tree().get_nodes_in_group("slice_decal"): d.distance_fade_begin = q.decals * .7; d.distance_fade_length = q.decals * .3
	for d in get_tree().get_nodes_in_group("slice_detail"): d.visibility_range_end = q.detail
	for d in get_tree().get_nodes_in_group("slice_near"): d.visibility_range_end = q.lod; d.visibility_range_end_margin = 0.0      # so nobody standing on the line sees them flicker
	for d in get_tree().get_nodes_in_group("slice_far"): d.visibility_range_begin = q.lod; d.visibility_range_begin_margin = 0.0

## Hands the window back as the game's own options want it.
func _exit_tree() -> void:
	var RS := RenderingServer; var vp := get_viewport(); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.anisotropic_filtering_level = ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level"); vp.fsr_sharpness = .2
	var P := func(k: String) -> Variant: return ProjectSettings.get_setting("rendering/" + k)
	RS.gi_set_use_half_resolution(P.call("global_illumination/gi/use_half_resolution")); RS.environment_set_sdfgi_ray_count(P.call("global_illumination/sdfgi/probe_ray_count")); RS.environment_set_ssr_half_size(P.call("environment/screen_space_reflection/half_size")); RS.environment_set_volumetric_fog_volume_size(P.call("environment/volumetric_fog/volume_size"), P.call("environment/volumetric_fog/volume_depth"))
	for k in ["ssao", "ssil"]: var a := ["quality", "half_size", "adaptive_target", "blur_passes", "fadeout_from", "fadeout_to"].map(func(n: String) -> Variant: return ProjectSettings.get_setting("rendering/environment/%s/%s" % [k, n])); RS.callv("environment_set_%s_quality" % k, a)
	RS.directional_shadow_atlas_set_size(P.call("lights_and_shadows/directional_shadow/size"), P.call("lights_and_shadows/directional_shadow/16_bits")); RS.directional_soft_shadow_filter_set_quality(P.call("lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
	Settings.applied.disconnect(_again); Settings.apply()

# ================================================================ the street itself
func rebuild() -> void:
	if _city: _city.free()
	_city = Node3D.new(); _city.name = "City"; add_child(_city); var ps := StreetPlan.plots(AREA)
	if use_kit: var k := StreetKit.new(); k.build(_city, ps, 0, Z0 - 4.0, Z1 + 12.0); solids = k.solids
	else: for q in ps: _block(q)
	if is_inside_tree(): set_preset(preset)

func _plain(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .9; return m
func _put(m: Mesh, mat: Material, p: Vector3, yaw := 0.0) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = p; i.rotation.y = yaw; i.gi_mode = GeometryInstance3D.GI_MODE_STATIC; _city.add_child(i); return i
## One building as plain blocks: a box for each floor, set forward as the town's are, and a prism for the roof.
func _block(q: Dictionary) -> void:
	var f := StreetKit.shape(q); var wall := _plain(q.wall); var b := Basis(Vector3.UP, q.yaw)
	for s in f.storeys: var m := BoxMesh.new(); m.size = Vector3(s.w, s.h, s.d); _put(m, wall, q.c + Vector3(0, s.y + s.h / 2, 0), q.yaw)
	var r := PrismMesh.new(); var half: float = f.half + f.over; var drop: float = f.over * f.rise / f.half; r.size = Vector3(half * 2, f.rise + drop, f.length + f.over * 2); _put(r, _plain(q.roof), q.c + Vector3(0, f.eave + (f.rise - drop) / 2, 0), q.yaw + (0.0 if f.along else PI / 2))
	if q.id != "": var d := BoxMesh.new(); d.size = Vector3(1.7, 2.65, .12); _put(d, _plain(Color("7a4f35")), q.c + b * Vector3(StreetPlan.door_x(q.w), 1.33, q.d / 2), q.yaw)

## What lies outside the forty metres in either look: open ground, and the Tower at the end of the view.
func _ground() -> void:
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(900, 900); g.mesh = pm; g.position.y = -.06; g.material_override = _plain(Color(.45, .43, .38))
	if use_kit and ResourceLoader.exists(StreetKit.TEX + "cobble_diff.jpg"): var gm := _plain(Color(.80, .77, .72)); gm.albedo_texture = load(StreetKit.TEX + "cobble_diff.jpg"); gm.normal_enabled = true; gm.normal_texture = load(StreetKit.TEX + "cobble_nor.jpg"); gm.uv1_scale = Vector3(450, 450, 1); g.material_override = gm
	add_child(g); _backdrop()
	var y := 0.0; var r := Town.TOWER_R; var stone := StreetKit.far_stone(Color(.80, .77, .72)); var gold := _plain(Color(.80, .66, .36)); var pane := _plain(Color(.30, .42, .54)); pane.roughness = .15; var tower := {}      # one mesh with a surface for each material
	var add := func(mat: Material, m: Mesh, at: Transform3D) -> void:
		if not tower.has(mat): tower[mat] = SurfaceTool.new(); tower[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
		tower[mat].append_from(m, 0, at)
	for i in 12:
		var h := 30.0 if i > 0 else 24.0; var r1 := r * .955; var c := CylinderMesh.new(); c.bottom_radius = r; c.top_radius = r1; c.height = h; c.radial_segments = 48
		add.call(stone, c, Transform3D(Basis(), Vector3(0, y + h / 2, 0))); add.call(stone, _ring(r1 + 1.1, 1.0), Transform3D(Basis(), Vector3(0, y + h - 1.0, 0))); add.call(gold, _ring(r1 + 1.35, .6), Transform3D(Basis(), Vector3(0, y + h - .3, 0)))
		var n := 12 if i % 2 == 0 else 8; var bm := BoxMesh.new(); bm.size = Vector3(1.7, h * .42, .5)
		for k in n: var a := TAU * (k + .5) / n; add.call(pane, bm, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * lerpf(r, r1, .5) + Vector3(0, y + h * .5, 0)))
		y += h; r = r1
	var tm := ArrayMesh.new(); for mat in tower: tower[mat].set_material(mat); tower[mat].commit(tm)
	var t := MeshInstance3D.new(); t.mesh = tm; t.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(t)
## The rest of the town, too far off to need more than its walls and roofs: one mesh.
func _backdrop() -> void:
	var t := TownMesh.new(); var m := _plain(Color.WHITE); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	for q in StreetPlan.plots(Rect2(-150, -150, 300, 300)):
		if AREA.has_point(Vector2(q.c.x, q.c.z)): continue
		var f := StreetKit.shape(q); var b := Basis(Vector3.UP, q.yaw); var r := b * (Basis() if f.along else Basis(Vector3.UP, PI / 2)); t.box(q.c + Vector3(0, f.eave / 2, 0), Vector3(f.w, f.eave, f.d), (q.wall as Color).darkened(.14), b, 63 - 12)
		var p := func(x: float, y: float, z: float) -> Vector3: return q.c + r * Vector3(x, 0, z) + Vector3(0, f.eave + y, 0)
		var x: float = f.half + f.over; var z: float = f.length / 2; var d: float = f.over * f.rise / f.half
		for s in [-1.0, 1.0]: t.quad(p.call(s * x, -d, -z - .4), p.call(s * x, -d, z + .4), p.call(0, f.rise, z + .4), p.call(0, f.rise, -z - .4), q.roof, r * Vector3(s, .6, 0)); t.tri(p.call(-f.half, 0, s * z), p.call(f.half, 0, s * z), p.call(0, f.rise, s * z), (q.wall as Color).darkened(.14), r * Vector3(0, 0, s))
	t.st.set_material(m); var i := MeshInstance3D.new(); i.mesh = t.st.commit(); i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
static func _ring(r: float, h: float) -> CylinderMesh: var c := CylinderMesh.new(); c.bottom_radius = r; c.top_radius = r; c.height = h; c.radial_segments = 48; return c
