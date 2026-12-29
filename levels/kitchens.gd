class_name Kitchens
extends HighFloor
## Floor 4. The ovens breathe out on a beat, and do not mind who is standing there. It has been eight o'clock for a long time.
const TALK := [["Is it done?", "It is black.", "Then it is done."], ["Who put salt in the salt?", "It was already salt.", "Now it is twice."], ["The oven sneezed.", "Ovens do not sneeze.", "Then who burned your hat?"], ["Eight o'clock.", "It was eight before.", "It is a long eight."], ["I peeled a stone.", "Why?", "It was in with the potatoes."], ["Stir it.", "It is stirring me.", "Then you are nearly soup."], ["What is for supper?", "Supper.", "Again?"], ["Is the bread burnt?", "It is a brick.", "Then build with it."], ["Why is the spoon bent?", "I stirred a rock.", "Then use the rock."], ["Did you salt the turnips?", "I salted the air.", "Then the air is dinner."], ["How many potatoes?", "Seven in the pot.", "Then we need eight."]]
const MUTTER := ["Eight o'clock.", "Elbows off the table.", "It is nearly done.", "Who let you in my kitchen?", "Hold still. It is only carving."]
var _hand: Node3D; var _pushes := 0; var _clock: Interactable; var _clock_t := 0.0

func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER
func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ Kitchens ]\nThe floor glows first.\nThen it does not matter\nwho you work for.", Vector2(2.2, 1.15)); return
	if q.kind in ["hall", "cover", "dais"]: ovens(q); _pans(q, L)
	if i != 1: return
	# the supper bell of the Scullery, on the far side of everybody who wants supper
	var p := at(q, -8.6, 13.6); kit.prop("bell", p + Vector3(-.6, 1.9, 0), 0, Vector3.ONE * .55); var t := TownMesh.new(); t.box(Vector3(-.9, 2.35, 0), Vector3(1.0, .10, .10), IRON); t.box(Vector3(-.6, 1.35, 0), Vector3(.03, .9, .03), WOOD); shape(t, p); kit.sign_text("SUPPER", p + Vector3(-1.30, 2.75, 0), 90, 40, Color(.92, .84, .66), 300)
	if Game.flag("r1"): return
	var u := _use(p, "Ring for supper", func() -> void: pass, 1.9)
	u.used.connect(func() -> void:
		if in_combat(): line.emit("", "Nobody can hear it over the shouting."); return
		u.enabled = false; Sfx.at("bell", p, 2, 1.3); settle(1, ["drink", "serve", "drink"]); pass_by(1, "Every head turns. Every weapon goes down. There is a queue already.", "supper"))
func _pans(q: Dictionary, L: float) -> void:
	var t := TownMesh.new(); var y: float = KIND[q.kind][2] - 1.9
	for z in [L * .32, L * .66]:
		t.box(Vector3(0, y, -z), Vector3(5.6, .07, .07), IRON)
		for k in 9:
			var x := -2.5 + k * .62; var d := .45 + .2 * sin(k * 2.3); t.box(Vector3(x, y - d / 2, -z), Vector3(.02, d, .02), IRON)
			if k % 3 == 1: t.cone(Vector3(x, y - d - .30, -z), .20, .24, .26, BRASS.darkened(.12), 10)
			else: t.cone(Vector3(x, y - d - .10, -z), .24, .27, .07, IRON.lightened(.1), 10)
		for x in [-2.7, 2.7]: t.box(Vector3(x, y + 1.6, -z), Vector3(.04, 3.2, .04), IRON)
	shape(t, Vector3(q.cx, 0, q.z0))

# ---------------------------------------------------------------- the Carver
func _ring() -> void:
	super(); for a in [60.0, 180.0 + 62.0, 180.0 - 62.0]: var r := deg_to_rad(a); oven(ring_at(sin(r) * 12.6, cos(r) * 12.6), a + 180.0, 8.5, a / 60.0)
	# the clock
	var t := TownMesh.new(); t.box(Vector3(0, 1.5, 0), Vector3(1.0, 3.0, .7), WOOD.darkened(.1)); t.box(Vector3(0, 3.6, 0), Vector3(1.5, 1.4, .85), WOOD); t.cone(Vector3(0, 4.3, 0), .95, .1, .6, WOOD.darkened(.15), 4, true, PI / 4); t.box(Vector3(0, 1.5, .36), Vector3(.6, 2.0, .04), DARK); t.ball(Vector3(0, 1.0, .42), Vector3(.17, .17, .05), BRASS, 10, 6); t.box(Vector3(0, 1.7, .40), Vector3(.03, 1.3, .02), BRASS)
	for k in 12: var a := TAU * k / 12; t.box(Vector3(sin(a) * .48, 3.6 + cos(a) * .48, .47), Vector3(.05, .05, .03) if k % 3 else Vector3(.09, .09, .04), DARK)
	t.cone(Vector3(0, 3.6, .425), .60, .60, .001, LINEN, 20); t.box(Vector3(0, 3.6, .43), Vector3(1.08, 1.08, .02), LINEN); var c := ring_at(-6.2, -10.0); shape(t, c, 32); soft_box(kit.room, c + Vector3(0, 1.5, 0), Vector3(1.3, 3, 1.1))
	_hand = Node3D.new(); _hand.position = c + Basis(Vector3.UP, deg_to_rad(32)) * Vector3(0, 3.6, .49); _hand.rotation_degrees.y = 32; kit.room.add_child(_hand); var h := TownMesh.new(); h.box(Vector3(0, .15, 0), Vector3(.07, .34, .02), RED); shape(h, Vector3.ZERO, 0, _hand); _hand.rotation.z = -TAU * 8 / 12
	if Game.flag("boss"): return
	_clock = _use(c + Vector3(.7, 0, 1.3), "Push the hand on", _push, 2.0)
func _push() -> void:
	if not fighting_warden(): line.emit("", "It is eight o'clock. It feels as if it always is."); return
	if _clock_t > 0: return
	_pushes += 1; _clock_t = 7.0; Sfx.at("click_plate", _hand.global_position, 4, .7); _hand.create_tween().tween_property(_hand, "rotation:z", -TAU * (8 + _pushes / 3.0) / 12, .8).set_trans(Tween.TRANS_BACK)
	if _pushes < 3: line.emit("", ["", "The hand moves. The Carver looks up at once, like a dog hearing its name.", "Twenty to nine. It has started to undo its apron, and has not noticed."][_pushes]); boss.stun(1.3); return
	_clock.enabled = false; for n: Node in kit.room.get_children(): if n is FireJet: n.set_physics_process(false)
	Sfx.ui("bell_far"); stand_down("Nine o'clock. Supper is over. It hangs up the knife, wipes the table, and sits down for the first time in years.", "carver", "beg")
func _tick_own(dt: float) -> void: _clock_t = maxf(0, _clock_t - dt); if _clock: _clock.prompt = "Push the hand on" if _clock_t <= 0 else "It has stuck. A moment..."
