class_name Hud
extends Control
## Compact play display. The centre stays clear.

var w: Floor1
var _hp := 1.0
var _hp_lag := 1.0
var _mp := 1.0
var _obj: Label
var _room: Label
var _room_t := 0.0
var _toast: VBoxContainer
var _boss: Enemy
var _boss_lag := 1.0
var _boss_note: Label
var _prompt: Label
var _pot: Label
var _pend: Label
var _map: MiniMap
var _place: Label
var _cap: Label
var _cap_t := 0.0
var _line: PanelContainer
var _line_t := 0.0
var _who: Label
var _say: Label
var _hurt := 0.0
var _hurt_dir := 0.0
var _word: Label
var _word_t := 0.0
var _tip: Label
var _written: Label
var _f: Font
var _fb: Font

func setup(world: Floor1) -> void:
	w = world; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = UI.theme(); _f = UI.font("ui"); _fb = UI.font("ui_bold")
	_room = UI.title("", 54); _add(_room, .5, 0, Vector2(-500, 150), Vector2(1000, 80)); _room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _room.modulate.a = 0
	var ob := UI.label("Quest", 17, UI.EMBER, "sys"); _add(ob, 0, 0, Vector2(48, 24), Vector2(200, 24)); _shade(ob); _obj = UI.label("", 21, UI.BONE, "ui_bold"); _add(_obj, 0, 0, Vector2(48, 44), Vector2(460, 30)); _shade(_obj)
	_map = MiniMap.new(w); _add(_map, 1, 0, Vector2(-212, 26), Vector2(178, 178)); _place = UI.label("", 16, UI.BONE, "ui_bold"); _add(_place, 1, 0, Vector2(-272, 212), Vector2(298, 24)); _place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _shade(_place)
	_pend = UI.label("", 18, UI.GOLD); _add(_pend, 1, 0, Vector2(-434, 236), Vector2(400, 30)); _pend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _shade(_pend)
	_prompt = UI.label("", 21, Color.WHITE, "ui_bold"); _add(_prompt, .5, 1, Vector2(-300, -190), Vector2(600, 34)); _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _shade(_prompt)
	_pot = UI.label("", 18); _add(_pot, 1, 1, Vector2(-334, -64), Vector2(300, 30)); _pot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _shade(_pot)
	_cap = UI.label("", 18, UI.DIM); _add(_cap, .5, 1, Vector2(-400, -150), Vector2(800, 28)); _cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _shade(_cap)
	_word = UI.label("", 30, UI.GOLD, "display"); _add(_word, .5, .5, Vector2(-300, 70), Vector2(600, 40)); _word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _shade(_word)
	_boss_note = UI.label("", 20, UI.DIM, "lore"); _add(_boss_note, .5, 0, Vector2(-400, 112), Vector2(800, 30)); _boss_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _shade(_boss_note)
	var tp := PanelContainer.new(); tp.add_theme_stylebox_override("panel", UI.sb(UI.GLASS, UI.EMBER, 3, 14, SIDE_LEFT)); _add(tp, 0, .5, Vector2(34, -90), Vector2(340, 60)); _tip = UI.label("", 20, UI.BONE, "ui", true); _tip.custom_minimum_size.x = 312; tp.add_child(_tip); tp.visible = false
	var wp := PanelContainer.new(); wp.add_theme_stylebox_override("panel", UI.sb(UI.GLASS, Color(UI.EMBER, .85), 1, 14)); _add(wp, .5, 0, Vector2(-230, 14), Vector2(460, 66)); _written = UI.label("", 21, UI.BONE, "sys", true); _written.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; wp.add_child(_written); wp.modulate.a = 0
	_toast = UI.vbox(4); _add(_toast, 1, 0, Vector2(-434, 268), Vector2(400, 200)); _toast.mouse_filter = MOUSE_FILTER_IGNORE
	_line = PanelContainer.new(); _line.add_theme_stylebox_override("panel", UI.sb(UI.GLASS, UI.EMBER, 3, 16, SIDE_LEFT)); _add(_line, 0, 0, Vector2(34, 226), Vector2(460, 80)); var v := UI.vbox(2); _line.add_child(v); _who = UI.label("", 20, UI.EMBER, "ui_bold"); _say = UI.label("", 20, UI.BONE, "ui", true); v.add_child(_who); v.add_child(_say); _line.visible = false
	w.room_entered.connect(_on_room); w.objective.connect(func(t: String) -> void: _obj.text = t); w.system.connect(func(h: String, t: String) -> void: _write.append("[ %s ]\n%s" % [h, t]); Sfx.ui("bell_far", -10)); w.line.connect(say); w.boss_hp.connect(_on_boss); w.boss_started.connect(func(e: Enemy) -> void: _room_t = 0.0; _boss_note.text = Data.BOSS[e.id].intro if Data.BOSS.has(e.id) else ""); w.boss_phase.connect(func(t: String) -> void: if t != "": say("", t))
	w.player.event.connect(_on_event); Sfx.caption.connect(_on_cap); Game.notice.connect(toast); Game.unlocked.connect(_on_unlock); Game.written.connect(_on_written); Game.deed.connect(_on_deed)
	_obj.text = w.first_goal()

func _add(c: Control, ax: float, ay: float, off: Vector2, sz: Vector2) -> void:
	add_child(c); c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = off.x; c.offset_top = off.y; c.offset_right = off.x + sz.x; c.offset_bottom = off.y + sz.y; c.mouse_filter = MOUSE_FILTER_IGNORE
static func _shade(l: Label) -> void: l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .75)); l.add_theme_constant_override("outline_size", 6)

func say(who: String, t: String) -> void: _who.text = who; _who.visible = who != ""; _say.text = t; _line.visible = true; _line.modulate.a = 1; _line_t = 3.0 + t.length() * .055
func tip(t: String) -> void:
	if _tip.text == t: return
	_tip.text = t; var tp := _tip.get_parent() as Control; tp.visible = t != ""; await get_tree().process_frame; if is_instance_valid(tp): tp.size = Vector2(340, 0)

func toast(t: String, tone := "") -> void:
	if t == "": return
	var l := UI.label(t, 19, {"good": UI.GOOD, "bad": UI.BAD, "gold": UI.GOLD}.get(tone, UI.BONE)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _shade(l); _toast.add_child(l)
	if _toast.get_child_count() > 6: _toast.get_child(0).queue_free()
	var tw := l.create_tween(); tw.tween_interval(3.6); tw.tween_property(l, "modulate:a", 0.0, .5); tw.tween_callback(l.queue_free)

func _on_unlock(kind: String, id: String) -> void: toast("%s learned: %s" % ["Ability" if kind == "skill" else "Mastery", (Data.SKILLS if kind == "skill" else Data.PASSIVES)[id].name], "gold"); Sfx.ui("level_up", -4)
## The Tower's own voice: plain, brief, and never kind.
func _on_written(id: String, lv: int) -> void:
	var m: Dictionary = Data.MARKS[id]; _write.append("[ Mark written:  %s  %s ]\n%s" % [m.name, UI.roman(lv), m.desc % roundi(lv * m.val * (100.0 if m.val < 1.0 else 1.0))]); Sfx.ui("bell_far", -6)
func _on_deed(id: String) -> void:
	var d: Dictionary = Deeds.LIST[id]; _write.append("[ Achievement:  %s ]\n%s" % [d.name, "Title earned:  %s" % Data.TITLES[d.title].name if d.has("title") else d.how]); Sfx.ui("level_up", -6)
var _write: Array[String] = []
var _wt := 0.0
func _on_cap(t: String) -> void: _cap.text = t; _cap_t = 1.8
func _on_room(i: int) -> void: _room.text = w.room_name(i); _room_t = 3.2
func _on_boss(e: Enemy) -> void:
	if e != _boss: _boss_lag = 1.0
	_boss = e
func _on_event(k: String, t: String) -> void:
	match k:
		"good": _word.text = t; _word.add_theme_color_override("font_color", UI.GOLD); _word_t = .9
		"bad": _word.text = t; _word.add_theme_color_override("font_color", Color("e0a090")); _word_t = 1.3
		"hurt": _hurt = 1.0; _hurt_dir = 0.0

func _process(dt: float) -> void:
	_wt = maxf(0, _wt - dt)
	if _wt <= 0 and not _write.is_empty() and not is_instance_valid(_boss): _written.text = _write.pop_front(); _wt = 4.2
	_written.get_parent().modulate.a = clampf(minf(_wt, 4.2 - _wt) * 4.0, 0, 1)
	if not is_instance_valid(w) or w.player == null: return
	var p := w.player; _hp = p.hp / p.st.max_hp; _mp = p.mp / p.st.max_mp
	_hp_lag = move_toward(_hp_lag, _hp, dt * .35) if _hp_lag > _hp else _hp
	if _boss and is_instance_valid(_boss): var f := _boss.hp / _boss.max_hp; _boss_lag = move_toward(_boss_lag, f, dt * .3) if _boss_lag > f else f
	_hurt = maxf(0, _hurt - dt * 2.2); _room_t = maxf(0, _room_t - dt); _room.modulate.a = clampf(minf(_room_t, 3.2 - _room_t) * 2.0, 0, 1)
	_word_t = maxf(0, _word_t - dt); _word.modulate.a = clampf(_word_t * 4, 0, 1); _cap_t = maxf(0, _cap_t - dt); _cap.modulate.a = clampf(_cap_t * 3, 0, 1)
	if _line_t > 0: _line_t -= dt; _line.modulate.a = clampf(_line_t * 3, 0, 1); if _line_t <= 0: _line.visible = false
	_boss_note.visible = _boss != null and is_instance_valid(_boss) and not _boss.dead or w._boss_state == 1
	_prompt.text = w.inter.prompt if w.inter and not p.frozen and not p.dead and not w.in_combat() else ""
	_map.visible = Settings.v.minimap and not w is SliceStreet; _place.visible = _map.visible; _place.text = place_name() + ("   ·   " + Hours.words((w as CityParts).hours.h).replace(" in the ", ", ").replace(" at ", ", ") if w is CityParts and (w as CityParts).hours else ""); var lift := 0.0 if _map.visible else -208.0; _pend.offset_top = 236 + lift; _pend.offset_bottom = 266 + lift; _toast.offset_top = 268 + lift; _toast.offset_bottom = 468 + lift
	var c := Game.cur(); var id: String = c.get("sel_potion", "health"); _pot.text = "%s × %d" % [Data.POTIONS[id].name, c.potions[id]]
	if Game.in_trial():
		var g: Dictionary = Game.profile.trial.gain; _pend.text = "Pending  %d XP   %d gold" % [g.xp, g.gold] + ("   Lives %d" % Game.profile.trial.lives if Game.profile.trial.mode == "Easy" else "")
	else: _pend.text = "%d gold   Level %d" % [Game.profile.gold, Game.profile.level]
	queue_redraw()

func _bar(r: Rect2, f: float, lag: float, col: Color) -> void:
	draw_rect(r.grow(3), Color(.03, .028, .025, .72)); draw_rect(r.grow(3), Color(UI.EMBER, .55), false, 1.2); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(lag, 0, 1), r.size.y)), Color(1, .92, .75, .6)); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y)), col)

func _draw() -> void:
	if not is_instance_valid(w) or w.player == null: return
	var p := w.player; var S := size; var x := 34.0; var y := S.y - 78.0
	draw_colored_polygon(PackedVector2Array([Vector2(34, 46), Vector2(39, 41), Vector2(44, 46), Vector2(39, 51)]), UI.EMBER); _mark()
	draw_string_outline(UI.font("sys"), Vector2(x, y - 30), "%s   Lv. %d" % [Game.cur().name, Game.cur().level], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(.03, .02, 0, .8)); draw_string(UI.font("sys"), Vector2(x, y - 30), "%s   Lv. %d" % [Game.cur().name, Game.cur().level], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.BONE)
	# health and MP
	_bar(Rect2(x, y, 300 * minf(1.6, p.st.max_hp / 100.0), 16), _hp, _hp_lag, Color("f0604f") if _hp > .25 else Color("ff3d2e"))
	draw_string(_fb, Vector2(x + 7, y + 13.5), "%d / %d" % [ceili(p.hp), roundi(p.st.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, .95, .9))
	_bar(Rect2(x, y + 25, 200 * minf(1.6, p.st.max_mp / 50.0), 9), _mp, _mp, Color("4f9dff"))
	var mpv := Vector2(x + 210 * minf(1.6, p.st.max_mp / 50.0), y + 35); draw_string_outline(_fb, mpv, "%d MP" % floori(p.mp), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(.03, .02, 0, .85)); draw_string(_fb, mpv, "%d MP" % floori(p.mp), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.BONE)
	if Settings.v.show_fps: draw_string_outline(_f, Vector2(S.x - 340, 34), "%d FPS" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_RIGHT, 100, 15, 5, Color(0, 0, 0, .75)); draw_string(_f, Vector2(S.x - 340, 34), "%d FPS" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_RIGHT, 100, 15, UI.DIM)
	# statuses above the bars, icon shape plus word
	var sx := x
	for s in p.statuses: var t := "%s %.0f" % [s.trim_suffix("30").capitalize(), ceilf(p.statuses[s].left)]; draw_circle(Vector2(sx + 6, y - 14), 6, Data.STATUS[s].col); draw_string(_fb, Vector2(sx + 17, y - 11), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.BONE); sx += 90
	for b in p.buffs: draw_string(_fb, Vector2(sx, y - 11), "%s %.0f" % [Data.SKILLS.get(b, {"name": b.capitalize()}).name, ceilf(p.buffs[b])], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.GOLD); sx += 140
	if _prompt.text != "":
		var pw := _prompt.get_theme_font("font").get_string_size(_prompt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; var cw := UI.cap_width("interact", 30); UI.cap(self, Vector2(S.x / 2 - pw / 2 - cw - 8, S.y - 173), "interact", 30)
	var ptw := _f.get_string_size(_pot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; UI.cap(self, Vector2(S.x - 34 - ptw - UI.cap_width("potion", 24) - 6, S.y - 50), "potion", 24)
	# abilities
	var lo := Game.loadout(); var n := 0
	for i in 4: if lo[i] != "": n += 1
	if n > 0:
		var bx := S.x / 2 - 4 * 34 + 4
		for i in 4:
			var c := Vector2(bx + i * 68 + 30, S.y - 58); var id: String = lo[i]
			draw_circle(c, 25, Color(.03, .028, .025, .72)); draw_arc(c, 25, 0, TAU, 40, Color(UI.EMBER, .30), 1.5, true)
			if id == "" or id not in Game.cur().skills: continue
			var sk: Dictionary = Data.SKILLS[id]; var cd: float = p.cds.get(id, 0.0); var ok := p.skill_ready(id) == ""
			draw_arc(c, 25, -PI / 2, -PI / 2 + TAU * (1.0 - cd / float(sk.cd)), 40, UI.EMBER if ok else UI.DIM, 2.5, true)
			_glyph(c, sk, UI.BONE if ok else Color(UI.DIM, .6))
			if cd > 0: draw_string(_fb, c + Vector2(-20, 7), str(ceili(cd)), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color.WHITE)
			UI.cap(self, c + Vector2(-(UI.cap_width("skill%d" % (i + 1), 17) - 4) / 2, 38), "skill%d" % (i + 1), 17)
	# boss bar
	if _boss and is_instance_valid(_boss) and not _boss.dead and w._boss_state >= 2:
		var bw := minf(620, S.x * .55); var r := Rect2(S.x / 2 - bw / 2, 92, bw, 12); draw_string(UI.font("display"), Vector2(S.x / 2 - bw / 2, 82), _boss.display, HORIZONTAL_ALIGNMENT_CENTER, bw, 32, UI.BONE); _bar(r, _boss.hp / _boss.max_hp, _boss_lag, Color("f0604f")); draw_rect(Rect2(r.position.x + bw * .5 - 1, r.position.y - 3, 2, 18), Color(UI.GOLD, .8))
	# reticle, lock marker, threat arrows
	var cen := S / 2
	if p.aiming:
		var from := p.muzzle(); var to := p.aim_point(); var h := w.ray(from, to - (to - from).normalized() * .2); var blocked := not h.is_empty(); var col := UI.BAD if blocked else Color(1, 1, 1, .9); var sp := lerpf(16, 5, clampf(p._draw_t / p._draw_need, 0, 1)) if p._draw_t > 0 else 16.0
		draw_circle(cen, 1.8, col)
		for a in 4: var d := Vector2.from_angle(a * PI / 2 + (PI / 4 if blocked else 0.0)); draw_line(cen + d * sp, cen + d * (sp + 7), col, 2, true)
		if blocked: draw_string(_f, cen + Vector2(-60, 44), "Obstructed", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, UI.BAD)
	var cam := w.cam.cam
	if p.lock_target and is_instance_valid(p.lock_target) and not cam.is_position_behind(p.lock_target.mid()): var q := cam.unproject_position(p.lock_target.mid()) * (S / get_viewport_rect().size); draw_arc(q, 9, 0, TAU, 24, Color(1, 1, 1, .85), 2, true); draw_circle(q, 2, Color(1, 1, 1, .9))
	for e in w.enemies:
		if not is_instance_valid(e) or e.dead or e.ai != Enemy.A.ATTACK or e._t > e._atk.get("su", 0) + .1: continue
		var sc := cam.unproject_position(e.mid()); var on := not cam.is_position_behind(e.mid()) and Rect2(Vector2.ZERO, get_viewport_rect().size).has_point(sc)
		if on: continue
		var l := cam.global_transform.basis.inverse() * (e.mid() - cam.global_position); var d := Vector2(l.x, l.z).normalized(); if d == Vector2.ZERO: continue
		var pt := cen + d * (minf(S.x, S.y) * .30); var nn := d.orthogonal() * 13
		draw_colored_polygon(PackedVector2Array([pt + d * 20, pt + nn, pt - nn]), Color(UI.BAD if e._atk.get("parry", true) else Color("ff3010"), .85))
	if _hurt > 0 and Settings.v.flash: 
		for k in 5: draw_rect(Rect2(Vector2.ZERO, S).grow(-k * 9.0), Color(.65, .06, .03, _hurt * .16 * (1.0 - k / 5.0)), false, 18)
	if Settings.v.gamma < 0: pass

## What people call the place you are standing in.
func place_name() -> String:
	if not w.hub_mode: return w.room_name(w.room_i)
	if w is SliceStreet: return w.room_name(0)
	if w is FarCity: return (w as FarCity).place_name()
	var p := w.player.global_position; var L := Vector2(p.x, p.z).length()
	if p.y > 8.0 and L > 147: return "The Wall Walk"
	for id in (w as Town).doors: var s: Dictionary = (w as Town).doors[id]; var l: Vector3 = s.b.inverse() * (p - s.c); if absf(l.x) < s.w / 2 and absf(l.z) < s.d / 2: return s.name
	if absf(p.x) < 31 and p.z < -97: return "Castle Aldermere"
	if L < 46: return "Tower Plaza"
	for q in [["Market Square", Vector2(100, 0), 25.0], ["Temple of the Wish", Vector2(-92, 0), 24.0], ["The Green", Vector2(-72, -72), 20.0], ["Clock Square", Vector2(72, 72), 17.0], ["The Orchard", Vector2(-74, 78), 16.0], ["Mill Quarter", Vector2(74, -78), 22.0]]: if Vector2(p.x, p.z).distance_to(q[1]) < q[2]: return q[0]
	if L < 70: return "The Quay"
	if L > 138: return "Under the Wall"
	if absf(p.x) < 9 and p.z > 0: return "South Avenue"
	return ["South Side", "Farmers' Lanes", "Timber Row", "The Granaries", "Castle Row", "Watch Lanes", "Dyers' Row", "Orchard Lanes"][posmod(roundi(atan2(p.x, p.z) / (TAU / 8)), 8)]

## The next goal: a small diamond with its distance, held at the edge of the screen when it is behind you.
func _mark() -> void:
	if not Settings.v.marker or w.player.frozen: return
	var g: Variant = w.goal()
	if g == null: return
	var at: Vector3 = g; var L := at.distance_to(w.player.global_position)
	if L < 3.2: return
	var c := w.cam.cam; var S := size; var q := c.unproject_position(at) * (S / get_viewport_rect().size); var back := c.is_position_behind(at)
	if back: var l := c.global_transform.affine_inverse() * at; q = Vector2(S.x / 2 + signf(l.x) * S.x, S.y * .5)
	q = q.clamp(Vector2(60, 120), S - Vector2(60, 200)); var a := clampf((L - 3.2) / 2.5, 0, 1) * .95; var b := sin(Time.get_ticks_msec() / 320.0) * 1.5; var k := 8.0
	draw_colored_polygon(PackedVector2Array([q + Vector2(0, -k - 2 + b), q + Vector2(k + 2, b), q + Vector2(0, k + 2 + b), q + Vector2(-k - 2, b)]), Color(.03, .028, .025, a * .8)); draw_colored_polygon(PackedVector2Array([q + Vector2(0, -k + b), q + Vector2(k, b), q + Vector2(0, k + b), q + Vector2(-k, b)]), Color(UI.EMBER, a))
	var t := "%d m" % roundi(L); draw_string_outline(_fb, q + Vector2(-30, 28), t, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, 5, Color(.03, .02, 0, a * .8)); draw_string(_fb, q + Vector2(-30, 28), t, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, Color(UI.BONE, a))

## Ability icons are drawn from what the ability does, so shape carries meaning without colour.
func _glyph(c: Vector2, s: Dictionary, col: Color) -> void:
	match s.kind:
		"arc":
			if absf(s.a0) > 170: draw_arc(c, 11, .4, TAU - .2, 24, col, 2.5, true); draw_line(c + Vector2(11, -2), c + Vector2(15, 5), col, 2.5, true)
			else: draw_arc(c + Vector2(0, 7), 14, PI * 1.1, PI * 1.9, 18, col, 3, true)
		"chop": draw_line(c + Vector2(0, -13), c + Vector2(0, 8), col, 3, true); draw_line(c + Vector2(-8, 12), c + Vector2(8, 12), col, 2, true)
		"ring": draw_arc(c, 6, 0, TAU, 20, col, 2, true); draw_arc(c, 13, 0, TAU, 28, col, 2, true)
		"thrust": draw_line(c + Vector2(-13, 9), c + Vector2(9, -7), col, 3, true); draw_colored_polygon(PackedVector2Array([c + Vector2(14, -11), c + Vector2(4, -9), c + Vector2(10, -1)]), col)
		"chain": draw_polyline(PackedVector2Array([c + Vector2(3, -14), c + Vector2(-6, 1), c + Vector2(4, 0), c + Vector2(-3, 14)]), col, 3, true)
		"blink":
			for a in 3: draw_line(c + Vector2(-12 + a * 9, 10), c + Vector2(-5 + a * 9, -10), Color(col, .35 + a * .32), 3, true)
		"fall": draw_line(c + Vector2(10, -13), c + Vector2(-2, 3), col, 3, true); draw_circle(c + Vector2(-4, 6), 6, col)
		"shot":
			if s.has("spell"): draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(8, 3), c + Vector2(4, 11), c + Vector2(-4, 11), c + Vector2(-8, 3)]), col)
			else: draw_line(c + Vector2(-12, 12), c + Vector2(12, -12), col, 2, true); draw_colored_polygon(PackedVector2Array([c + Vector2(14, -14), c + Vector2(4, -11), c + Vector2(11, -4)]), col); draw_arc(c + Vector2(-3, 3), 13, -PI * .72, PI * .22, 20, col, 2, true)
		"buff": for a in 3: draw_line(c + Vector2(-9, 8 - a * 7), c + Vector2(0, 1 - a * 7), col, 2.5, true); draw_line(c + Vector2(0, 1 - a * 7), c + Vector2(9, 8 - a * 7), col, 2.5, true)
