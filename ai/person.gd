class_name Person
extends AnimatableBody3D
## Somebody who lives in Aldermere. Picks errands that suit them, walks there by the streets, does the thing, and notices the world on the way.
enum M {WALK, DO, CHAT, ALARM, INSIDE}
var crowd: Crowd; var rig: Rig; var role := "folk"; var who := "Someone"; var idx := 0; var female := false; var child := false
var mode: int = M.DO; var speed := 1.35; var path: Array = []; var pi := 0; var act := {}; var t := 0.0; var home := Vector3.ZERO; var home_yaw := 0.0
var post: Variant = null              ## where a guard or keeper belongs
var beat: Array = []                  ## a guard's round
var partner: Person; var friend: Person
var named := {}                       ## somebody from ai/folk.gd
var purposes := {}                    ## what this person has done so far, for the crowd test
var stuck := 0; var _best := 1e9; var _best_t := 0.0; var _side := 0.0; var _v := 0.0; var _anim := 0.0; var _cool := 0.0; var _greet := 0.0; var _bark: Label3D; var _bark_t := 0.0; var _yaw := 0.0; var _step := 0.0; var _beat_i := 0; var _shy := 0.0; var _line := 0; var _nb := Vector3.ZERO; var _slow := 1.0; var _use: Interactable; var _tool_t := 0.0
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; rig.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; sync_to_physics = false; collision_layer = 4; collision_mask = 0; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .27; s.height = 1.2 if child else 1.7; c.shape = s; c.position.y = s.height / 2; add_child(c); add_child(rig); rig.set_process(false); _yaw = rotation.y; rotation.y = 0; rig.rotation.y = _yaw; _cool = randf_range(4, 14)
	_bark = Label3D.new(); _bark.font = preload("res://assets/fonts/ui_bold.ttf"); _bark.font_size = 40; _bark.pixel_size = .0042; _bark.outline_size = 12; _bark.modulate = Color(1, .97, .88); _bark.outline_modulate = Color(.05, .045, .04, .9); _bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _bark.width = 560; _bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _bark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; _bark.position.y = 1.55 if child else 2.05; _bark.visible = false; add_child(_bark)
	if role != "keeper": _use = Interactable.new(); _use.prompt = "Talk to %s" % who.get_slice(",", 0); _use.reach = 1.9; add_child(_use); _use.used.connect(_talked)
func face_to(p: Vector3, dt: float, k := 6.0) -> void: var d := p - global_position; if Vector2(d.x, d.z).length() > .05: _yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-k * dt))
func say(s: String, secs := 0.0) -> void:
	_bark.text = s; _bark_t = secs if secs > 0 else 2.2 + s.length() * .045
func busy() -> bool: return mode in [M.CHAT, M.ALARM]

# ---------------------------------------------------------------- errands
func choose() -> void:
	act = crowd.errand(self); purposes[act.kind] = int(purposes.get(act.kind, 0)) + 1; path = crowd.route(self, act); pi = 0; _best = 1e9; _best_t = 0; mode = M.WALK; rig.posture = "carry" if rig.load_ and rig.load_.visible else ""
	if path.is_empty(): _arrive()
func _arrive() -> void:
	mode = M.DO; t = act.get("time", 6.0); _v = 0; _tool_t = 0
	if act.has("face"): _best_t = 0
	match act.kind:
		"sit": global_position = act.at; rig.posture = "sit"
		"home": mode = M.INSIDE; visible = false; collision_layer = 0; if _use: _use.enabled = false
		"drop": if rig.load_: rig.load_.visible = false
		"pick": if rig.load_: rig.load_.visible = true
		_: rig.posture = act.get("pose", "")
func _leave() -> void:
	crowd.free_spot(act); rig.posture = ""
	if act.kind == "sit": global_position = act.get("rise", global_position)
	if mode == M.INSIDE: visible = true; collision_layer = 4; if _use: _use.enabled = true
	choose()

func step(dt: float, near: bool) -> void:
	var p := crowd.town.player; var pl := p.global_position - global_position; var pd := pl.length(); _bark_t = maxf(0, _bark_t - dt); _bark.visible = _bark_t > 0 and pd < 13.0 and visible; _cool -= dt; _greet -= dt; _shy -= dt
	if near: _notice(p, pl, pd, dt)
	match mode:
		M.WALK: _walk(dt, p, pl, pd)
		M.DO, M.INSIDE:
			t -= dt; _v = 0
			if act.has("face") and mode == M.DO: _yaw = lerp_angle(_yaw, act.face, 1.0 - exp(-6.0 * dt))
			_work(dt, pd)
			if t <= 0 and not act.get("forever", false): _leave()
		M.CHAT:
			_v = 0; t -= dt
			if partner == null or not is_instance_valid(partner) or t <= 0: _end_chat()
			elif partner != self: face_to(partner.global_position, dt); rig.look_at_ = partner.global_position + Vector3(0, 1.6, 0)
		M.ALARM:
			t -= dt; face_to(p.global_position, dt, 9.0); rig.look_at_ = p.chest(); _v = -.9 if role != "guard" and pd < 3.0 and t > 1.0 and crowd.map.clear(global_position, global_position - pl.normalized() * .8, .3) else 0.0
			if _v < 0: global_position -= Vector3(pl.x, 0, pl.z).normalized() * .9 * dt
			if t <= 0: rig.posture = act.get("pose", "") if path.is_empty() or pi >= path.size() else ""; mode = M.WALK if pi < path.size() else M.DO; rig.combat = false; t = maxf(2.0, act.get("time", 5.0) * .5)
	rig.rotation.y = _yaw; rig.motion(Vector2(0, _v / rig.scale.y))

func _walk(dt: float, p: Player, pl: Vector3, pd: float) -> void:
	if pi >= path.size(): _arrive(); return
	var to: Vector3 = path[pi] - global_position; to.y = 0; var L := to.length()
	if L < (.35 if pi == path.size() - 1 else .75): pi += 1; _best = 1e9; _best_t = 0; return
	if L < _best - .12: _best = L; _best_t = 0
	else: _best_t += dt
	global_position.y = move_toward(global_position.y, path[pi].y, dt * 2.0)
	var dir := to / L; var want: float = speed * act.get("pace", 1.0); var right := Vector3(-dir.z, 0, dir.x)
	# give way: neighbours were looked at a moment ago, the player is looked at now
	var push := _nb; _slow = move_toward(_slow, 1.0, dt * 2.0)
	if pd < 2.4 and dir.dot(pl.normalized()) > .25:
		var s := signf(right.dot(pl)); if absf(right.dot(pl)) < .12: s = -1.0 if _side == 0 else _side
		_side = s; push -= right * s * (2.4 - pd) * 1.1; if pd < .85: _slow = .15
	elif pd < 1.1: push -= pl.normalized() * (1.1 - pd) * 1.2
	else: _side = 0
	var v := (dir + push).limit_length(1.0) * want * _slow; global_position += v * dt; _v = lerpf(_v, v.length(), 1.0 - exp(-8.0 * dt)); if v.length() > .12: _yaw = lerp_angle(_yaw, atan2(v.x, v.z), 1.0 - exp(-7.0 * dt))
	_step += v.length() * dt; if _step > .72 and pd < 11: _step = 0; Sfx.at("step", global_position, -17, 1.1)
	if _best_t > 4.0: # something is in the way that was not there before
		_best_t = 0; stuck += 1
		if pi < path.size() - 1: pi += 1
		else: _arrive()

# ---------------------------------------------------------------- noticing
var _ghost := false; var _lean := 0.0; var _from := Vector3.INF
func _notice(p: Player, pl: Vector3, pd: float, dt: float) -> void:
	if mode == M.INSIDE: return
	var swing: bool = p.state == Player.S.ATTACK or p.state == Player.S.DRAW
	if swing and pd < 4.6 and mode != M.ALARM and crowd.yard_far(p.global_position) and act.get("kind", "") != "sit":
		if mode == M.CHAT: _end_chat()
		mode = M.ALARM; t = randf_range(2.4, 3.6); _v = 0; crowd.town.fuss()
		if role in ["guard", "royal"]:
			rig.posture = ""; rig.combat = true; if crowd.warn(): Game.tally("warned")
			if crowd.shout(): say(["Put that away, climber. Not in the streets.", "Blades down. The Tower is that way.", "Swing at the straw men, not the citizens."][randi() % 3])
		else:
			rig.posture = "cower"
			if crowd.shout(): say(["Careful with that!", "Mind where you swing!", "Oh! Please, not here.", "Guards!"][randi() % 4])
		return
	# leaned on for a moment, anyone on their feet shuffles aside, and goes back when there is room.
	# In a doorway there is no aside, so after a breath they let you squeeze past.
	var sat: bool = mode == M.DO and act.get("kind", "") == "sit"
	if role != "keeper" and role != "lady":
		if pd < .86 and p._move_in().length() > .3 and Vector2(p.velocity.x, p.velocity.z).length() < 3.0: _lean += dt
		elif pd > 1.3: _lean = 0.0
		if sat: pass
		elif _lean > .20 and pd < 1.1:
			if _from == Vector3.INF and mode != M.WALK: _from = global_position
			var out := -pl; out.y = 0; var f := p.fwd(); var sd := Vector3(-f.z, 0, f.x); if sd.dot(out) < 0: sd = -sd
			if not crowd.map.clear(global_position, global_position + sd * .8, .25): sd = -sd
			if crowd.map.clear(global_position, global_position + sd * .5, .2): global_position += sd * 1.7 * dt
		elif _from != Vector3.INF and mode != M.WALK and pd > 2.2: global_position = global_position.move_toward(_from, dt * 1.1); if global_position.distance_to(_from) < .05: _from = Vector3.INF
		if _lean > .8 and collision_layer != 0: collision_layer = 0; _ghost = true
	if _ghost and pd > .95 and mode != M.INSIDE: collision_layer = 4; _ghost = false; _lean = 0
	if mode == M.WALK: _from = Vector3.INF
	if mode in [M.CHAT, M.ALARM]: return
	var see := pd < 5.5 and (mode == M.DO or Vector3(sin(_yaw), 0, cos(_yaw)).dot(pl.normalized()) > -.1); rig.look_at_ = p.chest() + Vector3(0, .35, 0) if see and act.get("kind", "") not in ["pray"] else null
	if see and _greet <= 0 and pd < 4.2 and crowd.may_greet():
		_greet = randf_range(35, 70); say(crowd.greeting(self))
		if role == "guard" and mode == M.DO: rig.posture = "salute"; get_tree().create_timer(1.6, false).timeout.connect(func() -> void: if is_instance_valid(self) and mode == M.DO: rig.posture = act.get("pose", ""))
		elif mode == M.DO and act.get("pose", "") == "" and randf() < .5: rig.posture = "wave"; get_tree().create_timer(1.8, false).timeout.connect(func() -> void: if is_instance_valid(self) and mode == M.DO and rig.posture == "wave": rig.posture = act.get("pose", ""))
	# running people through is rude, and gets said
	if pd < .75 and Vector2(p.velocity.x, p.velocity.z).length() > 3.5 and _shy <= 0: _shy = 8.0; say(["Oof! Eyes forward.", "Steady on!", "In a hurry to die, are we?"][randi() % 3])
## Two people who like each other stop when they meet.
func try_chat(o: Person) -> void:
	if mode != M.WALK or o.mode != M.WALK or _cool > 0 or o._cool > 0 or child or o.child or role in ["guard", "royal"] or o.role in ["guard", "royal"] or (rig.load_ and rig.load_.visible) or (o.rig.load_ and o.rig.load_.visible): return
	var d := randf_range(9, 17); for q in [[self, o], [o, self]]: var a: Person = q[0]; a.partner = q[1]; a.mode = M.CHAT; a.t = d; a._cool = d + randf_range(45, 90); a.rig.posture = "talk" if a == self else ["fold", "hips", ""][randi() % 3]; a.purposes["chat"] = int(a.purposes.get("chat", 0)) + 1
	crowd.converse(self, o)
func _end_chat() -> void:
	partner = null; rig.posture = "carry" if rig.load_ and rig.load_.visible else ""; rig.look_at_ = null; mode = M.WALK; _best = 1e9; _best_t = 0
func _talked() -> void:
	var met: Dictionary = Game.profile.story.get_or_add("met", {}); met[who] = 1; if met.size() >= 20: Game.feat("talk")
	if Jobs.with(who) != "":
		if mode == M.WALK: mode = M.CHAT; partner = null; t = 5.0; _wait()
		crowd.town.ask.emit("talk_" + who); return
	var p := crowd.town.player; if mode == M.CHAT: _end_chat()
	if mode == M.WALK: mode = M.CHAT; partner = null; t = 5.0; _wait()
	rig.look_at_ = p.chest() + Vector3(0, .35, 0); _greet = 60; crowd.town.line.emit(who, crowd.reply(self, _line)); _line += 1; if act.get("kind", "") not in ["sit"]: rig.posture = "talk" if rig.posture in ["", "wave"] else rig.posture
func _wait() -> void:
	var until := 4.5
	while until > 0 and is_inside_tree():
		await get_tree().process_frame; var dt := get_process_delta_time(); until -= dt; face_to(crowd.town.player.global_position, dt); mode = M.CHAT; partner = self; t = 1.0; if global_position.distance_to(crowd.town.player.global_position) > 4.5: break
	if is_inside_tree(): _end_chat()

# ---------------------------------------------------------------- trades
func _work(dt: float, pd: float) -> void:
	_tool_t -= dt
	match act.get("kind", ""):
		"forge":
			rig.posture = "hammer"; var q := fmod(rig._pt, 1.3) / 1.3
			if q < .70: _side = 0.0
			elif _side == 0.0 and q > .72: _side = 1.0; if pd < 26: Sfx.at("hit_metal", act.spark, -7 if pd < 12 else -13, 1.25); if pd < 12: Fx.burst(crowd.town, act.spark, "spark")
		"counter", "stall", "serve": if _tool_t <= 0: _tool_t = randf_range(3, 6); rig.posture = ["talk", act.get("pose", "serve"), act.get("pose", "serve")][randi() % 3]
		"read", "watch": pass
