class_name GoldenGoblin
extends Enemy
## The one the whole Tower would like to catch. It turns up on some climbs once a hall is quiet, shows you its sack, and runs.
## It never fights. Every blow that lands shakes gold loose, whatever the weapon, so catching it is a matter of timing: it sprints, tires, gets its breath and sprints again.
## When its time is up it makes for its way out, and can still be cut off there.
signal over(caught: bool)

const BLOWS := 5                     ## how many it takes
const SPRINT_T := 5.5                ## seconds it can keep running
const REST_T := 1.5                  ## seconds it then needs
const CHASE_T := 32.0                ## when it has had enough and heads for the way out
const NEAR := 7.0                    ## how close you may come before it bolts

var points: Array = []               ## where it may run to
var exit := Vector3.ZERO             ## and where it leaves
var running := false
var tired := false
var _clock := 0.0
var _wind := SPRINT_T
var _to := Vector3.INF
var _hurt_t := -9.0
var _jingle := 0.0

func _ready() -> void:
	super(); ai = A.SCRIPT; hp = BLOWS; max_hp = BLOWS; _bar.visible = false
	var l := OmniLight3D.new(); l.light_color = Color(1, .80, .35); l.light_energy = 1.1; l.omni_range = 4.5; l.shadow_enabled = false; l.position.y = 1.2; add_child(l)

# It minds its own business: no senses, no alarms, no courage from a horn.
func _perceive(_dt: float) -> void: _see = _flat(world.player.global_position) < 14.0
func hear(_pos: Vector3, _kind: String) -> void: pass
func alert(_silent := false) -> void: bolt()
func called(_pos: Vector3) -> void: pass
func stun(_t2: float) -> void: _tire()
func _give_up() -> bool: return false

func bolt() -> void:
	if running or dead: return
	running = true; _clock = 0; _wind = SPRINT_T; _path_t = 0; ai = A.FLEE; Sfx.at("gob_alert", eye(), 0, 1.5); world.fx(mid(), "gold"); Game.set_flag("golden_seen")

func _physics_process(dt: float) -> void:
	if not dead and not running and world and world.player:
		var d := world.player.global_position - global_position; d.y = 0; _turn(atan2(d.x, d.z), 6.0 * dt); _jingle -= dt
		if _jingle <= 0 and d.length() < 22.0: _jingle = randf_range(1.6, 2.6); Sfx.at("coin", mid(), -8, randf_range(1.1, 1.35)); rig.play("ThrowR", 1.1, false); world.fx(global_position + Vector3(0, height, 0), "gold")
		if d.length() < NEAR and absf(world.player.global_position.y - global_position.y) < 1.5: bolt()
	super(dt)

## Called by the body every tick while it runs.
func _tick_flee(dt: float) -> Vector3:
	_clock += dt; _wind -= dt; var p := world.player.global_position
	if tired:
		if _wind <= -REST_T: tired = false; _wind = SPRINT_T; rig.posture = ""; _path_t = 0; _to = Vector3.INF
		else: _speed = 0.0; return Vector3.ZERO
	elif _wind <= 0 and now_since(_hurt_t) > 1.0: _tire(); return Vector3.ZERO
	_speed = def.run * (1.12 if now_since(_hurt_t) < 1.2 else 1.0)      # a blow puts the wind up it
	var leaving := _clock > CHASE_T
	if leaving:
		if _flat(exit) < .9: _slip_away(); return Vector3.ZERO
		_to = exit
	elif _to == Vector3.INF or _flat(_to) < 1.0 or _stuck > .5: _stuck = 0; _to = _away(p); _path_t = 0
	if _clock > CHASE_T + 14.0: _slip_away(); return Vector3.ZERO      # never a chase without an end
	_jingle -= dt
	if _jingle <= 0: _jingle = .34; Sfx.at("coin", mid(), -13, randf_range(1.2, 1.6))
	return _nav(_to, dt)
func now_since(t: float) -> float: return world.now - t

func _tire() -> void:
	if dead or tired: return
	if not running: bolt()
	tired = true; _wind = 0.0; rig.posture = "beg"; Sfx.at("gob_hurt", eye(), -4, 1.5)

## Far from you, not the way it came, and never past you to get there.
func _away(p: Vector3) -> Vector3:
	var best := home; var top := -1e9; var me := global_position; var dp := p - me; dp.y = 0
	for q: Vector3 in points:
		var d := q - me; d.y = 0
		if d.length() < 2.0: continue
		var s := q.distance_to(p) - d.length() * .25 - maxf(0.0, d.normalized().dot(dp.normalized())) * 9.0 + randf() * 3.0
		if s > top: top = s; best = q
	return best

## One blow is one blow, from a dagger or a hammer. A burn or a second hit in the same instant is not another.
func take(dmg: float, a: Dictionary, loc: float, pt: Vector3) -> bool:
	if dead or a.get("status", false) or now_since(_hurt_t) < .35: return false
	_hurt_t = world.now; bolt(); hp -= 1; _refresh_bar(); rig.flash(.9); world.fx(pt, "gold"); world.number(pt, dmg, loc); Sfx.at("coin", mid(), 2, 1.0); Sfx.at("gob_hurt", eye(), 0, 1.45)
	var g := purse(); Game.gain_gold(g); world.player.event.emit("good", "+%d gold" % g)
	if hp <= 0: _die(); return true
	if tired: tired = false; _wind = SPRINT_T * .7; rig.posture = ""
	_to = Vector3.INF; return false
## What one blow shakes loose.
func purse() -> int: return int(12 * {"Easy": 1.0, "Normal": 1.3, "Hard": 1.7}.get(world.mode, 2.2))

func _die() -> void:
	if dead: return
	super(); for i in 6: get_tree().create_timer(.12 * i, false).timeout.connect(Sfx.at.bind("coin", global_position, 0, 1.0 + i * .08))
	world.fx(mid(), "gold"); over.emit(true)
func _slip_away() -> void:
	if dead: return
	Sfx.at("gob_alert", eye(), 0, 1.7); super(); over.emit(false)
