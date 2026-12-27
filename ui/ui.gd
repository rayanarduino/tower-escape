class_name UI
extends RefCounted
## Theme and small builders shared by every screen.

const INK := Color("09090a")
const PANEL := Color("171718")
const LINE := Color("6a5320")
const BONE := Color("fbf3df")
const DIM := Color("bcae8c")
const EMBER := Color("f8c62c")         ## the System's own colour: headings, focus, anything it says
const STEEL := Color("efe0ae")
const BAD := Color("ff6f5a")
const GOOD := Color("a4e88c")
const GOLD := Color("ffd76a")
const GLASS := Color(.035, .033, .030, .86)

static var _th: Theme
static func font(n: String) -> Font:
	var f: FontFile = load("res://assets/fonts/%s.ttf" % n)
	if f.fallbacks.is_empty(): f.fallbacks = [load("res://assets/fonts/fallback.ttf"), load("res://assets/fonts/symbols.ttf")]
	return f

static func sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, pad := 10.0, side := -1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_content_margin_all(pad)
	if side < 0: s.set_border_width_all(bw)
	else: s.set_border_width(side, bw)
	return s

static func theme() -> Theme:
	if _th: return _th
	var t := Theme.new(); t.default_font = font("ui"); t.default_font_size = 19
	t.set_color("font_color", "Label", BONE); t.set_font("normal_font", "RichTextLabel", font("ui")); t.set_font("bold_font", "RichTextLabel", font("ui_bold")); t.set_font("italics_font", "RichTextLabel", font("lore")); t.set_color("default_color", "RichTextLabel", BONE); t.set_font_size("normal_font_size", "RichTextLabel", 19); t.set_font_size("italics_font_size", "RichTextLabel", 20); t.set_font_size("bold_font_size", "RichTextLabel", 19)
	for c in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", c, sb(Color(1, .80, .32, .07), Color(1, .80, .32, .0), 0, 9)); t.set_stylebox("hover", c, sb(Color(EMBER, .14), EMBER, 3, 9, SIDE_LEFT)); t.set_stylebox("pressed", c, sb(Color(EMBER, .26), EMBER, 3, 9, SIDE_LEFT)); t.set_stylebox("focus", c, sb(Color(EMBER, .16), EMBER, 3, 9, SIDE_LEFT)); t.set_stylebox("disabled", c, sb(Color(1, .80, .32, .03), Color(0, 0, 0, 0), 0, 9))
		t.set_color("font_color", c, BONE); t.set_color("font_hover_color", c, Color.WHITE); t.set_color("font_focus_color", c, Color.WHITE); t.set_color("font_pressed_color", c, Color.WHITE); t.set_color("font_disabled_color", c, Color("7c7461")); t.set_font_size("font_size", c, 20)
	t.set_stylebox("normal", "LineEdit", sb(Color(0, 0, 0, .45), LINE, 1, 10)); t.set_stylebox("focus", "LineEdit", sb(Color(0, 0, 0, .55), EMBER, 1, 10)); t.set_color("font_color", "LineEdit", BONE); t.set_font_size("font_size", "LineEdit", 24)
	t.set_stylebox("panel", "PanelContainer", sb(PANEL, LINE, 1, 22)); t.set_stylebox("panel", "PopupMenu", sb(PANEL, LINE, 1, 8))
	t.set_stylebox("background", "ProgressBar", sb(Color(0, .02, .05, .7), Color(1, .80, .32, .22), 1, 0)); t.set_stylebox("fill", "ProgressBar", sb(EMBER, EMBER, 0, 0))
	t.set_stylebox("slider", "HSlider", sb(Color(1, .80, .32, .18), Color(0, 0, 0, 0), 0, 3)); t.set_stylebox("grabber_area", "HSlider", sb(Color(EMBER, .7), Color(0, 0, 0, 0), 0, 3)); t.set_stylebox("grabber_area_highlight", "HSlider", sb(EMBER, Color(0, 0, 0, 0), 0, 3))
	for s in ["VScrollBar", "HScrollBar"]: t.set_stylebox("scroll", s, sb(Color(1, 1, 1, .04), Color(0, 0, 0, 0), 0, 3)); t.set_stylebox("grabber", s, sb(LINE, Color(0, 0, 0, 0), 0, 3)); t.set_stylebox("grabber_highlight", s, sb(EMBER, Color(0, 0, 0, 0), 0, 3)); t.set_stylebox("grabber_pressed", s, sb(EMBER, Color(0, 0, 0, 0), 0, 3))
	t.set_constant("separation", "VBoxContainer", 8); t.set_constant("separation", "HBoxContainer", 10); t.set_stylebox("panel", "TooltipPanel", sb(INK, LINE, 1, 8)); t.set_color("font_color", "TooltipLabel", BONE)
	_th = t; return t

static func label(t: String, size := 19, col := BONE, f := "ui", wrap := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_font_override("font", font(f))
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
## Draws one control as a key cap or controller button. Returns the width used, so rows can be laid out.
static func cap(ci: CanvasItem, at: Vector2, action: String, h := 26.0, alpha := 1.0) -> float:
	var t: String = Settings.key(action); var x := at.x; var f := font("ui_bold")
	for part in (t.split("+") if t.length() > 1 and Settings.using_pad else PackedStringArray([t])):
		var fs := int(h * .62); var tw := f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var face := -1
		if Settings.using_pad: for k in 4: if Settings.pad_name(k) == part: face = k
		if face >= 0:
			var col: Color = Settings.FACE_COL[Settings.pad_family()][face]; ci.draw_circle(Vector2(x + h / 2, at.y), h / 2, Color(.05, .05, .06, .92 * alpha)); ci.draw_arc(Vector2(x + h / 2, at.y), h / 2 - 1, 0, TAU, 28, Color(col, alpha), 2, true)
			ci.draw_string(f, Vector2(x, at.y + fs * .36), part, HORIZONTAL_ALIGNMENT_CENTER, h, fs, Color(col, alpha)); x += h + 4
		else:
			var w := maxf(h, tw + 14); var r := Rect2(x, at.y - h / 2, w, h); ci.draw_style_box(_cap_box, r) if alpha >= 1.0 else ci.draw_rect(r, Color(.05, .05, .06, .9 * alpha))
			ci.draw_string(f, Vector2(x, at.y + fs * .36), part, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(BONE, alpha)); x += w + 4
	return x - at.x
static func cap_width(action: String, h := 26.0) -> float:
	var t: String = Settings.key(action); var x := 0.0
	for part in (t.split("+") if t.length() > 1 and Settings.using_pad else PackedStringArray([t])): x += maxf(h, font("ui_bold").get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .62)).x + (14 if part.length() > 1 else 0)) + 4
	return x
static var _cap_box: StyleBoxFlat = _mk_cap()
static func _mk_cap() -> StyleBoxFlat: var s := sb(Color(.06, .06, .075, .94), Color(BONE, .55), 1, 0); s.set_corner_radius_all(4); s.border_width_bottom = 3; return s
class Cap extends Control:
	var action := ""; var h := 24.0
	func _init(a := "", hh := 24.0) -> void: action = a; h = hh; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _ready() -> void: _fit(); Settings.device_changed.connect(func(_p: bool) -> void: _fit())
	func _fit() -> void: custom_minimum_size = Vector2(UI.cap_width(action, h), h + 4); queue_redraw()
	func _draw() -> void: UI.cap(self, Vector2(0, h / 2 + 2), action, h)

static func roman(n: int) -> String: return ["0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"][clampi(n, 0, 10)]
static func rule_gold() -> ColorRect: var r := ColorRect.new(); r.color = Color(EMBER, .9); r.custom_minimum_size.y = 2; return r
static func title(t: String, size := 44) -> Label: return label(t, size, BONE, "display")
## A line the System would write: [ Status ]
static func sys(t: String, size := 24, col := EMBER) -> Label: return label("[ %s ]" % t, size, col, "sys")
static func blur(dim := .5) -> ColorRect:
	var r := ColorRect.new(); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = preload("res://assets/blur.gdshader"); m.set_shader_parameter("dim", dim); r.material = m; return r

## The window everything is written in: dark glass, a thin bright edge and four bracketed corners.
class Win extends PanelContainer:
	var tone := UI.EMBER; var glass := .90
	func _init(pad := 26.0) -> void: add_theme_stylebox_override("panel", UI.sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, pad)); resized.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var a := Color(.225, .222, .218, glass); var b := Color(.020, .019, .018, minf(1.0, glass + .05))
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]), PackedColorArray([a, a, b, b]))
		# thin blades of light cross two of the corners
		for q in [[Vector2(size.x, 0), -1.0, 1.0], [Vector2(0, size.y), 1.0, -1.0]]:
			for i in 7:
				var o: float = 34.0 + i * 31.0 + (i * i * 17) % 23; var L: float = minf(minf(size.x, size.y) * .62, 90.0 + (i * 53) % 170); var c: Vector2 = q[0]; var p := c + Vector2(q[1] * o * 1.25, 0); var e := c + Vector2(0, q[2] * o * 1.25)
				if i % 3 == 2: p = c + Vector2(q[1] * o * .2, q[2] * o * .1); e = p + Vector2(q[1] * L * .8, q[2] * L)
				if not r.has_point(p + (r.get_center() - p) * .001) or not r.has_point(e + (r.get_center() - e) * .001): continue
				var m := (p + e) / 2; for w in [7.0, 3.0, 1.0]: draw_polyline_colors(PackedVector2Array([p, m, e]), PackedColorArray([Color(tone, 0), Color(tone, .028 if w > 1 else .20), Color(tone, 0)]), w, true)
		for i in 3: draw_rect(r.grow(2.0 + i * 2.0), Color(tone, .10 - i * .03), false, 2.0)
		draw_rect(r, Color(tone, .92).darkened(.10), false, 2.0)

## One option on a settings page. Left and right change it, and so does a click.
class Choice extends Button:
	signal picked(i: int)
	var opts: Array = []; var at := 0
	func _init(o: Array, i: int) -> void: opts = o; at = clampi(i, 0, o.size() - 1); custom_minimum_size = Vector2(250, 40); alignment = HORIZONTAL_ALIGNMENT_CENTER; text = str(opts[at])
	func _go(d: int) -> void: at = wrapi(at + d, 0, opts.size()); text = str(opts[at]); Sfx.ui("ui_click", -4); picked.emit(at); queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_left", true): _go(-1); accept_event()
		elif e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"): _go(1); accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _go(-1 if e.position.x < size.x * .35 else 1); accept_event()
	func _draw() -> void:
		var c := UI.EMBER if has_focus() else UI.DIM; var y := size.y / 2
		for d in [-1.0, 1.0]: var x: float = 16.0 if d < 0 else size.x - 16.0; draw_polyline(PackedVector2Array([Vector2(x - d * 4, y - 7), Vector2(x + d * 4, y), Vector2(x - d * 4, y + 7)]), c, 2.4, true)
		if opts.size() == 2: draw_rect(Rect2(size.x / 2 - 30, size.y - 6, 60, 2.5), UI.EMBER if at == 1 else Color(UI.DIM, .35))
static func button(t: String, fn: Callable, w := 0.0) -> Button:
	var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = w
	b.pressed.connect(func() -> void: Sfx.ui("ui_click"); fn.call()); b.focus_entered.connect(func() -> void: Sfx.ui("ui_hover", -8)); b.mouse_entered.connect(func() -> void: if not Settings.using_pad and not b.disabled and b.focus_mode != Control.FOCUS_NONE: b.grab_focus())
	return b
static func vbox(sep := 8) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 10) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func gap(h := 10.0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(h, h); return c
static func grow(c: Control, v := false) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func rule() -> ColorRect: var r := ColorRect.new(); r.color = LINE; r.custom_minimum_size.y = 1; return r
static func scroll(c: Control, h := 0.0) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.follow_focus = true; s.custom_minimum_size.y = h; grow(s, true); grow(c); s.add_child(c); return s
static func clear(n: Node) -> void:
	for c in n.get_children(): n.remove_child(c); c.queue_free()

## The broken ring: one notch for each floor of the Tower.
class Ring extends Control:
	var frac := 1.0; var col := UI.GOLD; var lit := 0; var width := 2.0; var spin := 0.0; var rate := 0.0
	func _process(dt: float) -> void: if rate != 0: spin += dt * rate; queue_redraw()
	func _draw() -> void:
		var c := size / 2; var r := minf(size.x, size.y) / 2 - width
		for k in 5: draw_arc(c, r, deg_to_rad(k * 72.0 - 84 + spin), deg_to_rad(k * 72.0 - 84 + spin + 60.0 * frac), 24, col if lit == 0 or k < lit else Color(col, .22), width, true)

class CharView extends SubViewportContainer:
	var vp: SubViewport; var piv: Node3D; var rig: Rig; var turn := .5; var base := .42; var auto := true
	func _init(sz := Vector2i(500, 470)) -> void:
		stretch = true; custom_minimum_size = sz; vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
		var cam := Camera3D.new(); cam.fov = 23; cam.position = Vector3(0, .98, 4.9); vp.add_child(cam)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.70, .80, 1); e.environment.ambient_light_energy = .62; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.environment.tonemap_white = 4.0; vp.add_child(e); var sun := DirectionalLight3D.new(); sun.light_color = Color(1, .95, .86); sun.light_energy = .72; sun.rotation_degrees = Vector3(-38, -32, 0); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 9; vp.add_child(sun)
		var rim := OmniLight3D.new(); rim.position = Vector3(2.2, 2.2, -1.6); rim.light_color = Color(.5, .8, 1); rim.light_energy = 1.6; rim.omni_range = 7; vp.add_child(rim)
		piv = Node3D.new(); vp.add_child(piv); piv.rotation.y = .4
	func back(d: float) -> void: (vp.get_child(0) as Camera3D).position.z = d
	func show_char(p: Dictionary, weapon := "", shield := false, armor := false, helm := false) -> void:
		if rig: rig.queue_free()
		rig = Looks.player(p); piv.add_child(rig); rig.set_weapon(weapon, shield); rig.set_armor(armor, helm); rig.set_stance(weapon == "w_hammer"); rig.combat = true
	var _tt := 0.0
	func _process(dt: float) -> void:
		_tt += dt
		if auto: piv.rotation.y = base + sin(_tt * .55) * .55   # sways instead of spinning, so the face and grip stay in view
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseMotion and e.button_mask & 1: auto = false; piv.rotation.y += e.relative.x * .01
