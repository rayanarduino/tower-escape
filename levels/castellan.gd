class_name CastellansHall
extends HighFloor
## Floor 10. He judges what you did on the way up, and each of his rooms asks again something an earlier floor asked.
const TALK := [["State your name.", "You know my name.", "State it anyway."], ["Is he in a good mood?", "He has never been in one.", "Has he tried?"], ["What did they do?", "They came up.", "All the way up?"], ["Stand up straight.", "I am.", "Straighter than that."], ["Guilty.", "Of what?", "It does not say."], ["Who is ahead of us?", "Somebody with a goose.", "Then we wait for the goose."], ["Are we near the front?", "The front has a red rope.", "Then hold the rope."], ["May I go home?", "The queue goes home first.", "Then I will walk behind it."]]
const MUTTER := ["You will wipe your feet.", "In this hall, we announce ourselves.", "I was called something. It was a good name.", "State your business."]
## Every Warden who could be let off, and what is said of it here.
const WITNESS := {"sitter": "The Sitter says that somebody held it for him.", "carver": "The Carver says that it is nine o'clock.", "ringer": "The Ringer says nothing. He says it kindly.", "marksman": "The Marksman says that it was warm.", "eater": "The Candle Eater says thank you.", "captain": "The Captain has stopped. He says that you may tell anyone.", "nurse": "The Quiet One was not heard to complain."}
var _ticket := 0; var _call := 0; var _call_t := 0.0; var _queue := true; var _speak: Interactable
func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER; _toll_every = 0.0
static func let_off() -> int: return WITNESS.keys().filter(func(k: String) -> bool: return String(Game.cur().story.get(k, "")) == "relieved").size()
static func has_names() -> bool: return range(3, 10).all(func(f: int) -> bool: return f in Game.cur().ledger)
func _dress(i: int, q: Dictionary, L: float) -> void:
	match i:
		0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ The Castellan ]\nTake a number.\nHave your reasons ready.\nHe has all of yours.", Vector2(2.2, 1.15))
		1:
			var p := at(q, 3.4, 3.4); var t := TownMesh.new(); t.cone(Vector3.ZERO, .3, .24, 1.0, WOOD, 8); t.ball(Vector3(0, 1.16, 0), Vector3(.26, .22, .26), RED, 10, 6); t.box(Vector3(0, 1.12, .25), Vector3(.12, .02, .16), LINEN); shape(t, p); soft_box(kit.room, p + Vector3(0, .6, 0), Vector3(.5, 1.2, .5)); kit.sign_text("TAKE A NUMBER", Vector3(q.ox, 4.6, q.z1 + .06), 0, 60, Color(.92, .84, .66), 700)
			if Game.flag("r1"): return
			var u := _use(p, "Take a number", func() -> void: pass, 1.9)
			u.used.connect(func() -> void:
				if not _queue: line.emit("", "The queue has broken down."); return
				u.enabled = false; _ticket = 44; _call = 41; _call_t = 4.0; Sfx.ui("ui_click"); line.emit("", "Forty-four. They are on forty-one."))
		2: if not Game.flag("r2"): standard_at(at(q, -3.6, 25.6), i)
		4: for s in SPOT3.dais: candle_at(at(q, s[0], s[1]), i, .9)
		5: ovens(q)
func _fill(i: int) -> void:
	super(i); if i != 1 or not _queue: return
	var k := 0; var q: Dictionary = plan[1]
	for e: Enemy in of("r1"): e.calm = true; e.ai = Enemy.A.SCRIPT; e.patrol = []; e.position = at(q, -.6 + .5 * sin(k), 13.0 + 1.5 * k); e.facing = PI; e.rotation.y = PI; e.rig.posture = ["fold", "hips", "read", "fold"][k % 4]; k += 1
func make_noise(pos: Vector3, r: float, kind: String) -> void:
	if _queue and room_i == 1 and kind != "step" and _alive("r1") and not Game.flag("r1"): _riot()
	super(pos, r, kind)
func _riot() -> void: _queue = false; line.emit("", "\"There is a QUEUE,\" says somebody, and draws a sword."); for e: Enemy in of("r1"): e.calm = false; e.rig.posture = ""; e.ai = Enemy.A.IDLE; e.alert()
func _tick_own(dt: float) -> void:
	if _ticket == 0 or not _queue or Game.flag("r1") or room_i != 1: return
	_call_t -= dt; if _call_t > 0: return
	_call += 1; _call_t = 4.0; Sfx.ui("bell_far", 0, 1.5)
	if _call < _ticket: line.emit("", ["", "Forty-two. Nobody is forty-two. Everybody looks at everybody.", "Forty-three. Forty-three has been dead for some time, and gives up its place."][_call - 41])
	else: pass_by(1, "\"Forty-four.\" The gate goes up. Somebody behind you mutters.", "next")

# ---------------------------------------------------------------- the judgement
func _call_adds(t: String) -> void: if let_off() < 3: super(t)
func _begin_boss() -> void: super(); if not boss_phase.is_connected(_judge): boss_phase.connect(_judge)
var _judged := false
func _judge(_t: String) -> void:
	if _judged or not fighting_warden(): return
	_judged = true; var n := let_off(); boss.stun(2.6); for m: Dictionary in boss.def.moves.values(): m.dmg = roundf(m.dmg * (1.0 - .04 * n))
	var say: Array = []; for k in WITNESS: if told(k) == "relieved": say.append(WITNESS[k])
	if say.is_empty(): line.emit("The Castellan", "I have seven names here. All of them came to you, and none of them came back."); return
	line.emit("The Castellan", say[randi() % say.size()] + (" That is one." if n == 1 else " That makes %d." % n))
	if n < 4 and not has_names(): return
	_speak = _use(Vector3.ZERO, "Read him the ledger" if has_names() else "Speak for the others", func() -> void: pass, 3.4, boss)
	_speak.used.connect(func() -> void: _speak.enabled = false; stand_down("You read the names, and at the end, where his was, you leave a space. He looks at it for a long time. \"Not guilty,\" he says, and it is not about you." if has_names() else "You tell him about the others. He listens to all of it, standing. Then he crosses out a word he wrote a long time ago. \"Not guilty,\" he says, surprised.", "castellan", "fold"))
