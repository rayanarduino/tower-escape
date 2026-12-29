class_name OwnRoom
extends Node3D
## A room of your own above the Last Lantern: a bed, the things you have carried out, letters from people you helped, and a window on the Tower.
## It stands in the air over the inn and is only drawn while you are in it, so the view is the real one.
const PRICE := 120; const LIFT := 20.0; const W := 7.0; const D := 6.0; const H := 2.9
var town: Town; var inside := false; var _back := Vector3.ZERO; var _shell: Node3D; var _fade: ColorRect; var _stuff: Node3D; var _door: Interactable; var _uses: Array = []; var _letter := 0
static func owned() -> bool: return Game.has_profile() and Game.profile.story.get("room", 0) != 0
func setup(t: Town) -> void:
	town = t; var s: Dictionary = t.doors.inn; position = s.c + Vector3(0, LIFT, 0); _door = t._use(t._in(s, Vector3(-6.2, 0, -.9)), "", _knock, 2.0); _words()
	var cl := CanvasLayer.new(); cl.layer = 90; add_child(cl); _fade = ColorRect.new(); _fade.color = Color(0, 0, 0, 0); _fade.set_anchors_preset(Control.PRESET_FULL_RECT); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(_fade)
func _words() -> void: _door.prompt = "Go up to your room" if owned() else "Buy the room under the roof (%d gold)" % PRICE
func _knock() -> void:
	if owned(): go(true); return
	if int(Game.profile.gold) < PRICE: Game.notice.emit("Tam wants %d gold for it. He says the view is extra, and included." % PRICE, "bad"); return
	Game.profile.gold = int(Game.profile.gold) - PRICE; Game.profile.story["room"] = 1; Game.changed.emit(); Game.save(); Sfx.ui("coin"); _words(); Game.notice.emit("The key is heavier than it looks. The room is yours.", "gold")
func go(up: bool) -> void:
	var p := town.player; p.frozen = true; var tw := create_tween(); tw.tween_property(_fade, "color:a", 1.0, .25); await tw.finished; Sfx.at("creak", p.global_position, -4)
	if up: _build(); _back = p.global_position; inside = true; _put(global_position + Vector3(-2.2, .05, 1.9), PI)
	else: inside = false; _put(_back, town.doors.inn.yaw)
	_shell.visible = inside
	for u in _uses: u.enabled = inside
	if inside and Game.profile.story.get("cat", 0) != 0 and not _shell.has_node("Cat"): var c := town._use(Vector3(1.7, .1, .1), "Greet the cat", _pet, 1.0, _shell); c.name = "Cat"; _uses.append(c)
	town.hours.indoors = inside; var tw2 := create_tween(); tw2.tween_property(_fade, "color:a", 0.0, .3); p.frozen = false
func _put(at: Vector3, yaw: float) -> void: var p := town.player; p.global_position = at; p.velocity = Vector3.ZERO; p.facing = yaw; p.reset_physics_interpolation(); p._safe = at; town.cam.yaw = yaw + PI; town.cam.snap()
func _process(_dt: float) -> void:
	if inside and town.player.global_position.y < global_position.y - 2.0: inside = false; _shell.visible = false; town.hours.indoors = false # out of the window, however you managed it

func _wall(c: Vector3, s: Vector3) -> void: var b := StaticBody3D.new(); b.collision_layer = 1 | 32 | 64; b.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = s; cs.shape = bx; b.add_child(cs); b.position = c; _shell.add_child(b)
func _mesh_of(t: TownMesh, p := Vector3.ZERO, yaw := 0.0, to: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.material_override = _mat(); m.position = p; m.rotation.y = yaw; (to if to else _shell).add_child(m); return m
static var _m: StandardMaterial3D
static func _mat() -> StandardMaterial3D:
	if _m == null: _m = StandardMaterial3D.new(); _m.vertex_color_use_as_albedo = true; _m.vertex_color_is_srgb = true; _m.roughness = .95; Kit.toon(_m)
	return _m
func _thing(k: String, p: Vector3, rot := Vector3.ZERO, sc := 1.0) -> void: var m := Kit.prop(k); m.position = p; m.rotation = rot; m.scale = Vector3.ONE * sc; _stuff.add_child(m)
func _text(s: String, p: Vector3, yaw: float, size := 30, col := Color(.24, .17, .12), w := 300.0) -> void:
	var l := Label3D.new(); l.text = s; l.font = preload("res://assets/fonts/ui_bold.ttf"); l.font_size = size; l.pixel_size = .0036; l.modulate = col; l.outline_size = 0; l.position = p; l.rotation.y = yaw; l.width = w; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _stuff.add_child(l)
func _build() -> void:
	if _shell == null: _make_shell()
	if _stuff: _stuff.queue_free()
	_stuff = Node3D.new(); _shell.add_child(_stuff); _dress()
func _make_shell() -> void:
	_shell = Node3D.new(); add_child(_shell); var t := TownMesh.new(); var wood := TownMesh.WOOD; var pl := Color("ecdcbe"); var hw := W / 2; var hd := D / 2; var g := 1.45; var lo := .95; var hi := 2.35 # the window faces the Tower
	for i in 14: t.box(Vector3(-hw + .25 + i * .5, -.03, 0), Vector3(.485, .06, D), Color("a9784a") if i % 2 else Color("9c6d42"))
	t.box(Vector3(0, H + .05, 0), Vector3(W + .4, .1, D + .4), pl.darkened(.08)); for i in 5: t.box(Vector3(0, H - .08, -hd + .5 + i * 1.25), Vector3(W, .18, .16), wood)
	for s in [-1.0, 1.0]: t.box(Vector3(s * (hw + .1), H / 2, 0), Vector3(.2, H, D + .4), pl); t.box(Vector3(s * (hw - .02), .45, 0), Vector3(.05, .9, D), wood.lightened(.12))
	t.box(Vector3(0, H / 2, hd + .1), Vector3(W, H, .2), pl); t.box(Vector3(0, .45, hd - .02), Vector3(W, .9, .05), wood.lightened(.12))
	for s in [-1.0, 1.0]: t.box(Vector3(s * (g + hw) / 2, H / 2, -hd - .1), Vector3(hw - g, H, .2), pl); t.box(Vector3(s * (g + .02), (lo + hi) / 2, -hd - .04), Vector3(.12, hi - lo + .1, .34), wood)
	t.box(Vector3(0, lo / 2, -hd - .1), Vector3(g * 2, lo, .2), pl); t.box(Vector3(0, (hi + H) / 2, -hd - .1), Vector3(g * 2, H - hi, .2), pl); t.box(Vector3(0, .45, -hd + .02), Vector3(W, .9, .05), wood.lightened(.12))
	t.box(Vector3(0, lo, -hd + .05), Vector3(g * 2 + .4, .08, .5), wood); t.box(Vector3(0, hi, -hd - .04), Vector3(g * 2 + .3, .12, .34), wood); t.box(Vector3(0, (lo + hi) / 2, -hd - .1), Vector3(.05, hi - lo, .05), wood)
	for s in [-1.0, 1.0]: for i in 4: t.box(Vector3(s * (g + .12 + i * .11), 1.72, -hd + .12 + (i % 2) * .05), Vector3(.12, 1.5, .06), Color("3f62a8") if i % 2 else Color("4a70bc"))
	t.box(Vector3(-2.2, 1.05, hd - .06), Vector3(1.0, 2.1, .1), Color("7a4630")); t.box(Vector3(-2.2, 2.14, hd - .05), Vector3(1.2, .12, .14), wood); t.ball(Vector3(-1.83, 1.05, hd - .15), Vector3(.045, .045, .045), Color("dcb75c"))
	# bed, rug, desk, stool, shelf
	t.box(Vector3(2.7, .34, -1.6), Vector3(1.3, .22, 2.4), wood); t.box(Vector3(2.7, .52, -1.5), Vector3(1.24, .20, 2.1), Color("3f6fb0")); t.box(Vector3(2.7, .64, -.75), Vector3(1.28, .07, .5), Color("e8e0cc")); t.ball(Vector3(2.7, .70, -2.45), Vector3(.46, .13, .24), Color("fbf6ea")); t.box(Vector3(2.7, .75, -2.82), Vector3(1.4, 1.5, .1), wood)
	for i in 5: t.box(Vector3(.2, .006 + i * .002, 0), Vector3(2.8 - i * .5, .01, 2.0 - i * .36), [Color("8a2f33"), Color("d9b25a"), Color("2f4c86"), Color("d9b25a"), Color("8a2f33")][i])
	t.box(Vector3(-2.75, .76, -1.7), Vector3(.9, .07, 1.7), wood.lightened(.1)); for x in [-3.1, -2.4]: for z in [-2.45, -.95]: t.box(Vector3(x, .37, z), Vector3(.08, .74, .08), wood)
	t.cone(Vector3(-1.85, .40, -1.7), .20, .22, .06, wood, 9); for k in 3: t.box(Vector3(-1.85 + cos(k * 2.1) * .13, .2, -1.7 + sin(k * 2.1) * .13), Vector3(.05, .42, .05), wood)
	t.box(Vector3(3.36, 1.75, 1.3), Vector3(.24, .06, 2.6), wood); t.box(Vector3(3.36, 1.25, 1.3), Vector3(.24, .06, 2.6), wood); t.cone(Vector3(-2.95, .80, -2.3), .05, .045, .16, Color("f2ead2"), 8)
	_mesh_of(t); _wall(Vector3(0, -.15, 0), Vector3(W + .6, .3, D + .6)); _wall(Vector3(0, H + .15, 0), Vector3(W + .6, .3, D + .6)); for s in [-1.0, 1.0]: _wall(Vector3(s * (hw + .15), H / 2, 0), Vector3(.3, H, D + .6)); _wall(Vector3(0, H / 2, s * (hd + .15)), Vector3(W + .6, H, .3))
	_wall(Vector3(2.7, .35, -1.6), Vector3(1.3, .7, 2.4)); _wall(Vector3(-2.75, .4, -1.7), Vector3(.9, .8, 1.7))
	var l := OmniLight3D.new(); l.position = Vector3(-2.6, 1.7, -1.6); l.light_color = Color(1, .80, .52); l.light_energy = 1.1; l.omni_range = 7.5; _shell.add_child(l); var l2 := OmniLight3D.new(); l2.position = Vector3(.4, 2.1, .6); l2.light_color = Color(1, .90, .74); l2.light_energy = .7; l2.omni_range = 7.0; _shell.add_child(l2)
	for q in [[Vector3(-2.2, .1, 2.2), "Go back down", func() -> void: go(false), 1.5], [Vector3(1.7, .1, -1.0), "Lie down for a while", func() -> void: town.ask.emit("rest"), 1.5], [Vector3(-1.9, .1, -2.0), "Read your letters", _read, 1.5], [Vector3(.0, .1, -2.4), "Look at the Tower", _gaze, 1.3]]: _uses.append(town._use(q[0], q[1], q[2], q[3], _shell))
## What is on the walls depends on what you have done.
func _dress() -> void:
	var p: Dictionary = Game.profile; var t := TownMesh.new(); var wood := TownMesh.WOOD; var own := {}; for it in p.inv: own[it.id] = 1
	var i := 0; for id in ["sword", "axe", "spear", "hammer", "bow", "staff"]: if own.has(id): _thing("w_" + id, Vector3(-.75 + i * .52, 1.55, D / 2 - .10), Vector3(0, PI, 0), .8); i += 1
	if own.has("shield"): _thing("w_shield", Vector3(-3.34, 1.75, .9), Vector3(0, PI / 2, 0), .95)
	if int(p.highest) > 0: # one stone out of each floor cleared, and a small brass number
		for f in mini(int(p.highest), 10): var z := 2.35 - f * .24; t.blob(Vector3(3.34, 1.86, z), .085, Color("8d8a86").lightened(.03 * (f % 3)), 6); _text(str(f + 1), Vector3(3.22, 1.79, z), -PI / 2, 20, Color("e2bd62"))
	var fish: Dictionary = Pastimes.book().get("fish", {}); var k := 0
	for f in Pastimes.FISH: # the longest of each kind, traced on a board
		if not fish.has(f[0]) or k >= 9: continue
		var L := clampf(float(fish[f[0]][1]) / 130.0, .10, 1.0) * .42; var c := Vector3(-3.44, 2.45 - int(k / 3.0) * .36, 2.3 - (k % 3) * .62); t.box(c, Vector3(.03, .27, .56), wood.lightened(.15)); t.ball(c + Vector3(.03, .03, 0), Vector3(.02, L * .22 + .015, L * .5 + .03), Color("6f8fa6")); t.box(c + Vector3(.03, .03, -L * .5 - .05), Vector3(.015, L * .3 + .02, .05), Color("5a7a92")); _text(f[0], c + Vector3(.02, -.09, 0), PI / 2, 12, Color("2a1c12"), 200); k += 1
	var tn := 0; for id in p.eq_titles: _text(Data.TITLES[id].name, Vector3(2.35, 2.35 - tn * .2, D / 2 - .03), PI, 30, Color("8a5a1c"), 500); tn += 1
	if Game.profile.story.get("cat", 0) != 0: var cm := MeshInstance3D.new(); cm.mesh = Critters._body("cat", 0); cm.material_override = _mat(); cm.position = Vector3(2.7, .62, -1.5); cm.rotation.y = -2.0; _stuff.add_child(cm)
	for n in mini(letters().size(), 12): t.box(Vector3(-2.7 + sin(n * 2.4) * .14, .80 + n * .006, -1.6 + cos(n * 3.1) * .30), Vector3(.22, .006, .30), Color("f4ead0") if n % 2 else Color("eadcb8"), Basis(Vector3.UP, sin(n * 5.0) * .7))
	if Jobs.state("fourth") == "=first": t.ball(Vector3(-2.45, .83, -2.2), Vector3(.03, .03, .03), Color("3f9a5a"))
	if int(Pastimes.book().get("ladder", 0)) >= Pastimes.RUNGS.size(): t.box(Vector3(3.36, 1.34, 1.9), Vector3(.05, .14, .4), Color("dcb75c")); _text("THE LADDER", Vector3(3.32, 1.34, 1.9), -PI / 2, 14, Color("3a2410"))
	for q in [["race_gold", Color("e8b93a")], ["race_silver", Color("c3c9d2")], ["race_bronze", Color("b97a45")]]: if Pastimes.book().has(q[0]): t.box(Vector3(3.40, 1.12, 1.2), Vector3(.02, .22, .07), q[1]); t.ball(Vector3(3.39, 1.0, 1.2), Vector3(.02, .06, .06), q[1].darkened(.1)); break
	t.box(Vector3(-2.95, .79, -2.3), Vector3(.12, .02, .12), Color("b8954a")); _mesh_of(t, Vector3.ZERO, 0, _stuff)
static func letters() -> Array:
	var o := []; for id in Jobs.LIST: if Jobs.over(id): var a: Array = Jobs.LIST[id].after[Jobs.state(id)]; o.append(a)
	return o
func _pet() -> void: town.line.emit("", ["The cat has chosen the middle of the bed.", "It leans its whole weight on your hand, which is not much weight.", "It watches the Tower through the window. It does not blink first."][randi() % 3]); Sfx.ui("confirm", -8)
func _read() -> void:
	var l := letters()
	if l.is_empty(): town.line.emit("", "The desk is empty. It is a good desk. Somebody ought to write to you."); return
	var a: Array = l[_letter % l.size()]; _letter += 1; town.line.emit(a[0].get_slice(",", 0), a[1])
func _gaze() -> void:
	var n := int(Game.profile.highest); town.line.emit("", ["From here it looks like a thing somebody could simply walk up.", "You count one floor from the bottom. You have been in there. It does not look any smaller.", "You count the floors you know. Then you stop, because there are a great many left."][mini(n, 2)])
