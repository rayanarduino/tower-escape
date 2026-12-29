class_name RealLook
extends RefCounted
## Realistic bodies on the game's own skeleton. Off everywhere except the realistic street, so the main game is untouched.
## The meshes are bound to the same 55 bones, so every animation, grip, swing and flinch the Rig already does moves them too.

static var on := false
const DIR := "res://assets/slice/"
const T := DIR + "textures/%s_%s.webp"
static var _mats := {}; static var _parts := {}

## name: [texture set, repeats (triplanar) or 0 for the mesh's own page, tint, roughness, metal]
const SETS := {"steel": [2.2, Color(.92, .93, .95)], "brass": [2.2, Color(.95, .82, .62)], "iron": [2.0, Color(.80, .78, .76)], "mail": [0.0, Color(.80, .81, .84)], "leather": [0.0, Color(1, 1, 1)], "leather_dark": [0.0, Color(1, 1, 1)], "cloth": [0.0, Color(1, 1, 1)], "sack": [0.0, Color(1, 1, 1)], "planks": [1.6, Color(.86, .78, .70)], "timber": [1.6, Color(1, 1, 1)]}
static func mat(n: String, tint := Color(1, 1, 1), world_ := false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [n, tint.to_html(), world_]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new(); m.resource_name = n; m.vertex_color_use_as_albedo = not world_
	match n:
		"hair": m.albedo_texture = load(DIR + "textures/hair_diff.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .34; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = .46; m.metallic_specular = .45; m.anisotropy_enabled = true; m.anisotropy = .6; m.albedo_color = Color(1.25, 1.2, 1.15)
		"fibre": m.roughness = .6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"bone": m.roughness = .32; m.albedo_color = tint
		"wet": m.albedo_color = Color(0, 0, 0); m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .04; m.metallic_specular = 1.0; m.vertex_color_use_as_albedo = false
		"eye_human", "eye_goblin": m.albedo_texture = load(T % [n, "diff"]); m.roughness = .25; m.vertex_color_use_as_albedo = false; m.texture_repeat = false
		"knight_skin", "goblin_head", "goblin_body":
			_maps(m, n); m.albedo_color = tint; m.metallic = 0.0; m.metallic_texture = null; m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = .22 if n == "knight_skin" else .16; m.subsurf_scatter_skin_mode = true; m.metallic_specular = .42; m.rim_enabled = true; m.rim = .10; m.rim_tint = .7; Rig._flashable(m)
		_:
			var d: Array = SETS[n]; _maps(m, n); m.albedo_color = tint * (d[1] as Color); m.cull_mode = BaseMaterial3D.CULL_DISABLED if n in ["cloth", "sack"] else BaseMaterial3D.CULL_BACK
			if world_: m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * (d[0] if d[0] > 0 else 4.0)
			if n in ["cloth", "sack"]: m.backlight_enabled = true; m.backlight = m.albedo_color * .22
			Rig._flashable(m)
	_mats[key] = m; return m
static func _maps(m: StandardMaterial3D, n: String) -> void:
	m.albedo_texture = load(T % [n, "diff"]); m.normal_enabled = true; m.normal_texture = load(T % [n, "nor_gl"]); var a: Texture2D = load(T % [n, "arm"])
	m.roughness_texture = a; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = 1.0; m.metallic = 1.0; m.metallic_texture = a; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE

static func _load(who: String) -> Dictionary:
	if not _parts.has(who):
		var s: Node = load(DIR + "%s/%s.glb" % [who, who]).instantiate(); var o := {}
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): o[String(m.name).trim_prefix("mesh_")] = [m.mesh, m.skin]
		s.free(); _parts[who] = o
	return _parts[who]

static func _cape(k: String) -> ShaderMaterial:
	if not _mats.has("cape|" + k):
		var m := ShaderMaterial.new(); m.shader = load("res://assets/slice/cape.gdshader"); var c := Color(.82, .58, .20) if k == "cloth_trim" else Color(.075, .165, .46); c = c.srgb_to_linear(); m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b)); for q in [["diff", "diff"], ["nor", "nor_gl"], ["arm", "arm"]]: m.set_shader_parameter(q[0], load(T % ["cloth", q[1]]))
		_mats["cape|" + k] = m
	return _mats["cape|" + k]

## Which bodies exist so far. Everything else keeps its present look.
static func has(id: String) -> bool: return id in ["Knight", "weak", "goblin", "warrior", "archer", "bomber", "thief"]
static func apply(r: Rig, id: String) -> void:
	if not on or not has(id): return
	var who := "knight" if id == "Knight" else "goblin"; var parts := _load(who); r.set_meta("real", who); var skin_t := Color(1, 1, 1); var cloth_t := Color(1, 1, 1)
	if who == "goblin": # each kind keeps its own colouring, brought to life-like strength
		var g: Color = Looks.PRESETS[id].skin; skin_t = Color(.62, .66, .45).lerp(g, .6); skin_t = Color(skin_t.r / .56, skin_t.g / .62, skin_t.b / .40); skin_t = Color(.94, .90, .86).lerp(skin_t, .35); var c: Color = Looks.PRESETS[id].tunic; cloth_t = Color(.86, .84, .82).lerp(c * 1.25, .45)
	for p in r.worn: p.visible = false
	for b in r.skel.get_children(): if b is BoneAttachment3D: for c in b.get_children(): if c is MeshInstance3D and (c.mesh is CylinderMesh or c.mesh == Kit.mesh("gob_ears") or c.mesh == Kit.mesh("gob_face")): c.visible = false
	r.drapes.clear(); r._mats.clear()
	for n: String in parts:
		var m := MeshInstance3D.new(); m.name = "Real" + n; m.mesh = parts[n][0]
		if n == "Cape": # hangs from its own point, like every cape in the game
			var at := Vector3(0, 1.478, -.128); var pv := Node3D.new(); r.attach("UpperChest", pv); pv.transform = r.skel.get_bone_global_rest(r.skel.find_bone("UpperChest")).affine_inverse() * Transform3D(Basis(), at); m.position = -at; pv.add_child(m); r.drapes.append([pv, false, 1.02]); r.set_meta("cape", m); for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, _cape(m.mesh.surface_get_material(i).resource_name))
			continue
		m.skin = parts[n][1]; m.lod_bias = 6.0 if n == "Head" else (2.0 if n == "Hair" else 1.0); if n in ["Hair", "Eyes"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.skel.add_child(m); m.skeleton = NodePath("..")
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: # a light copy casts the shadow: every rivet drawn again for each shadow cost more than the whole street
			var sh := MeshInstance3D.new(); sh.name = "RealShade" + n; sh.mesh = m.mesh; sh.skin = m.skin; sh.lod_bias = .12; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; r.skel.add_child(sh); sh.skeleton = NodePath(".."); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var k: String = m.mesh.surface_get_material(i).resource_name; var q: StandardMaterial3D
			match k:
				"skin": q = mat("knight_skin")
				"eye": q = mat("eye_human" if who == "knight" else "eye_goblin")
				"cloth": q = mat("cloth", Color(.075, .165, .46))
				"cloth_trim": q = mat("cloth", Color(.82, .58, .20))
				"goblin_head", "goblin_body": q = mat(k, skin_t)
				"sack_dark": q = mat("sack", Color(.55, .48, .42))
				"leather", "sack": q = mat(k, cloth_t if who == "goblin" else Color(1, 1, 1))
				_: q = mat(k)
			if q.emission_enabled: q = q.duplicate(); r._mats.append(q)      # its own copy, so one blow lights one body
			m.set_surface_override_material(i, q)
	tidy(r); arm(r); r.tag(r)
## The old body stays as the frame the pieces hang on, but is never drawn.
static func tidy(r: Rig) -> void:
	for c in r.skel.get_children(): if c is MeshInstance3D and not c.name.begins_with("Real"): c.visible = false
	for p in r.worn: p.visible = false
## Weapons and shields: the same shapes in the same grip, in real metal, wood and hide.
const STUFF := {"steel": ["steel", Color(1, 1, 1)], "silver": ["steel", Color(1.05, 1.05, 1.08)], "dark_steel": ["steel", Color(.45, .45, .48)], "iron": ["iron", Color(1, 1, 1)], "rust_steel": ["iron", Color(1.1, .95, .85)], "gold": ["brass", Color(1, 1, 1)], "trim": ["brass", Color(1, 1, 1)], "wood": ["planks", Color(1, 1, 1)], "leather_brown": ["leather", Color(1, 1, 1)], "leather_red": ["leather", Color(1.2, .6, .5)], "leather_dark": ["leather_dark", Color(1, 1, 1)], "cloth_blue": ["cloth", Color(.075, .165, .46)], "cloth_red": ["cloth", Color(.5, .08, .06)], "rope": ["sack", Color(.7, .6, .45)], "sack": ["sack", Color(1, 1, 1)]}
static func _load_gear(k: String) -> Mesh:
	if not _parts.has("gear"): var s: Node = load(DIR + "gear/gear.glb").instantiate(); var o := {}; for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): o[String(m.name).trim_prefix("mesh_")] = m.mesh; _parts["gear"] = o
	return _parts["gear"][k]
static func arm(r: Rig) -> void:
	for h in [r.weapon_node, r.shield_node]:
		if h == null: continue
		for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or m.has_meta("real"): continue
			var new_ := false
			for k: String in ["w_sword", "w_shield", "w_cleaver", "w_club"]: if m.mesh == Kit.mesh(k): m.mesh = _load_gear(k); new_ = true
			if new_:
				m.set_meta("real", true)
				for i in m.mesh.get_surface_count(): var k: String = m.mesh.surface_get_material(i).resource_name; m.set_surface_override_material(i, mat(k, {"cloth": Color(.075, .165, .46), "sack": Color(.8, .7, .55)}.get(k, Color(1, 1, 1))))
				continue
			for i in m.mesh.get_surface_count():
				var o: Material = m.get_active_material(i); var k := o.resource_name if o else ""
				if STUFF.has(k): m.set_surface_override_material(i, mat(STUFF[k][0], STUFF[k][1], true))
				elif k != "": m.set_meta("unmapped", k)
