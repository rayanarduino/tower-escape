class_name Title
extends Control
## The page before the Tower: slots, creation and settings.

signal play(slot: int)

const NAMES := ["Rowan Vale", "Isolde Marsh", "Corin Ashby", "Thea Warrick", "Bram Holloway", "Maren Fisk", "Osric Dunn", "Ilse Thorne", "Garrick Pell", "Linnet Shaw", "Tobias Rook", "Wyn Calloway"]

var _main: VBoxContainer
var _wrap: Control
var _step := ""
var _c := {"name": "", "female": false, "cls": "Knight", "diff": "Easy", "slot": 0}
var _view: UI.CharView
var _t := 0.0
var _sky: TextureRect
var _shade: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = UI.theme(); clip_contents = true
	_sky = TextureRect.new(); _sky.texture = preload("res://assets/ui/town.jpg"); _sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _sky.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_sky)
	_shade = UI.blur(.35); _shade.modulate.a = 0; _shade.visible = false; _shade.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_shade)
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(.04, .035, .03, .88)); gr.set_color(1, Color(.04, .035, .03, 0)); gt.gradient = gr; gt.fill_to = Vector2(.62, 0); g.texture = gt; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.set_anchors_and_offsets_preset(PRESET_FULL_RECT); g.mouse_filter = MOUSE_FILTER_IGNORE; add_child(g); _grad = g
	show_title(); Sfx.music("hub")
var _grad: TextureRect

## The view breathes very slowly, so the page never feels like a still picture.
func _process(dt: float) -> void:
	_t += dt; _sky.pivot_offset = size * Vector2(.62, .3); _sky.scale = Vector2.ONE * (1.05 + sin(_t * .10) * .02); _sky.position = Vector2(sin(_t * .07) * 10.0, 0)
	_shade.visible = _step not in ["title", "intro"]; _shade.modulate.a = 1.0; _grad.visible = not _shade.visible

func _swap(c: Control) -> void:
	if _wrap: _wrap.queue_free()
	_view = null; _wrap = c; add_child(c); c.modulate.a = 0; create_tween().tween_property(c, "modulate:a", 1.0, .2)
func _fresh(x := 90.0, w := 460.0) -> VBoxContainer:
	var m := MarginContainer.new(); m.anchor_bottom = 1; m.offset_left = x; m.offset_right = x + w; m.offset_top = 54; m.offset_bottom = -44; _main = UI.vbox(8); m.add_child(_main); _swap(m); return _main
## A centred window of a fixed size, with its heading.
func _window(t: String, sub: String, w: float, h: float) -> VBoxContainer:
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var win := UI.Win.new(26); win.custom_minimum_size = Vector2(w, h); c.add_child(win); _main = UI.vbox(10); win.add_child(_main); _swap(c)
	_main.add_child(UI.sys(t, 32)); if sub != "": _main.add_child(UI.label(sub, 19, UI.DIM, "ui", true))
	_main.add_child(UI.rule()); return _main
func _focus(n: Node) -> void: (func() -> void: 
	for b in n.find_children("*", "Button", true, false): if not (b as Button).disabled: b.grab_focus(); return).call_deferred()

## Pressing down from the end of a list lands on the way forward, never on Back.
func _link(list: Node, foot: Control) -> void: (func() -> void:
	if not is_instance_valid(foot) or not foot.is_inside_tree(): return
	var go: Control = foot.get_child(0); var low: Control = null
	for b: Control in list.find_children("*", "Button", true, false):
		if foot.is_ancestor_of(b): continue
		if (b as Button).disabled: b.focus_mode = FOCUS_NONE; continue
		if low == null or b.global_position.y > low.global_position.y: low = b
	if low: low.focus_neighbor_bottom = low.get_path_to(go); go.focus_neighbor_top = go.get_path_to(low)).call_deferred()

func _latest() -> int:
	var best := -1; var t := -1
	for i in 3: var d := SaveStore.read(i); if not d.is_empty() and int(d.saved) > t: t = int(d.saved); best = i
	return best

func show_title() -> void:
	_step = "title"; var v := _fresh(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(UI.label("Tower Escape", 84, UI.BONE, "display")); v.add_child(UI.label("One hundred floors. One wish.", 25, UI.EMBER, "ui")); v.add_child(UI.gap(22)); var l := _latest()
	if l >= 0: var d := SaveStore.read(l); v.add_child(UI.button("Continue   %s, level %d%s" % [d.name, int(d.level), "   in a trial" if d.trial != null else ""], func() -> void: play.emit(l), 380))
	v.add_child(UI.button("New Journey", show_slots.bind(true), 380)); if l >= 0: v.add_child(UI.button("Profiles", show_slots.bind(false), 380))
	v.add_child(UI.button("Options", _settings, 380)); v.add_child(UI.button("Credits", show_credits, 380)); if debug_on(): v.add_child(UI.button("Debug", show_debug, 380))
	v.add_child(UI.button("Quit", func() -> void: get_tree().quit(), 380)); v.add_child(UI.gap(18)); v.add_child(UI.label("Build 0.7.  Aldermere, Floor 1 and Floor 2.", 16, UI.DIM)); _focus(v)

func _settings() -> void: var p := Panels.new(); add_child(p); p.open("settings"); p.closed.connect(show_title)

func show_slots(fresh: bool) -> void:
	_step = "slots"; var v := _window("New Journey" if fresh else "Profiles", "Choose a page to write on." if fresh else "Three pages, three climbers.", 760, 440)
	for i in 3:
		var d := SaveStore.read(i); var row := UI.hbox(); v.add_child(row); var t := "Page %d   empty" % (i + 1)
		if not d.is_empty(): t = "%s   %s, level %d\nHighest floor %d   %s" % [d.name, d.cls, int(d.level), int(d.highest), Time.get_datetime_string_from_unix_time(int(d.saved) + int(Time.get_time_zone_from_system().bias) * 60, true).substr(0, 16)]
		elif SaveStore.damaged(i): t = "Page %d   damaged. The file is kept, not erased." % (i + 1)
		var b := UI.button(t, func() -> void: _slot(i, fresh, not d.is_empty()), 0); UI.grow(b); b.custom_minimum_size.y = 66; b.disabled = d.is_empty() and not fresh; row.add_child(b)
		if not fresh and not d.is_empty(): row.add_child(UI.button("Erase", func() -> void: _ask("Erase %s for good? This cannot be undone." % d.name, "Erase", func() -> void: SaveStore.erase(i); show_slots(false)), 90))
	v.add_child(UI.grow(Control.new(), true)); v.add_child(UI.button("Back", show_title, 150)); _focus(v)

func _slot(i: int, fresh: bool, full: bool) -> void:
	if not fresh: play.emit(i); return
	_c.slot = i
	if full: _ask("This page already holds a climber. Write over it when you begin?", "Write over it", show_intro)
	else: show_intro()

func _ask(q: String, yes: String, fn: Callable) -> void: var p := Panels.new(); add_child(p); p.set_anchors_and_offsets_preset(PRESET_FULL_RECT); p.theme = theme; p._box = MarginContainer.new(); p.add_child(p._box); p._confirm(q, yes, func() -> void: p.queue_free(); fn.call()); p.child_exiting_tree.connect(func(n: Node) -> void: if n is ColorRect and is_instance_valid(p): p.queue_free(); _focus.call_deferred(_main))

const INTRO := ["You remember a road, and rain, and somebody calling you by name.", "Then a door where no door should stand, and light behind it.", "A voice asked if you wanted something badly enough to climb for it.", "You said yes."]
func show_intro() -> void:
	_step = "intro"; var v := _fresh(90, 560); v.alignment = BoxContainer.ALIGNMENT_CENTER; var l := UI.label("", 31, UI.BONE, "lore", true); v.add_child(l); v.add_child(UI.gap(26)); var n := [0]; l.text = INTRO[0]
	var b := UI.button("Go on", func() -> void: pass, 170); b.pressed.connect(func() -> void:
		n[0] += 1
		if n[0] >= INTRO.size(): show_identity()
		else: l.text = INTRO[n[0]]; l.modulate.a = 0; l.create_tween().tween_property(l, "modulate:a", 1.0, .5))
	var h := UI.hbox(); v.add_child(h); h.add_child(b); h.add_child(UI.button("Skip", show_identity, 110)); h.add_child(UI.button("Back", show_slots.bind(true), 110)); _focus(v)

func _refresh_view() -> void: var w: String = Data.CLASSES[_c.cls].weapon; _view.show_char({"cls": _c.cls, "female": _c.female}, Data.WEAPONS[w].prop, _c.cls == "Knight"); _view.base = -.8 if _c.cls == "Ranger" else .30; _view.back(5.7 if _c.cls in ["Sentinel", "Mage"] else 4.9)

func show_identity() -> void:
	_step = "id"; var v := _window("Who is climbing?", "The Tower keeps a record of everyone who enters.", 980, 600); var h := UI.hbox(34); UI.grow(h, true); v.add_child(h); var l := UI.vbox(8); UI.grow(l); h.add_child(l); _view = UI.CharView.new(Vector2i(400, 440)); h.add_child(_view); _refresh_view()
	l.add_child(UI.label("Name", 20, UI.EMBER, "sys")); var e := LineEdit.new(); e.max_length = 18; e.text = _c.name; e.placeholder_text = "Your name"; e.text_changed.connect(func(t: String) -> void: _c.name = t); l.add_child(e); l.add_child(UI.button("Give me a name", func() -> void: _c.name = NAMES[randi() % NAMES.size()]; e.text = _c.name, 200)); var er := UI.label("", 18, UI.BAD); l.add_child(er)
	l.add_child(UI.label("Body", 20, UI.EMBER, "sys")); var bh := UI.hbox(); l.add_child(bh); var bs: Array = []
	for f in [false, true]:
		var b := UI.button("Female" if f else "Male", func() -> void: pass); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; bh.add_child(UI.grow(b)); bs.append(b)
		b.pressed.connect(func() -> void: _c.female = f; _refresh_view(); _mark(bs, 1 if f else 0))
	_mark(bs, 1 if _c.female else 0); l.add_child(UI.label("Appearance never changes how you fight.", 17, UI.DIM)); l.add_child(UI.grow(Control.new(), true)); var ft := UI.hbox(); l.add_child(ft)
	var go := func() -> void:
		_c.name = Game.clean_name(_c.name)
		if _c.name == "": er.text = "The record needs a name."; e.grab_focus()
		else: show_class()
	ft.add_child(UI.button("Choose a class", go, 190)); ft.add_child(UI.button("Back", show_slots.bind(true), 110)); e.text_submitted.connect(func(_x: String) -> void: go.call()); e.grab_focus.call_deferred()
func _mark(bs: Array, on: int) -> void:
	for i in bs.size():
		var b: Button = bs[i]
		if i == on: b.add_theme_stylebox_override("normal", UI.sb(Color(UI.EMBER, .18), UI.EMBER, 1, 9)); b.add_theme_color_override("font_color", UI.EMBER)
		else: b.remove_theme_stylebox_override("normal"); b.remove_theme_color_override("font_color")

## Classes on the left, the climber in the middle, what the choice means on the right.
func show_class() -> void:
	_step = "class"; var v := _window("Choose your class", "Your class decides your weapon, your stats and one lasting gift. Every class can learn every weapon later.", 1180, 640); var h := UI.hbox(22); UI.grow(h, true); v.add_child(h)
	var l := UI.vbox(7); l.custom_minimum_size.x = 250; h.add_child(l); _view = UI.CharView.new(Vector2i(420, 440)); UI.grow(_view); h.add_child(_view); var d := UI.vbox(9); d.custom_minimum_size.x = 360; h.add_child(d); var bs: Array = []; var ks: Array = []
	for k in Data.CLASSES:
		var c: Dictionary = Data.CLASSES[k]
		if c.get("secret", false) and not Game.secret("mage"):
			var q := UI.button("?????\nSomeone in the Tower remembers it", func() -> void: pass); q.disabled = true; q.focus_mode = FOCUS_NONE; q.add_theme_font_size_override("font_size", 15); l.add_child(q); continue
		var b := UI.button(k, func() -> void: pass); b.name = k; b.custom_minimum_size.y = 58; b.add_theme_font_size_override("font_size", 23); b.add_theme_font_override("font", UI.font("sys")); l.add_child(b); bs.append(b); ks.append(k)
		var sub := UI.label(Data.WEAPONS[c.weapon].name, 16, UI.DIM); sub.set_anchors_and_offsets_preset(PRESET_FULL_RECT); sub.offset_right = -14; sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; sub.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(sub)
	var pick := func(i: int) -> void:
		if _step != "class": return
		_c.cls = ks[i]; _mark(bs, i); _refresh_view(); _class_text(d); _play_preview()
	var now_ := maxi(0, ks.find(_c.cls))
	for i in bs.size():
		bs[i].pressed.connect(func() -> void: if _c.cls == ks[i]: show_diff() else: pick.call(i))     # a second press on the chosen class moves on
	pick.call(now_); bs[now_].grab_focus.call_deferred()
	var ft := UI.hbox(); v.add_child(ft); ft.add_child(UI.button("Choose a difficulty", show_diff, 220)); ft.add_child(UI.button("Back", show_identity, 110)); _link(l, ft)
func _class_text(d: VBoxContainer) -> void:
	UI.clear(d); var c: Dictionary = Data.CLASSES[_c.cls]; var w: Dictionary = Data.WEAPONS[c.weapon]
	d.add_child(UI.label(_c.cls, 40, UI.BONE, "display")); d.add_child(UI.label(c.blurb, 20, UI.STEEL, "ui", true)); d.add_child(UI.gap(2))
	d.add_child(UI.label("You arrive with", 20, UI.EMBER, "sys")); d.add_child(UI.label(w.name + (" and Kite Shield" if _c.cls == "Knight" else ""), 22, UI.BONE, "ui_bold")); d.add_child(UI.label(w.feel, 18, UI.DIM, "ui", true)); d.add_child(UI.gap(2))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 0); d.add_child(g)
	for k in ["str", "vit", "agi", "int", "dex", "def"]:
		var n: int = c.base[k]; var r := UI.hbox(10); r.custom_minimum_size.x = 158; g.add_child(r); r.add_child(UI.grow(UI.label(String(Data.ATTRS[k][0]).to_upper(), 25, UI.STEEL if n < 14 else UI.EMBER, "card"))); r.add_child(UI.label(str(n), 27, UI.EMBER if n >= 14 else (UI.BONE if n > 8 else UI.DIM), "card"))
	d.add_child(UI.gap(2)); d.add_child(UI.label("Gift", 20, UI.EMBER, "sys")); d.add_child(UI.label(c.trait, 19, UI.BONE, "ui", true))

func _play_preview() -> void:
	var r := _view.rig; var w: Dictionary = Data.WEAPONS[Data.CLASSES[_c.cls].weapon]
	while is_instance_valid(r) and is_inside_tree():
		await get_tree().create_timer(2.6).timeout
		if not is_instance_valid(r): return
		if w.prop == "w_staff": r.strike("ThrowR", [w.su + .1, .1, .5])
		elif w.light.is_empty(): r.play("BowAiming", 1.3, true)
		else: r.strike(w.light[0].clip, [w.su, w.ac, w.re])

func show_diff() -> void:
	_step = "diff"; var v := _window("Choose a difficulty", "You can change this at the Tower door, any time you are not inside.", 820, 600)
	var ks: Array = Data.MODES.filter(func(x: String) -> bool: return x != "Hell"); var bs: Array = []
	for i in ks.size():
		var k: String = ks[i]; var b := UI.button("%s\n%s" % [k, Data.DIFF[k].desc], func() -> void: _c.diff = k; _mark(bs, i)); b.add_theme_font_size_override("font_size", 19); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size.y = 76; v.add_child(b); bs.append(b)
	var at := maxi(0, ks.find(_c.diff)); _mark(bs, at); bs[at].grab_focus.call_deferred()
	v.add_child(UI.grow(Control.new(), true)); var ft := UI.hbox(); v.add_child(ft); ft.add_child(UI.button("Begin", func() -> void: Game.create(_c.slot, _c.name, _c.female, _c.cls, _c.diff); play.emit(_c.slot), 170)); ft.add_child(UI.button("Back", show_class, 110)); _link(v, ft)

func show_credits() -> void:
	_step = "credits"; var v := _window("Credits", "", 860, 620); var r := RichTextLabel.new(); r.bbcode_enabled = true; r.text = FileAccess.get_file_as_string("res://docs/credits.txt"); UI.grow(r, true); r.focus_mode = FOCUS_NONE; v.add_child(r); v.add_child(UI.button("Back", show_title, 150)); _focus(v)

## Test scenes. Only in a debug build, or a release started with: TowerEscape.exe -- --debug-menu
static func debug_on() -> bool: return OS.is_debug_build() or "--debug-menu" in OS.get_cmdline_user_args()
func show_debug() -> void:
	_step = "debug"; var v := _window("Debug", "Test scenes. Nothing here touches your climbers.", 760, 400)
	for q in ["laptop", "medium", "high"]: v.add_child(UI.button("Realistic street, %s quality" % q, func() -> void: SliceStreet.start = q; get_tree().change_scene_to_file("res://levels/slice_street.tscn"), 0))
	v.add_child(UI.grow(Control.new(), true)); v.add_child(UI.button("Back", show_title, 150)); _focus(v)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		match _step:
			"slots", "credits", "debug": show_title()
			"intro", "id": show_slots(true)
			"class": show_identity()
			"diff": show_class()
