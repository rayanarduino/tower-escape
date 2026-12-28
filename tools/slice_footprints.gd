extends SceneTree
## Reads the footprints of South Avenue from the real town, so the realistic street always stands where the town does:
##   godot --headless -s tools/slice_footprints.gd
const PLACES := ["mara", "potion", "bakery", "inn", "smith", "armor", "guild"]
func _init(): run.call_deferred()
func run():
	var G = root.get_node("Game"); load("res://core/save_store.gd").dir = "user://slice_tool/"; G.create(0, "Surveyor", false, "Knight", "Normal")
	var t = load("res://levels/town.gd").new(); root.add_child(t); await process_frame; var out := []
	for id in PLACES: var s: Dictionary = t.doors[id]; out.append({"id": id, "name": s.name, "x": s.c.x, "z": s.c.z, "w": s.w, "d": s.d, "yaw": s.yaw, "shop": true})
	for b in t.map_boxes:
		if absf(b[0].x) > 15.0 or b[0].z < 110.0 or b[1] < 5.0 or PLACES.any(func(i): return t.doors[i].c.distance_to(b[0]) < 1.0): continue
		out.append({"id": "house", "name": "", "x": b[0].x, "z": b[0].z, "w": b[1], "d": b[2], "yaw": -signf(b[0].x) * PI / 2, "shop": false})
	var f := FileAccess.open("res://assets/slice/street.json", FileAccess.WRITE); f.store_string(JSON.stringify(out, "\t")); f.close(); print("%d buildings" % out.size()); quit()
