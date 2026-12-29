class_name Barracks
extends HighFloor
## Floor 8. They hold because the standard stands. Knock it down and they are only tired; then somebody could tell them so.
const TALK := [["Who goes there?", "Me.", "You went there yesterday."], ["Left, right.", "Which is left?", "The one that hurts."], ["When does the war end?", "Friday.", "It was Friday."], ["I polished my helmet.", "That is a pot.", "It is a clean pot."], ["Hold the line.", "What is it tied to?", "Hold it anyway."], ["Permission to sit?", "Denied.", "Permission to fall over?"], ["Does the line end?", "It ends at a stone.", "Then I will sit by the stone."], ["Who gave the order?", "A hat on a post.", "Then I salute the hat."]]
const MUTTER := ["Hold the line.", "What is the order?", "Has it come? The order?", "Stand down, somebody. Somebody say it."]
var _horns := {}
func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER
func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ Standing Orders ]\nWhile the standard stands,\nso do we. When it falls,\nlisten for the horn.", Vector2(2.2, 1.15)); return
	if q.pack == "": return
	kit.prop("rack", at(q, q.hw - .5, 4.0), -90); var s: Array = {"cover": [0.6, 21.8], "hall": [0, 20.6], "lane": [-3.6, 25.6], "chains": [0, 18.6]}[q.kind]; var h: Array = {"cover": [-10.4, 9.0], "hall": [-9.5, 14.2], "lane": [-10.4, 11.6], "chains": [-9.5, 12.6]}[q.kind]
	if Game.flag("r%d" % i): return
	standard_at(at(q, s[0], s[1]), i); var p := at(q, h[0], h[1]); var t := TownMesh.new(); t.cone(Vector3(-.1, 1.75, -.1), .05, .20, .55, BRASS, 10, false); t.box(Vector3(-.3, 1.7, 0), Vector3(.5, .08, .08), WOOD); t.box(Vector3(-.4, 1.5, 0), Vector3(.10, .7, .7), WOOD.darkened(.1)); shape(t, p)
	var u := _use(p, "Sound the stand-down", func() -> void: pass, 1.9); u.enabled = false; _horns[i] = u
	u.used.connect(func() -> void:
		u.enabled = false; Sfx.at("bell_far", p, 5, 1.6); settle(i, ["salute", "fold", "salute"])
		pass_by(i, "Two long notes. They look at each other. Somebody takes off their helmet, and then everybody does.", "as_you_were"))
	if q.kind == "hall" and not Game.flag("order"): # the order that never went out
		var b := kit.prop("book", at(q, 2.4, 9.3, .86), 20); _use(at(q, 2.4, 8.4), "Take the unsent order", func() -> void: Game.set_flag("order"); b.visible = false; Sfx.ui("confirm"); line.emit("", "It says: You may stop now. It is dated a very long time ago. Nobody ever carried it down the stairs."), 2.0).once = true
func _standard_down(s: Standard) -> void:
	if _horns.has(s.room) and _alive("r%d" % s.room) and not Game.flag("r%d" % s.room): _horns[s.room].enabled = true; line.emit("", "The standard is down. There is a horn on the west wall.")
func _tick_own(_dt: float) -> void: for i in _horns: if _horns[i].enabled and (Game.flag("r%d" % i)): _horns[i].enabled = false
# ---------------------------------------------------------------- the Broken Captain
var _read: Interactable
func _ring() -> void:
	super(); if Game.flag("boss"): return
	standard_at(ring_at(-7.0, -8.4), boss_room, "boss")
func _begin_boss() -> void:
	super(); if not Game.flag("order"): return
	_read = _use(Vector3.ZERO, "Read out the order", func() -> void: pass, 3.4, boss); _read.enabled = false
	_read.used.connect(func() -> void: _read.enabled = false; stand_down("You may stop now. It stands quite straight while you read. Then it salutes, and goes on saluting, and its shoulders come down an inch at a time.", "captain", "salute"))
	boss_phase.connect(func(_t: String) -> void: if is_instance_valid(_read): _read.enabled = true; line.emit("", "It is out of breath. It might listen to an order."))
