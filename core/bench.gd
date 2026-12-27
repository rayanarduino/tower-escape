class_name Bench
extends Node
## Flies the same half-minute through the city on every computer and says how it went. The result is written beside the saves and goes nowhere else.
signal finished(text: String)
const WAY := [[Vector3(0, 2.2, 124), Vector3(0, 6, 40)], [Vector3(0, 2.4, 84), Vector3(-4, 4, 20)], [Vector3(0, 3.0, 50), Vector3(0, 16, 0)], [Vector3(34, 5, 34), Vector3(0, 9, 0)], [Vector3(62, 3.0, 4), Vector3(100, 2, 0)], [Vector3(92, 3.2, 10), Vector3(104, 2, -12)], [Vector3(60, 24, -60), Vector3(0, 6, -110)], [Vector3(0, 40, -96), Vector3(0, 8, 0)], [Vector3(-70, 58, 90), Vector3(0, 10, 0)]]
const LEG := 3.4
var town: Town; var _t := 0.0; var _f := PackedFloat32Array(); var _vs := 0; var _fps := 0; var _warm := 1.2
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; _vs = DisplayServer.window_get_vsync_mode(); _fps = Engine.max_fps; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; town.player.frozen = true
func _process(dt: float) -> void:
	if _warm > 0: _warm -= dt
	else: _t += dt; _f.append(dt)
	var u := _t / LEG; var i := mini(int(u), WAY.size() - 2); var k := smoothstep(0.0, 1.0, clampf(u - i, 0, 1)); var a: Vector3 = (WAY[i][0] as Vector3).lerp(WAY[i + 1][0], k); var b: Vector3 = (WAY[i][1] as Vector3).lerp(WAY[i + 1][1], k)
	town.cam.override_xf = Transform3D(Basis(), a).looking_at(b, Vector3.UP); town.cam._ov = 1.0
	if u >= WAY.size() - 1: _end()
func _end() -> void:
	set_process(false); DisplayServer.window_set_vsync_mode(_vs); Engine.max_fps = _fps; town.cam.override_xf = null; town.player.frozen = false
	var s := _f.duplicate(); s.sort(); var tot := 0.0; for x in s: tot += x
	var avg := s.size() / tot; var n := maxi(1, s.size() / 100); var slow := 0.0; for i in n: slow += s[s.size() - 1 - i]
	var low := n / slow; var q := int(Settings.v.quality); var tip := "Runs well at this quality." if low >= 50 else ("Playable. Lower the 3D resolution a little for a steadier picture." if low >= 32 else "Too heavy here. Choose Low quality, then 3D resolution near 75%.")
	var txt := "Average %d frames a second, %d in the slowest moments, longest frame %d ms.\n%s" % [roundi(avg), roundi(low), roundi(s[-1] * 1000.0), tip]
	var p := SaveStore.dir.path_join("speedtest.txt"); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveStore.dir)); var old := FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""; var f := FileAccess.open(p, FileAccess.WRITE)
	if f: f.store_string(old.right(20000)); f.store_line("%s | build %s | %s | %s | %dx%d | quality %d, scale %.2f | average %.1f | slowest 1%% %.1f | longest %.1f ms | %d frames" % [Time.get_datetime_string_from_system(), ProjectSettings.get_setting("application/config/version"), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, q, float(Settings.v.scale), avg, low, s[-1] * 1000.0, s.size()]); f.close()
	finished.emit(txt); queue_free()
