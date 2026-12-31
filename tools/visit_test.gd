extends Node
## Goes into the city and out again, with the realistic look on, four times. Nothing may be left behind.
## Run it twice, as tools/check_all.sh does: "fresh" carves and keeps the buildings, and only the next run meets a file from an earlier game, which is where it once crashed.
##   godot --headless --fixed-fps 60 res://tools/visit_test.tscn -- fresh; godot --headless --fixed-fps 60 res://tools/visit_test.tscn
const SETS := ["slice_near", "slice_far", "slice_detail", "slice_decal"]
var bad := 0; var all := 0
func ok(b: bool, t: String) -> void: all += 1; if not b: bad += 1; print("FAIL ", t)
func count() -> Array: return SETS.map(func(g: String) -> int: return get_tree().get_nodes_in_group(g).size())
func _ready() -> void: go.call_deferred()
func go() -> void:
	Game.create(0, "T", false, "Knight", "Easy"); Game.profile.lore_seen = true; Settings.v.real_street = true; var first := []; var orphans := 0
	if "fresh" in OS.get_cmdline_user_args(): for f in DirAccess.get_files_at(KitStore.DIR): DirAccess.remove_absolute(KitStore.DIR + f)
	else: ok(not DirAccess.get_files_at(KitStore.DIR).is_empty(), "there is something kept from the run before")
	for n in 4:
		var w := Town.new(); add_child(w); for i in 3: await get_tree().process_frame
		var c := count(); if n == 0: first = c; ok(c[0] > 5, "the look is on")
		ok(c == first, "visit %d has the same pieces as the first: %s and %s" % [n + 1, c, first]); Settings.apply()      # what the options do to every piece
		w.queue_free(); for i in 4: await get_tree().process_frame
		ok(count() == [0, 0, 0, 0], "visit %d leaves nothing behind: %s" % [n + 1, count()]); var o := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)); if n == 1: orphans = o
		if n > 1: ok(o <= orphans, "visit %d leaves no loose nodes: %d after %d" % [n + 1, o, orphans])
	ok(not DirAccess.get_files_at(KitStore.DIR).is_empty(), "the buildings were kept"); print("visits: %d checks, %d failed" % [all, bad]); get_tree().quit(mini(bad, 100))
