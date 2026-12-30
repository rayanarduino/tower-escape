class_name Hours
extends Node3D
## The hour and the weather over Aldermere. Midday under a clear sky is the city as it always was; everything else is measured from there.
## The hour lives in the save (story.hour, story.day). Weather is worked out from the day, so it is the same however often the city is loaded.
const PER_HOUR := 90.0                 ## seconds of play to one hour of the city
const PARTS := ["night", "dawn", "day", "evening"]
## hour: [light colour, light strength, shade colour, shade strength, sky top, sky middle, sky rim, haze, cloud below, cloud above]
const SKY := [
	[0.0, Color(.55, .68, 1.0), .34, Color(.34, .44, .78), .34, Color(.012, .026, .085), Color(.035, .065, .17), Color(.09, .14, .27), Color(.09, .14, .27), Color(.05, .07, .14), Color(.16, .20, .32)],
	[4.8, Color(.55, .68, 1.0), .34, Color(.34, .44, .78), .34, Color(.012, .026, .085), Color(.035, .065, .17), Color(.09, .14, .27), Color(.09, .14, .27), Color(.05, .07, .14), Color(.16, .20, .32)],
	[5.6, Color(1, .62, .42), .02, Color(.44, .50, .80), .36, Color(.05, .11, .30), Color(.24, .32, .56), Color(.78, .56, .52), Color(.52, .46, .56), Color(.24, .24, .38), Color(.62, .48, .54)],
	[6.6, Color(1, .70, .46), .95, Color(.62, .66, .92), .44, Color(.14, .34, .72), Color(.52, .64, .88), Color(1, .80, .64), Color(.92, .80, .74), Color(.62, .58, .72), Color(1, .86, .74)],
	[8.5, Color(1, .95, .84), 1.35, Color(.66, .78, 1.0), .52, Color(.16, .46, .90), Color(.45, .74, .99), Color(.86, .95, 1.0), Color(.66, .82, 1.0), Color(.72, .82, .96), Color(1, 1, 1)],
	[16.4, Color(1, .95, .84), 1.35, Color(.66, .78, 1.0), .52, Color(.16, .46, .90), Color(.45, .74, .99), Color(.86, .95, 1.0), Color(.66, .82, 1.0), Color(.72, .82, .96), Color(1, 1, 1)],
	[18.2, Color(1, .66, .36), 1.10, Color(.64, .62, .88), .44, Color(.13, .27, .62), Color(.60, .56, .70), Color(1, .70, .44), Color(.94, .72, .58), Color(.58, .46, .60), Color(1, .74, .52)],
	[19.2, Color(1, .48, .28), .02, Color(.48, .50, .80), .38, Color(.05, .10, .30), Color(.26, .26, .50), Color(.86, .48, .38), Color(.56, .42, .50), Color(.22, .20, .34), Color(.70, .42, .42)],
	[20.4, Color(.55, .68, 1.0), .34, Color(.34, .44, .78), .34, Color(.012, .026, .085), Color(.035, .065, .17), Color(.09, .14, .27), Color(.09, .14, .27), Color(.05, .07, .14), Color(.16, .20, .32)],
	[24.0, Color(.55, .68, 1.0), .34, Color(.34, .44, .78), .34, Color(.012, .026, .085), Color(.035, .065, .17), Color(.09, .14, .27), Color(.09, .14, .27), Color(.05, .07, .14), Color(.16, .20, .32)]]
## What each kind of weather does: cloud cover, how much direct light is left, haze multiplier, falling, wet ground, lying snow.
const AIR := {
	"clear": {"cover": 0.0, "sun": 1.0, "haze": 1.0, "fall": 0.0, "wet": 0.0, "snow": 0.0},
	"mist": {"cover": .55, "sun": .55, "haze": 26.0, "fall": 0.0, "wet": .25, "snow": 0.0},
	"rain": {"cover": 1.0, "sun": .30, "haze": 9.0, "fall": 1.0, "wet": 1.0, "snow": 0.0},
	"snow": {"cover": .92, "sun": .48, "haze": 12.0, "fall": 1.0, "wet": 0.0, "snow": 1.0}}
const LAMPS := 6

var town: CityParts
var h := 10.0
var day := 0
var weather := "clear"
var indoors := false                   ## you are in your own room, under a roof the rain does not know about
var dim := 1.0                         ## how much of the sky's light reaches where you stand: less, deep underground
var hold := false                      ## time stands still: pictures, tests
var air := {}                          ## the weather as it is this moment, on its way to what `weather` asks for
var _t := 0.0; var _lamp_t := 0.0; var _bell := -1; var _fall: MultiMeshInstance3D; var _fm: ShaderMaterial; var _sky: ShaderMaterial; var _lights: Array[OmniLight3D] = []; var _posts: PackedVector3Array = []; var _cob: Array = []; var _snd: AudioStreamPlayer; var _night_snd: AudioStreamPlayer; var _dry := {}

static func fresh(story: Dictionary) -> void:
	if not story.has("hour"): story["hour"] = 10.0
	if not story.has("day"): story["day"] = 0
## Four kinds of day in every sixteen may bring snow. The first day is always clear, and so is most of any week.
static func forecast(d: int, hour: float) -> String:
	if d <= 0: return "clear"
	var r := posmod(hash("%d/%d" % [d, int(hour / 6.0)]), 100); var cold := posmod(d, 16) >= 12
	if r < 58: return "clear"
	if r < 72: return "mist"
	return "snow" if cold else "rain"
static func part_of(hour: float) -> String: return "night" if hour < 5.2 or hour >= 20.6 else ("dawn" if hour < 8.0 else ("day" if hour < 17.6 else "evening"))
func part() -> String: return part_of(h)
## 0 in daylight, 1 at night: what lamps, windows and people go by.
static func dark_at(hour: float) -> float: return clampf(maxf(smoothstep(17.9, 20.2, hour), 1.0 - smoothstep(5.0, 7.0, hour)), 0.0, 1.0)
func dark() -> float: return maxf(dark_at(h), .34 * float(air.cover) if weather in ["rain", "snow"] else 0.0)
static func words(hour: float) -> String:
	var q := int(hour * 2.0); return "%d:%s" % [(q / 2 + 11) % 12 + 1, "30" if q % 2 else "00"] + (" in the morning" if hour < 12 else (" in the afternoon" if hour < 17 else (" in the evening" if hour < 21 else " at night")))

func setup(t: CityParts) -> void:
	town = t; var s: Dictionary = Game.profile.get("story", {}) if Game.has_profile() else {}; fresh(s); h = fposmod(float(s.hour), 24.0); day = int(s.day); weather = town.climate(day, h); air = AIR[weather].duplicate(); _bell = int(h)
	_sky = t.env.environment.sky.sky_material; t.env.environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	for l in LAMPS: var o := OmniLight3D.new(); o.light_color = Color(1, .74, .42); o.omni_range = 11.0; o.omni_attenuation = 1.2; o.light_energy = 0; o.visible = false; o.light_specular = 0; add_child(o); _lights.append(o)
	for n in ["plaza", "street", "court"]: var m := Kit.variant("floor", n, func(_m: StandardMaterial3D) -> void: pass); _cob.append([m, m.albedo_color])
	var q := QuadMesh.new(); q.size = Vector2(2, 2); _fm = ShaderMaterial.new(); _fm.shader = preload("res://assets/fall.gdshader"); q.material = _fm; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = [900, 1600, 2600][int(Settings.v.quality)]; var r := RandomNumberGenerator.new(); r.seed = 3
	for i in mm.instance_count: mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	_fall = MultiMeshInstance3D.new(); _fall.multimesh = mm; _fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _fall.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800)); add_child(_fall); _fall.visible = false
	_rooms(); _snd = _noise(false); _night_snd = _noise(true); show_now()
## Where the roofs are, for rain and snow to respect.
func _rooms() -> void:
	var a: Array = []; var b: Array = []
	for id in town.doors: var d: Dictionary = town.doors[id]; a.append(Vector4(d.c.x, d.c.z, d.w / 2 - .1, d.d / 2 - .1)); b.append(Vector4(sin(d.yaw), cos(d.yaw), d.c.y + 3.9, 0))
	for q in town.more_roofs(): a.append(q[0]); b.append(q[1])
	var n := mini(a.size(), 12)
	while a.size() < 12: a.append(Vector4.ZERO); b.append(Vector4(0, 1, 0, 0))
	for m: ShaderMaterial in [_fm, TownMesh.mat()]: m.set_shader_parameter("room", PackedVector4Array(a.slice(0, 12))); m.set_shader_parameter("turn", PackedVector4Array(b.slice(0, 12))); m.set_shader_parameter("rooms", n)
func posts(ps: Array) -> void: for p: Vector3 in ps: _posts.append(p + Vector3(0, 3.3, 0))

## Jump to an hour: sleeping, coming back from the Tower, pictures.
func pass_time(hours: float) -> void: h += hours; _roll(); weather = town.climate(day, h); air = AIR[weather].duplicate(); _bell = int(h); keep(); show_now()
func set_to(hour: float, w := "") -> void: h = hour; weather = w if w != "" else weather; air = AIR[weather].duplicate(); _bell = int(h); show_now()
func _roll() -> void:
	while h >= 24.0: h -= 24.0; day += 1
func keep() -> void: if Game.has_profile(): Game.profile.story["hour"] = h; Game.profile.story["day"] = day
func _exit_tree() -> void:
	keep(); var m := TownMesh.mat(); for k in ["dark", "late", "wet", "snow"]: m.set_shader_parameter(k, 0.0)
	m.set_shader_parameter("under", -1000.0)
	for c in _cob: c[0].albedo_color = c[1]
func _process(dt: float) -> void:
	if town == null: return
	if not hold: h += dt / PER_HOUR; _roll()
	_t -= dt; _lamp_t -= dt
	if _lamp_t <= 0: _lamp_t = .4; _near_lamps()
	for i in LAMPS: var l := _lights[i]; var want: float = 1.9 * smoothstep(.25, .6, dark()) if l.get_meta("on", false) else 0.0; l.light_energy = move_toward(l.light_energy, want, dt * 2.5); l.visible = l.light_energy > .01
	if _t > 0: return
	_t = .2; if not hold: weather = town.climate(day, h)
	var to: Dictionary = AIR[weather]; for k in air: air[k] = move_toward(air[k], to[k], absf(to[k] - air[k]) * .02 + .0015 * maxf(1.0, to[k]))
	if int(h) != _bell: _bell = int(h); keep(); if _bell in [6, 12, 18, 21]: Sfx.ui("bell_far", -10)
	show_now()

func _at(hour: float) -> Array:
	var i := 0
	while i < SKY.size() - 2 and hour >= SKY[i + 1][0]: i += 1
	var a: Array = SKY[i]; var b: Array = SKY[i + 1]; var k := smoothstep(0.0, 1.0, clampf((hour - a[0]) / (b[0] - a[0]), 0.0, 1.0)); var o := []
	for j in range(1, a.size()): o.append(lerp(a[j], b[j], k))
	return o
## Up in the east, over the south, down in the west; the moon takes the same road at night.
func _angle(hour: float) -> Vector2:
	var up := hour >= 5.6 and hour < 19.2; var f := (hour - 5.6) / 13.6 if up else fposmod(hour - 19.2, 24.0) / 10.4
	var top := -54.0 if up else -50.0; return Vector2(-maxf(sin(PI * f) * -top, 7.0), lerpf(104.0, -52.0, f) if up else lerpf(80.0, -40.0, f))
func show_now() -> void:
	var s := _at(h); var e: Environment = town.env.environment; var gm := float(Settings.v.gamma); var cover: float = air.cover; var d := dark(); var up: bool = h >= 5.6 and h < 19.2
	var grey: Color = Color(.62, .67, .74).lerp(Color(.05, .065, .11), dark_at(h)); var k := cover * .82
	var sun := town._sun; var g := _angle(h); sun.rotation_degrees = Vector3(g.x, g.y, 0); sun.light_color = (s[0] as Color).lerp(Color(.86, .90, 1.0), cover * .6); sun.light_energy = float(s[1]) * float(air.sun); sun.shadow_enabled = sun.light_energy > .05
	e.ambient_light_color = (s[2] as Color).lerp(Color(.74, .80, .92) if up else (s[2] as Color), k); e.ambient_light_energy = float(s[3]) * gm * (1.0 + cover * (.42 if up else .05)) * dim
	e.fog_light_color = (s[7] as Color).lerp(grey, k); e.fog_density = .00042 * float(air.haze); e.fog_sky_affect = clampf((float(air.haze) - 1.0) / 26.0, 0.0, .85)
	for q in [["top", s[4], .92], ["mid", s[5], .96], ["rim", s[6], 1.0]]: _sky.set_shader_parameter(q[0], (q[1] as Color).lerp(grey * float(q[2]), k))
	_sky.set_shader_parameter("cloud_lo", (s[8] as Color).lerp(grey * .86, k)); _sky.set_shader_parameter("cloud_hi", (s[9] as Color).lerp(grey * 1.12, k)); _sky.set_shader_parameter("cover", cover); _sky.set_shader_parameter("stars", smoothstep(.72, 1.0, dark_at(h)) * (1.0 - cover))
	_sky.set_shader_parameter("glare", Vector3(1, .93, .75) if up else Vector3.ZERO); _sky.set_shader_parameter("moon", sun.global_basis.z if sun.is_inside_tree() else Vector3.UP)
	var m := TownMesh.mat(); m.set_shader_parameter("dark", d); m.set_shader_parameter("late", smoothstep(21.5, 24.0, h) if h > 12 else 1.0 - smoothstep(4.6, 6.0, h)); m.set_shader_parameter("wet", air.wet); m.set_shader_parameter("snow", smoothstep(.1, 1.0, air.snow))
	for c in _cob: var col: Color = c[1]; col = col * lerpf(1.0, .62, air.wet); col = col.lerp(Color(1.75, 1.86, 2.05), smoothstep(.15, 1.0, air.snow) * .92); col.a = 1; c[0].albedo_color = col
	_fall.visible = float(air.fall) > .02 and not indoors; _fm.set_shader_parameter("amount", air.fall); _fm.set_shader_parameter("is_snow", 1.0 if weather == "snow" or air.snow > .3 else 0.0); _fm.set_shader_parameter("bright", lerpf(1.0, .42, dark_at(h)))
	_loud(_snd, float(air.fall) if weather == "rain" else 0.0, -15.0); _loud(_night_snd, smoothstep(.8, 1.0, dark_at(h)) * (1.0 - cover), -30.0)
func _loud(p: AudioStreamPlayer, k: float, vol: float) -> void:
	if p == null: return
	if k < .02:
		if p.playing: p.stop()
		return
	p.volume_db = vol + linear_to_db(k); if not p.playing and p.is_inside_tree(): p.play()

## A handful of real lights, handed to whichever lamps are closest. The rest only glow.
func _near_lamps() -> void:
	if town.player == null or _posts.is_empty() or dark() < .2: return
	var p := town.player.global_position; var o: Array = []; for q in _posts: var d := q.distance_squared_to(p); if d < 2500.0: o.append([d, q])
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var want: Array = o.slice(0, LAMPS).map(func(a: Array) -> Vector3: return a[1]); var idle: Array = []
	for l in _lights:
		if l.get_meta("on", false) and want.has(l.position): want.erase(l.position)
		else: l.set_meta("on", false); idle.append(l)
	for l: OmniLight3D in idle:
		if want.is_empty(): break
		if l.light_energy < .02: l.position = want.pop_front(); l.set_meta("on", true)

## Rain on stone, or a summer night in the grass, made here rather than recorded: eight seconds that meet their own beginning.
static var _wav := {}
func _noise(crickets: bool) -> AudioStreamPlayer:
	if DisplayServer.get_name() == "headless": return null
	if not _wav.has(crickets):
		const R := 16000; var n := R * 8; var fade := R; var b := PackedFloat32Array(); b.resize(n + fade); var r := RandomNumberGenerator.new(); r.seed = 11; var lo := 0.0; var lo2 := 0.0
		if crickets:
			for v in 5:
				var f := r.randf_range(3300, 4600); var every := int(R * r.randf_range(.55, 1.3)); var at := r.randi() % every; var amp := r.randf_range(.08, .22)
				while at < n:
					for c in 3: for i in 520: var j := at + c * 760 + i; if j < n + fade: b[j] += sin(TAU * f * i / R) * sin(PI * i / 520.0) * amp
					at += every
		else:
			for i in n + fade: var w := r.randf_range(-1, 1); lo += (w - lo) * .42; lo2 += (lo - lo2) * .06; b[i] = (lo - lo2) * .30 + lo2 * .55
			for k in 900: var at := r.randi() % n; var a := r.randf_range(.05, .3); var f := r.randf_range(900, 3200); for i in 90: b[at + i] += sin(TAU * f * i / R) * exp(-i * .06) * a
		for i in fade: var k := float(i) / fade; b[i] = b[i] * sqrt(k) + b[n + i] * sqrt(1.0 - k)
		var d := PackedByteArray(); d.resize(n * 2); for i in n: d.encode_s16(i * 2, int(clampf(b[i], -1, 1) * 30000))
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = R; s.data = d; s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = n; _wav[crickets] = s
	var p := AudioStreamPlayer.new(); p.stream = _wav[crickets]; p.bus = "Ambience"; add_child(p); return p
