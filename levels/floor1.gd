class_name Floor1
extends World
## The Castle Below. One continuous space from the waiting hall to the ascent. Town extends this class as the hub.

signal ask(kind: String)               ## panels: shop, forge, mirror, gate, ascend, guide, names, book
signal room_entered(i: int)
signal boss_started(e: Enemy)
signal objective(text: String)
signal system(head: String, text: String)
var goal_text := ""
signal line(speaker: String, text: String)

const ROOMS := ["The Waiting Hall", "Main Hall and Watch", "The Arrow Walk", "The Three Seals", "The Gauntlet", "The Warden's Ring", "The Ascent"]
const SPAWN := [Vector3(0, 0, 4.5), Vector3(0, 0, -11), Vector3(0, 0, -39.4), Vector3(0, 0, -59.4), Vector3(0, 0, -71.6), Vector3(0, 0, -101.0), Vector3(0, 0, -130.0)]

var kit: LevelKit
var env: WorldEnvironment
var room_i := 0
var gates := {}
var hub_mode := true
var boss: Enemy
var _boss_state := 0
var _reveal := 0.0
var _enc_live := {}
var inter: Interactable
var _seq: Array = []
var _wave := 0
var _hint := {}
var _mara: Rig
var _spar: Enemy
var _ascend_ready := false
var _fight_mus := 0.0
var _talked := 0

func _ready() -> void:
	mode = Game.profile.trial.mode if Game.in_trial() else Game.profile.get("difficulty", "Easy")
	hub_mode = not Game.in_trial(); safe = hub_mode
	rng.seed = Game.profile.trial.seed if Game.in_trial() else 1
	Kit.theme(); _environment()
	kit = LevelKit.new(); add_child(kit)
	if not hub_mode: var hr: Array = HOUR[mode]; kit.sky = hr[2]; kit.sun = hr[3]; kit.sun_e = hr[4]; env.environment.background_color = (hr[2][1] as Color).lerp(hr[2][0], .3)
	_build(); bake_nav(kit)
	cam = CameraRig.new(); add_child(cam)
	var fill := OmniLight3D.new(); fill.light_color = Color(.78, .82, 1.0); fill.light_energy = .55 if self is CityParts else .18; fill.omni_range = 5.0; fill.shadow_enabled = false; fill.light_specular = .2; fill.position = Vector3(.8, 1.2, -.6); fill.light_cull_mask = Rig.LAYER; cam.cam.add_child(fill)
	var rim := OmniLight3D.new(); rim.light_color = Color(.66, .80, 1.0); rim.light_energy = 1.2; rim.omni_range = 8.5; rim.omni_attenuation = .8; rim.shadow_enabled = false; rim.light_specular = .25; rim.position = Vector3(-1.5, 1.7, -8.0); rim.light_cull_mask = Rig.LAYER; cam.cam.add_child(rim)
	player = Player.new(); player.world = self; player.cam = cam; cam.player = player
	var r: int = Game.profile.trial.room if Game.in_trial() else 0
	player.position = spawn_at(r); player.facing = PI; add_child(player); player.reset_physics_interpolation(); cam.yaw = 0.0
	if Game.in_trial():
		if Game.profile.trial.hp > 0: player.hp = minf(Game.profile.trial.hp, player.st.max_hp); player.mp = minf(Game.profile.trial.mp, player.st.max_mp)
		_populate(r)
		_arrive(r)
	room_i = r if Game.in_trial() else 0
	encounter_cleared.connect(_on_cleared); player.died.connect(func() -> void: Sfx.music("none"))
	Sfx.loop3d(amb, player, -9, 200)
	goal_text = first_goal(); objective.connect(func(t: String) -> void: goal_text = t); _echo(); _visibility(true); room_entered.emit.call_deferred(room_i)

## What a later floor replaces.
func _build() -> void: _armory(); _hall(); _thorns(); _seals(); _gauntlet(); _ring(); _ascent(); _outside()
func spawn_at(r: int) -> Vector3: return SPAWN[r]
func boss_id() -> String: return Data.DIFF[mode].boss
func room_name(i: int) -> String: return ROOMS[i]
func first_goal() -> String: return "Go through the north gate"
func _arrive(r: int) -> void:
	if r == 0:
		player.position = Vector3(0, 0, -4.6); player.reset_physics_interpolation(); Sfx.ui("bell"); get_tree().create_timer(.9, false).timeout.connect(func() -> void: gates.trial.set_open(true)); objective.emit.call_deferred("Go through the north gate"); get_tree().create_timer(1.2, false).timeout.connect(func() -> void: system.emit("Floor 1:  The Castle Below", "Reach the Warden. What you find is yours only when you ascend."))

const AMB := .56
## The air of each room: [ambient tint, ambient strength, fog tint, fog strength]. The view drifts from one to the next.
const MOOD := [
	[Color(.80, .86, 1.00), 1.05, Color(.62, .74, .95), .8],   # waiting hall: clear morning
	[Color(.78, .84, 1.00), 1.00, Color(.60, .72, .95), .9],   # hall: tall windows
	[Color(.74, .82, .98), .92, Color(.52, .64, .90), .9],     # arrow walk: cool and even
	[Color(.80, .80, 1.00), 1.00, Color(.66, .66, .95), .9],   # seals: a little violet
	[Color(.80, .86, 1.00), 1.02, Color(.62, .76, .98), 1.0],  # gauntlet: open and bright
	[Color(.86, .88, 1.0), .98, Color(.66, .74, .95), .9],     # ring: warmer
	[Color(1.0, .96, .88), 1.20, Color(1.0, .92, .76), 1.0]]   # ascent: sunlight
var amb := "amb_castle"
var _rage := 0.0
## The Tower keeps a different hour for each kind of climber: [tint, strength, sky low and high, sunlight, sun strength].
const HOUR := {
	"Easy": [Color(1, 1, 1), 1.0, [Color(.93, .97, 1.0), Color(.36, .66, .98)], Color(1, .95, .84), 1.0],
	"Normal": [Color(1.02, 1.0, .96), 1.04, [Color(1.0, .98, .90), Color(.30, .60, .96)], Color(1, .97, .90), 1.15],
	"Hard": [Color(1.12, .90, .76), .90, [Color(1.0, .78, .42), Color(.86, .40, .34)], Color(1.0, .66, .34), 1.25],
	"Nightmare": [Color(.66, .72, 1.06), .78, [Color(.34, .42, .78), Color(.07, .08, .24)], Color(.60, .74, 1.0), .85],
	"Hell": [Color(1.10, .60, .58), .80, [Color(1.0, .34, .16), Color(.30, .03, .06)], Color(1.0, .40, .26), 1.1]}
func mood(i: int) -> Array:
	var m: Array = MOOD[clampi(i, 0, MOOD.size() - 1)]; var h: Array = HOUR[mode]
	return [m[0] * h[0], m[1] * h[1], m[2] * h[0], m[3]]
func _breathe(dt: float) -> void:
	if env == null: return
	var m := mood(room_i); var k := 1.0 - exp(-1.4 * dt); var e := env.environment; var gm := float(Settings.v.gamma)
	var low := .62 if _odd == "dark" and room_i == 1 else _dusk * .85; gm *= 1.0 - low; k = maxf(k, minf(1.0, dt * 5.0) if _dusk > 0 else 0.0)
	_rage = move_toward(_rage, 1.0 if _boss_state == 3 and boss and is_instance_valid(boss) and boss._phase2 and not boss.dead else 0.0, dt * .7)
	e.ambient_light_color = e.ambient_light_color.lerp(m[0].lerp(Color(1.0, .52, .44), _rage * .7), k); e.ambient_light_energy = lerpf(e.ambient_light_energy, AMB * m[1] * gm, k)
	e.fog_light_color = e.fog_light_color.lerp(m[2].lerp(Color(.75, .18, .12), _rage * .7), k); e.fog_light_energy = lerpf(e.fog_light_energy, .55 * m[3], k); kit.surge = 1.0 + .55 * _rage

func _environment() -> void:
	env = WorldEnvironment.new(); var e := Environment.new(); var q := int(Settings.v.quality)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(.55, .74, .98)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.80, .86, 1.0); e.ambient_light_energy = AMB * float(Settings.v.gamma)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.0 * float(Settings.v.gamma); e.tonemap_white = 3.5
	e.glow_enabled = true; e.glow_intensity = .45; e.glow_bloom = .03; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.fog_enabled = true; e.fog_light_color = Color(.10, .125, .17); e.fog_density = .0022; e.fog_sky_affect = 0; e.fog_light_energy = .6
	if q >= 1: e.ssao_enabled = true; e.ssao_radius = 1.2; e.ssao_intensity = 1.6; e.ssao_light_affect = .1
	if q >= 2: e.volumetric_fog_enabled = true; e.volumetric_fog_density = .006; e.volumetric_fog_albedo = Color(.7, .75, .85); e.volumetric_fog_length = 42; e.fog_density = .003
	e.adjustment_enabled = true; e.adjustment_contrast = 1.2 if Settings.v.contrast else 1.08; e.adjustment_saturation = 1.14
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": e.glow_intensity = .3
	env.environment = e; add_child(env)

func _use(p: Vector3, prompt: String, fn: Callable, reach := 2.3, parent: Node3D = null) -> Interactable:
	var i := Interactable.new(); i.prompt = prompt; i.reach = reach; i.position = p; (parent if parent else kit.room).add_child(i); i.used.connect(fn); return i

# ================================================================ rooms
func _armory() -> void:
	kit.begin("armory"); kit.floor_rect(-7, -8, 7, 8)
	kit.wall(Vector2(-7.4, 8.4), Vector2(-7.4, -8.4), 4.2, [[5.6, .5, 1.6, "slit", 1.75], [11.2, .5, 1.6, "slit", 1.75]], -1.0)
	kit.wall(Vector2(7.4, 8.4), Vector2(7.4, -8.4), 4.2, [[5.6, .5, 1.6, "slit", 1.75], [11.2, .5, 1.6, "slit", 1.75]], 1.0)
	kit.wall(Vector2(-7.4, 8.4), Vector2(7.4, 8.4), 4.2, [], 1.0); kit.wall(Vector2(-7.4, -8.4), Vector2(7.4, -8.4), 4.2, [[7.4, 2.6, 2.3, "arch"]], -1.0)
	kit.vault(-7, 7, -8, 8, 4.1, 2.4, 5.3, "rib7"); kit.runner(0, 5.6, -8.4, 2.2)
	for z in [-5.33, 0.0, 5.33]: for x in [-6.75, 6.75]: kit.prop("buttress", Vector3(x, 0, z), 90, Vector3(1, 1.0, 1), Vector3(.9, 4, .55)); kit.lamp(Vector3(x - signf(x) * .5, 2.35, z), z == 0.0 and x > 0)
	# the way in: the Tower door, seen from inside
	var pm := ShaderMaterial.new(); pm.shader = preload("res://assets/portal.gdshader"); var pq := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2.7, 3.5); pq.mesh = qm; pq.material_override = pm; pq.position = Vector3(0, 1.75, 7.84); pq.rotation.y = PI; kit.room.add_child(pq); kit.prop("door_arch", Vector3(0, 0, 7.75), 180); kit.light(Vector3(0, 1.9, 6.6), Color(.45, .80, 1.0), 1.6, 7, false, false)
	_use(Vector3(0, 0, 6.6), "Step back outside", func() -> void: ask.emit("leave"), 1.8)
	# the stele: what this floor is, in the Tower's own hand
	kit.prop("pedestal", Vector3(-3.0, 0, .4), 0, Vector3(1.3, .8, 1.3), Vector3(1.0, .9, 1.0)); kit.panel(Vector3(-3.0, 2.0, .4), 38, "[ Floor 1 ]\nThe Castle Below\n\nReach the Warden. Clear the floor.\nAscend, and keep what you found.", Vector2(2.3, 1.5))
	kit.prop("chandelier", Vector3(0, 4.3, .4)); kit.light(Vector3(0, 4.0, .4), Color(1, .90, .72), 1.5, 11, true, false)
	for x in [-3.6, 3.6]: kit.prop("banner_blue", Vector3(x, 4.0, -7.86))
	for x in [5.3, 4.0]: var d := Dummy.new(); d.position = Vector3(x, 0, -5.6); kit.room.add_child(d); d.rotation.y = .1; _dummies.append(d); d.hit.connect(func(q: Dictionary) -> void: _hint["hit"] = true; if q.get("arrow", false): _hint["shot"] = true)
	kit.prop("crate", Vector3(6.0, 0, 6.7), 12, Vector3.ONE, Vector3(.8, .8, .8)); kit.prop("barrel", Vector3(-6.1, 0, 6.9), 0, Vector3.ONE, Vector3(.7, 1, .7)); kit.prop("barrel", Vector3(-5.3, 0, 7.2), 40, Vector3.ONE, Vector3(.7, 1, .7))
	_chest(Vector3(6.0, 0, 2.6), -90, "wait_chest", func() -> void: Game.gain_potion("health"); Game.notice.emit("A Health Potion, for the first climb", "good"))
	if Game.in_trial() and Game.tallied("spared") > Game.tallied("gifts"):
		var bun := kit.prop("sacks", Vector3(-3.0, .92, .4), 20, Vector3.ONE * .4); kit.prop("candles", Vector3(-2.4, 0, 1.4))
		_use(Vector3(-3.0, 0, 1.3), "Open the small bundle", func() -> void: Game.tally("gifts"); bun.visible = false; Game.gain_potion("health"); Sfx.ui("confirm"); line.emit("", "A Health Potion, wrapped in sacking and tied very badly. There is no note. You remember one that ran."), 1.7).once = true
	kit.shaft(Vector3(-6.7, 3.4, 2.8), Vector3(-1.5, 0, 2.4), Color(.62, .75, 1), 6.0, 15); kit.shaft(Vector3(-6.7, 3.4, -2.8), Vector3(-1.5, 0, -3.2), Color(.62, .75, 1), 6.0, 15)
	gates["trial"] = Gate.make(kit.room, "portcullis", Vector3(0, 0, -8.4), 0, false)
	kit.prop("ring", Vector3(0, 3.95, -7.85), 0, Vector3.ONE * .42).rotation_degrees.x = 90
	kit.begin("passage"); kit.floor_rect(-2, -12.4, 2, -8); kit.wall(Vector2(-2.4, -8.4), Vector2(-2.4, -12.4), 3.4, [], -1.0); kit.wall(Vector2(2.4, -8.4), Vector2(2.4, -12.4), 3.4, [], 1.0); kit.vault(-2, 2, -12.4, -8, 3.2, 1.0); kit.runner(0, -8.4, -12.4, 2.2)

func _hall() -> void:
	kit.begin("hall"); kit.floor_rect(-10, -38, 10, -12)
	kit.wall(Vector2(-10.4, -11.6), Vector2(-10.4, -38.4), 7.0, [[7.4, .5, 2.2, "slit", 3.4], [22.9, 2.0, 2.4, "door"]], -1.0)
	kit.wall(Vector2(10.4, -11.6), Vector2(10.4, -38.4), 7.0, [[5.6, 4.4, 3.0, "big"], [14.9, 2.6, 2.3, "arch"], [22.0, .5, 2.2, "slit", 3.4]], 1.0)
	kit.wall(Vector2(-10.4, -12), Vector2(10.4, -12), 7.0, [[10.4, 2.6, 2.3, "arch"]], 1.0, true); kit.wall(Vector2(-10.4, -38.4), Vector2(10.4, -38.4), 7.0, [[10.4, 2.6, 2.3, "arch"]], 1.0)
	kit.vault(-10, 10, -38, -12, 6.9, 3.2, 5.2, "rib10")
	for z in [-17.0, -23.5, -30.0]: for x in [-5.6, 5.6]: kit.prop("pillar_tall", Vector3(x, 0, z), 0, Vector3(1, 1.02, 1), Vector3(1.25, 8, 1.25))
	kit.prop("gate_big", Vector3(10.4, 0, -17.2), 90); kit.col_box(Vector3(10.4, 2.6, -17.2), Vector3(.3, 5.2, 4.4))
	kit.shaft(Vector3(-9.6, 5.3, -19), Vector3(-1.0, 0, -22.5), Color(.6, .74, 1), 11, 15); kit.shaft(Vector3(9.4, 5.3, -33.6), Vector3(2.0, 0, -30), Color(.6, .74, 1), 8, 13)
	kit.torch(Vector3(-2.2, 2.1, -37.85), 0, true, 3.2); kit.torch(Vector3(2.2, 2.1, -37.85), 0, false, 3.0); kit.torch(Vector3(9.85, 2.1, -23.9), -90, false, 2.8); kit.torch(Vector3(9.85, 2.1, -28.6), -90, false, 2.8); kit.torch(Vector3(-9.85, 2.1, -15.0), 90, false, 2.8)
	kit.brazier(Vector3(-7.6, 0, -26.8), true)
	kit.runner(0, -12.4, -38.0, 2.6); for z in [-17.0, -23.5, -30.0]: for x in [-5.6, 5.6]: kit.lamp(Vector3(x - signf(x) * .72, 2.7, z), false)
	for q in [[Vector3(-9.98, 2.5, -28.4), 90], [Vector3(-8.2, 2.7, -37.96), 0], [Vector3(8.2, 2.7, -37.96), 0], [Vector3(-5.2, 2.7, -12.44), 180], [Vector3(5.2, 2.7, -12.44), 180], [Vector3(9.98, 2.9, -36.3), -90]]: kit.window(q[0], q[1], 1.7, 3.2)
	# landmark: the broken ring
	var ring := kit.prop("ring", Vector3(0, 5.5, -37.8), 0, Vector3.ONE * 1.5); ring.rotation_degrees.x = 90
	for x in [-5.6, 5.6]: kit.prop("banner_blue", Vector3(x, 6.4, -37.85), 0, Vector3.ONE * 1.35)
	var b := kit.prop("banner_blue", Vector3(-9.82, 5.0, -31.2), 90, Vector3.ONE * 1.1); b.set_meta("stir", true); _stir.append(b)
	kit.prop("table", Vector3(3.0, 0, -20.6), 12, Vector3.ONE, Vector3(2, .85, .8)); kit.prop("stool", Vector3(2.6, 0, -19.7)); kit.prop("stool", Vector3(3.6, 0, -21.6)); kit.prop("candles", Vector3(3.2, .84, -20.6)); kit.light(Vector3(3.2, 1.4, -20.6), Color(1, .66, .32), 1.2, 5)
	kit.prop("crate", Vector3(8.9, 0, -13.2), 8, Vector3.ONE, Vector3(.8, .8, .8)); kit.prop("crate", Vector3(8.8, 0, -14.2), -14, Vector3.ONE, Vector3(.8, .8, .8)); kit.prop("sacks", Vector3(-8.7, 0, -13.2), 20); kit.prop("rubble", Vector3(-8.6, 0, -37), 0, Vector3.ONE * 1.3); kit.prop("chandelier", Vector3(0, 6.2, -20), 0, Vector3.ONE * 1.5); kit.light(Vector3(0, 5.8, -20), Color(1, .7, .4), 1.6, 12)
	gates["thorns"] = Gate.make(kit.room, "door_leaf", Vector3(0, 0, -38.4), 0, Game.flag("bar"))
	if not Game.flag("bar"):
		var bar := kit.box("wood", Vector3(0, 1.25, -37.86), Vector3(2.9, .18, .14), false)
		var i := _use(Vector3(0, 0, -37.2), "Lift the bar", func() -> void: pass, 2.1); i.used.connect(func() -> void:
			if in_combat(): line.emit("", "Not with them at your back."); i.enabled = true; return
			i.enabled = false; Game.set_flag("bar"); var t := bar.create_tween(); t.tween_property(bar, "position:y", .1, .35).set_ease(Tween.EASE_IN); player.rig.play("OpenGate", 1.4); gates.thorns.set_open(true)); i.once = false
	# storeroom
	kit.begin("store"); kit.floor_rect(10, -30.4, 17, -22.6); kit.wall(Vector2(17.4, -22.2), Vector2(17.4, -30.8), 3.6, [], 1.0); kit.wall(Vector2(10.8, -22.2), Vector2(17.4, -22.2), 3.6, [], 1.0); kit.wall(Vector2(10.8, -30.8), Vector2(17.4, -30.8), 3.6, [], 1.0); kit.box("vault", Vector3(13.8, 3.8, -26.5), Vector3(7.4, .4, 9))
	kit.torch(Vector3(16.85, 1.9, -26.5), -90, true, 2.2); kit.prop("shelf", Vector3(14, 0, -30.2), 0, Vector3.ONE, Vector3(1.8, 2.2, .5)); kit.prop("barrel", Vector3(16.6, 0, -29.8), 0, Vector3.ONE, Vector3(.7, 1, .7)); kit.prop("barrel", Vector3(15.8, 0, -30.2), 40, Vector3.ONE, Vector3(.7, 1, .7)); kit.prop("sacks", Vector3(12.2, 0, -23.1), 180)
	_chest(Vector3(15.6, 0, -23.1), 180, "store_chest", func() -> void: _gold(40); Game.gain_potion("health"); Game.notice.emit("40 gold and a Health Potion", "good"))
	kit.prop("table", Vector3(13, 0, -27), 0, Vector3(.8, 1, 1), Vector3(1.6, .85, .8)); kit.prop("book", Vector3(13, .86, -27), 20)
	_use(Vector3(13, 0, -26.6), "Read the loose page", func() -> void: var pg := Pages.left(1, int(Game.profile.trial.seed) if Game.in_trial() else 0); line.emit(pg[0], pg[1]))
	# hidden cells
	kit.begin("cells"); kit.floor_rect(-17.6, -38, -10.0, -20); kit.wall(Vector2(-18, -19.6), Vector2(-18, -38.4), 7.0, [[12.0, .5, 1.9, "slit", 1.9]], -1.0); kit.wall(Vector2(-18, -19.6), Vector2(-10.8, -19.6), 7.0, [], 1.0); kit.wall(Vector2(-18, -38.4), Vector2(-10.8, -38.4), 7.0, [], 1.0); kit.box("vault", Vector3(-14.4, 7.2, -29), Vector3(8, .4, 19.4))
	for z in [-37.0, -33.8]:
		var bars := kit.prop("cell_bars", Vector3(-15.2, 0, z + .2), 90, Vector3(1.4, 1, 1))
		if z < -35 or Game.flag("tamsin_free") == false:
			var sb := StaticBody3D.new(); sb.collision_layer = 16; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(.12, 2.8, 2.8); cs.shape = bx; cs.position = Vector3(-15.2, 1.4, z + .2); sb.add_child(cs); kit.room.add_child(sb)
			if z > -35: _tam_bars = [bars, cs]
		else: bars.position.z = -31.9
		kit.prop("cot", Vector3(-17.0, 0, z + .3), 90, Vector3(.9, 1, .8)); kit.box("wall", Vector3(-16.5, 1.6, z + 1.8), Vector3(2.6, 3.2, .3))
	if Game.in_trial(): _cell()
	kit.shaft(Vector3(-17.4, 3.6, -31.6), Vector3(-13, 0, -31), Color(.62, .76, 1), 6, 15); kit.torch(Vector3(-11.0, 2.0, -36.4), -90, true, 2.0)
	kit.prop("chain", Vector3(-17.4, 2.6, -29.4)); kit.prop("chain", Vector3(-17.4, 2.4, -28.9)); kit.sign_text("The star will not answer once. It will not answer twice.", Vector3(-13.6, 5.2, -20.03), 180, 34, Color(.62, .68, .80), 520); kit.sign_text("They took the last letter of my name today.", Vector3(-17.56, 1.4, -28.2), 90, 34, Color(.6, .56, .5), 460)
	kit.ramp(-17.4, -15.2, -28.0, 0, -21.6, 3.6); kit.box("wood", Vector3(-14.0, 3.5, -20.9), Vector3(7.2, .2, 1.9)); kit.box("wall", Vector3(-14.9, 1.75, -25.15), Vector3(.5, 3.5, 5.7))
	if not Game.flag("ledger1"):
		var bk := kit.prop("book", Vector3(-13.2, .03, -36.6), 35); _use(Vector3(-13.2, 0, -36.4), "Take the ledger page", func() -> void:
			Game.set_flag("ledger1"); bk.visible = false
			if 1 not in Game.cur().ledger: Game.cur().ledger.append(1)
			Game.discover("ledger1", "First ledger page", 50); Sfx.ui("confirm")
			line.emit("Ledger, first page", "EDRIC HOLLOWAY, tanner. Reached the ring. Titles: Conqueror. Climbed no further. The letters have been scraped until the vellum shows light. A belt tag is pinned beside it: E. H.")).once = true
	if not Game.flag("silver"):
		var sl := kit.prop("seal_moon", Vector3(-12.0, 1.0, -20.4), 180, Vector3.ONE * .8); kit.prop("pedestal", Vector3(-12.0, 3.6, -20.6), 0, Vector3.ONE * .55); sl.position = Vector3(-12, 4.5, -20.6)
		_use(Vector3(-12.0, 3.6, -20.8), "Take the silver seal", func() -> void: Game.set_flag("silver"); sl.visible = false; Sfx.ui("confirm"); line.emit("", "A silver seal, worn smooth on one side. Something ahead is missing it.")).once = true
	# balcony over the hall, reached from the cells
	kit.begin("balcony"); kit.box("wood", Vector3(-9.1, 3.5, -22.2), Vector3(2.4, .2, 6.6)); for z in [-19.2, -25.2]: kit.box("wood", Vector3(-8.05, 1.75, z), Vector3(.24, 3.5, .24)); kit.box("wood", Vector3(-8.05, 4.4, z), Vector3(.12, 1.8, .12), false)
	kit.box("wood", Vector3(-7.98, 4.5, -23.6), Vector3(.1, .12, 3.4), false); kit.col_box(Vector3(-7.98, 4.1, -23.6), Vector3(.1, 1.0, 3.4))
	if not Game.flag("barrels"):
		var grp := Node3D.new(); kit.room.add_child(grp); var sb := StaticBody3D.new(); sb.collision_layer = 16; grp.add_child(sb); var sc := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.0, 2.6, 2.4); sc.shape = bs; sc.position = Vector3(-9.6, 1.3, -34.5); sb.add_child(sc)
		for q in [[0, -.75], [0, 0], [0, .75], [1, -.4], [1, .4]]: grp.add_child(Kit.prop("barrel", Vector3(-9.6, q[0] * 1.0, -34.5 + q[1]), q[1] * 90))
		_use(Vector3(-9.0, 0, -34.5), "Shift the barrels", func() -> void:
			Game.set_flag("barrels"); Sfx.at("hit_blunt", Vector3(-9.6, 1, -34.5)); Sfx.at("creak", Vector3(-9.6, 1, -34.5)); sc.disabled = true; var t := grp.create_tween(); t.tween_property(grp, "position", Vector3(.3, 0, 2.6), 1.1).set_trans(Tween.TRANS_CUBIC)
			Game.feat("cells")
			if Game.discover("f1_cells", "The hidden cells", 25): Game.notice.emit("Secret found: the hidden cells", "gold"); Sfx.ui("title")).once = true
	else: for q in [-.4, .4]: kit.prop("barrel", Vector3(-9.3, 0, -32.0 + q * 2), 0, Vector3.ONE, Vector3(.7, 1, .7))

var _stir: Array = []

## The order never changes. Someone who runs on the right beat walks through every line untouched.
const WALK := {"Easy": ["low", "mid", "high", "low"], "Normal": ["low", "mid", "high", "low", "high"], "Hard": ["low", "high", "mid", "low", "high", "mid"], "Nightmare": ["high", "low", "mid", "high", "low", "high"], "Hell": ["high", "low", "high", "low", "mid", "high", "low"]}
var _lines: Array = []
func _thorns() -> void:
	kit.begin("thorns"); kit.floor_rect(-3, -58, 3, -38); kit.wall(Vector2(-3.4, -38.8), Vector2(-3.4, -57.6), 3.6, [], -1.0); kit.wall(Vector2(3.4, -38.8), Vector2(3.4, -57.6), 3.6, [], 1.0); kit.vault(-3, 3, -58, -38.4, 3.5, 1.6, 4.0, "rib3"); kit.runner(0, -38.4, -58.0, 1.7)
	for z in [-40.4, -48.8, -57.0]: for x in [-2.85, 2.85]: kit.lamp(Vector3(x, 2.45, z), z == -48.8 and x > 0)
	kit.panel(Vector3(-1.9, 1.95, -39.4), 24, "[ The Arrow Walk ]\nBlue: jump.   Red: roll.\nGold: wait.\nThe order never changes.", Vector2(1.75, 1.0))
	var k: Array = WALK[mode]; var per: float = {"Easy": 3.4, "Normal": 3.0, "Hard": 2.7, "Nightmare": 2.4, "Hell": 2.2}[mode]; var wn: float = {"Easy": .95, "Normal": .80, "Hard": .70, "Nightmare": .60, "Hell": .52}[mode]; var gap := 13.2 / (k.size() - 1)
	for i in k.size(): _lines.append(Volley.make(self, kit.room, -42.8 - gap * i, k[i], per, i * gap / 5.0, wn, 1.0 if i % 2 == 0 else -1.0))

func _seals() -> void:
	kit.begin("seals"); kit.floor_rect(-6, -70, 6, -58)
	kit.wall(Vector2(-6.4, -58), Vector2(-6.4, -70.4), 4.4, [[9.8, 1.3, 2.35, "door"]], -1.0); kit.wall(Vector2(6.4, -58), Vector2(6.4, -70.4), 4.4, [[6.2, .5, 1.9, "slit", 1.9]], 1.0)
	kit.wall(Vector2(-6.4, -58), Vector2(6.4, -58), 4.4, [[6.4, 2.6, 2.3, "arch"]], 1.0); kit.wall(Vector2(-6.4, -70.4), Vector2(6.4, -70.4), 4.4, [[6.4, 2.6, 2.3, "arch"]], 1.0); kit.vault(-6, 6, -70, -58, 4.3, 2.2, 4.0, "rib6"); kit.runner(0, -58.0, -64.6, 1.7)
	for z in [-60.6, -65.2]: for x in [-5.85, 5.85]: kit.lamp(Vector3(x, 2.6, z), false)
	kit.shaft(Vector3(5.8, 3.8, -64.2), Vector3(-1, 0, -64.6), Color(.66, .78, 1), 7, 16); kit.torch(Vector3(-2.0, 2.0, -69.85), 0, true, 2.3); kit.torch(Vector3(2.0, 2.0, -69.85), 0, false, 2.3)
	kit.brazier(Vector3(-4.8, 0, -59.6)); kit.prop("candles", Vector3(4.6, 0, -69)); kit.prop("candles", Vector3(-4.8, 0, -68.8), 60)
	kit.sign_text("A silver moon opens the way.\nThe red sun calls the watch.", Vector3(0, 3.55, -69.95), 0, 46, Color(.86, .78, .6), 1100)
	gates["gaunt"] = Gate.make(kit.room, "portcullis", Vector3(0, 0, -70.4), 0, Game.flag("seals"))
	var night: bool = mode in ["Nightmare", "Hell"]
	if night: kit.sign_text("First the star was named. Then the moon was made its keeper. The sun came last, and stayed.", Vector3(-5.95, 2.2, -64), 90, 36, Color(.8, .74, .6), 800)
	var k := 0
	for s in ["sun", "moon", "star"]:
		var p := Vector3(-3.2 + 3.2 * k, 0, -66.2); k += 1
		kit.prop("pedestal", p, 0, Vector3.ONE, Vector3(.8, 1.15, .8)); var sl := kit.prop("seal_" + s, p + Vector3(0, 1.55, 0), 0, Vector3.ONE * 1.15); kit.sign_text(s.to_upper(), p + Vector3(0, .62, .36), 0, 34, Color(.88, .82, .68)); kit.light(p + Vector3(0, 1.7, .9), Color(1, .85, .65), .5, 2.2, false, false)
		_seal_nodes[s] = sl
		if not Game.flag("seals") or s == "star": _seal_uses.append(_use(p + Vector3(0, 0, .8), "Turn the %s" % s, func() -> void: _seal(s, night), 1.7))
	# alcove for the silver seal
	kit.prop("niche", Vector3(-5.95, 0, -67.8), 90, Vector3(1, 1, 1)); _star_room()
	_chest(Vector3(-5.5, 0, -61.8), 90, "seal_chest", func() -> void: _gold(60); var it := Game.gain_item(["ring_keen", "ring_hale", "charm_wit", "charm_swift"][rng.randi() % 4], mini(1, Data.DIFF[mode].rarity)); Game.notice.emit("60 gold and %s" % Game.item_name(it), "gold"), func() -> String: return "" if Game.flag("silver") else "A round hollow in the lid. A seal belongs there.")
var _seal_nodes := {}
var _seal_uses: Array = []

## The star only opens for someone who asks it a third time.
var _star_n := 0
var _star_door: Node3D
func _star_room() -> void:
	var open := Game.flag("star"); kit.floor_rect(-10.4, -69.6, -6.0, -66.0); kit.wall(Vector2(-10.6, -65.8), Vector2(-10.6, -69.8), 3.4, [], -1.0); kit.wall(Vector2(-10.6, -65.8), Vector2(-6.8, -65.8), 3.4, [], 1.0); kit.wall(Vector2(-10.6, -69.8), Vector2(-6.8, -69.8), 3.4, [], 1.0); kit.box("vault", Vector3(-8.6, 3.6, -67.8), Vector3(5, .4, 5))
	kit.shaft(Vector3(-8.8, 3.3, -67.8), Vector3(-8.8, 0, -67.8), Color(.7, .84, 1), 7, 20); kit.light(Vector3(-8.8, 1.9, -67.8), Color(.55, .72, 1), 1.5, 5, false, false); kit.prop("pedestal", Vector3(-9.2, 0, -67.8), 0, Vector3(.8, .7, .8), Vector3(.7, .8, .7)); kit.prop("candles", Vector3(-9.9, 0, -66.6)); kit.prop("candles", Vector3(-9.9, 0, -69.0), 70)
	kit.sign_text("It does not want your name. It wants to be asked.", Vector3(-10.16, 2.3, -67.8), 90, 40, Color(.72, .80, .95), 560)
	for i in 60: var st := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = randf_range(.008, .024); sm.height = sm.radius * 2; sm.radial_segments = 8; sm.rings = 4; st.mesh = sm; st.position = Vector3(randf_range(-10.0, -7.2), randf_range(3.2, 3.38), randf_range(-69.2, -66.4)); st.material_override = Fx.glow(Color(.75, .87, 1), 1.0); kit.room.add_child(st)
	if not open:
		_star_door = Node3D.new(); kit.room.add_child(_star_door); var sb := StaticBody3D.new(); sb.collision_layer = 16; _star_door.add_child(sb); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(.78, 2.4, 1.36); cs.shape = bs; cs.position = Vector3(-6.4, 1.2, -67.8); sb.add_child(cs)
		var m := MeshInstance3D.new(); m.mesh = LevelKit._box_mesh(Vector3(.79, 2.4, 1.36)); m.material_override = Kit.mat("wall"); m.position = Vector3(-6.4, 1.2, -67.8); _star_door.add_child(m)
	if not Game.flag("staff"):
		var sf := kit.prop("w_staff", Vector3(-9.2, 1.62, -67.8)); sf.rotation_degrees.z = 6
		var u := _use(Vector3(-9.0, 0, -67.8), "Take the ashen staff", func() -> void:
			if not Game.in_trial(): return
			Game.set_flag("staff"); sf.visible = false; Game.gain_item("staff", mini(1, Data.DIFF[mode].rarity)); fx(sf.global_position, "frost"); Sfx.ui("title")
			var first := Game.unlock_secret("mage")
			if Game.discover("f1_star", "The star's alcove", 25): Game.notice.emit("Secret found: the star's alcove", "gold")
			line.emit("The star", "There you are. Three askings. The last one who managed that was called a mage, before they took the word off the wall too.")
			if first: Game.notice.emit("New class for New Journey: Mage", "gold")); u.once = true

func _ask_star() -> void:
	if Game.flag("star") or _star_door == null: return
	_star_n += 1
	if _star_n == 2: line.emit("The star", "It turns, and for a moment it seems to turn on its own."); Sfx.ui("ui_click"); return
	if _star_n < 3: return
	Game.set_flag("star"); Game.feat("star"); line.emit("The star", "Something in the west wall lets go."); Sfx.at("gate", Vector3(-6.4, 1, -67.8), 2); fx(_seal_nodes.star.global_position, "frost")
	(_star_door.get_child(0).get_child(0) as CollisionShape3D).set_deferred("disabled", true); var t := _star_door.create_tween(); t.tween_property(_star_door, "position:y", -2.36, 1.8).set_trans(Tween.TRANS_CUBIC)

func _seal(s: String, night: bool) -> void:
	if in_combat(): return
	if Game.flag("seals"):
		if s == "star": var sn: Node3D = _seal_nodes.star; sn.create_tween().tween_property(sn, "rotation:y", sn.rotation.y + PI * 2, .7).set_trans(Tween.TRANS_CUBIC); Sfx.at("click_plate", sn.global_position); _ask_star()
		return
	var n: Node3D = _seal_nodes[s]; var t := n.create_tween(); t.tween_property(n, "rotation:y", n.rotation.y + PI * 2, .7).set_trans(Tween.TRANS_CUBIC); Sfx.at("click_plate", n.global_position)
	if night:
		_seq.append(s); var want := ["star", "moon", "sun"]
		if want[_seq.size() - 1] != s: _seq = []; Sfx.ui("error"); line.emit("", "The stone groans and every seal turns back."); return
		if _seq.size() < 3: Sfx.ui("ui_click"); return
	elif s == "sun":
		if not Game.flag("sun_called"): Game.set_flag("sun_called"); Sfx.ui("error"); line.emit("", "A horn answers the sun."); var e := spawn("weak" if mode == "Easy" else "goblin", Vector3(0, 0, -58.9), PI, "sun"); e.call_deferred("called", player.global_position)
		else: line.emit("", "The sun turns. Nobody is left to answer it.")
		return
	elif s == "star":
		if _star_n == 0: line.emit("The star", "Under the star, in small letters: it only ever watches. Leave it to its watching.")
		Sfx.ui("ui_click"); _ask_star(); return
	Game.set_flag("seals"); Sfx.ui("confirm"); gates.gaunt.set_open(true); _reward(20, 20, "The Three Seals")
	for u in _seal_uses: u.enabled = u.prompt.contains("star") and not Game.flag("star")
	objective.emit("Cross the Gauntlet")

func _gauntlet() -> void:
	kit.begin("gauntlet"); kit.floor_rect(-11, -100, 11, -70); kit.runner(0, -70.8, -77.0, 2.6); kit.runner(0, -94.5, -103.4, 2.6)
	kit.wall(Vector2(-11.4, -70.4), Vector2(-11.4, -100.4), 7.4, [[9, .5, 2.2, "slit", 4.2], [21, .5, 2.2, "slit", 4.2]], -1.0); kit.wall(Vector2(11.4, -70.4), Vector2(11.4, -100.4), 7.4, [[15, .5, 2.2, "slit", 4.2]], 1.0)
	kit.wall(Vector2(-11.4, -70.8), Vector2(11.4, -70.8), 7.4, [[11.4, 2.6, 2.3, "arch"]], 1.0); kit.wall(Vector2(-11.4, -100.4), Vector2(11.4, -100.4), 7.4, [[11.4, 4.4, 3.0, "big"]], 1.0); kit.vault(-11, 11, -100, -70.6, 7.2, 3.4, 5.6, "rib11")
	for q in [[Vector3(-10.98, 2.7, -85.4), 90], [Vector3(-10.98, 2.7, -96.6), 90], [Vector3(10.98, 3.4, -78.0), -90], [Vector3(10.98, 3.4, -93.6), -90], [Vector3(-9.2, 2.7, -99.96), 0], [Vector3(9.2, 2.7, -99.96), 0]]: kit.window(q[0], q[1], 1.9, 3.5)
	# raised firing lane on the east, reached by stairs at both ends
	kit.box("wall", Vector3(8.7, .9, -86), Vector3(4.6, 1.8, 13)); kit.box("stone_world", Vector3(8.7, 1.82, -86), Vector3(4.8, .16, 13.2), false, Vector3.ZERO, .05); kit.col_box(Vector3(8.7, 1.4, -86), Vector3(4.6, .95, 13))
	kit.ramp(6.6, 10.8, -74.8, 0, -79.5, 1.88); kit.ramp(6.6, 10.8, -97.2, 0, -92.5, 1.88)
	for z in [-81.5, -84.5, -87.5, -90.5]: kit.box("stone_world", Vector3(6.55, 2.3, z), Vector3(.45, .85, 1.5), true, Vector3.ZERO, .05)
	# broken cover
	for q in [[-3.4, -79, 2.6, 1.25, 12], [2.2, -83.2, 2.2, 1.1, -20], [-5.4, -87.4, 2.8, 1.35, 6], [.8, -92, 2.4, 1.2, 25]]: kit.box("wall", Vector3(q[0], q[3] / 2, q[1]), Vector3(q[2], q[3], .7), true, Vector3(0, deg_to_rad(q[4]), 0), .05); kit.prop("rubble", Vector3(q[0] + 1.2, 0, q[1] + .5), q[4] * 7, Vector3.ONE * .8)
	for q in [[-7.6, -76], [-7.6, -84], [-7.6, -94], [3.6, -76.2], [3.6, -95.6]]: kit.prop("pillar_tall", Vector3(q[0], 0, q[1]), 0, Vector3(1, 1.08, 1), Vector3(1.25, 8, 1.25))
	kit.shaft(Vector3(-10.6, 6.2, -79.4), Vector3(-2, 0, -82), Color(.6, .74, 1), 12, 15); kit.shaft(Vector3(-10.6, 6.2, -91.4), Vector3(-1, 0, -93), Color(.6, .74, 1), 10, 14); kit.shaft(Vector3(10.6, 6.2, -85.4), Vector3(7, 1.9, -87), Color(.6, .74, 1), 6, 14)
	kit.brazier(Vector3(-9.6, 0, -72.4), true); kit.brazier(Vector3(9.8, 0, -72.6)); kit.brazier(Vector3(-4.4, 0, -98.6), true); kit.brazier(Vector3(4.4, 0, -98.6)); kit.torch(Vector3(10.85, 3.8, -89.5), -90, false, 2.6)
	for x in [-6.6, 6.6]: kit.prop("banner_blue", Vector3(x, 6.6, -99.85), 0, Vector3.ONE * 1.3)
	kit.box("wall", Vector3(-9.2, 1.3, -73.9), Vector3(3.6, 2.6, .6)) # retreat pocket
	_chest(Vector3(9.8, 1.9, -86), -90, "lane_chest", func() -> void: _gold(40); Game.gain_potion("health"); Game.notice.emit("40 gold and a Health Potion", "good"))
	_spring(Vector3(8.6, 0, -98.4))
	gates["ring"] = Gate.make(kit.room, "gate_big", Vector3(0, 0, -100.4), 0, Game.flag("gauntlet"))
	kit.begin("neck"); kit.floor_rect(-3, -103.4, 3, -100); kit.wall(Vector2(-3.4, -100.6), Vector2(-3.4, -103.6), 5.4, [], -1.0, false); kit.wall(Vector2(3.4, -100.6), Vector2(3.4, -103.6), 5.4, [], 1.0, false); kit.box("vault", Vector3(0, 5.6, -102), Vector3(7, .4, 4))

const RC := Vector3(0, 0, -116)
var rc := RC                          ## centre of the boss ring on this floor
var boss_room := 5
func _ring() -> void:
	kit.begin("ring"); kit.floor_rect(-14, -130, 14, -102.6)
	var N := 16; var R := 13.4
	for i in N:
		var a0 := TAU * (i - .5) / N; var a1 := TAU * (i + .5) / N; var p := Vector2(RC.x + sin(a0) * R, RC.z + cos(a0) * R); var q := Vector2(RC.x + sin(a1) * R, RC.z + cos(a1) * R); var L := p.distance_to(q)
		var op := []
		if i == 0 or i == N / 2: op = [[L / 2, 4.4, 3.0, "big"]]
		elif i in [3, 5, 11, 13]: op = [[L / 2, .5, 2.2, "slit", 4.4]]
		kit.wall(p, q, 9.0, op, -1.0)
		if op.is_empty() and i % 2 == 0: var m := Vector2(sin(TAU * i / N), cos(TAU * i / N)) * (R - .42); kit.prop("banner_blue", Vector3(RC.x + m.x, 6.6, RC.z + m.y), rad_to_deg(TAU * i / N) + 180, Vector3.ONE * 1.3)
		var c := Vector2(sin(a0), cos(a0)) * (R - .7); kit.prop("buttress", Vector3(RC.x + c.x, 0, RC.z + c.y), rad_to_deg(a0) + 180, Vector3(1.0, 1.8, 1.0), Vector3(.9, 7, .5))
	for i in [1, 7, 9, 15]: var a: float = TAU * i / N; kit.window(RC + Vector3(sin(a) * (R - .52), 3.4, cos(a) * (R - .52)), rad_to_deg(a) + 180, 1.9, 4.0, 1.3)
	# dome
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32: for j in 8:
		var v := func(ii: int, jj: int) -> Vector3: var a := TAU * ii / 32; var b := PI / 2 * jj / 8; return Vector3(sin(a) * cos(b) * 13.9, 8.9 + sin(b) * 5.5, cos(a) * cos(b) * 13.9)
		var q := [v.call(i, j), v.call(i + 1, j), v.call(i + 1, j + 1), v.call(i, j), v.call(i + 1, j + 1), v.call(i, j + 1)]
		for w in q: st.set_normal(-(w - Vector3(0, 8.9, 0)).normalized()); st.add_vertex(w)
	var dm := MeshInstance3D.new(); dm.mesh = st.commit(); dm.material_override = Kit.variant("vault", "ds", func(m: StandardMaterial3D) -> void: m.cull_mode = BaseMaterial3D.CULL_DISABLED); dm.position = RC; kit.room.add_child(dm); kit.col_box(RC + Vector3(0, 15, 0), Vector3(28, .5, 28))
	for i in 4: var a := PI / 4 + PI / 2 * i; kit.prop("pillar_tall", RC + Vector3(sin(a) * 7.6, 0, cos(a) * 7.6), 45, Vector3(1.1, 1.3, 1.1), Vector3(1.4, 9, 1.4))
	for k in 5: kit.arc_band(RC + Vector3(0, .012, 0), 5.0, 5.22, k * 72.0 + 6, k * 72.0 + 66); kit.arc_band(RC + Vector3(0, .012, 0), 4.5, 4.58, k * 72.0 + 10, k * 72.0 + 62); kit.arc_band(RC + Vector3(0, .012, 0), 10.0, 10.16, k * 72.0 + 40, k * 72.0 + 104)
	kit.shaft(RC + Vector3(0, 13.8, 0), RC, Color(.66, .78, 1), 16, 15)
	for i in 4: var a := PI / 2 * i + PI / 4; kit.brazier(RC + Vector3(sin(a) * 11.2, 0, cos(a) * 11.2), i % 2 == 0, 4.2)
	# raised stands east and west, walkable
	if mode == "Hard":
		for s in [-1.0, 1.0]:
			kit.box("wall", RC + Vector3(s * 10.9, .6, 0), Vector3(2.6, 1.2, 4.4)); var z0 := RC.z + 2.2
			kit.ramp(RC.x + s * 10.9 - 1.3, RC.x + s * 10.9 + 1.3, z0 + 3.0, 0, z0, 1.2); kit.ramp(RC.x + s * 10.9 - 1.3, RC.x + s * 10.9 + 1.3, RC.z - 5.2, 0, RC.z - 2.2, 1.2)
	gates["ring_back"] = Gate.make(kit.room, "gate_big", Vector3(0, 0, RC.z + 13.15), 0, true); gates["ascent"] = Gate.make(kit.room, "gate_big", Vector3(0, 0, RC.z - 13.15), 0, Game.flag("boss"))

func _ascent() -> void:
	kit.begin("ascent"); kit.floor_rect(-5, -140, 5, -129); kit.wall(Vector2(-5.4, -129.2), Vector2(-5.4, -140.4), 5.0, [[6, .5, 2.2, "slit", 2.2]], -1.0); kit.wall(Vector2(5.4, -129.2), Vector2(5.4, -140.4), 5.0, [[6, .5, 2.2, "slit", 2.2]], 1.0); kit.wall(Vector2(-5.4, -140.4), Vector2(5.4, -140.4), 5.0, [], 1.0); kit.box("vault", Vector3(0, 9, -134.6), Vector3(12, .4, 12))
	for s in [Vector2(-5.4, 5.4)]: for z in [-129.2, -140.4]: kit.box("wall", Vector3(0, 7, z), Vector3(11.6, 4.2, .8))
	for x in [-5.4, 5.4]: kit.box("wall", Vector3(x, 7, -134.8), Vector3(.8, 4.2, 11.6))
	kit.prop("lift", Vector3(0, 0, -135), 0, Vector3.ONE * 1.2); kit.shaft(Vector3(0, 8.6, -135), Vector3(0, 0, -135), Color(1, .88, .66), 14, 16); kit.torch(Vector3(-3.4, 2, -139.85), 0); kit.torch(Vector3(3.4, 2, -139.85), 0)
	var rr := kit.prop("ring", Vector3(0, 3.0, -139.9), 0, Vector3.ONE * 1.3); rr.rotation_degrees.x = 90; _last_ring = rr
	var i := _use(Vector3(0, 0, -135), "Ascend", func() -> void: ask.emit("ascend"), 2.4); i.enabled = Game.flag("boss"); _asc = i
var _asc: Interactable

func _outside() -> void:
	kit.begin("outside"); var t := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 5; c.bottom_radius = 7; c.height = 90; c.radial_segments = 24; t.mesh = c; t.position = Vector3(62, 36, -34); t.material_override = Kit.mat("wall"); kit.room.add_child(t)
	for y in [16.0, 30.0, 44.0]: var r := Kit.prop("ring", Vector3(62, y, -34), 0, Vector3.ONE * 7.0); kit.room.add_child(r); var tm := TorusMesh.new(); tm.inner_radius = 6.2; tm.outer_radius = 7.4; var m := MeshInstance3D.new(); m.mesh = tm; m.position = Vector3(62, y - 1, -34); m.material_override = Kit.mat("stone_world"); kit.room.add_child(m)
	for y in [20.0, 26.0, 34.0]: for a in 3: var w := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.5, 1.5, .8); w.mesh = b; w.position = Vector3(62 - 6.0, y + a, -34 + (a - 1) * 3.0); w.material_override = Fx.glow(Color(1, .7, .3), .9); kit.room.add_child(w)
	var g := MeshInstance3D.new(); var gb := BoxMesh.new(); gb.size = Vector3(60, .4, 60); g.mesh = gb; g.position = Vector3(42, -2.4, -20); g.material_override = Kit.mat("floor"); kit.room.add_child(g)
	var l := DirectionalLight3D.new(); l.light_color = Color(.55, .68, 1); l.light_energy = .0; kit.room.add_child(l)
	var om := OmniLight3D.new(); om.position = Vector3(38, 24, -18); om.omni_range = 60; om.light_energy = 5; om.light_color = Color(.5, .64, 1); kit.room.add_child(om)

# ================================================================ helpers
## One full breath before the Warden. Dry for anyone who asked for the worst.
func _spring(p: Vector3) -> void:
	var dry := Game.flag("spring") or mode == "Hell"; kit.prop("pedestal", p, 0, Vector3(1.7, .62, 1.7), Vector3(1.3, .8, 1.3))
	var w := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .52; c.bottom_radius = .52; c.height = .03; c.radial_segments = 24; w.mesh = c; w.position = p + Vector3(0, .74, 0); w.material_override = Fx.glow(Color(.35, .75, .95), .85); w.visible = not dry; kit.room.add_child(w)
	var l := kit.light(p + Vector3(0, 1.3, 0), Color(.40, .78, 1), 0.0 if dry else 1.5, 4.5, false, false)
	if dry: return
	_use(p + Vector3(0, 0, 1.1), "Drink from the spring", func() -> void:
		if in_combat() or not Game.in_trial(): return
		Game.set_flag("spring"); player.hp = player.st.max_hp; player.mp = player.st.max_mp; player.statuses.clear(); player.hp_changed.emit(); fx(p + Vector3(0, .9, 0), "heal"); Sfx.ui("confirm"); w.visible = false; l.visible = false; line.emit("", "Cold, and gone in one mouthful. Every wound closes."), 2.2).once = true

## Your own last fall, still lying where you left it.
func _echo() -> void:
	var q: Dictionary = Game.profile.get("fell", {})
	if q.is_empty() or not Game.in_trial() or int(q.floor) != Game.trial_floor(): return
	for i in 3: await get_tree().physics_frame       # the walkable map answers only after it has synced
	if not is_inside_tree(): return
	var p := Vector3(q.x, q.y, q.z); var near_ := nav_point(p); if near_.distance_to(p) < 3.0: p = near_
	var n := Node3D.new(); n.name = "Echo"; add_child(n); n.position = p
	for i in 3: var c := Kit.prop("candles", Vector3(cos(i * 2.1) * .5, 0, sin(i * 2.1) * .5), i * 70, Vector3.ONE * .7); n.add_child(c)
	var l := OmniLight3D.new(); l.light_color = Color(.62, .72, 1); l.light_energy = 1.3; l.omni_range = 3.4; l.position.y = .9; n.add_child(l)
	var t := Label3D.new(); t.font = preload("res://assets/fonts/display.ttf"); t.text = "%s fell here.\n%s" % [Game.profile.name, q.cause]; t.font_size = 40; t.pixel_size = .0045; t.modulate = Color(.80, .86, 1); t.outline_size = 8; t.outline_modulate = Color(0, 0, 0, .7); t.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; t.position.y = 1.25; n.add_child(t)
	var i := Interactable.new(); i.prompt = "Take back what you dropped"; i.reach = 2.0; n.add_child(i); i.once = true
	i.used.connect(func() -> void:
		var g := int(q.gold); Game.profile.fell = {}; Game.gain_gold(g) if g > 0 else null; fx(p + Vector3(0, .8, 0), "frost"); Sfx.ui("confirm"); l.visible = false; t.visible = false
		line.emit("", ("%d gold, still warm. " % g if g > 0 else "Nothing left but the shape of you. ") + "You know how this one ends now."))

func _chest(p: Vector3, yaw: float, fl: String, reward: Callable, locked := Callable()) -> void:
	kit.prop("chest_base", p, yaw, Vector3.ONE, Vector3(1, .7, .6)); var b := Basis(Vector3.UP, deg_to_rad(yaw)); var piv := Node3D.new(); piv.position = p + b * Vector3(0, .46, -.3); piv.rotation_degrees.y = yaw; kit.room.add_child(piv); piv.add_child(Kit.prop("chest_lid"))
	if Game.flag(fl): piv.rotation_degrees.x = -100; return
	var i := _use(p + b * Vector3(0, 0, .7), "Open the chest", func() -> void: pass, 1.9)
	i.used.connect(func() -> void:
		if not Game.in_trial(): return
		if locked.is_valid() and locked.call() != "": line.emit("", locked.call()); Sfx.ui("error", -8); return
		if Game.flag(fl): return
		Game.set_flag(fl); i.enabled = false; player.rig.play("OpenChest", 1.2); Sfx.at("creak", p); var t := piv.create_tween(); t.tween_property(piv, "rotation_degrees:x", -100.0, .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); fx(p + Vector3(0, .6, 0), "gold"); Sfx.ui("coin"); reward.call())

func _gold(n: int) -> void: Game.gain_gold(n)
func _reward(xp: int, gold: int, label: String) -> void: Game.gain_xp(xp); Game.gain_gold(gold); Game.notice.emit("%s: +%d XP, +%d gold" % [label, xp, gold], "good")

const LINES := [
	"New boots. Good. The old ones were taken off somebody. I keep the book here. Names in, names out. Mostly in.",
	"Everything through that gate used to be a deserter, if you ask the Tower. I stopped asking.",
	"You hear humming in the hall, you leave it be a moment. Then you do what you must.",
	"Heavy arms want both hands and a clear second. Swords forgive you more. Bows forgive nothing.",
]
func _talk() -> void:
	var n: int = Game.profile.clears.size()
	if Game.equipped("main").get("id", "") == "staff" and _talked == 0: line.emit("Mara", "Put that away. No. Leave it out. I have not seen one since they scratched the word off the wall.")
	elif n > 0 and _talked == 0: line.emit("Mara", "You came back down. They do not usually have the choice. Let me look at your name... still all there.")
	elif 1 in Game.profile.ledger and _talked <= 1: line.emit("Mara", "Edric. Yes. He sold me these boots. He was not a deserter, was he? I wrote that he was.")
	else: line.emit("Mara", LINES[_talked % LINES.size()])
	_talked += 1; ask.emit("shop")

func _toggle_spar() -> void:
	if _spar and is_instance_valid(_spar): enemies.erase(_spar); _spar.queue_free(); _spar = null; Game.notice.emit("The frame goes still.", ""); return
	_spar = spawn("weak", Vector3(-1.2, 0, -4.4), 0, "spar"); _spar.immortal = true; _spar.display = "Sparring frame"; _spar.call_deferred("alert", true); Game.notice.emit("The sparring frame wakes. It cannot wound you here.", "")

func _populate(r: int) -> void:
	# encounters already behind the player stay behind the player
	var sd := int(Game.profile.trial.seed) if Game.in_trial() else 0
	if r <= 1 and not Game.flag("hall_done"):
		var w := spawn("weak", Vector3(1.6, 0, -19.2), 2.5, "watch")
		if Watch.LIST[mode].guard == "doze": w.asleep = true
		else: w.patrol = [Vector3(1.6, 0, -18.4), Vector3(-2.6, 0, -18.0)]
		var k := 0
		for q in Watch.hall(mode, sd):
			var e := spawn(q[0], Vector3(q[1], 0, q[2]), PI, "patrol"); e.fire_points = [Vector3(-8.5, 0, -30), Vector3(8.5, 0, -33), Vector3(8, 0, -21), Vector3(0, 0, -36), Vector3(-8.6, 0, -15), Vector3(8.4, 0, -36.4)]
			if k < 2: e.patrol = [Vector3(-3.4 + 6.8 * k, 0, -33.4), Vector3(3.2 - 6.4 * k, 0, -31.6 - k), Vector3(0, 0, -27.5 - 2.5 * k)]; e._pi = k
			k += 1
	_cell_guard()
	if r <= 3 and Watch.event(mode, sd) == "duel" and not Game.flag("duel_done"): _old_blade()
	if r <= 4 and not Game.flag("gauntlet"):
		for q in Watch.gauntlet(mode, sd): var e := spawn(q[0], Vector3(q[1], 1.9 if q[1] >= 8 else 0.0, q[2]), 0, "gauntlet"); e.fire_points = [Vector3(8.6, 1.9, -82), Vector3(8.6, 1.9, -86), Vector3(8.6, 1.9, -90), Vector3(-9.4, 0, -96), Vector3(-9.6, 0, -88)]

func _wave_two() -> void:
	_wave = 1; var add: Array = Watch.LIST[mode].late
	if add.is_empty(): return
	Sfx.ui("bell"); line.emit("", "A bell. More are coming from the far gate."); var k := 0
	for id in add:
		var e := spawn(id, Vector3(-9.4 + k * 2.0, 0, -97.5), 0, "gauntlet"); e.fire_points = [Vector3(8.6, 1.9, -82), Vector3(8.6, 1.9, -90), Vector3(-9.6, 0, -88)]; var tw := e.create_tween(); tw.tween_interval(1.6); tw.tween_callback(func() -> void: e.called(player.global_position)); k += 1

# ================================================================ what is not there every time
var _dusk := 0.0; var _golden: Golden; var _golden_t := 0.0; var _odd := ""; var _odd_up := false
func _oddities(dt: float) -> void:
	if not Game.in_trial() or Game.trial_floor() != 1 or hub_mode: return
	if not _odd_up: _odd_up = true; _odd = Watch.oddity(int(Game.profile.trial.seed)); _set_odd()
	_golden_t -= dt
	if _golden_t <= 0 and not is_instance_valid(_golden) and Golden.here(int(Game.profile.trial.seed)):
		_golden_t = 1.0; var s := Golden.stage_for(room_i, Game.profile.trial.flags); if s >= 0 and not in_combat(): _golden = Golden.make(self, s)
func _into(n: String) -> void: for r in kit.rooms: if String(r.name) == n: kit.room = r
func _set_odd() -> void:
	match _odd:
		"dark": # somebody has let the torches in the hall burn down
			for f in kit.flames: if String(f[0].get_parent().name) in ["hall", "passage"]: f[1] *= .16
			for c in kit.rooms: if String(c.name) == "hall": for p in c.get_children(): if p is CPUParticles3D and p.amount == 16: p.amount = 4; p.scale = Vector3.ONE * .5
			if room_i <= 1: get_tree().create_timer(7.0, false).timeout.connect(_say_dark)
		"cat":
			if Game.flag("cat") or Game.profile.story.get("cat", 0) != 0: return
			var c := MeshInstance3D.new(); c.mesh = Critters._body("cat", 0); c.scale = Vector3.ONE * 1.15; c.position = Vector3(4.7, 0, -67.6); c.rotation.y = -2.2; _into("seals"); kit.room.add_child(c)
			var u := _use(Vector3(4.4, 0, -67.4), "Say hello to the cat", func() -> void: pass, 1.5); u.once = true
			u.used.connect(func() -> void:
				Game.set_flag("cat"); Sfx.ui("confirm"); line.emit("", "It smells your hand for a long time. Then it walks past you, towards the way out, as if you had been the one who was lost."); var t := c.create_tween(); t.tween_interval(.8); t.tween_property(c, "rotation:y", -.25, .4); t.tween_property(c, "position", Vector3(.6, 0, -58.6), 3.4); t.tween_callback(c.hide))
		"spill": # a sack of coppers dropped in a hurry, from the store to the arch
			_into("hall"); var t := TownMesh.new(); for i in 26: var p := Vector3(9.0 - i * .34 + sin(i * 2.4) * .3, .015, -26.5 - sin(i * .5) * 1.1 + cos(i * 3.1) * .3); t.cone(p, .05, .05, .018, Color("c98a4a") if i % 4 else Color("e2bd52"), 7)
			var m := MeshInstance3D.new(); m.mesh = t.done(); kit.room.add_child(m); m.visible = not Game.flag("spill")
			if Game.flag("spill"): return
			_use(Vector3(4.6, 0, -26.8), "Pick up the coins", func() -> void: Game.set_flag("spill"); m.visible = false; Sfx.ui("coin"); Game.gain_gold(18); line.emit("", "Eighteen, and a button. Whoever dropped them was running, and not towards the door."), 2.6).once = true
func _say_dark() -> void: if room_i == 1 and not in_combat(): line.emit("", "Nobody has fed the torches. What daylight there is comes in at the windows.")

## Someone has come through without being touched. The Tower has never said that it was counting.
var _quiet_done := false; var _last_ring: Node3D
func _quiet() -> void:
	Sfx.music("none"); hush(); objective.emit(""); var lit: Array = []
	for r in kit.rooms: if String(r.name) == "ascent": for l in r.get_children(): if l is Light3D: lit.append([l, l.light_energy])
	for f in kit.flames: for q in lit: if q[0] == f[0]: q.append(f)
	var level := func(k: float) -> void:
		for q in lit:
			if q.size() > 2: q[2][1] = float(q[1]) * k
			else: q[0].light_energy = float(q[1]) * k
	for r in kit.rooms: if String(r.name) == "ascent": for m in r.get_children(): if m is MeshInstance3D and m.material_override is ShaderMaterial: create_tween().tween_property(m, "transparency", 1.0, 2.4)
	_into("ascent"); var l3 := kit.sign_text("", Vector3(0, 1.62, -139.72), 0, 120, Color(.20, .11, .04), 2400); l3.shaded = false; var words := "%s.  Not once." % Game.profile.name; var from := _last_ring.basis
	var t := create_tween(); t.tween_method(func(k: float) -> void: level.call(k); _dusk = 1.0 - k, 1.0, .10, 2.6); t.tween_interval(1.0); t.tween_callback(func() -> void: Sfx.at("creak", _last_ring.global_position, -2, .5))
	t.tween_method(func(a: float) -> void: _last_ring.basis = Basis(Vector3.BACK, a) * from, 0.0, PI / 5, 4.6).set_trans(Tween.TRANS_SINE)   # it has never moved before
	t.tween_method(func(n: float) -> void: l3.text = words.substr(0, int(n)), 0.0, float(words.length()), words.length() * .13); t.tween_interval(1.6); t.tween_callback(func() -> void: Sfx.ui("bell_far", -4))
	t.tween_method(func(k: float) -> void: level.call(k); _dusk = clampf(1.0 - k, 0.0, 1.0), .10, 1.2, 3.5); t.tween_callback(func() -> void: line.emit("", "Far above, on a floor nobody has seen, something puts down its pen."); objective.emit("Ascend"))

# ================================================================ people in the way
## Someone is locked in the cells, and something large has the key.
var _tam: Rig
var _tam_t := -1.0
func _cell_guard() -> void:
	if mode != "Easy" and not Game.flag("jailer"):
		var j := spawn("jailer", Vector3(-12.4, 0, -30.4), PI, "cells"); j.asleep = true; j.fire_points = [Vector3(-12, 0, -36)]
		if not Game.flag("cell_key"):
			var u := _use(Vector3(0, 0, 0), "Lift the key from its belt", func() -> void:
				if not Game.in_trial() or not j.asleep: return
				Game.set_flag("cell_key"); Sfx.at("coin", j.mid(), -6); player.event.emit("good", "The cell key"); line.emit("", "It does not wake. The ring is warm."), 1.5, j); u.once = true; j.killed.connect(func(_e: Enemy) -> void: u.enabled = false)
			_key_use = u; _key_who = j
func _cell() -> void:
	if Game.profile.story.get("tamsin", "") == "freed":
		kit.sign_text("T. was here. Not any more.", Vector3(-17.56, 1.7, -33.2), 90, 40, Color(.86, .80, .62), 420); return
	if Game.flag("tamsin_free"): return
	_tam = Outfit.person("folk", 9, true); add_child(_tam); _tam.position = Vector3(-16.4, 0, -33.4); _tam.rotation.y = PI / 2; _tam.posture = "fold"
	if mode == "Easy" and not Game.flag("cell_key"):
		var key := MeshInstance3D.new(); var t := TownMesh.new(); t.box(Vector3.ZERO, Vector3(.04, .24, .02), Color("d9b24a")); t.cone(Vector3(0, .10, 0), .07, .07, .02, Color("d9b24a"), 9); t.box(Vector3(.05, -.09, 0), Vector3(.08, .04, .02), Color("d9b24a")); key.mesh = t.done(); key.position = Vector3(-10.98, 1.55, -30.2); kit.room.add_child(key)
		_use(Vector3(-11.4, 0, -30.2), "Take the key from its hook", func() -> void: Game.set_flag("cell_key"); key.visible = false; Sfx.ui("coin"); player.event.emit("good", "The cell key"), 1.7).once = true
	var talk := _use(Vector3(-14.5, 0, -33.5), "Speak to the prisoner", func() -> void: pass, 1.7)
	talk.used.connect(func() -> void:
		_tam.look_at_ = player.chest()
		if Game.flag("tamsin_free"): return
		if not Game.flag("cell_key"):
			line.emit("Tamsin", ["You are not one of them. Good. I climbed for my brother's name. They took my boots and then they took the stairs.", "The key is on its belt. It sleeps like a dog: badly, and with one ear up." if mode != "Easy" else "The key is on a hook behind you. Yes. That hook. They think it is funny.", "I can wait. I have been practising."][mini(_tam_n, 2)]); _tam_n += 1; return
		_free_her(talk))
	if not Game.flag("tamsin_robbed") and Game.profile.story.get("tamsin", "") != "robbed":
		var pack := kit.prop("sacks", Vector3(-14.7, 0, -31.7), 30, Vector3.ONE * .7)
		_use(Vector3(-14.4, 0, -31.7), "Take her pack", func() -> void:
			if not Game.in_trial(): return
			Game.set_flag("tamsin_robbed"); pack.visible = false; _gold(70); Game.gain_potion("health"); Game.gain_potion("mana"); Game.feat("robbed"); Sfx.ui("coin"); line.emit("Tamsin", "Oh. You are one of those. There is a letter in it. You could at least read me the letter."), 1.3).once = true
var _tam_n := 0
var _tam_bars: Array = []
func _free_her(u: Interactable) -> void:
	Game.set_flag("tamsin_free"); u.enabled = false; Sfx.at("gate", Vector3(-15.2, 1, -33.6), 0); Sfx.at("creak", Vector3(-15.2, 1, -33.6)); _tam_bars[1].set_deferred("disabled", true); (_tam_bars[0] as Node3D).create_tween().tween_property(_tam_bars[0], "position:z", -31.9, .9).set_trans(Tween.TRANS_CUBIC)
	_tam.posture = "wave"; Game.feat("freed"); _reward(40, 0, "The open door")
	line.emit("Tamsin", "You took my pack, and you opened the door. I do not know what to do with that. Neither do you, I think." if Game.flag("tamsin_robbed") else "I had a speech ready for this. Thank you. Go up. When you come back down, find me at the guild, and I will have thought of something better.")
	_tam_t = 0.0
var _key_use: Interactable; var _key_who: Enemy
func _tick_tamsin(dt: float) -> void:
	if is_instance_valid(_key_use) and is_instance_valid(_key_who) and not _key_who.asleep: _key_use.enabled = false
	if _tam_t < 0 or _tam == null or not is_instance_valid(_tam): return
	_tam_t += dt; if _tam_t < 2.6: return
	_tam.posture = ""; var way := [Vector3(-13.8, 0, -33.6), Vector3(-12.0, 0, -34.6), Vector3(-9.0, 0, -34.6), Vector3(-7.6, 0, -36.6)]; var d: Vector3 = way[mini(_tam_i, way.size() - 1)] - _tam.position; d.y = 0
	if d.length() < .25:
		if _tam_i >= way.size() - 1:
			_tam.motion(Vector2.ZERO); _tam.posture = "salute"
			if room_i > 1: _tam.queue_free(); _tam = null
		else: _tam_i += 1
		return
	_tam.position += d.normalized() * 1.9 * dt; _tam.rotation.y = lerp_angle(_tam.rotation.y, atan2(d.x, d.z), .15); _tam.motion(Vector2(0, 1.9))
var _tam_i := 0

## A swordsman who has outlived his orders. He will not start it.
func _old_blade() -> void:
	var e := spawn("duelist", Vector3(4.4, 0, -61.2), -PI / 2, "duel"); e.ai = Enemy.A.SCRIPT
	var u := _use(Vector3(0, 0, 0), "Accept the duel", func() -> void: start_duel(e), 2.2, e); u.once = true; _duel_use = u
var _duel_use: Interactable
var _bowing := false
func start_duel(e: Enemy) -> void:
	if e.dead or e.ai != Enemy.A.SCRIPT or _bowing: return
	_bowing = true
	if _duel_use: _duel_use.enabled = false
	e.rig.posture = "salute"; line.emit("The Old Blade", "It bows. It means it."); Sfx.at("clang", e.mid(), 0, .8); await get_tree().create_timer(1.5, false).timeout
	if not is_instance_valid(e) or e.dead: return
	e.rig.posture = ""; e.ai = Enemy.A.COMBAT; e._cool = .8; e._see = true; e.last_seen = player.global_position; e._seen_t = now; objective.emit("Win the duel")

func boss_look() -> String: return boss_id()
## The Mending Voice, at half health, calls the names it can still remember.
func call_choir(by: Enemy) -> void:
	for x in [-7.5, 7.5]: var e := spawn("weak", nav_point(rc + Vector3(x, 0, -7.0)), 0, "adds"); fx(e.global_position + Vector3(0, .6, 0), "heal"); e.called(player.global_position)

var _boss_t := 0.0; var _boss_hurt := 0.0; var boss_parries := 0
func _boss_deeds() -> void:
	if float(Game.profile.trial.hurt) <= _boss_hurt: Game.feat("ring_clean")
	if now - _boss_t < 45.0: Game.feat("short")

func _on_cleared(enc: String) -> void:
	match enc:
		"patrol":
			Game.set_flag("hall_done"); if spotted == 0: Game.feat("bell_wave")
			objective.emit("Lift the bar on the north door")
		"gauntlet":
			var more: bool = _wave == 0 and mode != "Easy"
			if more: _wave_two()
			if enemies.filter(func(e: Enemy) -> bool: return not e.dead and e.encounter == "gauntlet").is_empty():
				Game.set_flag("gauntlet"); gates.ring.set_open(true); _reward(20, 20, "The Gauntlet"); objective.emit("Enter the Warden's Ring")
		"cells": Game.set_flag("cell_key"); Game.set_flag("jailer"); Game.feat("jailer"); player.event.emit("good", "The cell key")
		"duel":
			Game.set_flag("duel_done"); Game.feat("duel"); _reward(40, 60, "The duel"); objective.emit("Read the inscription, turn the right seal" if not Game.flag("seals") else "Cross the Gauntlet")
			var it := Game.gain_item(Data.CLASSES[Game.cur().cls].weapon, mini(Data.DIFF[mode].rarity + 1, 3)); Game.notice.emit("Its last gift: %s" % Game.item_name(it), "gold")
		"boss":
			_boss_deeds()
			for a in enemies.duplicate(): if not a.dead and a.encounter == "adds": a._die()
			Game.set_flag("boss"); _boss_state = 4; Engine.time_scale = .35; get_tree().create_timer(.5, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
			Sfx.music("explore"); boss_hp.emit(null); Sfx.ui("title"); objective.emit("Ascend")
			for d in _dummies.duplicate(): if d is Totem: d.queue_free(); _dummies.erase(d)
			hush()
			get_tree().create_timer(2.2, false).timeout.connect(func() -> void: gates.ascent.set_open(true); _asc.enabled = true; Sfx.ui("bell_far"); Game.checkpoint(boss_room + 1, player.hp, player.mp))

# ================================================================ flow
static func room_at(p: Vector3) -> int:
	if p.z > -8.4: return 0
	if p.z > -38.4: return 1
	if p.z > -58.0: return 2
	if p.z > -70.6: return 3
	if p.z > -101.0: return 4
	if p.z > -129.2: return 5
	return 6

func start_trial() -> void:
	## Called after the gate panel has been confirmed.
	Game.begin_trial(); hub_mode = false; safe = false; mode = Game.profile.trial.mode

func _physics_process(dt: float) -> void:
	super(dt)
	if player == null or player.dead: return
	_progress(); _nearest(); _oddities(dt); _boss_flow(dt); _tick_tamsin(dt); _music(dt)
	if Game.in_trial() and not hub_mode: _gossip.tick(self, dt)
var _gossip := Gossip.new()

func _progress() -> void:
	var r := room_at(player.global_position)
	if r != room_i:
		var fwd_ := r > room_i; room_i = r; player._fresh_room = true; _visibility(); room_entered.emit(r)
		if Game.in_trial() and fwd_ and r > Game.profile.trial.room:
			if r == 2: Game.note_hurt("walk")
			Game.checkpoint(r, player.hp, player.mp)
			if r == 2: objective.emit("Cross the Arrow Walk")
			if r == 3 and Game.unhurt_since("walk"): Game.feat("walk")
			if r == 3: _reward(20, 20, "The Arrow Walk"); objective.emit("Read the inscription, turn the right seal")
			if r == 4: objective.emit("Cross the Gauntlet")
	if room_i == 6 and not _quiet_done and Game.in_trial() and Game.flag("boss") and Game.trial_floor() == 1:
		_quiet_done = true; if Game.profile.trial.flawless: _quiet()
	if Game.in_trial() and room_i == 1 and gates.trial.open and player.global_position.z < -12.6: gates.trial.set_open(false); Sfx.ui("bell"); objective.emit("Find a way through the north door")

## Where the next step lies, for the small mark on screen. Null while there is nothing to walk to.
func goal() -> Variant:
	if not Game.in_trial() or in_combat(): return null
	match room_i:
		0: return Vector3(0, 1.7, -8.4)
		1: return Vector3(0, 1.8, -38.2)
		2: return Vector3(0, 1.8, -57.6)
		3: return Vector3(0, 1.8, -70.4) if Game.flag("seals") else Vector3(0, 3.2, -69.6)
		4: return Vector3(0, 2.0, -100.4) if Game.flag("gauntlet") else null
		5: return Vector3(0, 2.0, -129.2) if Game.flag("boss") else null
	return Vector3(0, 1.5, -135)
func tense() -> bool: return in_combat() or room_i == 2 or _boss_state in [2, 3]

func _nearest() -> void:
	var best: Interactable = null; var bs := 9e9
	for n in get_tree().get_nodes_in_group("interact"):
		var i := n as Interactable
		if not i.enabled or not i.is_inside_tree(): continue
		var d := i.global_position - player.global_position
		if absf(d.y) > 1.3: continue
		d.y = 0; var L := d.length()
		if L > i.reach: continue
		var s := L + (20.0 if i.get_parent() is Person or i.get_parent() is Villager else 0.0) - (.5 if d.normalized().dot(player.fwd()) > .3 else 0.0)
		if s < bs: bs = s; best = i
	inter = best
	if inter and not player.frozen and player.state == Player.S.FREE and player._press("interact"):
		var d := inter.global_position - player.global_position
		if d.length() > .3: player.facing = atan2(d.x, d.z)
		inter.use()

const ENTER_ANY := {"eye": [Vector3(2.6, 1.5, 1.6), Vector3(-.5, 0, -.5)], "beats": [[1.0, "boss_roar", 3.0, 1.0, "", ""]]}
## How each one makes itself known. eye: where the look at it starts and how it drifts, from the middle of the ring; the boss stands at (0, 0, -5.5). beats: when, sound, volume, pitch, move, effect.
const ENTER := {
	"warden_easy": {"eye": [Vector3(1.7, 1.3, -2.0), Vector3(-.35, 0, -.12)], "beats": [[.35, "cloth", 2.0, .8, "", ""], [1.0, "boss_roar", 2.0, 1.22, "Heavy1", ""]]},
	"warden_iron": {"eye": [Vector3(-2.2, .7, -1.2), Vector3(.35, .12, 0)], "beats": [[.5, "clang", 2.0, .7, "ShieldBash", "spark"], [1.05, "clang", 3.0, .62, "ShieldBash", "spark"], [1.6, "clang", 4.0, .55, "ShieldBash", "spark"], [2.1, "boss_roar", 2.0, .92, "", ""]]},
	"warden_ash": {"eye": [Vector3(2.5, 1.9, -3.4), Vector3(-1.1, -.12, .22)], "beats": [[.5, "bow_draw", 4.0, .8, "BowAiming", ""], [1.7, "bow_shoot", 3.0, .9, "BowShoot", ""], [1.95, "arrow_stone", 5.0, 1.0, "", ""], [2.5, "boss_roar", -5.0, 1.45, "", ""]]},
	"warden_keys": {"eye": [Vector3(1.5, 1.0, -2.6), Vector3(-.2, .1, -.1)], "beats": [[.3, "coin", 3.0, .7, "", ""], [.7, "coin", 3.0, .62, "", ""], [1.1, "coin", 4.0, .55, "", ""], [1.6, "click_plate", 4.0, .6, "ShieldBash", "spark"], [2.2, "boss_roar", 1.0, .84, "", ""]]},
	"warden_shaman": {"eye": [Vector3(-.5, 2.4, -.2), Vector3(.12, -.35, -.75)], "beats": [[.3, "bell_far", 0.0, .8, "", ""], [1.2, "cast", 3.0, .6, "HeavyRelease", "ember"], [2.2, "boss_roar", -4.0, .72, "", ""]]}}
func _boss_flow(dt: float) -> void:
	match _boss_state:
		0:
			if Game.in_trial() and room_i == boss_room and not Game.flag("boss") and player.global_position.z < rc.z + 10.4:
				_boss_state = 1; _reveal = 0; gates.ring_back.set_open(false); Sfx.music("none")
				boss = spawn(boss_id(), rc + Vector3(0, 0, -5.5), 0, "boss"); boss.ai = Enemy.A.SCRIPT; boss.fire_points = [rc + Vector3(-10.9, 1.2, 0), rc + Vector3(10.9, 1.2, 0), rc + Vector3(0, 0, -10.5), rc + Vector3(9, 0, 6), rc + Vector3(-9, 0, 6)]
				if boss_id() == "warden_shaman": for x in [-5.0, 5.0]: Totem.make(self, rc + Vector3(x, 0, -3))
				player.frozen = true; player.lock_target = null; boss_started.emit(boss); boss.facing = PI * .8; Sfx.ui("boss_sting")
		1:
			_reveal += dt; boss.facing = lerp_angle(boss.facing, 0.0, 1.0 - exp(-3.0 * dt)); boss.rotation.y = boss.facing
			var en: Dictionary = ENTER.get(boss_id(), ENTER_ANY); var from: Vector3 = en.eye[0]; var drift: Vector3 = en.eye[1]; var e := rc + from + drift * _reveal; cam.override_xf = Transform3D(Basis(), e).looking_at(boss.global_position + Vector3(0, boss.height * .62, 0), Vector3.UP)
			for b: Array in en.beats:
				if _reveal > b[0] and _reveal - dt <= b[0]:
					Sfx.at(b[1], boss.eye(), b[2], b[3], .02)
					if b[4] != "": boss.rig.play(b[4], 1.2 if b[4] == "BowAiming" else .7)
					if b[5] != "": fx(boss.mid(), b[5])
			if _reveal > 3.4 or (_reveal > .4 and (_any_skip())): _begin_boss()
		2:
			_reveal += dt
			if _reveal > .9: _boss_state = 3; boss.ai = Enemy.A.COMBAT; boss._cool = 1.2; boss._see = true; boss.last_seen = player.global_position; boss._seen_t = now

func _any_skip() -> bool: return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("light") or player.brain != null

func _begin_boss() -> void:
	_boss_state = 2; _boss_t = now; _boss_hurt = float(Game.profile.trial.get("hurt", 0.0)); boss_parries = 0; _reveal = 0; cam.override_xf = null; player.frozen = false; cam.yaw = 0; cam.pitch = -.12; Sfx.music("boss"); boss_hp.emit(boss); objective.emit("Defeat %s" % boss.display)

func _music(dt: float) -> void:
	if _boss_state in [1, 2, 3]: return
	if hub_mode or room_i == 0: Sfx.music("hub"); return
	_fight_mus = 3.0 if in_combat() else maxf(0, _fight_mus - dt)
	Sfx.music("combat" if _fight_mus > 0 else "explore")

func _visibility(_all := false) -> void:
	var near: Array = {0: ["armory", "passage", "hall"], 1: ["passage", "hall", "store", "cells", "balcony", "thorns", "outside", "armory"], 2: ["hall", "thorns", "seals", "balcony"], 3: ["thorns", "seals", "gauntlet"], 4: ["seals", "gauntlet", "neck", "ring"], 5: ["gauntlet", "neck", "ring", "ascent"], 6: ["ring", "ascent"]}[room_i]
	for r in kit.rooms: r.visible = String(r.name) in near

func _process(dt: float) -> void:
	_breathe(dt)
	var t := Time.get_ticks_msec() / 1000.0
	for b in _stir: b.rotation.x = sin(t * 1.3) * .05 + sin(t * 2.7) * .03
	if _mara and hub_mode and player: 
		var d := player.global_position - _mara.global_position
		if d.length() < 5: _mara.rotation.y = lerp_angle(_mara.rotation.y, clampf(atan2(d.x, d.z), -PI, -.3), .05)
