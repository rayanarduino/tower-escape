class_name BellLoft
extends HighFloor
## Floor 5. The bell has weight. Hold your guard or be off the ground when it goes; they never learned to. (Every fifth floor ends on a landing to rest on.)
const TALK := [["What?", "I said what?", "What?"], ["It rang.", "I felt it in my teeth.", "You have two teeth."], ["Eleven rings yesterday.", "Twelve.", "One of them was my head."], ["I put wax in my ears.", "Does it help?", "It is Tuesday."], ["Do not pull that rope.", "Which rope?", "The one you are holding."], ["He never hears it.", "Lucky.", "He never hears supper either."], ["Is the echo gone?", "It is hiding in the wall.", "Then call it back."], ["Did you hear a knock?", "I heard a clock.", "Then it is eight."]]
const MUTTER := ["SPEAK UP.", "WAS THAT THE BELL?", "NO VISITORS BEFORE NOON.", "WHAT?"]
var _pulls := {}; var _rope_t := 0.0; var _ropes: Array = []; var _tied := 0; var _hang := 0.0

func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER; _toll_every = {"Easy": 19.0, "Normal": 16.0}.get(mode, 13.0); _toll = 8.0
func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ When it goes ]\nHold your guard,\nor be off the ground.\nNobody told the goblins.", Vector2(2.2, 1.15)); return
	if q.kind == "thorns": return
	bell_at(at(q, 0, L * .5, KIND[q.kind][2] + .6), 1.35); if Game.flag("r%d" % i): return
	var s: Array = {"lane": [-9.6, 9.4], "chains": [-9.2, 14.0], "cover": [9.8, 12.8]}[q.kind]; var p := at(q, s[0], s[1]); var t := TownMesh.new(); t.box(Vector3(0, 3.2, 0), Vector3(.05, 4.2, .05), Color("a98a58")); t.box(Vector3(0, 1.0, 0), Vector3(.14, .4, .14), RED); shape(t, p)
	_pulls[i] = 0; var u := _use(p, "Pull the bell rope", func() -> void: pass, 1.9)
	u.used.connect(func() -> void:
		if _rope_t > 0 or Game.flag("r%d" % i): return
		_rope_t = 5.0; _pulls[i] += 1; Sfx.at("creak", p, 2); player.event.emit("bad", "It is coming. Guard, or jump."); await get_tree().create_timer(1.1, false).timeout
		if not is_inside_tree() or player.dead: return
		toll(true); if _pulls[i] < 3: return
		u.enabled = false; settle(i, ["cower", "cower", "pray"]); pass_by(i, "They have had enough. They sit down with their hands over their ears, and wave you through.", "enough"))

# ---------------------------------------------------------------- the Bell Ringer
## He is deaf. The bell does nothing to him, and it is the only thing he still feels. Tie its three ropes and it stops.
func _ring() -> void:
	super(); bell_at(ring_at(0, -1.0, 9.6), 2.1); if Game.flag("boss"): return
	for a in [80.0, 200.0, 280.0]:
		var r := deg_to_rad(a); var p := ring_at(sin(r) * 11.3, cos(r) * 11.3); var n := Node3D.new(); n.position = p; kit.room.add_child(n); var t := TownMesh.new(); t.box(Vector3(0, 4.6, 0), Vector3(.06, 7.0, .06), Color("a98a58")); t.box(Vector3(0, 1.1, 0), Vector3(.16, .42, .16), RED); var m := shape(t, Vector3(0, 2.2, 0), 0, n); var k := TownMesh.new(); k.cone(Vector3.ZERO, .22, .16, .9, WOOD, 8); k.box(Vector3(0, .75, 0), Vector3(.7, .1, .1), IRON); shape(k, Vector3.ZERO, a, n)
		var u := _use(Vector3.ZERO, "Tie the rope down", func() -> void: pass, 2.0, n); u.enabled = false; var R := {"m": m, "use": u, "tied": false}; _ropes.append(R)
		u.used.connect(func() -> void: R.tied = true; u.enabled = false; m.position.y = 0; Sfx.at("cloth", n.global_position, 3, .7); _tied += 1; _tie())
func _tie() -> void:
	if _tied < 3:
		line.emit("", ["", "One rope tied. He has stopped with his head on one side.", "Two. The bell has gone crooked. He puts his hand out, as if a floor had moved."][_tied])
		if fighting_warden(): boss.stun(1.3)
	else: _tolls.clear(); stand_down("It does not ring. He lays his palm on the cold metal and waits. Then he laughs, without a sound, and lies down on the floor.", "ringer", "doze")
func _after_toll(_h: bool, _n: int) -> void:
	if room_i != boss_room: return
	_hang = 6.0; if _tied == 0: line.emit("", "The ropes have swung down.")
func _tick_own(dt: float) -> void:
	_rope_t = maxf(0, _rope_t - dt); if _ropes.is_empty() or _tied >= 3: return
	_hang = maxf(0, _hang - dt); for R in _ropes: if not R.tied: R.use.enabled = _hang > 0 and fighting_warden(); R.m.position.y = move_toward(R.m.position.y, 0.0 if _hang > 0 else 2.2, dt * 3.0)
