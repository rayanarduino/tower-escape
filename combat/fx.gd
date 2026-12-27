class_name Fx
extends RefCounted
## One-shot particles and ground markers. Cosmetic only.

static var _pm := {}

static func _quad(col: Color, size: float, add := true) -> QuadMesh:
	var k := "%s%s%s" % [col, size, add]
	if _pm.has(k): return _pm[k]
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_color = col
	m.albedo_texture = soft(); m.disable_receive_shadows = true; m.no_depth_test = false; m.proximity_fade_enabled = not add; m.proximity_fade_distance = .4
	q.material = m; _pm[k] = q
	return q

static func soft() -> Texture2D:
	if not _pm.has("soft"):
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(.5, 0); g.width = 64; g.height = 64
		var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.35, Color(1, 1, 1, .6)); g.gradient = gr; _pm["soft"] = g
	return _pm["soft"]

static func burst(w: Node, pos: Vector3, kind: String, dir := Vector3.UP) -> void:
	if w == null or not w.is_inside_tree(): return
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = .95; p.emitting = true; p.direction = dir; p.gravity = Vector3(0, -9, 0)
	var life := .5
	match kind:
		"spark": p.amount = 14; p.mesh = _quad(Color(1, .72, .35), .045); p.initial_velocity_min = 2.5; p.initial_velocity_max = 6; p.spread = 55; life = .35
		"impact": p.amount = 9; p.mesh = _quad(Color(1, .95, .80), .10); p.initial_velocity_min = 3; p.initial_velocity_max = 8; p.spread = 180; p.gravity = Vector3.ZERO; life = .16; _star(w, pos)
		"parry": p.amount = 34; p.mesh = _quad(Color(1, .9, .65), .06); p.initial_velocity_min = 4; p.initial_velocity_max = 9; p.spread = 90; life = .45
		"blood": p.amount = 12; p.mesh = _quad(Color(.22, .02, .02, .9), .11, false); p.initial_velocity_min = 1; p.initial_velocity_max = 3.4; p.spread = 40; life = .45
		"dust": p.amount = 16; p.mesh = _quad(Color(.42, .39, .35, .28), .55, false); p.initial_velocity_min = .5; p.initial_velocity_max = 2.0; p.spread = 85; p.gravity = Vector3(0, .3, 0); life = .9
		"slam": p.amount = 40; p.mesh = _quad(Color(.45, .41, .36, .35), .8, false); p.initial_velocity_min = 2; p.initial_velocity_max = 6; p.spread = 88; p.flatness = .7; p.gravity = Vector3(0, .6, 0); life = 1.0
		"heal": p.amount = 24; p.mesh = _quad(Color(.5, 1, .6), .07); p.initial_velocity_min = .5; p.initial_velocity_max = 1.6; p.spread = 60; p.gravity = Vector3(0, 1.5, 0); p.explosiveness = .3; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .5; life = 1.0
		"ember": p.amount = 30; p.mesh = _quad(Color(1, .5, .15), .08); p.initial_velocity_min = 1; p.initial_velocity_max = 5; p.spread = 180; p.gravity = Vector3(0, -2, 0); life = .7
		"ash": p.amount = 46; p.mesh = _quad(Color(.10, .10, .10, .8), .14, false); p.initial_velocity_min = .2; p.initial_velocity_max = 1.0; p.spread = 180; p.gravity = Vector3(0, .9, 0); p.explosiveness = .2; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(.5, .15, .5); life = 1.6
		"frost": p.amount = 44; p.mesh = _quad(Color(.6, .85, 1), .09); p.initial_velocity_min = 2; p.initial_velocity_max = 6.5; p.spread = 90; p.flatness = .85; p.gravity = Vector3(0, .4, 0); life = .8
		"gold": p.amount = 26; p.mesh = _quad(Color(1, .8, .35), .06); p.initial_velocity_min = 1; p.initial_velocity_max = 3; p.spread = 50; life = .8
	p.lifetime = life
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, .1)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g
	w.add_child(p); p.global_position = pos
	w.get_tree().create_timer(life + .4, false).timeout.connect(p.queue_free)

## A single bright star at the point of contact, gone in a tenth of a second.
static func _star(w: Node, pos: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = _quad(Color(1, .97, .86), 1.0).duplicate(); var sm: StandardMaterial3D = (_quad(Color(1, .97, .86), 1.0).material as StandardMaterial3D).duplicate(); sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.billboard_keep_scale = true; sm.no_depth_test = true; m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.add_child(m); m.global_position = pos; m.scale = Vector3.ONE * .35
	var t := m.create_tween(); t.set_parallel(); t.tween_property(m, "scale", Vector3.ONE * 1.25, .11); t.tween_property(sm, "albedo_color:a", 0.0, .11); t.chain().tween_callback(m.queue_free)

## Flat ring on the floor that fills as an area attack approaches.
static func telegraph(w: Node3D, pos: Vector3, radius: float, time: float, col := Color(1, .28, .12)) -> Node3D:
	var n := Node3D.new(); w.add_child(n); n.global_position = pos + Vector3(0, .06, 0)
	var ring := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = radius - .07; t.outer_radius = radius; t.rings = 48; t.ring_segments = 4; ring.mesh = t; ring.scale.y = .15
	ring.material_override = glow(col, .9); n.add_child(ring); ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius; c.height = .01; c.radial_segments = 48; disc.mesh = c
	disc.material_override = glow(col, .10); disc.scale = Vector3(.05, 1, .05); n.add_child(disc); disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := n.create_tween(); tw.tween_property(disc, "scale", Vector3.ONE, time); tw.tween_interval(.12); tw.tween_callback(n.queue_free)
	return n

static func glow(col: Color, a: float) -> StandardMaterial3D:
	var k := "g%s%s" % [col, a]
	if not _pm.has(k):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(col.r, col.g, col.b, a); m.cull_mode = BaseMaterial3D.CULL_DISABLED; _pm[k] = m
	return _pm[k]
