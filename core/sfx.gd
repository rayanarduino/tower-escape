extends Node
## Autoload. Pooled 3D and UI sounds, captions, and music that follows the state of play.

signal caption(text: String)

const SETS := {"step": 4, "swing": 6, "hit_wet": 6, "hit_metal": 4, "hit_blunt": 6, "cloth": 9, "clang": 4, "creak": 6, "slosh": 5, "voice_hurt": 5, "gob_attack": 3, "gob_hurt": 2}
const CAPTIONS := {"warn": "[A broken note: this cannot be parried]", "parry": "[Steel rings: parried]", "bell": "[A great bell tolls]", "bell_far": "[A bell answers, far above]", "gob_alert": "[A goblin barks an alarm]", "spikes": "[Spikes snap up]", "click_plate": "[A plate clicks]", "boss_roar": "[The Warden roars]", "gate": "[Iron grinds on stone]", "error": "[The stone groans: wrong]"}
const MUSIC := {"hub": "mus_hub", "explore": "mus_explore", "combat": "mus_combat", "boss": "mus_boss"}

var _cache := {}
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _i3 := 0
var _i2 := 0
var _mus := {}
var _state := ""
var _cap_t := {}
var duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 24:
		var p := AudioStreamPlayer3D.new(); p.bus = "SFX"; p.unit_size = 5.0; p.max_distance = 45; p.attenuation_filter_cutoff_hz = 9000; add_child(p); _p3.append(p)
	for i in 8:
		var q := AudioStreamPlayer.new(); q.bus = "UI"; add_child(q); _p2.append(q)
	for k in MUSIC:
		var m := AudioStreamPlayer.new(); m.bus = "Music"; var s := _stream(MUSIC[k]); if s is AudioStreamOggVorbis: s.loop = true
		m.stream = s; m.volume_db = -60; add_child(m); _mus[k] = m

## Decode every sound before play begins, so the first clash never waits on the disk.
func preload_all() -> void:
	for n in SETS: for i in SETS[n]: _stream("%s_%d" % [n, i + 1])
	for f in ResourceLoader.list_directory("res://assets/audio"):
		if f.ends_with(".ogg"): _stream(f.trim_suffix(".ogg"))

func _stream(n: String) -> AudioStream:
	if not _cache.has(n): _cache[n] = load("res://assets/audio/%s.ogg" % n)
	return _cache[n]

func _pick(n: String) -> AudioStream: return _stream("%s_%d" % [n, randi() % SETS[n] + 1] if SETS.has(n) else n)

func at(n: String, pos: Vector3, vol := 0.0, pitch := 1.0, vary := .06) -> void:
	var p := _p3[_i3]; _i3 = (_i3 + 1) % _p3.size()
	if not p.is_inside_tree(): return
	p.stream = _pick(n); p.global_position = pos; p.volume_db = vol; p.pitch_scale = maxf(.1, pitch + randf_range(-vary, vary)); p.play()
	var c := get_viewport().get_camera_3d()
	if c and c.global_position.distance_to(pos) < 18.0: _say(n)

func ui(n: String, vol := 0.0, pitch := 1.0) -> void:
	var p := _p2[_i2]; _i2 = (_i2 + 1) % _p2.size()
	p.stream = _pick(n); p.volume_db = vol; p.pitch_scale = pitch; p.play()
	_say(n)

func _say(n: String) -> void:
	if CAPTIONS.has(n) and Settings.v.captions and Time.get_ticks_msec() - _cap_t.get(n, -9999) > 2500:
		_cap_t[n] = Time.get_ticks_msec(); caption.emit(CAPTIONS[n])

func music(state: String) -> void:
	if state == _state: return
	_state = state
	if _mus.has(state) and not _mus[state].playing: _mus[state].play()

func _process(dt: float) -> void:
	duck = move_toward(duck, 0, dt * 6.0)
	for k in _mus:
		var m: AudioStreamPlayer = _mus[k]
		var tgt := 0.0 if k == _state else -60.0
		var rate := 45.0 if k == _state else (26.0 if _state in ["combat", "boss"] else 14.0)
		m.volume_db = move_toward(m.volume_db, tgt, dt * rate)
		if k != _state and m.volume_db <= -59 and m.playing: m.stop()

func loop3d(n: String, parent: Node3D, vol := -8.0, dist := 12.0, bus := "Ambience") -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); var s := _stream(n)
	if s is AudioStreamOggVorbis: s.loop = true
	p.stream = s; p.volume_db = vol; p.max_distance = dist; p.unit_size = 2.5; p.bus = bus; p.autoplay = true; parent.add_child(p)
	return p
