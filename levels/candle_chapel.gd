class_name CandleChapel
extends HighFloor
## Floor 7. The candles mend the choir. Snuff them, and they stay hurt; snuff them in the hymn's own order, and the service is over.
const TALK := [["Sing up.", "I do not know the words.", "Nobody does. Sing up."], ["Is this the end?", "It is the middle.", "It was the middle yesterday."], ["Who blew that out?", "I sneezed.", "Kneel, and sneeze quietly."], ["I lit nine hundred.", "I counted eight.", "Eight hundred?", "Eight."], ["My knees hurt.", "Offer it up.", "To whom? His hurt too."], ["Amen.", "Not yet.", "Amen now?"], ["Is the song long?", "It has twelve verses left.", "Then hum the first."], ["Is the pitch right?", "The cat left the room.", "Then we start again."], ["Can you hold a key?", "I dropped it.", "Then we sing without one."], ["Do you know the words?", "I only know the hum.", "Then hum with me."]]
const MUTTER := ["More light.", "Just one more.", "Do not blow. Please, do not blow."]
var _order := {}; var _done_ := {}; var _spoiled := {}
func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER
func _dress(i: int, q: Dictionary, _L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ Order of Service ]\nThe light mends them.\nThe shortest candle\nhas waited longest.", Vector2(2.2, 1.15)); return
	if q.kind == "hall": # pews
		for s in [-1.0, 1.0]: for z in [15.0, 17.2]: _pew(at(q, s * 3.2, z))
	if not SPOT3.has(q.kind): return
	var hs := [1.25, .55, .9] if i % 2 else [.55, 1.25, .9]; var k := 0
	for s in SPOT3[q.kind]: candle_at(at(q, s[0], s[1]), i, hs[k]); k += 1
	_done_[i] = []; if Game.flag("r%d" % i): for W in _wicks: if W.room == i: W.lit = false; W.use.enabled = false; W.flame.visible = false; W.light.light_energy = 0
func _pew(p: Vector3) -> void:
	var t := TownMesh.new(); t.box(Vector3(0, .42, 0), Vector3(2.3, .08, .42), WOOD); t.box(Vector3(0, .75, .22), Vector3(2.3, .62, .07), WOOD.darkened(.08))
	for x in [-1.0, 1.0]: t.box(Vector3(x, .21, 0), Vector3(.08, .42, .42), WOOD.darkened(.15))
	shape(t, p); kit.plan(p + Vector3(0, .5, 0), Vector3(2.3, 1.0, .6)); soft_box(kit.room, p + Vector3(0, .4, 0), Vector3(2.3, .8, .5))
func _snuffed(W: Dictionary) -> void:
	var r: int = W.room
	if r == boss_room: _ate(); return
	var left := _wicks.filter(func(o: Dictionary) -> bool: return o.room == r and o.lit); if left.any(func(o: Dictionary) -> bool: return o.h < W.h): _spoiled[r] = true
	if not left.is_empty(): return
	if not _spoiled.has(r) and _alive("r%d" % r): settle(r, ["pray"]); pass_by(r, "Shortest, middle, tallest. Somebody says amen. Everybody kneels, very relieved.", "amen"); return
	if _alive("r%d" % r): _spoiled.erase(r); for o in _wicks: if o.room == r: o.back = 20.0 + o.h
# ---------------------------------------------------------------- the Candle Eater: hard to hurt while anything burns
func _ring() -> void: super(); if not Game.flag("boss"): for p in [[-8.6, 4.4], [8.6, 4.4], [-8.6, -4.8], [8.6, -4.8]]: candle_at(ring_at(p[0], p[1]), boss_room, .9)
var _eat_t := 9.0
func _ate() -> void:
	if not fighting_warden(): return
	var n := lit_in(boss_room); ward = .11 * n
	if n == 0: ward = 0; stand_down("The last light goes. It opens its mouth, and there is nothing there to eat. It sits down in the dark and says, quite clearly, thank you.", "eater", "pray")
	elif n == 1: line.emit("", "One left. It is very still, and looking at it.")
func _tick_own(dt: float) -> void:
	if not fighting_warden(): return
	ward = .11 * lit_in(boss_room); _eat_t -= dt; if _eat_t > 0: return
	_eat_t = {"Easy": 13.0, "Normal": 10.0}.get(mode, 8.0); for W in _wicks: if W.room == boss_room and not W.lit: relight(W); fx(W.n.global_position + Vector3(0, 1.2, 0), "ember"); boss.hp = minf(boss.max_hp, boss.hp + boss.max_hp * .02); boss._refresh_bar(); return
