class_name Kit
extends RefCounted
## Shared materials and prop meshes. Everything visual in the game draws from this palette.

const TEX := "res://assets/textures/%s_%s.png"
static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}

## name: [texture set, tint, uv scale (repeats per metre), world triplanar, metallic, extra]
const DEFS := {
	"wall": ["wall", Color(1.0, .97, .93), .40, true], "floor": ["floor", Color(.80, .83, .92), .36, true],
	"vault": ["vault", Color(.80, .87, 1.0), .40, true], "stone": ["stone", Color(1.02, .98, .93), .8, false],
	"stone_world": ["stone", Color(1, .97, .93), .6, true], "wood": ["wood", Color(1.15, 1.05, 1.0), .75, false],
	"dado": ["stone", Color(.50, .62, .86), .6, true], "carpet": ["cloth", Color(.36, .50, .80), 1.6, true], "trim": ["", Color(.96, .76, .34), 1, false],
	"iron": ["iron", Color(.8, .8, .84), 1.4, false], "steel": ["steel", Color(1, 1, 1), 2.2, false],
	"dark_steel": ["steel", Color(.42, .43, .48), 2.2, false], "rust_steel": ["iron", Color(1.25, 1.1, 1.0), 2.2, false],
	"gold": ["steel", Color(1.30, .98, .44), 1.6, false], "silver": ["steel", Color(1.35, 1.38, 1.45), 1.6, false],
	"cloth_red": ["cloth", Color(.72, .13, .12), 2.0, false], "cloth_blue": ["cloth", Color(.15, .30, .74), 2.0, false],
	"cloth_grey": ["cloth", Color(.46, .46, .50), 2.0, false], "cloth_black": ["cloth", Color(.20, .20, .27), 2.0, false],
	"cloth_green": ["cloth", Color(.22, .44, .26), 2.0, false], "cloth_bone": ["cloth", Color(.90, .85, .74), 2.0, false],
	"sack": ["cloth", Color(.74, .60, .40), 1.3, false], "rope": ["cloth", Color(.45, .34, .2), 4.0, false],
	"leather_red": ["leather", Color(.62, .20, .14), 2.4, false], "leather_dark": ["leather", Color(.34, .24, .20), 2.4, false],
	"leather_brown": ["leather", Color(.66, .42, .25), 2.4, false], "bone": ["stone", Color(1.2, 1.12, .96), 1.5, false],
	"hide": ["hide", Color(.55, .68, .34), 1.6, false], "wax": ["", Color(.95, .90, .78), 1, false],
	"dark": ["", Color(.03, .03, .04), 1, false], "coal": ["", Color(.05, .04, .04), 1, false],
	"crystal": ["", Color(.35, .80, 1.0), 1, false], "mirror": ["", Color(.5, .56, .62), 1, false],
	"potion_glass": ["", Color(.75, .05, .05), 1, false],
}

## Soft two-step shading, no plastic shine. Metals keep a crisp highlight.
static func toon(m: StandardMaterial3D, shine := false) -> void:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_TOON if shine else BaseMaterial3D.SPECULAR_DISABLED

static var _ink: StandardMaterial3D
## A thin dark hull drawn behind characters, so they read at a glance against any wall.
static func ink() -> StandardMaterial3D:
	if _ink == null:
		_ink = StandardMaterial3D.new(); _ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _ink.albedo_color = Color(.10, .08, .13); _ink.cull_mode = BaseMaterial3D.CULL_FRONT; _ink.grow = true; _ink.grow_amount = .0065; _ink.disable_receive_shadows = true
	return _ink

static func mat(n: String) -> StandardMaterial3D:
	if _mats.has(n): return _mats[n]
	var d: Array = DEFS.get(n, DEFS["stone"])
	var m := StandardMaterial3D.new()
	m.resource_name = n
	m.albedo_color = d[1]
	toon(m)
	if d[0] != "":
		m.albedo_texture = load(TEX % [d[0], "a"])
		m.normal_enabled = true
		m.normal_texture = load(TEX % [d[0], "n"])
		var orm: Texture2D = load(TEX % [d[0], "orm"])
		m.ao_enabled = true; m.ao_texture = orm; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = .15
		m.roughness_texture = orm; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		if d[0] in ["iron", "steel"]:
			m.metallic = .55; toon(m, true); m.metallic_texture = orm; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.uv1_triplanar = true
		m.uv1_world_triplanar = d[3]
		m.uv1_scale = Vector3.ONE * float(d[2])
		m.uv1_triplanar_sharpness = 6.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match n:
		"coal":
			m.emission_enabled = true; m.emission = Color(1, .28, .05); m.emission_energy_multiplier = 1.6; m.roughness = 1
		"crystal":
			m.emission_enabled = true; m.emission = Color(.25, .75, 1.0); m.emission_energy_multiplier = 1.8
		"mirror":
			m.metallic = .6; m.roughness = .12; m.emission_enabled = true; m.emission = Color(.16, .22, .30); m.emission_energy_multiplier = .5
		"potion_glass":
			m.roughness = .1; m.emission_enabled = true; m.emission = Color(.6, .02, .02); m.emission_energy_multiplier = .5
		"wax":
			m.roughness = .6
	if n.begins_with("cloth"): m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[n] = m
	return m

## Each floor tints the same masonry. An empty dictionary restores the castle.
static func theme(t := {}) -> void:
	for n in ["dado", "trim", "carpet"]: if DEFS.has(n): mat(n).albedo_color = t.get(n, DEFS[n][1])
	for n in ["wall", "floor", "vault", "stone_world"]:
		var c: Color = DEFS[n][1]; var k: Color = t.get(n, t.get("stone", Color.WHITE)); var out := Color(c.r * k.r, c.g * k.g, c.b * k.b); mat(n).albedo_color = out
		if _mats.has(n + "#ds"): _mats[n + "#ds"].albedo_color = out

static func variant(n: String, key: String, fn: Callable) -> StandardMaterial3D:
	var k := n + "#" + key
	if not _mats.has(k):
		var m: StandardMaterial3D = mat(n).duplicate()
		fn.call(m)
		_mats[k] = m
	return _mats[k]

static func _load_meshes() -> void:
	var s: Node = (load("res://assets/props.glb") as PackedScene).instantiate()
	for c in s.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var mesh := mi.mesh
		for i in mesh.get_surface_count():
			var sm := mesh.surface_get_material(i)
			mesh.surface_set_material(i, mat(sm.resource_name if sm else "stone"))
		_meshes[String(mi.name)] = mesh
	s.free()
	People.arms(_meshes)

static func mesh(n: String) -> Mesh:
	if _meshes.is_empty(): _load_meshes()
	assert(_meshes.has(n), "missing prop " + n)
	return _meshes[n]

static func prop(n: String, pos := Vector3.ZERO, yaw := 0.0, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(n)
	mi.name = n
	mi.position = pos; mi.rotation_degrees.y = yaw; mi.scale = scale
	return mi

static func names() -> Array:
	if _meshes.is_empty(): _load_meshes()
	return _meshes.keys()
