class_name Unlit
extends HighFloor
## Floor 6. What lives here will not come into lamplight. A lamp is a wall, for a while; every lamp in a room at once is a morning.
const TALK := [["Did you hear that?", "Yes.", "It was me."], ["Who moved the wall?", "That is my back.", "Sorry, wall."], ["I painted you.", "It is all black.", "It is very like you."], ["Is it night?", "It is always night.", "Then good night."], ["Somebody lit one.", "Where?", "Do not look. It gets in."], ["There were nine portraits.", "And now?", "They are looking for the ninth."], ["Is the picture safe?", "The light has not found it.", "Then let it sleep."], ["Do you see the cat?", "I see no cat.", "Then it is a good cat."], ["Why do you count the steps?", "The lamp is on the third stair.", "Then use two."]]
const MUTTER := ["Warm. Warmer.", "You breathe on the left.", "Stand still. It is kinder.", "I heard your buttons."]
func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER; lamp_burns = {"Easy": 34.0, "Normal": 27.0}.get(mode, 22.0)
func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ The Gallery ]\nThey will not come\ninto lamplight.\nLamps do not last.", Vector2(2.2, 1.15)); return
	_portraits(q, L); if SPOT3.has(q.kind): for s in SPOT3[q.kind]: lamp_at(at(q, s[0], s[1]), i)
func _portraits(q: Dictionary, L: float) -> void:
	var t := TownMesh.new(); var y := 2.2 if q.hw < 8 else 3.2; var side := 1.0
	for z in [L * .16, L * .44, L * .88]:
		var x: float = side * (q.hw - .06); t.box(Vector3(x, y, -z), Vector3(.10, 1.5, 1.15), BRASS.darkened(.3)); t.box(Vector3(x - side * .06, y, -z), Vector3(.04, 1.26, .92), Color("2a2c3a")); t.box(Vector3(x - side * .09, y - .28, -z), Vector3(.03, .60, .56), Color("5a4650")); t.ball(Vector3(x - side * .09, y + .22, -z), Vector3(.03, .24, .19), Color("cbb7a6"), 10, 6)
	shape(t, Vector3(q.cx, 0, q.z0))
func _all_lit(room: int) -> void:
	if room == boss_room: 
		if fighting_warden(): stand_down("Four lamps. He turns his face from one to the next. He says that it is warm, and that he had forgotten warm. The bow is on the floor.", "marksman", "gaze")
		return
	if not _alive("r%d" % room) or Game.flag("r%d" % room): return
	settle(room, ["cower"]); pass_by(room, "There is no dark left to stand in. They cover their eyes and let you go by.", "morning")
func _ring() -> void: super(); if not Game.flag("boss"): for p in [[-9.4, 3.2], [9.4, 3.2], [-6.4, -9.2], [6.4, -9.2]]: lamp_at(ring_at(p[0], p[1]), boss_room)
