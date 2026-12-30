class_name Villager
extends AnimatableBody3D
## Somebody who lives in one of the cities outside. Simpler than a citizen of Aldermere: they stand at their work, or stroll along the city's own paths and stop now and then.
var city: FarCity; var rig: Rig; var who := ""; var role := "folk"; var idx := 0; var child := false
var post := {}                        ## {at, yaw, pose}: they belong here
var node := -1; var from := -1        ## or they walk from place to place
var greet: Array = []                 ## what a passer-by says when you stop them
var goal := Vector3.ZERO; var off := Vector3.ZERO; var speed := 1.3
var _v := 0.0; var _yaw := 0.0; var _wait := 0.0; var _anim := 0.0; var _bark: Label3D; var _bark_t := 0.0; var _use: Interactable; var _said := 0; var _hi := 0.0; var gem: MeshInstance3D; var _home := false

func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; rig.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; sync_to_physics = false; collision_layer = 4; collision_mask = 0; add_child(rig)
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .26; s.height = 1.1 if child else 1.7; c.shape = s; c.position.y = s.height / 2; add_child(c)
	_bark = Label3D.new(); _bark.font = preload("res://assets/fonts/ui_bold.ttf"); _bark.font_size = 40; _bark.pixel_size = .0042; _bark.outline_size = 12; _bark.modulate = Color(1, .97, .88); _bark.outline_modulate = Color(.05, .045, .04, .9); _bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _bark.width = 620; _bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _bark.position.y = 1.55 if child else 2.1; _bark.visible = false; add_child(_bark)
	_use = Interactable.new(); _use.prompt = "Talk to %s" % (who.get_slice(",", 0) if who != "" else {"guard": "the watchman", "child": "the child", "elder": "the old one"}.get(role, "them")); _use.reach = 1.9; add_child(_use); _use.used.connect(_talked)
	if not post.is_empty(): position = post.at; _yaw = post.yaw; rig.posture = post.get("pose", "")
	rig.rotation.y = _yaw; reset_physics_interpolation()
func say(s: String) -> void: _bark.text = s; _bark_t = 2.2 + s.length() * .05
func _talked() -> void:
	if who != "" and not FarFolk.lines(who).is_empty(): city.met(who); city.ask.emit("talk_" + who); return
	if greet.is_empty(): return
	say(greet[_said % greet.size()]); _said += 1; _wait = maxf(_wait, 3.0)
func step(dt: float) -> void:
	var pp := city.player.global_position; var to_p := pp - global_position; var pd := to_p.length(); _bark_t = maxf(0.0, _bark_t - dt); _bark.visible = _bark_t > 0 and pd < 14.0 and visible; _hi -= dt
	if pd < 2.6 and absf(to_p.y) < 2.0: rig.look_at_ = pp + Vector3(0, 1.5, 0)
	elif rig.look_at_ != null: rig.look_at_ = null
	if not post.is_empty():
		var want: float = atan2(to_p.x, to_p.z) if pd < 2.4 and _bark_t > 0 else float(post.yaw); _yaw = lerp_angle(_yaw, want, 1.0 - exp(-4.0 * dt)); rig.rotation.y = _yaw; rig.motion(Vector2.ZERO)
		if pd < 4.0 and _hi <= 0 and who != "": _hi = 40.0; if city.calls.has(who): say(city.calls[who][randi() % city.calls[who].size()])
		return
	_wait -= dt; var to := goal - global_position; to.y = 0; var L := to.length(); var want_v := 0.0
	if _wait <= 0:
		if rig.posture != "" and rig.posture != "carry": rig.posture = ""
		if L < .5: _next()
		else:
			want_v = speed
			if pd < 1.1 and to.normalized().dot(to_p.normalized()) > .3: want_v = 0.0; if _hi <= 0 and not greet.is_empty(): _hi = 25.0; say(greet[randi() % greet.size()])
	_v = lerpf(_v, want_v, 1.0 - exp(-7.0 * dt))
	if L > .05 and want_v > 0: _yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-6.0 * dt))
	var d := Vector3(sin(_yaw), 0, cos(_yaw)) * _v * dt; global_position += d
	if L > .2: global_position.y = lerpf(global_position.y, city.height_at(global_position, goal.y), 1.0 - exp(-12.0 * dt))
	rig.rotation.y = _yaw; rig.motion(Vector2(0, _v / rig.scale.y))
func _next() -> void:
	var on: Array = city.links[node].filter(func(n: int) -> bool: return n != from); if on.is_empty(): on = city.links[node]
	from = node; node = on[randi() % on.size()]; goal = city.nodes[node] + off
	if randf() < .28: _wait = randf_range(3.0, 9.0); rig.posture = ["", "fold", "hips", "gaze", "talk"][randi() % 5] if not rig.load_ else "carry"
