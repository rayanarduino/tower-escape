class_name Speech
extends CanvasLayer
## Words that hang in the world (what people say, damage) drawn on the display instead while smart upscaling is on. Upscaling rebuilds the picture from fewer points, and small letters come out soft and doubled.
## The labels stay where they are and go on deciding what is said, how bright and for how long; they are only taken out of the camera's sight.
var _in: Array[Label3D] = []; var _seen := {}; var _on := false; var _c: Control
func _ready() -> void:
	layer = 1; process_mode = PROCESS_MODE_PAUSABLE; _c = Control.new(); _c.set_anchors_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_c); _c.draw.connect(_draw_all); Settings.applied.connect(_switch); _switch()
static func wanted() -> bool: return bool(Settings.v.upscale) and RenderingServer.get_current_rendering_method() == "forward_plus"
## Signs and boards are part of the scenery and stay there; only what turns to face you is speech.
static func fits(n: Node) -> bool: return n is Label3D and n.billboard != BaseMaterial3D.BILLBOARD_DISABLED
func _switch() -> void:
	var want := wanted(); if want == _on: return
	_on = want; set_process(_on)
	if _on:
		get_tree().node_added.connect(_added); for l in get_parent().find_children("*", "Label3D", true, false): _added(l)
	else:
		get_tree().node_added.disconnect(_added)
		for l in _in: if is_instance_valid(l): l.layers = 1
		_in.clear(); _seen.clear(); _c.queue_redraw()
func _exit_tree() -> void: if _on: _on = false; get_tree().node_added.disconnect(_added)
func _added(n: Node) -> void:
	if n is Label3D and get_parent().is_ancestor_of(n): _take.call_deferred(n)      # its maker is still filling it in
func _take(l: Variant) -> void:
	if _on and is_instance_valid(l) and fits(l) and l not in _in: _in.append(l); l.layers = 0
func _process(_dt: float) -> void: _c.queue_redraw()
func _draw_all() -> void:
	var cam := get_viewport().get_camera_3d(); if not _on or cam == null: return
	_in = _in.filter(func(l: Variant) -> bool: return is_instance_valid(l)); var from := cam.get_global_transform_interpolated().origin; var tall := _c.size.y; var now := Time.get_ticks_msec()
	for l in _in:
		if l.text == "" or l.modulate.a < .02 or not l.is_visible_in_tree(): continue
		var p := l.get_global_transform_interpolated().origin; if cam.is_position_behind(p): continue
		var far := -(cam.get_global_transform_interpolated().affine_inverse() * p).z; if far < .2 or far > 60.0: continue
		var px := l.font_size * l.pixel_size * l.global_basis.get_scale().y * tall / (2.0 * tan(deg_to_rad(cam.fov) / 2.0) * far); if px < 5.0: continue
		if not l.no_depth_test and _hidden(l, from, p, now): continue
		var fs := maxi(6, ceili(px)); var k := px / fs; var f: Font = l.font; var wide := l.width / l.font_size * fs if l.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
		var box := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs); var w := maxf(wide, box.x); var up := {VERTICAL_ALIGNMENT_BOTTOM: box.y, VERTICAL_ALIGNMENT_TOP: 0.0}.get(l.vertical_alignment, box.y / 2) as float
		_c.draw_set_transform(cam.unproject_position(p), 0, Vector2.ONE * k); var at := Vector2(-w / 2, -up + f.get_ascent(fs))
		if l.outline_size > 0: _c.draw_multiline_string_outline(f, at, l.text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, maxi(2, roundi(float(l.outline_size) / l.font_size * fs)), l.outline_modulate)
		_c.draw_multiline_string(f, at, l.text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, l.modulate)
	_c.draw_set_transform(Vector2.ZERO)
## Is there a wall in the way? Asked a few times a second for each, not every frame.
func _hidden(l: Label3D, from: Vector3, to: Vector3, now: int) -> bool:
	var id := l.get_instance_id(); if _seen.has(id) and _seen[id][0] > now: return _seen[id][1]
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 16); var hit := not l.get_world_3d().direct_space_state.intersect_ray(q).is_empty(); if _seen.size() > 200: _seen.clear()
	_seen[id] = [now + 150 + id % 60, hit]; return hit
