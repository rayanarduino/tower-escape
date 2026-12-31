class_name People
extends RefCounted
## The new bodies: real faces, sewn clothes and forged armour on the game's own 55 bones, so every animation, grip and swing the Rig does moves them too.
## The meshes come from tools/people_art. A material there is called "<texture set>:<tint slot>"; the palettes here say what colour each slot is.

const DIR := "res://assets/people/"
const TEX := DIR + "textures/%s_%s.webp"
static var _mats := {}
static var _parts := {}

## A set that is only another set in a different colour or strength: [set, tint, metal, roughness]
const ALIAS := {"steel_dark": ["steel", Color(.36, .38, .43), .85, 1.0], "silver": ["steel", Color(1.0, 1.0, 1.02), .8, .9], "lamellar": ["steel", Color(1, 1, 1), .45, 1.0], "hide": ["sack", Color(1, 1, 1), 0.0, 1.0], "brass_cloth": ["cloth", Color(1, 1, 1), 0.0, 1.0], "stone": ["iron", Color(1.35, 1.32, 1.25), 0.0, 1.0], "paper": ["cloth", Color(1.15, 1.08, .92), 0.0, 1.0]}
const BASE := {"steel": [Color(1.0, 1.01, 1.04), .78, .95], "brass": [Color(1.12, .94, .62), .75, .95], "iron": [Color(.9, .88, .86), .75, 1.0], "mail": [Color(.95, .96, 1.0), .7, 1.0]}
## slot -> colour. Slots that are not named keep the material's own colour.
const PALETTE := {
	"knight": {"main": Color(.15, .25, .55), "cape": Color(.14, .24, .54), "trim": Color(.86, .68, .34), "plume": Color(.18, .30, .66), "gloves": Color(1.5, 1.3, 1.1)},
	"vanguard": {"main": Color(.72, .46, .18), "trim": Color(1.0, .72, .42), "skirt": Color(1.5, 1.35, 1.2), "trousers": Color(1.7, 1.5, 1.35), "fur": Color(.50, .43, .36)},
	"reaver": {"main": Color(.56, .07, .06), "vest": Color(1.15, .92, .80), "trousers": Color(.30, .25, .25), "fur": Color(.44, .29, .20), "cape": Color(.62, .44, .32), "horn": Color(.98, .92, .80), "boots": Color(1.1, .95, .85)},
	"sentinel": {"light": Color(.84, .81, .73), "main": Color(.06, .50, .50), "sash": Color(.86, .30, .24), "a": Color(.16, .52, .50), "b": Color(.36, .68, .63), "trim": Color(.10, .56, .55), "boots": Color(1.7, 1.45, 1.15), "bracer": Color(1.5, 1.3, 1.1)},
	"ranger": {"main": Color(.20, .36, .16), "hood": Color(.15, .33, .14), "trim": Color(.66, .62, .34), "shirt": Color(.80, .75, .62), "vest": Color(1.35, 1.1, .85), "trousers": Color(.46, .39, .27), "boots": Color(1.2, 1.0, .82), "feather": Color(.95, .92, .84)},
	"mage": {"main": Color(.32, .20, .52), "mantle": Color(.23, .13, .41), "light": Color(.84, .80, .72), "sash": Color(.86, .62, .20), "trim": Color(.98, .78, .34), "trousers": Color(.26, .20, .36), "book": Color(1.6, .7, .6), "a": Color(.30, .75, 1.0), "b": Color(1.0, .45, .75)}}
const HAIR := {"knight_m": Color(.60, .40, .21), "knight_f": Color(.90, .69, .36), "vanguard_m": Color(.42, .37, .33), "vanguard_f": Color(.38, .21, .12), "reaver_m": Color(.50, .21, .11), "reaver_f": Color(.58, .24, .12), "sentinel_m": Color(.10, .085, .085), "sentinel_f": Color(.12, .09, .085), "ranger_m": Color(.68, .50, .26), "ranger_f": Color(.46, .25, .12), "mage_m": Color(.94, .94, .98), "mage_f": Color(.27, .17, .40)}
const EYES := {"knight": "blue", "vanguard": "brown", "reaver": "amber", "sentinel": "brown", "ranger": "green", "mage": "violet"}
## The bare arms against the face, which carries its own colour.
const SKIN := {"vanguard": Color(.94, .91, .86), "sentinel": Color(.70, .63, .56), "reaver": Color(1, .99, 1.0)}

## `over`: hung cloth is drawn two centimetres nearer than it is, so a knee in a deep lunge stays under it. The number acts on depth, not on distance: .99995 is already plenty.
static func mat(n: String, tint := Color(1, 1, 1), eye := "eye_brown", over := 1.0) -> StandardMaterial3D:
	var q := n.get_slice(":", 0); var key := "%s|%s|%s" % [q if q != "eye" else eye, "%.3f,%.3f,%.3f" % [tint.r, tint.g, tint.b], q + ("+%.5f" % over if over < 1.0 else "")]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new(); m.resource_name = n; m.use_z_clip_scale = over < 1.0; m.z_clip_scale = over; m.vertex_color_use_as_albedo = true; m.albedo_color = tint
	match q:
		"hair": m.albedo_texture = load(DIR + "textures/hair_diff.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .34; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = .48; m.metallic_specular = .42; m.anisotropy_enabled = true; m.anisotropy = .6; m.albedo_color = tint
		"scalp": m.roughness = .75; m.albedo_color = tint * .8
		"fibre": m.roughness = .6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"bone": m.roughness = .38
		"gem": m.roughness = .06; m.metallic_specular = .9; m.emission_enabled = true; m.emission = tint; m.emission_energy_multiplier = .9
		"wet": m.albedo_color = Color(0, 0, 0); m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .05; m.metallic_specular = .45; m.vertex_color_use_as_albedo = false
		"eye": m.albedo_texture = load(TEX % [eye, "diff"]); m.roughness = .2; m.vertex_color_use_as_albedo = false; m.texture_repeat = false
		_:
			if n.ends_with(":skin"):
				_maps(m, q.trim_prefix("head_") if q.begins_with("head_") else q); m.metallic = 0.0; m.metallic_texture = null; m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = .20; m.subsurf_scatter_skin_mode = true; m.metallic_specular = .40; m.rim_enabled = true; m.rim = .12; m.rim_tint = .7
			else:
				var a: Array = ALIAS.get(q, [q, Color(1, 1, 1), -1.0, 1.0]); var b: Array = BASE.get(a[0], [Color(1, 1, 1), 0.0, 1.0]); _maps(m, a[0]); if a[0].begins_with("goblin_"): m.metallic_specular = .32; b = [Color(1, 1, 1), 0.0, 1.25]; m.metallic_texture = null; m.rim_enabled = true; m.rim = .10; m.rim_tint = .8
				m.albedo_color = tint * (a[1] as Color) * (b[0] as Color); m.metallic = b[1] if a[2] < 0 else a[2]; m.roughness = b[2] * a[3]
				if a[0] in ["cloth", "sack", "quilt"]: m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = m.albedo_color * .18
				elif a[0].begins_with("leather"): m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if q not in ["wet", "eye", "gem", "hair", "scalp", "fibre"]: Rig._flashable(m)
	_mats[key] = m; return m
static func _maps(m: StandardMaterial3D, n: String) -> void:
	m.albedo_texture = load(TEX % [n, "diff"]); m.normal_enabled = true; m.normal_texture = load(TEX % [n, "nor_gl"]); var a: Texture2D = load(TEX % [n, "arm"])
	m.roughness_texture = a; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = 1.0; m.metallic_texture = a; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE

static func _load(who: String) -> Dictionary:
	if not _parts.has(who):
		var s: Node = load(DIR + who + ".glb").instantiate(); var o := {}
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): o[String(m.name).trim_prefix("mesh_")] = [m.mesh, m.skin]
		s.free(); _parts[who] = o
	return _parts[who]
static func _cape(tint: Color) -> ShaderMaterial:
	var key := "cape|" + tint.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load(DIR + "cape.gdshader"); var c := tint.srgb_to_linear(); m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		for q in [["diff", "diff"], ["nor", "nor_gl"], ["arm", "arm"]]: m.set_shader_parameter(q[0], load(TEX % ["cloth", q[1]]))
		_mats[key] = m
	return _mats[key]

const ARMS := {"w_shield:shield": Color(.15, .25, .55), "tassel": Color(.62, .10, .08), "wood": Color(1.05, .80, .60), "dark": Color(.20, .15, .12), "a": Color(.35, .85, 1.0)}
## The new weapons take the places of the old ones in the game's own box of shapes, so hands, racks and shops all show the same thing.
static func arms(meshes: Dictionary) -> void:
	if not has("weapons"): return
	var s: Node = load(DIR + "weapons.glb").instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).trim_prefix("mesh_"); meshes[n] = m.mesh
		for i in m.mesh.get_surface_count(): var k: String = m.mesh.surface_get_material(i).resource_name; var slot := k.get_slice(":", 1); m.mesh.surface_set_material(i, mat(k, ARMS.get(n + ":" + slot, ARMS.get(slot, Color(1, 1, 1)))))
	s.free()

static func has(who: String) -> bool: return ResourceLoader.exists(DIR + who + ".glb")
## Hides the plain body and hangs the new one on its bones. `look`: {"pal": colours, "hair", "skin", "eye", "only": names of parts to use}.
static func dress(r: Rig, who: String, look := {}) -> void:
	var parts := {}; for w in who.split("+"): parts.merge(_load(w))
	var pal: Dictionary = look.get("pal", {}); r.set_meta("real", "human" if r.human else "goblin"); r.set_meta("people", who)
	for p in r.worn: p.visible = false
	r.worn.clear(); r.drapes.clear(); r._mats.clear()
	for n: String in parts:
		if look.has("only") and n not in look.only: continue
		if n == "Hair" and look.has("gob") and not who.begins_with("gob_bug") and (parts.has("Hood") or parts.has("Cap")): continue      # hair does not grow through a helmet
		var m := MeshInstance3D.new(); m.name = "Real" + n; m.mesh = parts[n][0]
		if n == "Cape": # hangs from its own point, like every cape in the game
			var at := Vector3(0, 1.478, -.128); var pv := Node3D.new(); r.attach("UpperChest", pv); pv.transform = r.skel.get_bone_global_rest(r.skel.find_bone("UpperChest")).affine_inverse() * Transform3D(Basis(), at); m.position = -at; pv.add_child(m); r.drapes.append([pv, false, 1.02]); r.set_meta("cape", m)
		else:
			m.skin = parts[n][1]; m.lod_bias = (1.8 if look.has("gob") else 4.0) if n == "Head" else (1.6 if n in ["Hair", "Beard"] else 1.0); r.skel.add_child(m); m.skeleton = NodePath("..")
			if not look.has("far") and n not in ["Beard", "Belt", "Straps", "Crown", "Gloves"]: # a light copy casts the shadow
				var sh := MeshInstance3D.new(); sh.name = "RealShade" + n; sh.mesh = m.mesh; sh.skin = m.skin; sh.lod_bias = .12; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; r.skel.add_child(sh); sh.skeleton = NodePath("..")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var k: String = m.mesh.surface_get_material(i).resource_name; var slot := k.get_slice(":", 1); var set_ := k.get_slice(":", 0); var tint := Color(1, 1, 1)
			if n == "Cape" and set_ in ["cloth", "hide", "sack"]: m.set_surface_override_material(i, _cape(pal.get(slot, Color(.5, .5, .5)))); continue
			if look.has("gob") and slot not in ["gob", "tooth", "claw", "iris"] and (set_.begins_with("leather") or set_ in ["sack", "hide"]) and pal.has(slot): var c: Color = pal[slot]; tint = Color(1, 1, 1).lerp(c * (1.15 / maxf(c.r, maxf(c.g, c.b))), .45) * (1.0 if slot != "hood" else .8); slot = "done"
			if look.has("far") and pal.has("vest") and slot == "vest" and set_ == "leather": var c: Color = pal.vest; tint = Color(1, 1, 1).lerp(c * (1.0 / maxf(c.r, maxf(c.g, c.b))), .55) * 1.7; slot = "done"
			match slot:
				"done": pass
				"iris": tint = look.get("iris", tint)
				"gob": tint = look.get("skin", tint)
				"skin": tint = look.get("skin", tint) if set_ == "skin_body" else look.get("face", tint)
				"hair": tint = look.get("hair", Color(.4, .28, .18))
				"trim": tint = pal.get("trim", tint) if set_ in ["cloth", "brass_cloth"] else tint
				"lash": pass
				_: tint = pal.get(slot, tint)
			var q := mat(k, tint, "eye_" + look.get("eye", "brown"), {"Skirt": .99995, "Apron": .99992}.get(n, 1.0))
			if set_ == "eye" and look.get("glow", 0.0) > 0: q = _glow(q, look.glow)
			if q.emission_enabled and set_ != "gem":
				q = q.duplicate(); r._mats.append(q)          # its own copy, so one blow lights one body
			m.set_surface_override_material(i, q)
	tidy(r); helm(r, look.get("helm", false)); if look.has("far"): _far(r)
	r.tag(r)
## The old body stays as the frame the pieces hang on, but is never drawn.
static func tidy(r: Rig) -> void:
	for c in r.skel.get_children(): if c is MeshInstance3D and not c.name.begins_with("Real"): c.visible = false
	for b in r.skel.get_children(): if b is BoneAttachment3D: for c in b.get_children(): if c is MeshInstance3D and c.mesh is CylinderMesh: c.visible = false
static func helm(r: Rig, on: bool) -> void:
	if r.skel.get_node_or_null("RealHelm") == null: return
	for c in r.skel.get_children():
		if not String(c.name).begins_with("Real"): continue
		var n := String(c.name).trim_prefix("RealShade").trim_prefix("Real")
		if n == "Helm": c.visible = on
		elif n in ["Hair", "Crown"]: c.visible = not on
static func _glow(m: StandardMaterial3D, k: float) -> StandardMaterial3D:
	var key := "glow|%s|%.1f" % [m.albedo_color.to_html(), k]
	if not _mats.has(key): var q: StandardMaterial3D = m.duplicate(); q.emission_enabled = true; q.emission = m.albedo_color; q.emission_texture = m.albedo_texture; q.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; q.emission_energy_multiplier = k; _mats[key] = q
	return _mats[key]

## Every creature: its body, what it wears, its name, how large it stands, its head against its body, hunch, and the colour of its hide.
const HIDES := {"runt": Color(.50, .46, .29), "lean": Color(.37, .41, .21), "old": Color(.43, .44, .33), "gloom": Color(.52, .52, .57), "fat": Color(.43, .44, .22), "bug": Color(.27, .19, .13), "hob": Color(.55, .43, .24), "orc": Color(.25, .34, .17), "ogre": Color(.47, .15, .12), "troll": Color(.33, .37, .37)}
const HEADS := {"runt": 1.52, "lean": 1.30, "old": 1.28, "gloom": 1.16, "fat": 1.22, "bug": 1.12, "hob": 1.02, "orc": 1.0, "ogre": .98, "troll": 1.14}
const CREATURES := {
	"runt": ["runt", "weak", "Goblin Runt", .78, .30], "raider": ["lean", "goblin", "Goblin Raider", .88, .26], "shield": ["lean", "warrior", "Shield Goblin", .97, .16], "archer": ["lean", "archer", "Goblin Archer", .88, .12], "shaman": ["old", "shaman", "Goblin Shaman", .88, .36], "bomber": ["lean", "bomber", "Powder Goblin", .86, .30], "horn": ["lean", "horn", "Goblin Hornblower", .88, .18], "thief": ["runt", "thief", "Goblin Cutpurse", .80, .36], "golden": ["runt", "golden", "Golden Goblin", .76, .22], "knight": ["lean", "duelist", "Knight Goblin", 1.02, .02],
	"gloom": ["gloom", "stalker", "Gloom Goblin", .94, .24], "hob_raider": ["hob", "hob_raider", "Hobgoblin Raider", 1.00, .08], "hob_soldier": ["hob", "hob_soldier", "Hobgoblin Soldier", 1.03, .03], "hob_archer": ["hob", "hob_archer", "Hobgoblin Archer", 1.0, .04], "jailer": ["ogre", "jailer", "Ogre Jailer", 1.26, .16], "bugbear": ["bug", "bugbear", "Bugbear", 1.08, .22],
	"orc_raider": ["orc", "orc_raider", "Orc Raider", 1.18, .16], "orc_guard": ["orc", "orc_guard", "Orc Guard", 1.20, .10], "orc_shaman": ["orc", "orc_shaman", "Orc Shaman", 1.12, .22], "butcher": ["orc", "butcher", "Orc Butcher", 1.18, .20], "troll": ["troll", "stone_troll", "Stone Troll", 1.20, .30], "ogre": ["ogre", "wild_ogre", "Ogre", 1.36, .14], "cooper": ["ogre", "cooper", "Ogre Cooper", 1.28, .16],
	"warden_easy": ["lean", "easy", "", 1.06, .20], "warden_iron": ["hob", "iron", "", 1.12, .06], "warden_ash": ["hob", "ash", "", 1.04, .06], "warden_shaman": ["old", "mending", "", 1.04, .32], "warden_keys": ["fat", "chief", "", 1.16, .16], "warden_sitter": ["troll", "sitter", "", 1.26, .30], "warden_sister": ["gloom", "sister", "", 1.10, .06], "warden_cook": ["ogre", "cook", "", 1.36, .16], "warden_bell": ["troll", "bell", "", 1.24, .32], "warden_blind": ["gloom", "blind", "", 1.08, .08], "warden_candle": ["old", "candle", "", 1.10, .34], "warden_captain": ["orc", "captain", "", 1.22, .06], "warden_quiet": ["gloom", "quiet", "", 1.12, .14], "warden_castellan": ["orc", "castellan", "", 1.24, .0], "castellan": ["orc", "castellan", "", 1.24, .0], "champion": ["hob", "champion", "", 1.20, .05]}
## What a creature holds, where it is not what that post held before.
const HOLDS := {"hob_raider": {"weapon": "w_sword"}, "hob_soldier": {"weapon": "w_sword"}, "orc_raider": {"weapon": "w_cleaver", "weapon_scale": 1.15}, "orc_guard": {"weapon_scale": 1.35}, "ogre": {"weapon": "w_club", "weapon_scale": 1.45}, "butcher": {"weapon": "w_cleaver", "weapon_scale": 1.75}}
## The same post is held by something worse the higher you climb: role -> [last floor, creature], in order.
const RANGE := {
	"weak": [[10, "runt"]], "goblin": [[3, "raider"], [6, "hob_raider"], [10, "orc_raider"]], "warrior": [[2, "shield"], [6, "hob_soldier"], [10, "orc_guard"]], "archer": [[4, "archer"], [10, "hob_archer"]], "shaman": [[5, "shaman"], [10, "orc_shaman"]], "stalker": [[6, "gloom"], [10, "bugbear"]], "brute": [[4, "butcher"], [7, "troll"], [10, "ogre"]], "cooper": [[10, "cooper"]], "bomber": [[10, "bomber"]], "horn": [[10, "horn"]], "thief": [[10, "thief"]], "golden": [[10, "golden"]], "duelist": [[10, "knight"]], "jailer": [[10, "jailer"]]}
## The names of what has held a post, from the ground up to the floor given.
static func names(role: String, floor_: int) -> Array:
	var o: Array = []; var from := 1
	for q: Array in RANGE.get(role, []):
		if from <= maxi(floor_, 1): o.append(CREATURES[q[1]][2])
		from = q[0] + 1
	return o
## What the notebook calls a foe; an ordinary post has one name for each creature that has held it so far.
static func called(id: String) -> Array:
	return names(id, int(Game.profile.highest)) if RANGE.has(id) and id not in ["duelist", "golden"] else [Data.enemy(id).name]
static func creature(role: String, floor_: int) -> String:
	for q: Array in RANGE.get(role, []): if floor_ <= q[0]: return q[1]
	return RANGE[role][-1][1] if RANGE.has(role) else role
const GOB_PAL := {
	"goblin": {"hood": Color(.27, .33, .17)}, "warrior": {"main": Color(.40, .11, .09)}, "archer": {"main": Color(.30, .36, .17), "hood": Color(.22, .29, .13), "feather": Color(.85, .82, .72)}, "shaman": {"main": Color(.52, .43, .28), "trim": Color(.30, .18, .30), "fur": Color(.32, .24, .22), "a": Color(.3, 1.0, .5)},
	"bomber": {"hood": Color(.66, .24, .08), "clay": Color(1.0, .52, .32), "flame": Color(1.0, .55, .16), "lens": Color(1.0, .60, .15)}, "horn": {"main": Color(.60, .13, .09), "hood": Color(.78, .68, .46)}, "thief": {"main": Color(.20, .18, .27), "hood": Color(.23, .17, .33), "mask": Color(.42, .12, .12)}, "golden": {"trim": Color(.95, .70, .22)},
	"duelist": {"main": Color(.86, .82, .72), "hood": Color(.17, .26, .52), "sash": Color(.62, .16, .13), "trim": Color(.86, .68, .34)}, "brute": {"main": Color(.55, .42, .30), "fur": Color(.36, .25, .17)}, "stalker": {"main": Color(.26, .30, .37), "hood": Color(.17, .19, .26), "mask": Color(.10, .11, .15)}, "jailer": {"hood": Color(.46, .38, .28)}, "cooper": {"main": Color(.46, .30, .18)},
	"chief": {"main": Color(.46, .36, .26), "hood": Color(.50, .12, .10), "fur": Color(.40, .30, .22), "a": Color(1.0, .3, .15)}, "hob_raider": {"main": Color(.16, .24, .30), "legs": Color(.26, .22, .20), "sash": Color(.86, .62, .20), "a": Color(.44, .20, .14), "trim": Color(.86, .62, .20)}, "hob_soldier": {"main": Color(.13, .20, .30), "a": Color(.30, .32, .37), "b": Color(.42, .16, .12), "trim": Color(.80, .58, .24), "plume": Color(.72, .12, .08)}, "hob_archer": {"main": Color(.17, .22, .28), "hood": Color(.44, .13, .10), "mask": Color(.44, .13, .10), "trim": Color(.80, .58, .24), "feather": Color(.75, .2, .15)},
	"orc_raider": {"main": Color(.50, .38, .27)}, "orc_guard": {"main": Color(.44, .08, .07)}, "orc_shaman": {"main": Color(.34, .24, .34), "hood": Color(.42, .32, .24), "fur": Color(.24, .20, .19), "plume": Color(.72, .18, .10), "a": Color(1.0, .45, .15), "eye": Color(1.0, .35, .15)}, "butcher": {"legs": Color(.4, .3, .25)}, "wild_ogre": {"main": Color(.52, .40, .28)}, "stone_troll": {"main": Color(.36, .36, .28), "rock": Color(1.0, 1.04, 1.05), "a": Color(.45, .8, .7), "eye": Color(.75, 1.0, .5)}, "bugbear": {"main": Color(.30, .20, .15), "hood": Color(.24, .27, .20), "eye": Color(1.0, .55, .15)},
	"easy": {"hood": Color(.30, .28, .27)}, "iron": {"main": Color(.46, .07, .07)}, "ash": {"main": Color(.25, .23, .25), "hood": Color(.62, .57, .50), "trim": Color(.20, .18, .19), "mask": Color(.36, .33, .33), "feather": Color(.30, .28, .28)}, "mending": {"main": Color(.32, .15, .32), "hood": Color(.24, .10, .22), "trim": Color(.62, .52, .30), "fur": Color(.24, .19, .20), "a": Color(.3, 1.0, .5), "flame": Color(.45, 1.0, .55)},
	"keys": {"main": Color(.17, .31, .17), "hood": Color(.13, .25, .14), "trim": Color(.82, .64, .30)}, "sitter": {"main": Color(.33, .40, .54), "hood": Color(.52, .55, .60), "fur": Color(.62, .64, .68), "rock": Color(1.0, 1.02, 1.08), "a": Color(.6, .8, 1.0)}, "sister": {"main": Color(.15, .22, .44), "hood": Color(.74, .72, .68), "trim": Color(.74, .72, .68), "a": Color(.55, .80, 1.0)}, "cook": {"main": Color(.70, .60, .50), "hood": Color(.50, .09, .07)},
	"bell": {"main": Color(.50, .37, .18)}, "blind": {"main": Color(.18, .19, .32), "hood": Color(.14, .15, .26), "band": Color(.80, .77, .70), "feather": Color(.6, .62, .75)}, "candle": {"main": Color(.40, .11, .34), "hood": Color(.52, .16, .42), "trim": Color(.78, .66, .44), "flame": Color(1.0, .62, .30)}, "captain": {"main": Color(.52, .12, .09), "hood": Color(.44, .08, .07), "trim": Color(.84, .66, .32), "plume": Color(.60, .10, .08)},
	"quiet": {"main": Color(.68, .74, .72), "hood": Color(.56, .66, .64), "trim": Color(.36, .50, .48), "band": Color(.88, .88, .84), "a": Color(.4, 1.0, .75)}, "castellan": {"main": Color(.17, .12, .14), "hood": Color(.50, .06, .07), "trim": Color(.88, .68, .32), "fur": Color(.30, .26, .25), "plume": Color(.56, .07, .07)}, "champion": {"main": Color(.55, .08, .06), "hood": Color(.25, .22, .24), "trim": Color(.82, .62, .30), "fur": Color(.26, .20, .17), "worn": Color(.78, .74, .70)}}
## Goblins and wardens: one of four bodies, and what that kind wears.
static func goblin(r: Rig, c: String, d: Dictionary) -> bool:
	var q: Array = CREATURES[c]; var k: String = q[1]; var body: String = q[0]
	if not has("gob_" + k): return false
	var g: Color = HIDES[body]; if c == "golden": g = Color(.86, .62, .20)
	elif c == "warden_cook": g = Color(.54, .20, .16)
	var skin := Color(g.r / .40, g.g / .40, g.b / .26); var pal := {"main": d.tunic, "hood": d.get("hood_col", d.tunic), "horn": Color(.66, .55, .39), "tooth": Color(.78, .67, .46), "claw": Color(.26, .21, .15), "wax": Color(.95, .85, .66)}; pal.merge(GOB_PAL.get(k, {}), true); var e: Color = pal.get("eye", d.eye); r.set_meta("tone", c)
	dress(r, "gob_%s+gob_%s" % [body, k], {"gob": true, "far": true, "pal": pal, "skin": skin, "eye": "goblin", "iris": Color(.4, .4, .4).lerp(e * 1.15, .85), "glow": float(d.eye_glow) * .55, "hair": pal.get("mane", {"troll": Color(.30, .33, .16), "bug": Color(.36, .23, .14), "old": Color(.62, .60, .54)}.get(body, Color(.12, .10, .09)))})
	if r.shield_node: for m: MeshInstance3D in r.shield_node.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): if String(m.mesh.surface_get_material(i).resource_name).ends_with(":shield"): m.set_surface_override_material(i, mat("cloth:shield", (pal.main as Color) * .9))
	return true
static func hero(r: Rig, cls: String, female: bool) -> bool:
	var c := cls.to_lower(); var who := "%s_%s" % [c, "f" if female else "m"]
	if not has(who): return false
	dress(r, who, {"pal": PALETTE[c], "hair": HAIR[who], "eye": EYES[c], "skin": SKIN.get(c, Color(1, 1, 1))}); return true

# ---------------------------------------------------------------- the people of the city
const DYE := [Color(.24, .38, .70), Color(.70, .24, .20), Color(.86, .68, .36), Color(.28, .50, .32), Color(.52, .40, .62), Color(.84, .46, .24), Color(.22, .54, .58), Color(.62, .44, .32)]
const LINEN := [Color(.96, .92, .82), Color(.84, .80, .72), Color(.90, .84, .68), Color(.78, .84, .88), Color(.92, .82, .76)]
const LEGS := [Color(.40, .31, .23), Color(.34, .35, .42), Color(.52, .42, .31), Color(.27, .25, .27)]
const FOLK_SKIN := {"m1": Color(1, .97, .94), "m2": Color(1, .95, .95), "m3": Color(.58, .52, .46), "f1": Color(1.04, 1.06, 1.08), "f2": Color(1.0, 1.02, 1.04), "f3": Color(.76, .69, .62), "k1": Color(1.06, 1.08, 1.10), "k2": Color(1.07, 1.09, 1.13), "guard": Color(1, 1, 1), "royal": Color(1, 1, 1), "lady": Color(1.06, 1.1, 1.18)}
## Dresses somebody nobody has met yet. `role` decides the clothes, `i` everything else, so the same number is always the same person.
static func townsman(r: Rig, role: String, i: int, female: bool, hair: Color) -> bool:
	var sx := "f" if female else "m"; var w := ""
	match role:
		"guard", "royal": w = role
		"lady": w = "lady" if female else "m2"
		"child": w = "k2" if female else "k1"
		"elder": w = sx + "2"
		"priest": w = sx + ("3" if i % 2 else "2")
		"smith": w = sx + ("2" if i % 3 else "3")
		_: w = sx + String("1311323")[(i * 3 + i / 5) % 7]
	var file := "folk_%s_%s" % [w, sx]; if not has(file): return false
	var a: Color = DYE[(i * 3 + 1) % 8]; var b: Color = DYE[(i * 5 + 4) % 8]; if a == b: b = DYE[(i * 5 + 5) % 8]
	var shirt: Color = LINEN[(i * 2 + 1) % 5] if i % 3 else a.lerp(Color(1, 1, 1), .35); var cream := Color(.95, .90, .78); var k := .94 + (i * 29 % 7) * .02; var hat := i % 6; var only: Array = ["Head", "Hands", "Boots"]
	var pal := {"shirt": shirt, "vest": a, "skirt": b if i % 2 else a.darkened(.25), "over": a, "coat": a.darkened(.18), "legs": LEGS[(i * 3) % 4], "trim": cream if i % 3 else b, "band": b, "hat": b.darkened(.30), "scarf": b.lerp(Color(1, 1, 1), .15), "shawl": b.darkened(.05), "apron": cream, "white": Color(.98, .96, .92), "robe": a.darkened(.2), "hood": a.darkened(.3), "stole": Color(.86, .70, .36), "bag": Color(1.2, 1.0, .85), "boots": Color(1.0, .92, .84) * (.85 + .1 * (i % 4)), "straw": Color(1.35, 1.25, .95)}
	var bare := false        # nothing on the head
	match role:
		"guard": only = ["Head", "Shirt", "Armor", "Trousers", "Skirt", "Tabard", "Belt", "Helm"]; pal = {"main": Color(.14, .26, .62), "trim": Color(.86, .68, .34), "plume": Color(.16, .30, .68), "legs": Color(1.3, 1.2, 1.2)}
		"royal": only = ["Head", "Shirt", "Armor", "Trousers", "Skirt", "Belt", "Cape", "Helm"]; pal = {"main": Color(.14, .26, .62), "cape": Color(.14, .26, .62), "light": Color(.93, .90, .83), "trim": Color(.90, .72, .36), "plume": Color(.92, .90, .86)}
		"lady" when female: only = ["Head", "Hair", "Hands", "Boots", "Shirt", "Bodice", "Skirt", "Belt", "Cape", "Fur", "Crown"]; pal = {"main": Color(.15, .22, .52), "cape": Color(.12, .18, .44), "light": Color(.94, .91, .84), "trim": Color(.88, .70, .36), "fur": Color(.92, .90, .85), "a": Color(.35, .6, 1.0)}; hair = Color(.72, .70, .68)
		"priest": only += ["Robe", "Stole", "Hood" if i % 2 else "Hair"]; pal.merge({"robe": Color(.94, .91, .84), "hood": Color(.88, .82, .68), "trim": Color(.86, .70, .36), "stole": Color(.84, .64, .28)}, true)
		"elder": only += ["Robe", "Hair", "Shawl"]; pal.robe = a.darkened(.3); hair = [Color(.86, .85, .84), Color(.70, .69, .70), Color(.94, .92, .88)][i % 3]; if not female: only.append("Beard")
		"child": only += ["Shirt", "Hair", "Trousers"]; only += ["Skirt", "Vest"] if female else ([["Vest", "Belt"], ["Tunic", "TunicTop", "Belt"], ["Vest", "Belt", "Cap"]][i % 3])
		_:
			var trade: bool = role in ["smith", "baker", "keeper", "vendor", "alchemist"]; only += ["Shirt", "Hair"]
			if female: only += ["Skirt", ["Bodice", "Vest"][i % 2]] + (["Over"] if w == "f1" and i % 4 < 2 and not trade else [])
			else: only += ["Trousers", "Belt"] + ([["Vest"], ["Tunic", "TunicTop"], ["Vest"]][i % 3] if trade or hat == 2 else [["Vest"], ["Tunic", "TunicTop"], ["Coat"], ["Tunic", "TunicTop"], ["Coat"]][(i * 2 + i / 6) % 5])
			if trade: only.append("Apron"); pal.apron = {"smith": Color(.36, .23, .15), "alchemist": Color(.80, .84, .74)}.get(role, cream)
			if role == "baker": only.append("Kerchief" if female else "Baker"); pal.scarf = Color(.97, .95, .90)
			elif role == "smith":
				hair = Color(.45, .42, .40)
				if female: only.append("Kerchief")
			elif hat == 0: only.append("Straw")
			elif hat == 1 and not female: only.append("Cap")
			elif hat == 2: only.append("Satchel")
			elif hat == 3: only.append("Shawl")
			elif hat == 4 and female: only.append("Kerchief")
			if not female and (i % 4 == 1 or w == "m2" or role == "smith"): only.append("Beard")
			if w in ["m2", "f2"] and role != "smith": hair = [Color(.66, .64, .62), Color(.52, .42, .34), Color(.80, .78, .76)][i % 3]
	if w in ["m3", "f3", "k9"] and role not in ["elder"]: hair = Color(.11, .09, .085)
	if "Kerchief" in only or "Baker" in only: only.erase("Hair")
	dress(r, file, {"only": only, "pal": pal, "hair": hair, "skin": FOLK_SKIN[w] * Color(k, k, k), "face": Color(k, k, k), "eye": ["brown", "blue", "green", "grey"][i % 4] if w not in ["m3", "f3"] else "brown", "helm": role in ["guard", "royal"], "far": true}); return true

## One plain shape of a dressed body, for shadows near by and for the whole of them far off: every visible part at its coarsest, in its average colour.
const MEAN := {"cloth": Color(.9, .9, .9), "cloth_stripe": Color(.49, .46, .40), "cloth_stain": Color(.75, .69, .61), "iron": Color(.36, .35, .34), "leather_dark": Color(.17, .12, .10), "leather": Color(.33, .21, .13), "mail": Color(.52, .53, .55), "quilt": Color(.85, .85, .85), "sack": Color(.6, .5, .36), "steel": Color(.62, .63, .65), "brass": Color(.80, .62, .32), "timber": Color(.36, .26, .18), "hair": Color(.62, .62, .62), "skin_body": Color(.8, .61, .49), "goblin_body": Color(.37, .36, .24), "goblin_head": Color(.43, .44, .28), "bone": Color(.8, .8, .8)}
const FACES := {"folk_f1_f": Color(.84, .65, .54), "folk_f2_f": Color(.82, .62, .52), "folk_f3_f": Color(.61, .42, .30), "folk_guard_f": Color(.79, .59, .47), "folk_guard_m": Color(.78, .58, .47), "folk_k1_m": Color(.86, .66, .55), "folk_k2_f": Color(.87, .67, .57), "folk_lady_f": Color(.86, .68, .60), "folk_m1_m": Color(.79, .60, .47), "folk_m2_m": Color(.80, .58, .47), "folk_m3_m": Color(.47, .31, .21), "folk_royal_f": Color(.82, .64, .53), "folk_royal_m": Color(.82, .64, .53)}
static var _lite := {}
static var _far_mat: StandardMaterial3D
static func _coarse(mesh: Mesh, s: int) -> Array:
	var key := "%d|%d" % [mesh.get_instance_id(), s]
	if _lite.has(key): return _lite[key]
	var A := mesh.surface_get_arrays(s); var idx: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var d: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), s) if DisplayServer.get_name() != "headless" else {}
	for q: Dictionary in d.get("lods", []): # finest first; take the coarsest that still has a shape
		var raw: PackedByteArray = q.index_data; var n: int = raw.size() / (2 if int(d.vertex_count) <= 65536 else 4)
		if n < 900: break
		idx = PackedInt32Array(); idx.resize(n); for i in n: idx[i] = raw.decode_u16(i * 2) if int(d.vertex_count) <= 65536 else raw.decode_u32(i * 4)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]; var B: PackedInt32Array = A[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]; var c := B.size() / V.size(); var to := {}; var v := PackedVector3Array(); var n_ := PackedVector3Array(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var out := PackedInt32Array(); out.resize(idx.size())
	for i in idx.size():
		var j := idx[i]
		if not to.has(j): to[j] = v.size(); v.append(V[j]); n_.append(N[j]); for q in 4: b.append(B[j * c + q]); w.append(W[j * c + q])
		out[i] = to[j]
	_lite[key] = [v, n_, b, w, out]; return _lite[key]
static func _far(r: Rig) -> void:
	var known: String = String(r.get_meta("people")) + String(r.get_meta("tone", "")); if _simple.has(known): _add_far(r, _simple[known][0], _simple[known][1], r.skel.get_children().filter(func(m: Node) -> bool: return m is MeshInstance3D and String(m.name).begins_with("Real") and m.visible and m.skin != null)); return
	var near: Array = []; var skin: Skin; var bits: Array = []; var key := ""      # what this one is made of: [mesh, surface, colour]
	for m in r.skel.get_children():
		if not m is MeshInstance3D or not String(m.name).begins_with("Real") or not m.visible or m.skin == null: continue
		near.append(m); skin = m.skin
		for s in m.mesh.get_surface_count():
			var k: String = m.mesh.surface_get_material(s).resource_name.get_slice(":", 0); if k in ["eye", "wet", "fibre", "scalp", "gem"]: continue
			var q: StandardMaterial3D = m.get_surface_override_material(s); var al: String = ALIAS[k][0] if ALIAS.has(k) else k; var col: Color = q.albedo_color * (FACES.get(k.trim_prefix("head_"), Color(.7, .55, .45)) if k.begins_with("head_") else MEAN.get(al, Color(.7, .7, .7))); if al in ["steel", "brass", "iron"]: col = col.lerp(Color(.55, .60, .68), .25)
			bits.append([m.mesh, s, col]); key += "%d|%d;" % [m.mesh.get_instance_id(), s]
	if not _sewn.has(key): _sewn[key] = _sew(bits)      # many wear the same clothes in other colours: the shape is put together once
	var g: Array = _sewn[key]; var v: PackedVector3Array = g[0]; var n: PackedVector3Array = g[1]; var b: PackedInt32Array = g[2]; var w: PackedFloat32Array = g[3]; var idx: PackedInt32Array = g[4]; var c := PackedColorArray()
	for i in bits.size(): var ck := PackedColorArray(); ck.resize(g[5][i]); ck.fill(bits[i][2]); c.append_array(ck)
	if v.is_empty(): return
	if _far_mat == null: _far_mat = StandardMaterial3D.new(); _far_mat.vertex_color_use_as_albedo = true; _far_mat.vertex_color_is_srgb = true; _far_mat.roughness = .8; _far_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = n; A[Mesh.ARRAY_COLOR] = c; A[Mesh.ARRAY_BONES] = b; A[Mesh.ARRAY_WEIGHTS] = w; A[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); _add_far(r, am, skin, near)
	if r.get_meta("real") == "goblin": _simple[known] = [am, skin]      # creatures of a kind are all alike, so the shape is made once
static var _simple := {}
static var _sewn := {}
static func _sew(bits: Array) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var idx := PackedInt32Array(); var sizes := PackedInt32Array()
	for q in bits:
		var L := _coarse(q[0], q[1]); var o := v.size(); v.append_array(L[0]); n.append_array(L[1]); b.append_array(L[2]); w.append_array(L[3]); sizes.append(L[0].size())
		var at := idx.size(); idx.append_array(L[4]); for i in range(at, idx.size()): idx[i] += o
	return [v, n, b, w, idx, sizes]
static func _add_far(r: Rig, mesh: Mesh, skin: Skin, near: Array) -> void:
	var f := MeshInstance3D.new(); f.name = "RealFar"; f.mesh = mesh; f.skin = skin; f.material_override = _far_mat; r.skel.add_child(f); f.skeleton = NodePath(".."); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; r.set_meta("far", f); r.set_meta("near", near)
## 0 close by, 1 further off, 2 across the square.
static func detail(r: Rig, n: int) -> void:
	var f: MeshInstance3D = r.get_meta("far"); for m: MeshInstance3D in r.get_meta("near"): m.visible = n < 2
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if n < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
