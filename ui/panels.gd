class_name Panels
extends Control
## Modal screens. Every one closes with Pause or its own button and hands focus back.

signal closed
signal command(c: String, arg: Variant)

var kind := ""
var store := "mara"
var w: Floor1
var _box: Control
var _focus_after: Callable
var _hold := 0.0
var _hold_btn: Button
var tab := 0
var _who := ""; var _job := ""          ## who you are speaking with, or the job whose clue you are looking at
var _pick := ""
var _draft := {}
var _bind_wait := ""
var _bind_btn: Button
var _bind_pad := false

func open(k: String, world: Floor1 = null, arg: Variant = null) -> void:
	if k.begins_with("shop_"): store = k.substr(5); k = "shop"
	if k.begins_with("talk_"): _who = k.substr(5); k = "talk"
	if k.begins_with("road_"): _who = k.substr(5); k = "road"
	if k.begins_with("job_"): _who = ""; _job = k.substr(4); k = "talk"
	kind = k; w = world; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = UI.theme(); process_mode = PROCESS_MODE_ALWAYS
	add_child(UI.blur(.42))
	_box = MarginContainer.new(); _box.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _fit(); resized.connect(_fit); add_child(_box)
	_draft = {}; _build(arg); Game.notice.connect(_say); modulate.a = 0; create_tween().tween_property(self, "modulate:a", 1.0, .14)

## Windows keep a readable width on any screen instead of stretching across it.
func _fit() -> void:
	if _box == null: return
	var wide: float = {"lore": 900.0, "ascend": 860.0, "leave": 760.0, "death": 960.0, "names": 860.0, "guild": 860.0, "clear": 1100.0, "talk": 820.0, "rest": 760.0, "road": 860.0, "dice": 760.0, "board": 1040.0, "fine": 760.0, "cell": 760.0}.get(kind, 1220.0); var tall: float = {"lore": 600.0, "leave": 330.0, "ascend": 560.0, "names": 640.0, "talk": 560.0, "rest": 500.0, "dice": 540.0}.get(kind, 760.0); var vs := get_viewport_rect().size
	var mx := maxf(34.0, (vs.x - wide) / 2); var my := maxf(28.0, (vs.y - tall) / 2)
	for q in ["left", "right"]: _box.add_theme_constant_override("margin_" + q, int(mx))
	for q in ["top", "bottom"]: _box.add_theme_constant_override("margin_" + q, int(my))

func _build(arg: Variant = null) -> void:
	UI.clear(_box); _fit()
	match kind:
		"lore": _lore()
		"leave": _leave()
		"status": _status()
		"map": _map_page()
		"talk": _talk()
		"jobs": _jobs()
		"rest": _rest()
		"road": _road()
		"dice": _dice()
		"board": _board()
		"fine": _fine()
		"cell": _cell()
		"marks": _marks()
		"notes": _notes()
		"titles": _titles()
		"deeds": _deeds()
		"offer": _offer()
		"shop": _shop()
		"forge": _forge()
		"mirror": _mirror()
		"gate": _gate()
		"ascend": _ascend()
		"names": _names()
		"guild": _guild()
		"pause": _pause()
		"settings": _settings()
		"inventory": _inventory()
		"character": _character()
		"death": _death(arg)
		"clear": _clear(arg)
	_grab.call_deferred()

func _grab() -> void:
	if not is_inside_tree(): return
	var f := _first(_box)
	if f and get_viewport().gui_get_focus_owner() == null: f.grab_focus()
func _first(n: Node) -> Control:
	for c in n.get_children():
		if c is BaseButton and not c.disabled and c.visible and c.focus_mode != FOCUS_NONE or c is Slider: return c
		var r := _first(c)
		if r: return r
	return null

## The play display is hidden behind a menu, so a menu says its own messages.
var _note: Label
func _say(t: String, tone := "") -> void:
	if t == "" or not is_inside_tree(): return
	if is_instance_valid(_note): _note.get_parent().queue_free()
	var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.sb(Color(.02, .019, .018, .97), UI.EMBER, 1, 12)); b.mouse_filter = MOUSE_FILTER_IGNORE; add_child(b)
	_note = UI.label(t, 20, {"good": UI.GOOD, "bad": Color("ffb3a0"), "gold": UI.GOLD}.get(tone, UI.BONE), "ui_bold"); b.add_child(_note)
	b.set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE, 6); b.grow_horizontal = GROW_DIRECTION_BOTH
	var tw := b.create_tween(); tw.tween_interval(1.6 + t.length() * .04); tw.tween_property(b, "modulate:a", 0.0, .3); tw.tween_callback(b.queue_free)

func close() -> void: Sfx.ui("ui_click", -6); closed.emit(); queue_free()

func _unhandled_input(e: InputEvent) -> void:
	if _bind_wait != "": return
	for q in [["tab_prev", -1], ["tab_next", 1]]:
		if e.is_action_pressed(q[0]) and _turn(q[1]): get_viewport().set_input_as_handled(); return
	if (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B) and kind not in ["death", "clear", "offer"]:
		get_viewport().set_input_as_handled()
		if kind == "settings" and w: kind = "pause"; _build()
		elif kind == "lore": _lore_done()
		else: close()
	elif kind in STATUS and (e.is_action_pressed("inventory") and not (e is InputEventJoypadButton) or e.is_action_pressed("character") or e.is_action_pressed("map")): get_viewport().set_input_as_handled(); close()

func _input(e: InputEvent) -> void:
	if _bind_wait == "": return
	if _bind_pad:
		var pc := -1
		if e is InputEventJoypadButton and e.pressed: pc = e.button_index
		elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > .6: pc = 100 + e.axis
		elif e is InputEventKey and e.pressed: _bind_wait = ""; _bind_pad = false; get_viewport().set_input_as_handled(); _build(); return
		if pc < 0: return
		get_viewport().set_input_as_handled(); var ot := Settings.rebind_pad(_bind_wait, pc)
		if ot != "": Game.notice.emit("%s swapped to %s" % [Settings.PAD_LABEL.get(ot, Settings.ACTIONS.get(ot, [ot])[0]), Settings.pad_name(Settings.pad_code(ot))], "")
		_bind_wait = ""; _bind_pad = false; _build(); return
	if e is InputEventJoypadButton and e.pressed: _bind_wait = ""; get_viewport().set_input_as_handled(); _build(); return
	var c := 0
	if e is InputEventKey and e.pressed and not e.echo: c = e.physical_keycode if e.physical_keycode != 0 else e.keycode
	elif e is InputEventMouseButton and e.pressed: c = -e.button_index
	if c == 0: return
	get_viewport().set_input_as_handled()
	if c != KEY_ESCAPE or _bind_wait == "pause":
		var other := Settings.conflict(_bind_wait, c); Settings.rebind(_bind_wait, c)
		if other != "": Game.notice.emit("%s swapped to %s" % [Settings.ACTIONS[other][0], Settings.code_name(Settings.code(other))], "")
	_bind_wait = ""; _build()

const SET_TABS := ["Video", "Audio", "Camera", "Comfort", "Keyboard", "Controller"]
const STATUS := ["pause", "map", "jobs", "status", "inventory", "character", "marks", "notes", "titles", "deeds"]
const STATUS_NAME := ["Menu", "Map", "Errands", "Status", "Gear", "Arts", "Marks", "Field notes", "Titles", "Achievements"]
func _turn(d: int) -> bool:
	if kind == "settings": tab = wrapi(tab + d, 0, SET_TABS.size())
	elif kind in STATUS: kind = STATUS[wrapi(STATUS.find(kind) + d, 0, STATUS.size())]
	elif kind in ["shop", "forge"] and store in ["mara", "smith"]: kind = "forge" if kind == "shop" else "shop"
	else: return false
	Sfx.ui("ui_hover"); _build(); return true
## The right stick scrolls whatever list is open.
func _process(dt: float) -> void:
	if not Settings.using_pad: return
	var y := Input.get_joy_axis(Settings.pad_id, JOY_AXIS_RIGHT_Y)
	if absf(y) < .25: return
	var f := get_viewport().gui_get_focus_owner(); var best: ScrollContainer = null
	for s: ScrollContainer in _box.find_children("*", "ScrollContainer", true, false): if best == null or f and s.is_ancestor_of(f): best = s
	if best: best.scroll_vertical += int(y * 900 * dt)

func _head(t: String, sub := "", right := "") -> VBoxContainer:
	var win := UI.Win.new(24); _box.add_child(win); var v := UI.vbox(12); var side := w != null and (kind in STATUS or kind == "settings")
	if side: var row := UI.hbox(24); win.add_child(row); row.add_child(_side()); var ln := ColorRect.new(); ln.color = Color(UI.EMBER, .22); ln.custom_minimum_size.x = 1; row.add_child(ln); row.add_child(v); UI.grow(v)
	else: win.add_child(v)
	var h := UI.hbox(); v.add_child(h); h.add_child(UI.sys(t, 32) if side or kind in ["settings", "lore"] else UI.title(t, 42)); h.add_child(UI.grow(Control.new()))
	if right != "": var r := UI.label(right, 23, UI.GOLD, "sys"); r.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(r)
	if sub != "": v.add_child(UI.label(sub, 18, UI.DIM, "ui", true))
	v.add_child(UI.rule()); return v
## The climber's menu runs down the left of every page that belongs to them.
func _side() -> Control:
	var c := Game.cur(); var v := UI.vbox(3); v.custom_minimum_size.x = 194
	v.add_child(UI.label(c.name, 24, UI.BONE, "display")); v.add_child(UI.label("%s   Lv. %d" % [c.cls, c.level], 18, UI.EMBER, "sys")); v.add_child(UI.gap(8)); var turns := kind != "settings"
	if turns: var u := UI.hbox(); v.add_child(u); u.add_child(UI.Cap.new("tab_prev", 22)); u.add_child(UI.label("previous", 14, UI.DIM))
	for i in STATUS.size(): v.add_child(_nav(STATUS_NAME[i], STATUS[i]))
	v.add_child(_nav("Options", "settings"))
	if turns: var n := UI.hbox(); v.add_child(n); n.add_child(UI.Cap.new("tab_next", 22)); n.add_child(UI.label("next", 14, UI.DIM))
	v.add_child(UI.grow(Control.new(), true)); v.add_child(UI.label("%d gold" % (Game.profile.gold), 20, UI.GOLD, "sys")); if Game.in_trial(): v.add_child(UI.label("+%d pending" % Game.profile.trial.gain.gold, 16, UI.DIM))
	return v
func _nav(t: String, k: String) -> Button:
	var b := UI.button(t, func() -> void: kind = k; tab = 0; _build()); b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 31
	if k == kind: b.add_theme_color_override("font_color", UI.EMBER); b.add_theme_stylebox_override("normal", UI.sb(Color(UI.EMBER, .16), UI.EMBER, 3, 9, SIDE_LEFT))
	if k == "status" and Game.profile.points > 0: b.text += "   +%d" % Game.profile.points
	return b
func _foot(v: VBoxContainer, extra: Array = [], back := "Back") -> void:
	var h := UI.hbox(); v.add_child(h); for b in extra: h.add_child(b)
	h.add_child(UI.grow(Control.new())); h.add_child(UI.button(back, close, 150))
	_foot_nav.call_deferred(v.get_instance_id(), h.get_instance_id())
## Down from the lowest button leads to the footer. Goes by id, because the page may be gone again within the same frame.
func _foot_nav(vi: int, hi: int) -> void:
	var v := instance_from_id(vi) as Node; var h := instance_from_id(hi) as Node
	if v == null or h == null or not h.is_inside_tree(): return
	var go: Button = null
	for b in h.get_children(): if b is Button and not b.disabled: go = b; break
	var low: Control = null
	for b: Button in v.find_children("*", "Button", true, false):
		if h.is_ancestor_of(b) or b.focus_mode == FOCUS_NONE: continue
		if b.disabled: b.focus_mode = FOCUS_NONE if Settings.using_pad else b.focus_mode; continue
		if low == null or b.global_position.y > low.global_position.y: low = b
	if low and go: low.focus_neighbor_bottom = low.get_path_to(go)
func _again(err := "") -> void:
	if err != "": Sfx.ui("error", -8); Game.notice.emit(err, "bad"); _msg = err
	else: _msg = ""
	var path := NodePath(""); var f := get_viewport().gui_get_focus_owner(); var key := (f as Button).text if f is Button else ""
	_build(); if key != "": _refocus.call_deferred(key)
func _refocus(key: String) -> void: for b in _box.find_children("*", "Button", true, false): if (b as Button).text == key: b.grab_focus(); return
var _msg := ""

# ---------------------------------------------------------------- shop
func _price_row(id: String, text: String, sub: String, note := "") -> Button:
	var b := UI.button("", func() -> void: var e := Game.eat(id) if Data.MEALS.has(id) else Game.buy(id); (Sfx.ui("coin") if e == "" else null); _again(e)); b.custom_minimum_size.y = 62; b.text = ""; b.set_meta("id", id)
	var h := UI.hbox(); h.set_anchors_and_offsets_preset(PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h)
	var v := UI.vbox(0); v.size_flags_vertical = SIZE_SHRINK_CENTER; UI.grow(v); v.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(v); v.add_child(UI.label(text, 21, UI.BONE, "ui_bold")); v.add_child(UI.label(sub, 16, UI.DIM)); 
	if note != "": h.add_child(UI.label(note, 15, UI.STEEL))
	var p: int = Data.MEALS[id].price if Data.MEALS.has(id) else Game.price_of(id); h.add_child(UI.label("%d gold" % p, 20, UI.GOLD if p <= Game.profile.gold else UI.BAD, "ui_bold")); for c in h.get_children(): c.mouse_filter = MOUSE_FILTER_IGNORE; c.size_flags_vertical = SIZE_SHRINK_CENTER
	return b

func _shop() -> void:
	var st: Dictionary = Data.STORES[store]; var v := _head(st.name, st.sub, "%d gold" % Game.profile.gold); var h := UI.hbox(28); UI.grow(h, true); v.add_child(h); var cols: Array = []
	if st.get("w", false):
		var l := UI.vbox(6); cols.append(l); l.add_child(UI.label("Weapons", 24, UI.EMBER, "sys")); var rec: String = Data.CLASSES[Game.profile.cls].weapon
		for id in Game.weapons(): var x: Dictionary = Data.WEAPONS[id]; l.add_child(_price_row(id, x.name, "%s  %d damage, %s m" % [x.feel, x.dmg, str(x.reach)], "Suits a %s" % Game.profile.cls if id == rec else ("Owned" if _owns(id) else "")))
	if st.get("a", false) or st.get("p", false):
		var r := UI.vbox(6); cols.append(r)
		if st.get("a", false):
			r.add_child(UI.label("Armor", 24, UI.EMBER, "sys")); for id in ["shield", "head", "chest", "legs", "boots"]: var x: Dictionary = Data.ITEMS[id]; r.add_child(_price_row(id, x.name, x.get("desc", "+%d armor" % x.get("armor", 0)), "Owned" if _owns(id) else ""))
		if st.get("p", false):
			r.add_child(UI.label("Potions", 24, UI.EMBER, "sys")); for id in Data.POTION_ORDER: r.add_child(_price_row(id, Data.POTIONS[id].name, Data.POTIONS[id].desc, "Carrying %d" % Game.profile.potions[id]))
	if st.get("m", false):
		var m := UI.vbox(6); cols.append(m); m.add_child(UI.label("On the board today", 24, UI.EMBER, "sys")); for id in Data.MEALS: if Data.MEALS[id].at == store: m.add_child(_price_row(id, Data.MEALS[id].name, Data.MEALS[id].desc, "Eaten" if Game.profile.meal == id else ""))
	for c in cols: h.add_child(UI.scroll(c))
	if cols.size() == 1: h.add_child(_keeper(st))
	var ex := [UI.button("Sell and repair", func() -> void: kind = "forge"; _build(), 190)] if st.get("w", false) else []
	if KEEPERS.has(store) and w is Town: ex.append(_word_with(KEEPERS[store]))
	if w is FarCity and w.keepers.has(store): ex.append(_word_with(w.keepers[store]))
	_foot(v, ex, "Done")
const KEEPERS := {"mara": "Mara", "smith": "Brannoch Vey", "armor": "Wren Hale", "potion": "Odile", "bakery": "Pell", "inn": "Tam Orrel", "guild": "Registrar Voss"}
## The people behind the counters are busy, so you ask for a word from the counter. A gold star says they want one with you.
func _word_with(who: String) -> Button:
	var b := UI.button(("★ " if Jobs.with(who) != "" else "") + "A word with " + who.get_slice(" ", 1 if who.begins_with("Registrar") else 0), func() -> void: _who = who; _job = ""; kind = "talk"; _build(), 210)
	if Jobs.with(who) != "": b.add_theme_color_override("font_color", UI.GOLD)
	return b

# ---------------------------------------------------------------- errands: talking, the list, a bed for the night
func _talk() -> void:
	var id := _job if _job != "" else Jobs.with(_who)
	if id == "" or _job != "" and not Jobs.step(id).has("find"): # nothing to settle: a few words
		var v0 := _head(_who if _who != "" else "Nothing more here", ""); var ln: Array = Folk.sky(_who, (w as Town).hours if w is Town else null) + Jobs.remember(_who) + Folk.lines(_who, int(Game.profile.highest)); v0.add_child(UI.grow(UI.label(ln[_talk_n % ln.size()] if not ln.is_empty() else "You have seen what there is to see.", 25, UI.BONE, "lore", true), true)); _talk_n += 1
		_foot(v0, [UI.button("Go on", _build, 130)] if ln.size() > 1 else [], "Goodbye"); return
	var s := Jobs.step(id); var v := _head(s.get("at", Jobs.LIST[id].name), Jobs.LIST[id].name if s.has("at") else ""); v.add_child(UI.scroll(UI.label(s.say, 24, UI.BONE, "lore", true)))
	for i in s.opts.size():
		var o: Array = s.opts[i]; var b := UI.button(o[0], func() -> void: _chose(id, i)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not Jobs.can(o); v.add_child(b)
var _talk_n := 0
func _chose(id: String, i: int) -> void:
	var last: String = Jobs.step(id).opts[i][1]; var first := Jobs.state(id) == ""; var r := Jobs.choose(id, i)
	if last == "": close(); return
	if w is Town or w is FarCity: w.jobs_changed()
	if r.is_empty():
		close(); Game.notice.emit(("New errand: " if first else "") + Jobs.step(id).goal, "gold" if first else ""); return
	Sfx.ui("confirm"); UI.clear(_box); var v := _head(r[0] if r[0] != "" else Jobs.LIST[id].name, Jobs.LIST[id].name if r[0] != "" else ""); v.add_child(UI.scroll(UI.label(r[1], 24, UI.BONE, "lore", true))); v.add_child(UI.label("+%d gold.   The city will remember this." % r[2], 19, UI.GOLD, "sys")); _foot(v, [], "Goodbye"); _grab.call_deferred()
func _jobs() -> void:
	var v := _head("Errands", "Small things people in Aldermere have asked of you. Nobody is counting. Everybody remembers.", "%d done" % Jobs.done_count()); var l := UI.vbox(9); var now := Jobs.current()
	if now.is_empty(): l.add_child(UI.label("Nothing on your mind. People who want a word have a small gold mark over them.", 21, UI.DIM, "ui", true))
	for id: String in now:
		var on: bool = Jobs.tracked() == id; var row := UI.hbox(16); l.add_child(row); var t := UI.vbox(2); UI.grow(t); row.add_child(t); t.add_child(UI.label(Jobs.LIST[id].name, 23, UI.GOLD if on else UI.BONE, "ui_bold")); t.add_child(UI.label(Jobs.step(id).goal, 18, UI.DIM, "ui", true))
		row.add_child(UI.button("Following" if on else "Follow", func() -> void: Game.profile.story["track"] = "" if on else id; Game.save(); if w is Town or w is FarCity: w.jobs_changed(); _again(), 150))
	if Jobs.done_count() > 0:
		l.add_child(UI.rule()); l.add_child(UI.label("Settled", 21, UI.EMBER, "sys")); for id: String in Jobs.LIST: if Jobs.over(id): l.add_child(UI.label("%s   ·   %s" % [Jobs.LIST[id].name, Jobs.LIST[id].from], 18, UI.DIM, "ui", true))
	v.add_child(UI.scroll(l)); _foot(v)
## Dice with Tam: every throw climbs that many floors, a one and you fall. Then he throws.
var _climb := -1; var _stake := 0; var _said := ""; var _last_die := 0
const DAY_LIMIT := 100                ## Tam stops playing for the day when he is this far down
func _dice() -> void:
	var b := Pastimes.book(); var day := (w as Town).hours.day; var won: Array = b.get("dice", [day, 0]); if int(won[0]) != day: won = [day, 0]
	var v := _head("Climb and Fall", "Throw as often as you dare. Each throw climbs that many floors. A one, and you fall. Then Tam throws, and he keeps it if you are level.", "%d gold" % Game.profile.gold); var c := UI.vbox(12); UI.grow(c, true); c.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(c)
	if _said != "": var sl := UI.label(_said, 24, UI.BONE, "lore", true); sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(sl)
	if _climb >= 0:
		var n := UI.label("Floor %d" % _climb, 54, UI.GOLD, "display"); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(n); var row := UI.hbox(14); row.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(row); row.add_child(UI.button("Throw", _throw, 190)); var st := UI.button("Stop here", _stand, 190); st.disabled = _climb == 0; row.add_child(st)
	elif int(won[1]) >= DAY_LIMIT: c.add_child(UI.label("Tam puts the dice in his apron. \"Tomorrow,\" he says. \"I have a roof to keep up.\"", 22, UI.DIM, "lore", true))
	else:
		var row := UI.hbox(14); row.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(row)
		for s in [5, 10, 25]: var q := UI.button("Stake %d gold" % s, func() -> void: _stake = s; _climb = 0; _said = "Your throw."; _build(), 180); q.disabled = int(Game.profile.gold) < s; row.add_child(q)
	_foot(v, [], "Leave the table")
func _throw() -> void:
	var d := randi_range(1, 6); Sfx.ui("ui_click", 0)
	if d == 1: _said = "A one. You fall from floor %d." % _climb if _climb > 0 else "A one, straight away."; _climb = 0; _finish()
	else: _climb += d; _said = "A %s." % ["", "one", "two", "three", "four", "five", "six"][d]; _build()
func _stand() -> void: _said = "You stop at floor %d." % _climb; _finish()
func _finish() -> void:
	var him := Pastimes.tam(func() -> int: return randi_range(1, 6)); var g := Pastimes.settle(_climb, him, _stake); _pay(g, _said + ("  Tam falls." if him == 0 else "  Tam stops at floor %d." % him) + ("  You win %d gold." % g if g > 0 else ("  Nobody wins." if g == 0 else "  He takes the %d gold." % _stake)))
func _pay(g: int, said: String) -> void:
	var b := Pastimes.book(); var day := (w as Town).hours.day; var won: Array = b.get("dice", [day, 0]); if int(won[0]) != day: won = [day, 0]
	b["dice"] = [day, int(won[1]) + g]; Game.profile.gold = maxi(0, int(Game.profile.gold) + g); Game.changed.emit(); Game.save(); if g > 0: Sfx.ui("coin")
	_climb = -1; _said = said; _build()
func _fine() -> void:
	var t := w as Town; var again := int(Game.profile.story.get("cells", 0)) > 0; var v := _head("The City Watch", ""); v.add_child(UI.scroll(UI.label("\"%s There are children here, and washing. It is %d gold, or it is a night with us. The beds are not bad.\"" % ["You again." if again else "All right, climber, that is enough.", WatchHouse.COST], 24, UI.BONE, "lore", true)))
	var pay := UI.button("Pay the fine.  (%d gold)" % WatchHouse.COST, func() -> void: Game.profile.gold = int(Game.profile.gold) - WatchHouse.COST; Game.changed.emit(); Game.save(); Sfx.ui("coin"); close(); Game.notice.emit("Fined %d gold. It goes towards the washing." % WatchHouse.COST, "")); pay.disabled = int(Game.profile.gold) < WatchHouse.COST; pay.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(pay)
	var go := UI.button("Go along quietly.", func() -> void: t.cells(); kind = "cell"; _build()); go.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(go)
func _cell(answer := -1) -> void:
	var c := WatchHouse.cell(int(Game.profile.story.get("cells", 1)) - 1); var v := _head(c[0], "The cells, some time after midnight"); v.add_child(UI.scroll(UI.label(c[1] if answer < 0 else c[2][answer][1], 24, UI.BONE, "lore", true)))
	if answer < 0: for i in c[2].size(): var b := UI.button(c[2][i][0], func() -> void: UI.clear(_box); _cell(i); _grab.call_deferred()); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(b)
	else: _foot(v, [], "Morning")
func _board() -> void:
	var v := _head("Notices", "Pinned up by whoever had a pin. New ones every day.", ""); var two := UI.hbox(26); UI.grow(two); var cols := [UI.vbox(16), UI.vbox(16)]; for c in cols: UI.grow(c); two.add_child(c)
	var all := []; for n in Notices.about(Game.profile): all.append([n])
	all.append_array(Notices.up_on((w as Town).hours.day)); var k := 0
	for th: Array in all:
		var c: VBoxContainer = cols[k % 2]; k += 1; var card := PanelContainer.new(); card.add_theme_stylebox_override("panel", UI.sb(Color(.95, .91, .80, .96), Color(.45, .33, .18), 1, 14)); c.add_child(card); var b := UI.vbox(4); card.add_child(b)
		for i in th.size():
			if i > 0: var r := ColorRect.new(); r.color = Color(.45, .33, .18, .35); r.custom_minimum_size.y = 1; b.add_child(r)
			b.add_child(UI.label(th[i][0], 21, Color(.32, .13, .07), "ui_bold", true)); b.add_child(UI.label(th[i][1], 18, Color(.16, .12, .08), "ui", true)); var s := UI.label(th[i][2], 17, Color(.36, .28, .18), "lore"); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(s)
	v.add_child(UI.scroll(two)); _foot(v)
func _rest() -> void:
	var t: Variant = w; var at_home := w is Town; var v := _head("The Last Lantern" if at_home else String(w.bed[0]), "A narrow room, a clean blanket, a window on the Tower. The Guild pays for climbers' beds." if at_home else String(w.bed[1]), Hours.words(t.hours.h)); v.add_child(UI.label("Sleep until when?", 22, UI.BONE)); var g := UI.vbox(8); v.add_child(UI.grow(g, true))
	for q in [["First light", 6.5], ["Mid-morning", 10.0], ["Late afternoon", 16.5], ["Dusk", 18.8], ["Deep night", 23.0]]: g.add_child(UI.button(q[0], func() -> void: t.sleep_until(q[1]); close()))
	_foot(v, [], "Not now")
## The road to somewhere else: what is there, and how long it takes.
func _road() -> void:
	var home := _who == ""; var id := _who if not home else Roads.here(); var c: Dictionary = Roads.CITY[id]; var ok_ := home or Roads.open_to(id)
	var v := _head(c.road, "To %s   ·   %d hours on foot" % ["Aldermere" if home else c.name, int(c.hours)], Hours.words(float(Game.profile.story.get("hour", 10.0))))
	v.add_child(UI.scroll(UI.label(("The same road, the other way. You can see the Tower for most of it." if home else c.say) if ok_ else c.closed, 24, UI.BONE, "lore", true)))
	if not ok_: v.add_child(UI.label("Opens when you have cleared Floor %d.   You have cleared %d." % [c.need, int(Game.profile.highest)], 19, UI.DIM, "ui", true))
	_foot(v, [UI.button("Set out", func() -> void: w.hours.keep(); w.hours.hold = true; Roads.go(_who); w.hours.h = float(Game.profile.story.hour); w.hours.day = int(Game.profile.story.day); command.emit("hub", null), 160)] if ok_ else [], "Not today")
## Shops with one shelf use the other half to show what the purchase would change.
func _keeper(st: Dictionary) -> Control:
	var q := UI.vbox(9); UI.grow(q); q.add_child(UI.label("You, now", 24, UI.EMBER, "sys")); var s := Game.stats(); q.add_child(_row("Maximum HP", "%.0f" % s.max_hp)); q.add_child(_row("Maximum MP", "%.0f" % s.max_mp)); q.add_child(_row("Physical damage reduction", "%.0f%%" % (100 - 100 * Rules.armor_mult(s.armor)))); q.add_child(_row("Magical damage reduction", "%.0f%%" % (100 - 100 * Rules.armor_mult(s.ward))))
	q.add_child(_row("In hand", Game.item_name(Game.equipped("main")) if not Game.equipped("main").is_empty() else "Nothing")); q.add_child(_row("Meal", Data.MEALS[Game.profile.meal].name if Game.profile.meal != "" else "None"))
	if st.get("m", false): q.add_child(UI.label("A meal lasts until your next climb ends, however it ends.", 17, UI.DIM, "ui", true))
	return q

## The guild keeps score so that you do not have to.
func _guild() -> void:
	var v := _head("The Climbers' Guild", "Every climb is entered in the ledger. The ink is very good.", Game.profile.name); var l := UI.vbox(8); UI.grow(l, true); v.add_child(l); l.add_child(_row("Highest floor cleared", "%d of 100" % int(Game.profile.highest), UI.GOLD, 22)); l.add_child(_row("Falls", str(int(Game.profile.deaths)), UI.BONE, 22)); l.add_child(_row("Titles held", str(Game.profile.titles.size()), UI.BONE, 22)); l.add_child(UI.rule()); l.add_child(UI.label("Floor 1", 24, UI.EMBER, "sys"))
	for md in Game.modes():
		var k: String = "1:" + md; var c: Dictionary = Game.profile.clears.get(k, {}); var rk: String = Game.profile.ranks.get(k, "D")
		l.add_child(_row(md, "not yet cleared" if c.is_empty() else "Rank %s    %d:%02d    %d %s%s" % [rk, int(c.best) / 60, int(c.best) % 60, c.n, "time" if c.n == 1 else "times", "    untouched" if c.flawless else ""], UI.DIM if c.is_empty() else RANK_COL[rk], 21))
	if Game.profile.story.get("tamsin", "") == "robbed": l.add_child(UI.rule()); l.add_child(UI.label("A note is pinned beside your line: \"A woman came asking for you, by your gear and not your name. She did not leave a message. She left a look.\"", 19, UI.STEEL, "lore", true))
	_foot(v, [_word_with("Registrar Voss")] if w is Town else [])
func _owns(id: String) -> bool:
	for it in Game.profile.inv: if it.id == id: return true
	return false

func _forge() -> void:
	var v := _head("The Forge", "Worn gear loses three tenths of its strength at zero. It never breaks for good.", "%d gold" % Game.profile.gold); var l := UI.vbox(6)
	if Game.profile.inv.is_empty(): l.add_child(UI.label("You own nothing yet.", 20, UI.DIM))
	for it in Game.profile.inv: var row := UI.hbox(); l.add_child(row); row.add_child(UI.grow(UI.label(Game.item_name(it), 21, Data.RARITY_COL[it.rar], "ui_bold"))); row.add_child(UI.label("%s%d%% condition" % ["Equipped   " if it.uid in Game.profile.equip.values() else "", roundi(it.dur)], 18, UI.DIM)); var s := UI.button("Sell for %d" % Game.sell_value(it), func() -> void: _confirm("Sell %s for %d gold?" % [Game.item_name(it), Game.sell_value(it)], "Sell it", func() -> void: _again(Game.sell(it.uid))), 150); s.disabled = it.id == "practice" or it.get("bound", false); row.add_child(s)
	if Game.profile.claim.size() > 0: l.add_child(UI.button("Take %d items from the claim chest" % Game.profile.claim.size(), func() -> void: Game.claim_all(); _again()))
	v.add_child(UI.scroll(l)); var c := Game.repair_cost(); var b := UI.button("Repair everything for %d gold" % c if c else "Everything is in good repair", func() -> void: _again(Game.repair_all()), 320); b.disabled = c == 0; _foot(v, [b, UI.button("Buy", func() -> void: kind = "shop"; _build(), 110)])

func _confirm(q: String, yes: String, fn: Callable) -> void:
	var d := ColorRect.new(); d.color = Color(0, 0, 0, .65); d.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(d); var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); d.add_child(c); var p := UI.Win.new(24); p.glass = .98; c.add_child(p); var v := UI.vbox(16); v.custom_minimum_size.x = 440; p.add_child(v); v.add_child(UI.label(q, 22, UI.BONE, "ui", true)); var h := UI.hbox(); v.add_child(h)
	var n := UI.button("Keep things as they are", func() -> void: d.queue_free(); _grab.call_deferred(), 210); h.add_child(n); h.add_child(UI.button(yes, func() -> void: d.queue_free(); fn.call(), 150)); n.grab_focus.call_deferred()
	# a controller must not wander off to the buttons behind the question
	var y: Button = h.get_child(1)
	for pr: Array in [[n, y], [y, n]]:
		for s in ["focus_neighbor_left", "focus_neighbor_right", "focus_neighbor_top", "focus_neighbor_bottom", "focus_next", "focus_previous"]: pr[0].set(s, pr[0].get_path_to(pr[1]))

# ---------------------------------------------------------------- mirror: attributes and titles
func _mirror() -> void:
	var left: int = Game.profile.points; for k in _draft: left -= _draft[k]
	var v := _head("The Mirror", "It shows what you have become. You may ask for your strengths back at any time.", "%d points" % left); var h := UI.hbox(36); UI.grow(h, true); v.add_child(h)
	var l := UI.vbox(8); UI.grow(l); h.add_child(l); l.add_child(UI.label("Strengths", 24, UI.EMBER, "sys"))
	for k in Data.ATTRS:
		var row := UI.hbox(); l.add_child(row); var t := UI.vbox(0); UI.grow(t); row.add_child(t); t.add_child(UI.label(Data.ATTRS[k][0], 21, UI.BONE, "ui_bold")); t.add_child(UI.label(Data.ATTRS[k][1] + " per point", 16, UI.DIM))
		var mn := UI.button("−", func() -> void: _draft[k] = _draft.get(k, 0) - 1; _again(), 44); mn.disabled = _draft.get(k, 0) <= 0; mn.name = "m" + k; row.add_child(mn); var val: int = Game.attr(k) + _draft.get(k, 0); var n := UI.label(str(val), 24, UI.GOLD if _draft.get(k, 0) > 0 else UI.BONE, "ui_bold"); n.custom_minimum_size.x = 44; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; row.add_child(n)
		var pl := UI.button("+", func() -> void: _draft[k] = _draft.get(k, 0) + 1; _again(), 44); pl.disabled = left <= 0; row.add_child(pl)
	var r := UI.vbox(8); UI.grow(r); h.add_child(r); r.add_child(UI.label("Titles   %d of %d worn on %s" % [Game.profile.eq_titles.size(), Game.title_slots(), Game.profile.difficulty], 24, UI.EMBER, "sys")); var tl := UI.vbox(6)
	for id in Data.TITLES:
		if Data.TITLES[id].get("secret", false) and id not in Game.profile.titles: continue
		var d: Dictionary = Data.TITLES[id]; var own: bool = id in Game.profile.titles; var on: bool = id in Game.profile.eq_titles; var b := UI.button("%s%s\n%s" % ["● " if on else ("○ " if own else ""), d.name, d.desc if own else d.src], func() -> void: _again(Game.toggle_title(id))); b.disabled = not own; b.add_theme_font_size_override("font_size", 18); tl.add_child(b)
	r.add_child(UI.scroll(tl)); var used := 0; for k in _draft: used += _draft[k]
	var ok := UI.button("Set these strengths", func() -> void: var e := Game.allocate(_draft); _draft = {}; w.player.refresh_stats(true) if w else null; _again(e), 220); ok.disabled = used == 0; var spent := 0; for k in Game.profile.attr: spent += Game.profile.attr[k]
	var rs := UI.button("Ask for them back", func() -> void: Game.respec(); _draft = {}; w.player.refresh_stats(true) if w else null; _again(), 200); rs.disabled = spent == 0; _foot(v, [ok, rs])

# ---------------------------------------------------------------- trial gate
func _gate() -> void:
	var v := _head("The Tower Door", "Choose how the Tower will treat you."); var h := UI.hbox(30); UI.grow(h, true); v.add_child(h); var l := UI.vbox(6); l.custom_minimum_size.x = 260; h.add_child(l); var m: String = Game.profile.difficulty
	var fl := clampi(int(Game.profile.floor), 1, Game.top_floor()); var fr := UI.hbox(6); l.add_child(fr)
	var dn := UI.button("‹", func() -> void: Game.set_floor(fl - 1); _again(), 44); dn.disabled = fl <= 1; fr.add_child(dn); var fn := UI.label("Floor %d" % fl, 26, UI.EMBER, "sys"); fn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UI.grow(fn); fr.add_child(fn)
	fr.visible = Game.top_floor() > 1
	var upb := UI.button("›", func() -> void: Game.set_floor(fl + 1); _again(), 44); upb.disabled = fl >= Game.top_floor(); fr.add_child(upb); l.add_child(UI.label(Floors.title(fl), 19, UI.DIM, "lore", true)); l.add_child(UI.gap(6))
	for k in Game.modes(): var c: Dictionary = Game.profile.clears.get("%d:%s" % [fl, k], {}); var b := UI.button(("● " if k == m else "○ ") + k + ("   cleared" if not c.is_empty() else "") + (" flawless" if c.get("flawless", false) else ""), func() -> void: Game.set_difficulty(k); w.mode = k; _again()); l.add_child(b)
	var r := UI.vbox(12); UI.grow(r); h.add_child(r); var d: Dictionary = Data.DIFF[m]; r.add_child(UI.label(m, 40, UI.EMBER, "sys")); r.add_child(UI.label(d.desc if fl == 1 else "%s  %s" % ["Three lives." if d.lives > 1 else "One life.", Floors.get_floor(fl).hint], 21, UI.BONE, "ui", true))
	if fl == 1 and Data.WATCH_LINE.has(m): r.add_child(UI.label("On duty: " + Data.WATCH_LINE[m], 21, UI.GOLD, "ui", true))
	r.add_child(UI.label("%d %s   ·   %d points per level   ·   %d title slots" % [d.lives, "lives" if d.lives > 1 else "life", d.points, d.titles], 20, UI.STEEL)); r.add_child(UI.label("The Warden is worth %d XP and %d gold, and guards %s gear." % [int(d.xp * (1.0 + .1 * (fl - 1))), int(d.gold * (1.0 + .1 * (fl - 1))), Data.RARITY[d.rarity].to_lower()], 20, UI.BONE, "ui", true)); r.add_child(UI.rule())
	r.add_child(UI.label("Your gear and supplies are recorded as you enter. Everything you gain inside stays pending until you ascend. Die or leave, and the climb's gains are lost." if d.lives == 1 else "Your gear and supplies are recorded as you enter. Everything you gain inside stays pending until you ascend. Fall, and you return to the last cleared room with one life fewer. Lose all three, and the climb's gains are lost.", 20, UI.DIM, "ui", true))
	var eq := Game.equipped("main"); if eq.is_empty() or eq.id == "practice": r.add_child(UI.label("You are carrying no weapon. Mara and the smith sell five kinds.", 20, UI.BAD, "ui_bold", true))
	elif Game.profile.potions.health == 0: r.add_child(UI.label("You are carrying no health potions.", 20, UI.GOLD, "ui", true))
	var go := UI.button("Enter the Tower on %s" % m, func() -> void: command.emit("begin", null); closed.emit(); queue_free(), 280); _foot(v, [go], "Not yet")

func _leave() -> void:
	var g: Dictionary = Game.profile.trial.gain; var v := _head("Leave the Tower", "The door behind you still opens."); var l := UI.vbox(10); UI.grow(l, true); v.add_child(l); l.add_child(UI.label("Walk out now and this climb is over." + (" You lose %d XP and %d gold pending." % [g.xp, g.gold] if g.xp + g.gold > 0 else " You have gained nothing yet, so nothing is lost."), 22, UI.BONE, "ui", true))
	_foot(v, [UI.button("Stay and climb", close, 190), UI.button("Leave for town", func() -> void: command.emit("abandon", null); queue_free(), 190)], "Back")

func _ascend() -> void:
	var g: Dictionary = Game.profile.trial.gain; var v := _head("Ascend", "The lift waits. What you carry becomes yours."); var l := UI.vbox(8); UI.grow(l, true); v.add_child(l)
	l.add_child(UI.label("%d XP and %d gold" % [g.xp, g.gold], 26, UI.GOLD, "ui_bold")); l.add_child(UI.label("%d enemies defeated" % g.kills, 20)); for i in g.items: l.add_child(UI.label(i, 20, UI.STEEL))
	for i in g.found: l.add_child(UI.label("Found: " + i, 20, UI.GOOD))
	l.add_child(UI.label("Untouched from gate to exit. The Tower noticed." if Game.profile.trial.flawless else "You bled on the way up. It heals.", 21, UI.EMBER if Game.profile.trial.flawless else UI.DIM, "lore")); if Game.trial_floor() == 1 and Game.profile.trial.gain.found.is_empty() and "f1_cells" not in Game.cur().found: l.add_child(UI.label("Something behind the barrels in the hall was never seen.", 19, UI.DIM, "lore"))
	_foot(v, [UI.button("Ascend and keep it all", func() -> void: command.emit("ascend", null); queue_free(), 260)], "Stay a moment")

var _res: Variant = null
## The Tower holds out three things. You have one hand free.
func _offer() -> void:
	Sfx.ui("bell_far", -4); var v := _head("Take one", "The Tower holds out three things. It has never explained why three."); var h := UI.hbox(22); UI.grow(h, true); v.add_child(h); var o: Array = Game.profile.offer
	for i in o.size():
		var d: Dictionary = o[i]; var b := UI.button("", func() -> void: var n := Game.take_offer(i); Sfx.ui("confirm"); Game.notice.emit("Taken: %s" % n, "gold"); if _res != null: kind = "clear"; _build(_res) else: close()); b.set_meta("offer", i); UI.grow(b, true); b.custom_minimum_size = Vector2(260, 300); h.add_child(b)
		var c := UI.vbox(14); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 22); c.alignment = BoxContainer.ALIGNMENT_CENTER; c.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(c); var col: Color = Data.RARITY_COL[int(d.rar)] if d.kind == "item" else UI.GOLD
		for q in [[["A weapon" if Data.WEAPONS.has(d.get("id", "")) else "Something to wear", "Yourself", "Supplies"][["item", "points", "supplies"].find(d.kind)], 18, UI.DIM, "sys"], [d.name, 32, col, "display"], [d.desc, 19, UI.BONE, "ui"]]: var l := UI.label(q[0], q[1], q[2], q[3], true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(l)
	v.add_child(UI.label("The other two go back.", 18, UI.DIM, "lore"))

func _clear(r: Variant) -> void:
	_res = r
	Sfx.ui("title"); var v := _head("Floor %d cleared" % r.floor, "%s   ·   %d:%02d" % [r.mode, int(r.time) / 60, int(r.time) % 60]); var h := UI.hbox(50); UI.grow(h, true); v.add_child(h); var c := CenterContainer.new(); h.add_child(c); var ring := UI.Ring.new(); ring.custom_minimum_size = Vector2(300, 300); ring.lit = 1; ring.width = 6; ring.frac = 0; c.add_child(ring); var rk := UI.vbox(0); rk.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(rk); var rl := UI.label(r.rank, 128, RANK_COL[r.rank], "display"); rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rk.add_child(rl); var rs := UI.label("the Tower's verdict", 17, UI.DIM, "lore"); rs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rk.add_child(rs); ring.create_tween().tween_method(func(f: float) -> void: ring.frac = f; ring.queue_redraw(), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_CUBIC)
	var l := UI.vbox(8); h.add_child(UI.scroll(l)); l.add_child(UI.label("XP +%d   Level %d%s" % [r.xp, r.level0, " → %d" % r.level1 if r.level1 > r.level0 else ""], 25, UI.BONE, "ui_bold")); if r.points > 0: l.add_child(UI.label("%d points to spend on your status card" % r.points, 21, UI.GOLD))
	l.add_child(UI.label("%d of %d XP toward level %d" % [r.xp_now, r.xp_need, r.level1 + 1], 18, UI.DIM)); l.add_child(UI.label("Gold +%d   %d → %d" % [r.gold, r.gold0, r.gold1], 23, UI.GOLD, "ui_bold")); for i in r["items"]: l.add_child(UI.label(i, 20, UI.STEEL))
	for i in r.found: l.add_child(UI.label("Found: " + i, 20, UI.GOOD))
	for t in r.get("feats", []): l.add_child(UI.label("Achievement: %s%s" % [Deeds.LIST[t].name, "   (title: %s)" % Data.TITLES[Deeds.LIST[t].title].name if Deeds.LIST[t].has("title") else ""], 20, UI.EMBER, "ui", true))
	for t in r.titles: l.add_child(UI.label("Title: %s   %s" % [Data.TITLES[t].name, Data.TITLES[t].desc], 21, UI.EMBER, "ui_bold", true))
	if r.spell: l.add_child(UI.label("Ember Lance learned. 12 MP, 22 damage and a burn.", 21, UI.EMBER, "ui_bold"))
	l.add_child(_row("Wounds taken", "None" if r.flawless else "%.0f" % r.hurt))
	if r.get("omen", false): l.add_child(UI.label("Somewhere past the trial gate, something has started knocking.", 22, Color("c8402c"), "lore", true)); Sfx.ui("bell_far")
	elif r.flawless: l.add_child(UI.label("Flawless. Not one mark on you. Far above, something writes that down.", 22, UI.GOLD, "lore", true))
	var last: bool = r.floor >= Floors.count(); l.add_child(UI.gap(8)); l.add_child(UI.label("The lift stops here. The floors above are still being built." if last else "Above: Floor %d, %s." % [r.floor + 1, Floors.title(r.floor + 1)], 18, UI.DIM, "ui", true)); var f := UI.hbox(); v.add_child(f)
	if not Game.profile.offer.is_empty(): f.add_child(UI.button("Choose your reward", func() -> void: kind = "offer"; _build(), 280)); return
	if not last: f.add_child(UI.button("Climb to Floor %d" % (r.floor + 1), func() -> void: command.emit("climb", null); queue_free(), 240))
	f.add_child(UI.button("Return to town", func() -> void: command.emit("hub", null); queue_free(), 240)); f.add_child(UI.button("Title screen", func() -> void: command.emit("title", null); queue_free(), 170))

func _death(r: Variant) -> void:
	var back: bool = r.result == "respawn"; var v := _head("You fall" if back else "Your climb ends", "Another scratch beside your name."); var l := UI.vbox(10); UI.grow(l, true); v.add_child(l); l.add_child(UI.label("Felled by: %s" % r.cause, 24, UI.BAD, "ui_bold"))
	if back: l.add_child(UI.label("%d %s left. You wake at the start of: %s." % [Game.profile.trial.lives, "lives" if Game.profile.trial.lives > 1 else "life", w.room_name(Game.profile.trial.room)], 22)); l.add_child(UI.label("Everything you had when that room began is still with you.", 20, UI.DIM))
	else: l.add_child(UI.label("Lost with the climb: %d XP, %d gold%s." % [r.xp, r.gold, ", %d items" % r["items"] if r["items"] > 0 else ""], 22)); l.add_child(UI.label("Your gear, supplies, gold and level are exactly as they were when you went in.", 20, UI.DIM))
	# a death should teach: which move it was, how to answer it, and what stays with you
	if r.get("foe", "") != "":
		var mv: Dictionary = Data.enemy(r.foe).moves.get(r.move, {})
		if not mv.is_empty(): l.add_child(UI.rule()); l.add_child(UI.label("%s, %.2f s from first twitch to contact. %s" % [String(r.move).trim_suffix("2").capitalize(), mv.su, "It is an arrow: put stone between you, or step across it." if mv.has("arrow") else ("It can be parried." if mv.get("parry", true) else "It cannot be parried. Block it, or be elsewhere.")], 21, UI.STEEL, "ui", true))
	elif r.cause in ["The Path of Thorns", "The Arrow Walk"]: l.add_child(UI.rule()); l.add_child(UI.label("The slits glow before they fire. Blue flies at your ankles, so jump. Red flies at your head, so roll. Gold flies at your chest, so wait for it. The order never changes.", 21, UI.STEEL, "ui", true))
	var kept: Array = []
	for id in Data.MARKS:
		var a := Data.mark_level(id, float(r.get("marks0", {}).get(id, 0.0))); if Game.mark(id) > a: kept.append("%s %s" % [Data.MARKS[id].name, UI.roman(Game.mark(id))])
	l.add_child(UI.rule()); l.add_child(UI.label("What stays with you", 24, UI.EMBER, "sys")); l.add_child(UI.label("Written this time: %s." % ", ".join(kept) if not kept.is_empty() else "Every wound counted toward your marks.", 20, Color("c9d6f5"), "ui", true))
	if not back and int(Game.profile.fell.get("gold", 0)) > 0: l.add_child(UI.label("%d gold is lying where you fell. Reach it on your next climb and it is yours." % int(Game.profile.fell.gold), 20, UI.GOLD, "ui", true))
	var f := UI.hbox(); v.add_child(f); f.add_child(UI.button("Get up" if back else "Return to town", func() -> void: command.emit("hub", null); queue_free(), 240)); f.add_child(UI.button("Title screen", func() -> void: command.emit("title", null); queue_free(), 170))

func _names() -> void:
	var v := _head("The Wall of Names", "Somebody has scratched most of them out."); var l := UI.vbox(10); UI.grow(l, true); v.add_child(l); var n: int = Game.profile.deaths
	l.add_child(UI.label(Game.profile.name, 46, UI.GOLD, "display")); l.add_child(UI.label("Cut this morning. The dust is still on the floor." if n == 0 else "%d %s beside it. You do not remember anyone holding the chisel." % [n, "scratch" if n == 1 else "scratches"], 21, UI.BONE, "lore", true))
	if Game.profile.story.get("quiet", 0) != 0: l.add_child(UI.label("There is a clean line of stone around it. The masons have tried to work there. The chisel slides off.", 21, UI.GOLD, "lore", true))
	if not Game.profile.ledger.is_empty():
		l.add_child(UI.rule()); l.add_child(UI.label("From the ledger   %d" % Game.profile.ledger.size(), 24, UI.EMBER, "sys")); var ll := UI.vbox(8); var pg: Array = Game.profile.ledger.duplicate(); pg.sort()
		for q in pg: ll.add_child(UI.label(Floors.page(int(q)), 20, UI.BONE, "lore", true))
		l.add_child(UI.scroll(ll))
	_foot(v)

# ---------------------------------------------------------------- pause, settings
func _pause() -> void:
	var c := Game.cur(); var p := w.player; var v := _head("Menu", "", w.room_name(w.room_i)); var h := UI.hbox(30); UI.grow(h, true); v.add_child(h); var l := UI.vbox(6); l.custom_minimum_size.x = 300; h.add_child(l)
	l.add_child(UI.button("Resume", close)); l.add_child(UI.button("Options", func() -> void: kind = "settings"; tab = 0; _build()))
	if w.hub_mode: l.add_child(UI.button("Read the Tower's notice", func() -> void: kind = "lore"; tab = 0; _build())); l.add_child(UI.button("Replay the lessons", func() -> void: command.emit("guide", null); close()))
	else: l.add_child(UI.button("Abandon the climb", func() -> void: _confirm("Abandon this climb? You lose %d XP and %d gold pending, and return to town as you left it." % [Game.profile.trial.gain.xp, Game.profile.trial.gain.gold], "Abandon", func() -> void: command.emit("abandon", null); queue_free())))
	l.add_child(UI.button("Save and return to title" if w.hub_mode else "Suspend and return to title", func() -> void: command.emit("title", null); queue_free()))
	if not w.hub_mode: l.add_child(UI.gap(4)); l.add_child(UI.label("Suspending keeps your place at the start of this room: %s." % w.room_name(Game.profile.trial.room), 16, UI.DIM, "ui", true))
	var r := UI.vbox(12); r.add_child(_quest()); var q := UI.vbox(8); r.add_child(q); q.add_child(UI.label("Condition", 22, UI.EMBER, "sys")); q.add_child(_meter("Health", p.hp, p.st.max_hp, HP_COL)); q.add_child(_meter("MP", p.mp, p.st.max_mp, MP_COL)); q.add_child(_meter("Experience", c.xp, Data.xp_to_next(c.level), UI.GOLD))
	q.add_child(_row("In hand", Game.item_name(Game.equipped("main")) if not Game.equipped("main").is_empty() else "Nothing", UI.STEEL)); var po: Array = []; for id in Data.POTION_ORDER: po.append("%s %d" % [String(id).capitalize(), c.potions[id]])
	q.add_child(_row("Potions", ",  ".join(po))); q.add_child(_row("Highest floor", "%d of 100" % int(Game.profile.highest))); h.add_child(UI.scroll(r))

const HP_COL := Color("f0604f")
const MP_COL := Color("4f9dff")
func _quest() -> Control:
	var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.sb(Color(UI.EMBER, .07), Color(UI.EMBER, .5), 1, 16)); var v := UI.vbox(5); b.add_child(v); var f := Game.trial_floor() if Game.in_trial() else clampi(int(Game.profile.floor), 1, Game.top_floor())
	v.add_child(UI.label("Quest:  Conquer Floor %d" % f, 23, UI.EMBER, "sys")); v.add_child(UI.label(Floors.title(f), 20, UI.BONE, "display")); var d: Dictionary = Data.DIFF[Game.profile.trial.mode if Game.in_trial() else Game.profile.difficulty]
	v.add_child(_row("Now", w.goal_text if Game.in_trial() else "Enter the Tower at the heart of Aldermere", UI.BONE, 18)); v.add_child(_row("Reward", "%d XP,  %d gold,  %s gear" % [d.xp, d.gold, Data.RARITY[d.rarity].to_lower()], UI.GOLD, 18)); v.add_child(_row("Difficulty", Game.profile.trial.mode if Game.in_trial() else Game.profile.difficulty, UI.BONE, 18)); return b

# ---------------------------------------------------------------- the Tower's notice
const LORE := [
	["Notice", "You have been called to Aldermere, the town at the foot of the Tower.", "Nobody here built the Tower, and nobody has found the end of it. It stood in this valley before the first house did. The town grew up around its door, one street at a time, because people kept coming to try it."],
	["The Tower", "It has one hundred floors. Each is a world of its own, and each has a Warden holding the way up.", "Every floor remembers those who cross it. What wounds you there will be written on you, and what is written on you will hurt you less. The Tower is cruel. It is also, in its way, a teacher."],
	["The Wish", "Whoever conquers the hundredth floor will be granted one wish. Any wish.", "A life returned. A war undone. A name the whole world remembers. The Tower has made this promise for nine hundred years, and in nine hundred years no one has come back down to say what they asked for."],
	["The Terms", "What you find inside is yours only once you clear the floor and ascend.", "If you fall, you wake in Aldermere with everything you carried in, and nothing you picked up. Your scars, your notes and what you have learned stay with you. Climb as often as you like. It will wait."],
	["Quest received", "Conquer the Tower.", "Current floor: 1 of 100.\nReward: one wish.\n\nThe door stands at the centre of town, straight up the avenue ahead of you."],
]
func _lore() -> void:
	tab = clampi(tab, 0, LORE.size() - 1); var q: Array = LORE[tab]; Sfx.ui("bell_far" if tab == 0 else "ui_hover", -8); var v := _head(q[0], "", "%d / %d" % [tab + 1, LORE.size()]); var m := UI.vbox(20); UI.grow(m, true); m.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(m)
	var a := UI.label(q[1], 31, UI.BONE, "display", true); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; m.add_child(a); var b := UI.label(q[2], 21, UI.STEEL, "ui", true); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; m.add_child(b)
	for i in 2: var l: Label = [a, b][i]; l.modulate.a = 0; var tw := l.create_tween(); tw.tween_interval(.10 + i * .35); tw.tween_property(l, "modulate:a", 1.0, .45)
	var dots := UI.hbox(8); dots.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(dots)
	for i in LORE.size(): var c := ColorRect.new(); c.custom_minimum_size = Vector2(26, 4); c.color = UI.EMBER if i <= tab else Color(UI.EMBER, .2); dots.add_child(c)
	var f := UI.hbox(); v.add_child(f); var last := tab == LORE.size() - 1; f.add_child(UI.button("Accept" if last else "Continue", (func() -> void: _lore_done()) if last else (func() -> void: tab += 1; _build()), 190))
	if tab > 0: f.add_child(UI.button("Back", func() -> void: tab -= 1; _build(), 110))
	f.add_child(UI.grow(Control.new())); if not last: f.add_child(UI.button("Skip", _lore_done, 110))
func _lore_done() -> void:
	if Game.has_profile() and not Game.profile.lore_seen: Game.profile.lore_seen = true; Game.save(); command.emit("lore_done", null); Sfx.ui("confirm")
	close()

## Every option is one row: its name, its control, and one plain sentence at the foot of the page while it is selected.
var _why: Label
func _opt(l: VBoxContainer, t: String, why: String, c: Control) -> void:
	var b := PanelContainer.new(); var off := UI.sb(Color(1, .80, .32, .045), Color(0, 0, 0, 0), 0, 8); var on := UI.sb(Color(UI.EMBER, .15), UI.EMBER, 3, 8, SIDE_LEFT); for q: StyleBoxFlat in [off, on]: q.content_margin_left = 16; q.content_margin_right = 14
	b.add_theme_stylebox_override("panel", off); l.add_child(b); var r := UI.hbox(18); b.add_child(r); var lb := UI.label(t, 20); UI.grow(lb); r.add_child(lb); c.custom_minimum_size.x = maxf(c.custom_minimum_size.x, 270); r.add_child(c); var foc: Control = c if c.focus_mode != FOCUS_NONE else c.get_child(0)
	foc.focus_entered.connect(func() -> void: b.add_theme_stylebox_override("panel", on); lb.add_theme_color_override("font_color", Color.WHITE); if is_instance_valid(_why): _why.text = why)
	foc.focus_exited.connect(func() -> void: b.add_theme_stylebox_override("panel", off); lb.add_theme_color_override("font_color", UI.BONE)); b.mouse_filter = MOUSE_FILTER_PASS; b.mouse_entered.connect(func() -> void: if not Settings.using_pad: foc.grab_focus())
func _slider(l: VBoxContainer, t: String, k: String, a: float, b: float, step: float, why := "", fmt := "%.2f") -> void:
	var r := UI.hbox(12); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = step; s.value = Settings.v[k]; UI.grow(s); s.size_flags_vertical = SIZE_SHRINK_CENTER; s.focus_mode = FOCUS_ALL; s.custom_minimum_size = Vector2(190, 26); r.add_child(s); var pc := fmt == "%%"; var show_ := func(x: float) -> String: return "%d%%" % roundi(x * 100) if pc else fmt % x
	var n := UI.label(show_.call(s.value), 19, UI.EMBER, "ui_bold"); n.custom_minimum_size.x = 56; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.add_child(n); r.focus_mode = FOCUS_NONE; _opt(l, t, why, r)
	s.value_changed.connect(func(x: float) -> void: Settings.v[k] = x; n.text = show_.call(x); Settings.apply(); Settings.save(); if k in ["sfx", "ui", "master"]: Sfx.ui("ui_click", -4))
func _toggle(l: VBoxContainer, t: String, k: String, why := "") -> void: var c := UI.Choice.new(["Off", "On"], 1 if Settings.v[k] else 0); c.picked.connect(func(i: int) -> void: Settings.v[k] = i == 1; Settings.apply(); Settings.save()); c.focus_entered.connect(func() -> void: Sfx.ui("ui_hover", -8)); _opt(l, t, why, c)
func _choose(l: VBoxContainer, t: String, k: String, names: Array, vals: Array, why := "", then := Callable()) -> void:
	var at := 0; for i in vals.size(): if str(vals[i]) == str(Settings.v[k]) or (typeof(vals[i]) == TYPE_INT and int(vals[i]) == int(Settings.v[k]) if typeof(Settings.v[k]) in [TYPE_INT, TYPE_FLOAT] else false): at = i
	var c := UI.Choice.new(names, at); c.picked.connect(func(i: int) -> void: Settings.v[k] = vals[i]; Settings.apply(); Settings.save(); if then.is_valid(): then.call()); _opt(l, t, why, c)
func _group(l: VBoxContainer, t: String) -> void:
	if l.get_child_count() > 0: l.add_child(UI.gap(4))
	l.add_child(UI.label(t, 20, UI.EMBER, "sys"))

func _settings() -> void:
	var v := _head("Options", ""); var tb := UI.hbox(4); v.add_child(tb)
	for i in SET_TABS.size():
		var b := UI.button(SET_TABS[i], func() -> void: tab = i; _again()); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode = FOCUS_NONE; UI.grow(b); tb.add_child(b)
		if i == tab: b.add_theme_color_override("font_color", UI.EMBER); b.add_theme_stylebox_override("normal", UI.sb(Color(UI.EMBER, .16), UI.EMBER, 3, 9, SIDE_BOTTOM))
	tb.add_child(UI.Cap.new("tab_next", 22)); var cp := UI.Cap.new("tab_prev", 22); tb.add_child(cp); tb.move_child(cp, 0)
	var l := UI.vbox(5); _why = UI.label("", 18, UI.STEEL, "ui", true); _why.custom_minimum_size.y = 48; _why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	match tab:
		0:
			_group(l, "Display"); _toggle(l, "Fullscreen", "fullscreen", "Fill the whole screen. F11 or Alt + Enter does the same at any time."); _toggle(l, "VSync", "vsync", "Matches the game to your screen so the picture never tears. Turn it off for the quickest response."); _choose(l, "Frame rate limit", "fps_cap", ["None", "30", "60", "90", "120", "144"], [0, 30, 60, 90, 120, 144], "A limit keeps laptops cooler and quieter.")
			_slider(l, "Brightness", "gamma", .7, 1.6, .05, "Raise it if dark corners are hard to read.", "%%"); _group(l, "Performance")
			_choose(l, "Graphics quality", "quality", ["Low", "Medium", "High"], [0, 1, 2], "Low suits integrated graphics. High adds sharper shadows and smoother edges. Lighting changes when the next area loads.")
			_toggle(l, "Realistic avenue", "real_street", "The south avenue and the plaza in the new, lifelike look. Being tried out; it shows when the city next loads.")
			_toggle(l, "Smart upscaling", "upscale", "Draws fewer points and rebuilds the rest from earlier frames. Usually much faster, and nearly as sharp.")
			_slider(l, "3D resolution", "scale", .5, 1.0, .05, "Lower this first if the game stutters. Text and menus stay sharp.", "%%"); _toggle(l, "Show frame rate", "show_fps", "A small counter in the top right corner."); if w and w.hub_mode: _opt(l, "Speed test", "Flies through the city for half a minute, then says how the game runs on this computer. The result is also saved as speedtest.txt beside your saves.", UI.button("Run it", func() -> void: command.emit("bench", null); close(), 200))
			_group(l, "Play log"); l.add_child(UI.label("Each climb ends with one line in a log on this computer: class, room, cause of death and frame rate. It is never sent anywhere.", 16, UI.DIM, "ui", true)); l.add_child(UI.button("Open the play log folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(SaveStore.dir)), 260))
		1:
			_group(l, "Volume"); _slider(l, "Everything", "master", 0, 1, .05, "Overall volume.", "%%"); _slider(l, "Music", "music", 0, 1, .05, "The town, the climb and the Wardens.", "%%"); _slider(l, "Effects", "sfx", 0, 1, .05, "Steel, footsteps and the click before a trap. Worth keeping loud: you can hear danger coming.", "%%"); _slider(l, "Surroundings", "ambience", 0, 1, .05, "Wind, water, birds and torches.", "%%"); _slider(l, "Menus", "ui", 0, 1, .05, "Clicks and System messages.", "%%"); _group(l, "Captions"); _toggle(l, "Captions for sounds", "captions", "Writes out sounds that matter, such as a trap arming behind you.")
		2:
			_group(l, "View"); _slider(l, "Field of view", "fov", 55, 95, 1, "How much you see at once. Wider can ease motion sickness.", "%.0f°"); _slider(l, "Camera side", "shoulder", -.7, .7, .05, "Which shoulder the camera sits behind. Zero puts it straight behind you."); _slider(l, "Camera shake", "shake", 0, 1, .05, "Set to 0 if shaking bothers you.", "%%"); _group(l, "Looking around"); _slider(l, "Mouse sensitivity", "sens", .2, 3, .05, "How far the view turns with the mouse."); _slider(l, "Mouse, while aiming", "aim_sens", .2, 1.5, .05, "Slower aiming makes long bow shots easier."); _slider(l, "Controller sensitivity", "pad_sens", .2, 3, .05, "How fast the right stick turns the view."); _toggle(l, "Invert up and down", "invert_y", "Push up to look down.")
		3:
			_group(l, "Fighting"); _toggle(l, "Impact pause", "hitstop", "A hit holds for a blink, so you feel it land."); _toggle(l, "Sprint stays on", "sprint_toggle", "Press once to sprint and again to stop, instead of holding."); _toggle(l, "Aim stays on", "aim_toggle", "Press once to raise the bow and again to lower it."); _toggle(l, "Aim help", "aim_assist", "With a controller, arrows and spells lean slightly toward what you are aiming at."); _toggle(l, "Walk when it is quiet", "walk", "Slow to a walk inside the Tower when no enemy is near.")
			_group(l, "Reading the screen"); _toggle(l, "Show the way", "marker", "A small mark over your next goal."); _toggle(l, "Small map", "minimap", "The round map in the top right corner. The full map is in the menu, or on its own key."); _toggle(l, "Damage numbers", "numbers", "Shows how much each of your hits did."); _slider(l, "Interface size", "ui_scale", .8, 1.4, .05, "Makes all text and menus larger or smaller.", "%%"); _toggle(l, "High contrast", "contrast", "Deeper shadows and stronger edges."); _toggle(l, "Red flash when hurt", "flash", "Tints the screen edge when you are wounded."); _slider(l, "Vibration", "vibration", 0, 1, .05, "Controller rumble on hits and blocks.", "%%")
		4: _binds(l, false)
		5: _binds(l, true)
	v.add_child(UI.scroll(l)); v.add_child(UI.rule()); v.add_child(_why); var back := UI.button("Back", (func() -> void: kind = "pause"; _build()) if w else close, 130); var f := UI.hbox(); v.add_child(f)
	f.add_child(UI.button("Restore defaults for this page", func() -> void: _defaults(), 280)); f.add_child(UI.grow(Control.new())); f.add_child(back)
const PAGE_KEYS := [["fullscreen", "vsync", "fps_cap", "gamma", "quality", "real_street", "upscale", "scale", "show_fps"], ["master", "music", "sfx", "ambience", "ui", "captions"], ["fov", "shoulder", "shake", "sens", "aim_sens", "pad_sens", "invert_y"], ["hitstop", "sprint_toggle", "aim_toggle", "aim_assist", "walk", "marker", "minimap", "numbers", "ui_scale", "contrast", "flash", "vibration"], ["binds"], ["pad_binds", "pad_icons", "deadzone"]]
func _defaults() -> void:
	for k in PAGE_KEYS[tab]: Settings.v[k] = Settings.defaults[k].duplicate(true) if Settings.defaults[k] is Dictionary else Settings.defaults[k]
	Settings.build_map(); Settings.apply(); Settings.save(); _again(); Game.notice.emit("Defaults restored", "good")

func _listen(b: Button, a: String, pad: bool) -> void:
	b.text = "press a button" if pad else "press a key"
	if pad: await get_tree().create_timer(.15).timeout
	_bind_wait = a; _bind_pad = pad

const BIND_GROUPS := [["Moving", ["forward", "back", "left", "right", "sprint", "jump", "roll"]], ["Fighting", ["light", "heavy", "block", "parry", "lock", "lock_next", "swap", "chord", "skill1", "skill2", "skill3", "skill4"]], ["Everything else", ["interact", "potion", "potion_next", "inventory", "character", "map", "pause", "fullscreen"]]]
func _binds(l: VBoxContainer, pad: bool) -> void:
	if pad:
		var on := Input.get_connected_joypads(); _group(l, "Controller"); l.add_child(UI.label("Connected: %s" % Input.get_joy_name(on[0]) if on.size() > 0 else "No controller found. Plug one in at any time.", 18, UI.GOOD if on.size() > 0 else UI.DIM))
		_choose(l, "Button icons", "pad_icons", ["Match controller", "Xbox", "PlayStation", "Switch"], ["auto", "xbox", "ps", "switch"], "Which buttons the game shows you."); _slider(l, "Stick dead zone", "deadzone", .05, .4, .01, "Raise it if your character drifts with the stick untouched.")
	for g in BIND_GROUPS:
		var any := false
		for a in g[1]:
			if (pad and not Settings.PAD.has(a)) or (not pad and not Settings.ACTIONS.has(a)): continue
			if not any: _group(l, g[0]); any = true
			var nm: String = Settings.PAD_LABEL.get(a, Settings.ACTIONS.get(a, [a])[0]); var b := UI.button("", func() -> void: pass); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.text = Settings.pad_name(Settings.pad_code(a)) if pad else Settings.code_name(Settings.code(a)); b.set_meta("act", a)
			b.pressed.connect(_listen.bind(b, a, pad))
			_opt(l, nm, "Select it, then press the new %s. One already in use trades places." % ("button" if pad else "key"), b)

# ---------------------------------------------------------------- inventory, character
func _inventory() -> void:
	var c := Game.cur(); var trial_ := Game.in_trial(); var v := _head("Gear", "Gear can be changed in town. Inside the Tower you may only swap to your prepared weapon." if trial_ else "", "%d of 50" % c.inv.size()); var h := UI.hbox(30); UI.grow(h, true); v.add_child(h); var l := UI.vbox(3); var lsc := UI.scroll(l); lsc.size_flags_horizontal = SIZE_FILL; lsc.custom_minimum_size.x = 410; h.add_child(lsc)
	for sl in Data.SLOTS:
		var it := Game.equipped(sl); var b := UI.button("%s:  %s" % [Data.SLOT_NAMES[sl], Game.item_name(it) if not it.is_empty() else "empty"], func() -> void: Game.unequip(sl); _gear(); _again()); b.disabled = it.is_empty() or trial_; b.tooltip_text = "Unequip" if not it.is_empty() else ""; if not it.is_empty(): b.add_theme_color_override("font_color", Data.RARITY_COL[it.rar])
		l.add_child(b)
	l.add_child(UI.rule()); for id in Data.POTION_ORDER: l.add_child(UI.button(("● " if c.get("sel_potion", "health") == id else "○ ") + "%s × %d" % [Data.POTIONS[id].name, c.potions[id]], func() -> void: c.sel_potion = id; _again()))
	var r := UI.vbox(5); var any := false
	for it in c.inv:
		if it.uid in c.equip.values(): continue
		any = true; var d: Dictionary = Data.WEAPONS.get(it.id, Data.ITEMS.get(it.id, {})); var row := UI.hbox(); r.add_child(row); var t := UI.vbox(0); UI.grow(t); row.add_child(t); t.add_child(UI.label(Game.item_name(it), 20, Data.RARITY_COL[it.rar], "ui_bold")); t.add_child(UI.label(_compare(it, d), 16, UI.DIM)); var s := Game.slot_of(it.id)
		var e := UI.button("Equip", func() -> void: var er := Game.equip(it.uid, "main" if s == "main" else ""); _gear(); _again(er), 90); e.disabled = trial_; row.add_child(e)
		if s == "main": var a := UI.button("Prepare", func() -> void: var er := Game.equip(it.uid, "alt"); _gear(); _again(er), 100); a.disabled = trial_; row.add_child(a)
	if not any: r.add_child(UI.label("Nothing in your pack that you are not already wearing.", 20, UI.DIM))
	h.add_child(UI.scroll(r)); _foot(v)
func _gear() -> void: if w and w.player: w.player.refresh_gear()
func _compare(it: Dictionary, d: Dictionary) -> String:
	if d.has("dmg"): var m: float = Data.RARITY_MULT[it.rar]; var cu := Game.equipped("main"); var n: float = d.dmg * m; var o: float = Data.WEAPONS[cu.id].dmg * Data.RARITY_MULT[cu.rar] if not cu.is_empty() else 0.0; return "%.0f damage (%+.0f), %s m reach, %d%% condition" % [n, n - o, str(d.reach), it.dur]
	if d.has("armor"): var cu := Game.equipped(it.id); var o: float = d.armor * Data.RARITY_MULT[cu.rar] if not cu.is_empty() else 0.0; return "%.1f armor (%+.1f), %d%% condition" % [d.armor * Data.RARITY_MULT[it.rar], d.armor * Data.RARITY_MULT[it.rar] - o, it.dur]
	return d.get("desc", "")

# ---------------------------------------------------------------- status window
const RANK_COL := {"S": Color("ffd470"), "A": Color("ffb067"), "B": Color("6fdcff"), "C": Color("9ab6cd"), "D": Color("7d93a8")}
func _row(t: String, val: String, col := UI.BONE, size := 19) -> Control:
	var h := UI.hbox(); h.add_child(UI.grow(UI.label(t, size, UI.DIM))); h.add_child(UI.label(val, size, col, "ui_bold")); return h
func _meter(t: String, now_: float, top: float, col: Color) -> Control:
	var v := UI.vbox(2); v.add_child(_row(t, "%d / %d" % [ceili(now_), roundi(top)])); var b := ProgressBar.new(); b.max_value = maxf(top, 1); b.value = now_; b.show_percentage = false; b.custom_minimum_size.y = 10; b.add_theme_stylebox_override("fill", UI.sb(col, col, 0, 0)); v.add_child(b); return v

## The card: who you are, what you can take, what you are made of.
func _card(t: String, val: Variant = null, size := 27) -> Label: return UI.label((t + (": " + str(val) if val != null else "")).to_upper(), size, UI.EMBER, "card")
func _two(a: Control, b: Control) -> Control:
	var h := UI.hbox(8); for c in [a, b]: UI.grow(c); c.custom_minimum_size.x = 250; h.add_child(c)
	return h
func _status() -> void:
	var c := Game.cur(); var s := Game.stats(); var p := w.player if w else null; var wd: Dictionary = Data.WEAPONS.get(s.weapon, Data.WEAPONS.practice); var spend: bool = Game.profile.points > 0 and w != null and w.hub_mode
	var win := UI.Win.new(22); _box.add_child(win); var row := UI.hbox(22); win.add_child(row); row.add_child(_side()); var ln := ColorRect.new(); ln.color = Color(UI.EMBER, .22); ln.custom_minimum_size.x = 1; row.add_child(ln); var v := UI.vbox(10); UI.grow(v); row.add_child(v); var h := UI.hbox(24); UI.grow(h, true); v.add_child(h)
	var card := UI.Win.new(24); card.glass = .99; card.custom_minimum_size.x = 580; h.add_child(card); var q := UI.vbox(-3); card.add_child(q); q.add_child(_card("Status", null, 40))
	q.add_child(_two(_card("Name", c.name), _card("Lv.%d" % c.level))); q.add_child(_card("Class", c.cls)); var ti: Array = Game.profile.eq_titles
	q.add_child(_card("Title", "None yet" if ti.is_empty() else Data.TITLES[ti[0]].name + (" (%d %s)" % [ti.size() - 1, "other" if ti.size() == 2 else "others"] if ti.size() > 1 else ""))); q.add_child(UI.rule_gold())
	q.add_child(_two(_card("HP", "%d / %d" % [ceili(p.hp) if p else s.max_hp, roundi(s.max_hp)]), _card("MP", "%d / %d" % [floori(p.mp) if p else s.max_mp, roundi(s.max_mp)]))); q.add_child(_two(_card("Next level", "%d / %d XP" % [c.xp, Data.xp_to_next(c.level)]), _card("Meal", Data.MEALS[c.meal].name) if c.get("meal", "") != "" else Control.new())); q.add_child(UI.rule_gold())
	var ks := [["str", "vit"], ["agi", "int"], ["dex", "def"]]
	for pair in ks:
		var cells: Array = []
		for k: String in pair:
			var cell := UI.hbox(8); var t := _card(Data.ATTRS[k][0], Game.attr(k)); cell.add_child(t); t.mouse_filter = MOUSE_FILTER_STOP; t.tooltip_text = Data.ATTRS[k][1] + " per point"
			if spend: UI.grow(t); var b := UI.button("+", func() -> void: Sfx.ui("confirm"); var e := Game.allocate({k: 1}); w.player.refresh_stats(true); _again(e), 40); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.name = "add_" + k; b.focus_entered.connect(func() -> void: _hintl.text = "%s: %s per point" % Data.ATTRS[k]); cell.add_child(b)
			cells.append(cell)
		q.add_child(_two(cells[0], cells[1]))
	q.add_child(_card("AP", Game.profile.points)); q.add_child(UI.rule_gold())
	q.add_child(_card("Physical damage reduction", "%.0f%%" % (100 - 100 * Rules.armor_mult(s.armor)))); q.add_child(_card("Magical damage reduction", "%.0f%%" % (100 - 100 * Rules.armor_mult(s.ward))))
	var r := UI.vbox(4); UI.grow(r); h.add_child(r); var cv := UI.CharView.new(Vector2i(200, 250)); UI.grow(cv, true); r.add_child(cv); cv.show_char({"cls": c.cls, "female": c.female}, Data.WEAPONS[s.weapon].prop if s.weapon != "" else "", s.shield, not Game.equipped("chest").is_empty(), not Game.equipped("head").is_empty()); cv.base = -.6 if s.weapon == "bow" else .42; cv.back(5.6)
	var sp: float = s.spell_gear if s.weapon == "staff" else s.dmg_mult; r.add_child(_row("Light, heavy hit", "%.0f, %.0f" % [wd.dmg * sp, wd.dmg * 1.65 * sp])); r.add_child(_row("Movement", "%.0f%%" % (s.move * 100))); r.add_child(_row("Attack speed", "%.0f%%" % (s.aspd * 100))); r.add_child(_row("Status resistance", "%.0f%%" % ((s.res + Game.mark_val("blood")) * 100)))
	if Game.in_trial(): var t: Dictionary = Game.profile.trial; r.add_child(_row("This climb", "%s, %d:%02d" % [t.mode, int(t.time) / 60, int(t.time) % 60])); r.add_child(_row("Pending", "%d XP, %d gold" % [t.gain.xp, t.gain.gold], UI.GOLD))
	_hintl = UI.label("Gift: " + Data.CLASSES[c.cls].trait, 17, UI.DIM, "ui", true); _hintl.custom_minimum_size.y = 44; r.add_child(_hintl); _foot(v, [])
var _hintl: Label

func _map_page() -> void:
	var town: bool = w.hub_mode; var v := _head("Map", "", (w as Floor1).room_name(w.room_i)); var h := UI.hbox(24); UI.grow(h, true); v.add_child(h); var m := MiniMap.new(w, true); m.process_mode = PROCESS_MODE_ALWAYS; UI.grow(m, true); m.custom_minimum_size = Vector2(420, 420); h.add_child(m)
	var l := UI.vbox(0 if town else 7); l.custom_minimum_size.x = 268; h.add_child(l); l.add_child(UI.label("Places" if town else "This floor", 22, UI.EMBER, "sys"))
	if w is FarCity:
		for q in w.map_icons:
			var row := UI.hbox(8); l.add_child(row); var ic := Icon.new(); ic.k = q[0]; ic.custom_minimum_size = Vector2(24, 24); row.add_child(ic)
			var b := UI.button(q[2], func() -> void: w.set_pin(null if w.pin == q[1] else q[1]); m.queue_redraw()); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 16); b.custom_minimum_size = Vector2(0, 27); b.clip_text = true; UI.grow(b); row.add_child(b)
		l.add_child(UI.label("Gold: somebody wants a word", 16, UI.DIM, "ui", true))
	elif town:
		var tn := w as Town; var where := {}; for q in MiniMap.places(tn): where[q[0]] = q[1]
		for q in MiniMap.LEGEND:
			var row := UI.hbox(8); l.add_child(row); var ic := Icon.new(); ic.k = q[0]; ic.custom_minimum_size = Vector2(24, 24); row.add_child(ic); var at: Vector3 = where.get(q[0], Vector3.ZERO)
			var b := UI.button(String(q[1]).get_slice(":", 0), func() -> void: tn.set_pin(null if tn.pin == at else at); m.queue_redraw()); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 16); b.custom_minimum_size = Vector2(0, 27); b.clip_text = true; b.tooltip_text = q[1]; UI.grow(b); row.add_child(b)
		l.add_child(UI.label("Gold: somebody wants a word", 16, UI.DIM, "ui", true))
	else: for t in ["Rooms appear once you have walked in them.", "Red: an enemy that has noticed you.", "Blue: something you can use."]: l.add_child(UI.label(t, 18, UI.BONE, "ui", true))
	_foot(v)
class Icon extends Control:
	var k := ""
	func _draw() -> void: MiniMap.icon(self, size / 2, k, 1.15)

func _marks() -> void:
	var v := _head("Marks", "What hurts you is written down. What is written down hurts you less. Marks outlive every fall."); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 14)
	for id in Data.MARKS:
		var m: Dictionary = Data.MARKS[id]; var lv := Game.mark(id); var pts := float(Game.profile.marks.get(id, 0.0)); var b := PanelContainer.new(); UI.grow(b); b.add_theme_stylebox_override("panel", UI.sb(Color(1, 1, 1, .03 if lv == 0 else .055), Color(.55, .66, .90, .55) if lv > 0 else UI.LINE, 1, 14)); g.add_child(b); b.focus_mode = FOCUS_ALL; var q := UI.vbox(4); b.add_child(q)
		var h := UI.hbox(); q.add_child(h); h.add_child(UI.grow(UI.label(m.name if pts > 0 else "Unwritten", 23, Color("c9d6f5") if lv > 0 else UI.DIM, "display"))); h.add_child(UI.label(UI.roman(lv) if lv > 0 else "", 23, UI.GOLD, "display"))
		q.add_child(UI.label(m.desc % roundi(maxi(lv, 1) * m.val * (100.0 if m.val < 1.0 else 1.0)) if pts > 0 else m.how + ".", 18, UI.BONE if lv > 0 else UI.DIM, "ui", true))
		if pts > 0 and lv < Data.MARK_MAX: var lo := Data.mark_need(id, lv) if lv > 0 else 0.0; var pb := ProgressBar.new(); pb.max_value = Data.mark_need(id, lv + 1) - lo; pb.value = pts - lo; pb.show_percentage = false; pb.custom_minimum_size.y = 6; pb.add_theme_stylebox_override("fill", UI.sb(Color("8fa6cc"), Color("8fa6cc"), 0, 0)); q.add_child(pb); q.add_child(UI.label(m.how, 15, UI.DIM))
	v.add_child(UI.scroll(g)); _foot(v)

## Everything here was paid for. A move is listed only after it has reached you once.
func _notes() -> void:
	var v := _head("Field notes", "You write down only what you have met."); var h := UI.hbox(30); UI.grow(h, true); v.add_child(h); var known: Array = Game.profile.notes.keys()
	if known.is_empty(): v.move_child(h, -1); h.add_child(UI.label("Empty. Go and be hit by something.", 22, UI.DIM, "lore")); _foot(v); return
	if _pick not in known: _pick = known[0]
	var l := UI.vbox(4); l.custom_minimum_size.x = 260
	for id in known: var b := UI.button(People.called(id)[0], func() -> void: _pick = id; _again(), 250); l.add_child(b); if id == _pick: b.add_theme_color_override("font_color", UI.EMBER)
	var ls := UI.scroll(l); ls.size_flags_horizontal = SIZE_FILL; ls.custom_minimum_size.x = 270; h.add_child(ls)
	var q: Dictionary = Game.profile.notes[_pick]; var d := Data.enemy(_pick); var r := UI.vbox(7); r.add_child(UI.label(People.called(_pick)[0], 34, UI.BONE, "display")); if People.called(_pick).size() > 1: r.add_child(UI.label("Higher up: " + ", ".join(People.called(_pick).slice(1)), 18, UI.EMBER))
	var known_ := int(q.kills) >= 3 or int(q.falls) >= 2; var words := MonsterWords.notes(_pick, int(Game.profile.highest), known_)      # what it is like at once; how to beat it when you have earned that
	for n in words: r.add_child(UI.label(n[1] if words.size() == 1 else "%s. %s" % n, 21, UI.BONE, "lore", true))
	r.add_child(UI.label("Defeated %d   ·   Felled you %d" % [q.kills, q.falls], 18, UI.STEEL))
	r.add_child(UI.label("%.0f health.  %s" % [d.hp, "" if not words.is_empty() else d.tip if d.has("tip") else "Hold back until it lowers the shield, or get behind it." if d.has("shield") else ("Close the distance. It is weak up close." if d.get("ranged", false) else "Strike from behind, or for the head.")] if q.kills >= 3 or q.falls >= 2 else "Defeat it three times to learn its health and weakness.", 18, UI.BONE if q.kills >= 3 or q.falls >= 2 else UI.DIM, "ui", true)); r.add_child(UI.rule()); var hid := 0
	for k in d.moves:
		if not q.moves.has(k): hid += 1; continue
		var m: Dictionary = d.moves[k]; var row := UI.hbox(); r.add_child(row); var t := UI.vbox(0); UI.grow(t); row.add_child(t); t.add_child(UI.label(String(k).trim_suffix("2").capitalize() + (", follow-up" if m.get("chain", false) else ""), 21, UI.BONE, "ui_bold")); t.add_child(UI.label("%s wind-up, %d damage, %s" % ["%.2f s" % m.su, m.dmg, "from range" if m.has("arrow") else "%.1f m reach" % m.get("reach", 2.0)], 17, UI.DIM))
		var can: bool = m.get("parry", true) and not m.has("arrow"); row.add_child(UI.label("Parry it" if can else ("Block or step aside" if m.get("block", true) else "Leave"), 18, UI.GOOD if can else UI.BAD, "ui_bold"))
	if hid > 0: r.add_child(UI.label("%d more %s you have not met." % [hid, "move" if hid == 1 else "moves"], 18, UI.DIM, "lore"))
	h.add_child(UI.scroll(r)); _foot(v)

## Every achievement that can be known about, and how far along it is.
func _deeds() -> void:
	var have: Dictionary = Game.profile.feats; var n := Deeds.counts(have); var v := _head("Achievements", "Each is worth %d XP, and some come with a name." % Deeds.XP, "%d of %d" % n); var l := UI.vbox(5)
	for g in Deeds.GROUPS.size():
		l.add_child(UI.label(Deeds.GROUPS[g], 24, UI.EMBER, "sys"))
		for id in Deeds.LIST:
			var d: Dictionary = Deeds.LIST[id]; var own: bool = have.has(id); if int(d.g) != g or d.get("secret", false) and not own: continue
			var b := UI.button("", func() -> void: pass); b.custom_minimum_size.y = 54; l.add_child(b); var h := UI.hbox(14); h.set_anchors_and_offsets_preset(PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h)
			var t := UI.vbox(0); UI.grow(t); t.size_flags_vertical = SIZE_SHRINK_CENTER; t.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(t); t.add_child(UI.label(d.name, 20, UI.GOLD if own else UI.BONE, "ui_bold")); t.add_child(UI.label(d.how, 16, UI.DIM)); var side := ""
			if d.has("title"): side = "Title: %s" % Data.TITLES[d.title].name
			if not own and d.has("tally") and int(d.tally[1]) > 1: side = "%d of %d" % [mini(Game.tallied(d.tally[0]), int(d.tally[1])), int(d.tally[1])]
			var r := UI.label(side, 16, UI.EMBER if own else UI.STEEL); r.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(r); var k := UI.label("Done" if own else "", 17, UI.GOOD, "ui_bold"); k.custom_minimum_size.x = 52; k.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(k)
	v.add_child(UI.scroll(l)); _foot(v)

func _titles() -> void:
	var v := _head("Titles", "Worn at the mirror in the plaza. %d of %d slots used." % [Game.profile.eq_titles.size(), Game.title_slots()]); var l := UI.vbox(8); var ids: Array = Data.TITLES.keys().filter(func(k: String) -> bool: return k in Game.cur().titles or not Data.TITLES[k].get("secret", false)); ids.sort_custom(func(a: String, b: String) -> bool: return int(a in Game.cur().titles) > int(b in Game.cur().titles))
	for id in ids:
		var d: Dictionary = Data.TITLES[id]; var own: bool = id in Game.cur().titles; var b := UI.button("%s%s\n%s" % ["● " if id in Game.profile.eq_titles else "", d.name if own else "Not yet earned", d.desc if own else d.src], func() -> void: pass); b.disabled = not own; l.add_child(b)
		if own and w and w.hub_mode: b.pressed.connect(func() -> void: _again(Game.toggle_title(id)))
	v.add_child(UI.scroll(l)); _foot(v)

## Six strengths as one shape.
class Radar extends Control:
	var vals: Array = []; var names: Array = []
	func _draw() -> void:
		var c := Vector2(size.x / 2, size.y / 2 + 2); var R := minf(size.x, size.y) / 2 - 30; var top := 10.0; var f := UI.font("ui"); var fb := UI.font("ui_bold")
		for x in vals: top = maxf(top, float(x) * 1.15)
		for k in [1.0, .66, .33]:
			var pts := PackedVector2Array()
			for i in 7: pts.append(c + Vector2.from_angle(-PI / 2 + TAU * (i % 6) / 6) * R * k)
			draw_polyline(pts, Color(UI.LINE, .9), 1.0, true)
		var poly := PackedVector2Array()
		for i in 6:
			var d := Vector2.from_angle(-PI / 2 + TAU * i / 6); draw_line(c, c + d * R, Color(UI.LINE, .7), 1.0, true); poly.append(c + d * R * maxf(.06, float(vals[i]) / top)); var at := c + d * (R + 16); var t := "%s %d" % [names[i], vals[i]]; var tw := fb.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(fb, Vector2(at.x - tw / 2 + d.x * tw * .42, at.y + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GOLD if vals[i] > 0 else UI.DIM)
		draw_colored_polygon(poly, Color(UI.EMBER, .30)); poly.append(poly[0]); draw_polyline(poly, UI.EMBER, 2.0, true)

func _character() -> void:
	var c := Game.cur(); var v := _head("Arts", "Use a weapon and it teaches you. Set four abilities for each."); var h := UI.hbox(34); UI.grow(h, true); v.add_child(h); var l := UI.vbox(5); l.custom_minimum_size.x = 330; h.add_child(l)
	var s := Game.stats()
	l.add_child(UI.label("Passive mastery", 24, UI.EMBER, "sys")); for id in Data.PASSIVES: var p: Dictionary = Data.PASSIVES[id]; var own: bool = id in c.passives; l.add_child(UI.label("%s%s" % ["● " if own else "", p.name], 17, UI.BONE if own else UI.DIM)); l.add_child(UI.label(p.desc if own else "%s: %d of %d" % [REQ[p.req[0]], Game.progress("*", p.req[0]), p.req[1]], 15, UI.DIM, "ui", true))
	var ls := l; h.remove_child(l); var sc := UI.scroll(ls); sc.size_flags_horizontal = SIZE_FILL; sc.custom_minimum_size.x = 350; h.add_child(sc)
	var m := UI.vbox(6); UI.grow(m); if _pick == "": _pick = Game.wkey(s.weapon) if s.weapon != "" else "sword"
	var tb := UI.hbox(4); m.add_child(tb)
	for id in Game.weapons():
		var b := UI.button(id.capitalize(), func() -> void: _pick = id; _again(), 88); tb.add_child(b)
		if id == _pick: b.add_theme_color_override("font_color", UI.EMBER)
	var lo: Array = c.loadout.get(_pick, ["", "", "", ""]); var lh := UI.hbox(6); m.add_child(lh); for i in 4: lh.add_child(UI.grow(UI.label("%d  %s" % [i + 1, Data.SKILLS[lo[i]].name if lo[i] != "" else "empty"], 18, UI.STEEL if lo[i] != "" else UI.DIM, "ui_bold")))
	var sl := UI.vbox(5); for id in Data.SKILLS:
		var k: Dictionary = Data.SKILLS[id]; if k.w != _pick and k.w != "*": continue
		var own: bool = id in c.skills; var row := UI.hbox(6); sl.add_child(row); var t := UI.vbox(0); UI.grow(t); row.add_child(t); t.add_child(UI.label(k.name + "   %d s" % k.cd, 19, UI.BONE if own else UI.DIM, "ui_bold")); t.add_child(UI.label(k.desc if own else "%s: %d of %d" % [REQ[k.req[0]], mini(int(Game.progress(k.w, k.req[0])), k.req[1]), k.req[1]], 16, UI.DIM, "ui", true))
		if own:
			for i in 4:
				var on: bool = lo[i] == id; var b := UI.button(str(i + 1), func() -> void: Game.assign(_pick, i, "" if on else id); _again(), 34); row.add_child(b)
				if on: b.add_theme_color_override("font_color", UI.EMBER)
	m.add_child(UI.scroll(sl)); h.add_child(m); _foot(v)

const REQ := {"contacts": "Landed hits", "perfect_parry": "Perfect parries", "perfect_dodge": "Perfect Dodges", "kills": "Kills", "boss_kills": "Boss kills", "multi3": "Hit three or more at once", "multi2": "Hit two or more at once", "damage": "Damage dealt", "blocks": "Timed blocks", "kills_noswap": "Kills in a row without swapping", "kill5": "Kill five with one attack", "tip_hits": "Hits at the tip of your reach", "after_dodge": "Hits within a second of a roll", "boss_weak": "Boss weak-point hits", "moving_hits": "Moving targets hit", "weak_hits": "Weak-point hits", "unseen_kills": "Undetected kills", "weak_streak5": "Five weak-point hits in a row", "perfect_dodge_all": "Perfect Dodges", "floor1": "Clear Floor 1", "evades": "Attacks evaded on foot", "perfect_block_all": "Perfect Blocks", "perfect_parry_all": "Perfect parries", "low_finishes": "Fights finished below a quarter health"}
