class_name LongStair
extends HighFloor
## Floor 3. The whole stair is a pair of scales. Enough weight on the pan, and the gate goes up by itself. (docs/floors/03.md)
## In each room a pan hangs on one end of a chain and the gate on the other. Stones weigh two, you weigh one, and so does a goblin; big ones weigh more.

const NEED := 5
const WEIGHS := {"weak": 1, "goblin": 1, "archer": 1, "shaman": 1, "stalker": 1, "warrior": 2, "brute": 3}
## Where the pan is, and where the stones wait, in each kind of room.
const PLACE := {"dais": [[-7.0, 18.0], [[8.4, 7.0], [8.4, 9.4], [-8.4, 6.4]]], "cover": [[8.4, 9.4], [[-9.2, 9.0], [-9.4, 17.0], [4.6, 22.6]]], "lane": [[-8.6, 18.6], [[3.8, 5.4], [3.8, 25.0], [-6.0, 4.2]]]}
const TALK := [["You said it was feathers.", "It is feathers.", "It is a lot of feathers."], ["Whose turn is it?", "It was mine yesterday.", "Then you know the way."], ["What is in the box?", "The box.", "It is a very good box."], ["My back aches.", "Which part?", "The part behind the front."], ["You are heavier than me.", "I had lunch.", "You had MY lunch."], ["This step sticks.", "Every third one does.", "I count four."], ["I left my kettle at the bottom.", "I left mine at the top.", "Then we meet in the middle, with cups."], ["The step sticks up.", "I hammered it flat yesterday.", "It remembers."], ["Tie the rope to the sack and pull.", "I pulled. The sack stayed.", "Then you are the sack."]]
const MUTTER := ["I am sorry. I must move my left boot.", "I would rather share my bread than fight.", "My knees creak. Do not mind them.", "I was told that it would only be a moment.", "Let us sit, and talk.", "Please do not make me get up."]

var _pans: Array = []        ## [room, middle, plate, block, pointer, stones on it, how far down]
var _seat: Node3D; var _on_seat := 0; var _seat_need := 4; var _huge: Node3D

func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER + Gossip.TALK

func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: _well(q); return
	if not PLACE.has(q.kind): return
	var pl: Array = PLACE[q.kind]; var p := at(q, pl[0][0], pl[0][1]); var side := signf(pl[0][0]); var open := Game.flag("r%d" % i)
	# the pan, flush with the floor, on four chains
	var t := TownMesh.new(); t.box(Vector3(0, .06, 0), Vector3(2.7, .12, 2.7), STONE); t.box(Vector3(0, .125, 0), Vector3(2.3, .015, 2.3), STONE.lightened(.12))
	for k in 4: var a := PI / 4 + PI / 2 * k; var c := Vector3(cos(a) * 1.7, 0, sin(a) * 1.7); t.box(c + Vector3(0, .16, 0), Vector3(.22, .20, .22), IRON); t.box(c + Vector3(0, 1.9, 0) * 1.0 - c * .25, Vector3(.05, 3.6, .05), IRON, Basis(Vector3(-c.z, 0, c.x).normalized(), .22))
	t.box(Vector3(0, 3.75, 0), Vector3(1.0, .12, 1.0), IRON); t.box(Vector3(0, 5.2, 0), Vector3(.07, 2.9, .07), IRON); var plate := shape(t, p)
	for k in 6: var a := TAU * k / 6; kit.arc_band(p + Vector3(0, .012, 0), 1.98, 2.06, rad_to_deg(a), rad_to_deg(a) + 42)
	# the block on the other end, against the wall, and a painted measure beside it
	var wx: float = side * (q.hw - .55); var bz: float = pl[0][1] - 3.2
	var block := Node3D.new(); block.position = at(q, wx, bz, .75); kit.room.add_child(block); slab("stone_world", Vector3(.8, 1.3, 1.3), Vector3.ZERO, block, .06); slab("iron", Vector3(.86, .16, 1.36), Vector3(0, .1, 0), block, .02); slab("iron", Vector3(.06, 3.6, .06), Vector3(0, 2.4, 0), block, .01); var mt := TownMesh.new()
	for k in NEED + 1: mt.box(Vector3(0, .9 + k * .52, 0), Vector3(.05, .05, .5 if k in [0, NEED] else .3), RED if k == NEED else PALE)
	shape(mt, at(q, side * (q.hw - .03), bz - 1.15)); var pt := TownMesh.new(); pt.box(Vector3(-side * .10, 0, 0), Vector3(.16, .10, .62), BRASS); var ptr := shape(pt, at(q, side * (q.hw - .03), bz - 1.15, .9))
	kit.light(p + Vector3(0, 2.2, 0), Color(.75, .86, 1.0), .9, 4.5, false, false)
	var w := [i, p, plate, block, ptr, 0, 1.0 if open else 0.0]; _pans.append(w); if open: _pose(w); return
	kit.sign_text("FIVE", at(q, side * (q.hw - .05), bz - 1.15, .9 + NEED * .52 + .28), -90 if side > 0 else 90, 30, Color(.88, .82, .68), 200)
	for s in pl[1]: _stone(at(q, s[0], s[1]), p, w)

## The stairwell itself, seen from the lift: the great block that everything else is measured against.
func _well(q: Dictionary) -> void:
	_huge = Node3D.new(); _huge.position = at(q, 4.4, 5.6, 1.9); _huge.rotation_degrees.y = 12; kit.room.add_child(_huge); slab("stone_world", Vector3(1.6, 1.8, 1.6), Vector3.ZERO, _huge, .08); slab("iron", Vector3(1.7, .2, 1.7), Vector3(0, .3, 0), _huge, .02); slab("iron", Vector3(.09, 3.4, .09), Vector3(0, 2.4, 0), _huge, .01)
	kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ The Long Stair ]\nIt is a pair of scales.\nPut enough on one end,\nand the other end goes up.", Vector2(2.2, 1.15))

func _stone(p: Vector3, to: Vector3, w: Array) -> void:
	var n := Node3D.new(); n.position = p; kit.room.add_child(n); var t := TownMesh.new(); t.ball(Vector3.ZERO, Vector3(.52, .50, .52), STONE.lightened(.06), 11, 8); t.ring_wall(.50, .54, -.06, .06, IRON, 14); var m := shape(t, Vector3(0, .50, 0), 0, n); var c := soft_box(n, Vector3(0, .5, 0), Vector3(.9, 1.0, .9))
	var u := _use(Vector3.ZERO, "Roll the stone", func() -> void: pass, 1.8, n); u.once = true
	u.used.connect(func() -> void: _roll(n, m, c, to + Vector3(.55 * cos(w[5] * 2.1), .10, .55 * sin(w[5] * 2.1)), func() -> void: w[5] += 1; _settle(w)); w[5] += 0)

## A stone goes where it is sent, by the open floor. Whoever is standing in the way stops standing.
func _roll(n: Node3D, m: Node3D, c: CollisionShape3D, to: Vector3, done: Callable) -> void:
	c.set_deferred("disabled", true); var off := n.get_parent_node_3d().global_position; var way := path(n.global_position, to + off); if way.size() < 2: way = PackedVector3Array([n.global_position, to + off])
	var i := 1; var hit := {}; var t := 0.0; Sfx.at("creak", n.global_position, 0, .7); make_noise(n.global_position, 7.0, "swing")
	while i < way.size() and is_inside_tree():
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time(); t += dt; var d: Vector3 = way[i] - n.global_position; d.y = 0; var step := minf(6.2 * minf(1.0, .3 + t * 1.4) * dt, d.length())
		if d.length() < .06: i += 1; continue
		n.global_position += d.normalized() * step; m.global_rotate(Vector3(d.z, 0, -d.x).normalized(), step / .5)
		for e in living(): if not hit.has(e) and flat(e.global_position, n.global_position) < .5 + e.radius: hit[e] = 1; e.stun(1.2 if e.boss else 2.2); fx(e.mid(), "spark"); Sfx.at("hit_blunt", e.mid(), 2)
	if not is_inside_tree(): return
	n.global_position = to + off; Sfx.at("slam", n.global_position, -3, 1.1); fx(n.global_position, "slam"); if hit.size() >= 2: Game.feat("skittles")
	done.call()

func weight_on(w: Array) -> int:
	var off: Vector3 = (w[2] as Node3D).global_position; var s: int = w[5] * 2
	if player and not player.dead and flat(player.global_position, off) < 1.7: s += 1
	for e in living(): if e.encounter == "r%d" % w[0] and flat(e.global_position, off) < 1.7: s += int(WEIGHS.get(e.id, 1))
	return s
func _pose(w: Array) -> void: var k: float = w[6]; w[2].position.y = w[1].y - .11 * k; w[3].position.y = .75 + 2.9 * k; w[4].position.y = w[1].y + .9 + NEED * .52 * k
func _settle(w: Array) -> void: Sfx.at("creak", w[2].global_position, 1, 1.0 + .1 * weight_on(w))

func _tick_own(dt: float) -> void:
	if _huge: _huge.position.y = 1.9 + .25 * sin(now * .5)
	for w in _pans:
		if absi(w[0] - room_i) > 1: continue
		var open := Game.flag("r%d" % w[0]); var n := weight_on(w) if not open else NEED; var goal_ := minf(1.0, float(n) / NEED)
		if absf(w[6] - goal_) > .001: w[6] = move_toward(w[6], goal_, dt * .45); _pose(w)
		if not open and w[6] >= .999 and n >= NEED: pass_by(w[0], "The pan goes down. Something very heavy, a long way off, agrees with it.", "balanced")

# ---------------------------------------------------------------- the ring
## He was told to sit on the end of the beam for a moment. Nobody came back.
func _ring() -> void:
	super(); var t := TownMesh.new(); var p := ring_at(0, -8.4)
	t.cone(Vector3(0, 0, 0), 1.25, 1.15, .42, STONE, 16); t.cone(Vector3(0, .42, 0), .95, .90, .08, Color("7a3a3a"), 14); t.box(Vector3(0, .20, -2.0), Vector3(.7, .34, 3.4), IRON)
	for x in [-1.0, 1.0]: t.box(Vector3(x * 1.35, 3.2, 0), Vector3(.09, 6.4, .09), IRON)
	_seat = shape(t, p); kit.light(p + Vector3(0, 2.4, .8), Color(.75, .86, 1.0), 1.0, 5.0, false, false); _seat_need = 3 if mode == "Easy" else 4
	if Game.flag("boss"): return
	for s in [[-9.7, 2.2], [9.7, 2.2], [-9.7, -2.6], [9.7, -2.6]]:
		var n := Node3D.new(); n.position = ring_at(s[0], s[1]); kit.room.add_child(n); var st := TownMesh.new(); st.ball(Vector3.ZERO, Vector3(.62, .60, .62), STONE.lightened(.06), 11, 8); st.ring_wall(.60, .64, -.07, .07, IRON, 14); var m := shape(st, Vector3(0, .6, 0), 0, n); var c := soft_box(n, Vector3(0, .6, 0), Vector3(1.0, 1.2, 1.0))
		var u := _use(Vector3.ZERO, "Roll it to the seat", func() -> void: pass, 1.9, n)
		u.used.connect(func() -> void:
			if _boss_state != 3: line.emit("", "He is watching you with great interest."); return
			u.enabled = false; var k := _on_seat; _on_seat += 1; _roll(n, m, c, p + Vector3(.5 * cos(k * PI / 2), .5, .5 * sin(k * PI / 2)), _seated))
var _sat := 0
func _seated() -> void:
	_sat += 1; if not is_instance_valid(boss) or boss.dead or boss.calm: return
	if _sat < _seat_need: line.emit("", ["", "He looks round at the seat. It has not moved. He is not on it, and it has not moved.", "He has stopped to do a sum on his fingers.", "\"Is that... Would that be enough?\""][_sat]); boss.stun(1.2); return
	stand_down("He looks at the stones for some time. He sits down beside them, out of habit. Then he gets up, and goes to see about his lunch.", "sitter"); var b := boss; b.home = rc + Vector3(0, 0, -11.0); var tw := b.create_tween(); tw.tween_interval(3.0); tw.tween_property(b, "global_position", rc + Vector3(5.5, 0, 9.0), 7.0)
