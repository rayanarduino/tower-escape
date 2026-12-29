class_name SliceBench
extends Node
## Flies the same thirty seconds down the street for each quality and writes the frame times beside the saves. Nothing is sent anywhere.
signal finished(text: String)
const WAY := [[Vector3(0, 1.8, 109), Vector3(-3, 2.2, 90)], [Vector3(-3.5, 1.7, 98), Vector3(6, 2.2, 86)], [Vector3(3.0, 2.0, 88), Vector3(-9, 2.4, 80)], [Vector3(0, 5.5, 78), Vector3(0, 14, 0)], [Vector3(-2, 9, 74), Vector3(2, 1, 100)], [Vector3(2.5, 1.7, 84), Vector3(0, 1.4, 92)]]
const SECONDS := 30.0
var main: Node; var presets: Array = [1]; var _i := -1; var _t := 0.0; var _wait := 2.0; var _f := PackedFloat32Array(); var _out: Array = []; var _vs := 0; var _cap := 0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; _vs = DisplayServer.window_get_vsync_mode(); _cap = Engine.max_fps; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; main.hud.visible = false; main._read.visible = false; main.stage.player.frozen = true; main.stage.set_foes(true); for e in main.stage.enemies: e.ai = Enemy.A.SCRIPT
	_next()
func _next() -> void:
	_i += 1; if _i >= presets.size(): _end(); return
	main.quality(presets[_i]); _t = 0.0; _wait = 2.5; _f.clear()
func _process(dt: float) -> void:
	if _i >= presets.size(): return
	if _wait > 0: _wait -= dt
	else: _t += dt; _f.append(dt * 1000.0)
	var u := minf(_t / SECONDS, .9999) * (WAY.size() - 1); var i := int(u); var k := smoothstep(0.0, 1.0, u - i); var a: Vector3 = (WAY[i][0] as Vector3).lerp(WAY[i + 1][0], k); var b: Vector3 = (WAY[i][1] as Vector3).lerp(WAY[i + 1][1], k); main.stage.cam.override_xf = Transform3D(Basis(), a).looking_at(b, Vector3.UP); main.stage.cam._ov = 1.0
	if _t >= SECONDS: _note(); _next()
func _note() -> void:
	var s := _f.duplicate(); s.sort(); var tot := 0.0; for x in s: tot += x
	var n := maxi(1, s.size() / 100); var slow := 0.0; for j in n: slow += s[s.size() - 1 - j]
	_out.append({"preset": SliceStreet.PRESETS[presets[_i]], "avg": tot / s.size(), "low": slow / n, "worst": s[-1], "frames": s.size(), "draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "tris": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
func _end() -> void:
	set_process(false); DisplayServer.window_set_vsync_mode(_vs); Engine.max_fps = _cap; main.stage.cam.override_xf = null; main.stage.player.frozen = false; var txt := ""; var p := ProjectSettings.globalize_path("user://slice/slice_speed.txt"); var f := FileAccess.open(p, FileAccess.READ_WRITE) if FileAccess.file_exists(p) else FileAccess.open(p, FileAccess.WRITE)
	if f: f.seek_end(); f.store_line("%s | %s | %s | %dx%d" % [Time.get_datetime_string_from_system(), RenderingServer.get_video_adapter_name(), OS.get_processor_name(), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y])
	for o in _out: var l := "%s: average %.1f ms (%d frames a second), slowest 1%% %.1f ms, worst %.1f ms, %d draws, %d triangles" % [o.preset, o.avg, roundi(1000.0 / o.avg), o.low, o.worst, o.draws, o.tris]; txt += l + "\n"; if f: f.store_line("  " + l)
	if f: f.close()
	print(txt, "Saved to ", p); finished.emit("%d frames a second on average. Saved in %s" % [roundi(1000.0 / _out[-1].avg), p]); queue_free()
