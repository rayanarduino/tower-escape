class_name PlayLog
extends RefCounted
## A plain record of how runs went, kept only on this computer. Nothing is ever sent anywhere.

const HEAD := "when,version,event,mode,class,weapon,level,room,seconds,cause,avg_fps,low_fps,renderer,gpu"
const MAX_BYTES := 1000000
static var _t := PackedFloat32Array()

static func path() -> String: return SaveStore.dir.path_join("playlog.csv")
static func reset() -> void: _t.clear()

## Called once per drawn frame while playing. Keeps the last ten minutes at 60 FPS.
static func frame(dt: float) -> void:
	if dt <= 0 or dt > 2.0: return
	if _t.size() >= 36000: _t = _t.slice(18000)
	_t.append(dt)

## Average rate, and the rate of the slowest one per cent of frames.
static func rates() -> Vector2:
	if _t.is_empty(): return Vector2.ZERO
	var s := _t.duplicate(); s.sort(); var tot := 0.0
	for d in s: tot += d
	var n := maxi(1, int(s.size() * .01)); var slow := 0.0
	for i in n: slow += s[s.size() - 1 - i]
	return Vector2(s.size() / tot, n / slow)

static func note(event: String, cause := "") -> void:
	if not Game.in_trial(): return
	var p := path(); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveStore.dir))
	var old := FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
	if old.length() > MAX_BYTES: old = ""
	var t: Dictionary = Game.profile.trial; var r := rates(); var main := Game.equipped("main")
	var row := [Time.get_datetime_string_from_system(), ProjectSettings.get_setting("application/config/version"), event, t.mode, Game.profile.get("cls", ""), main.get("id", ""), Game.profile.level, t.room, roundi(t.time), cause, roundi(r.x), roundi(r.y), RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()]
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null: return
	f.store_string(old if old != "" else HEAD + "\n"); f.store_line(",".join(row.map(func(x: Variant) -> String: return "\"%s\"" % str(x).replace("\"", "'"))))
