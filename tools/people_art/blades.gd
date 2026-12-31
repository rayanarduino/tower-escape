extends SceneTree
## How far each creature's weapon goes while its blow is live, against how far the blow lands:  --headless --fixed-fps 60 -s tools/people_art/blades.gd -- FLOOR role+role...
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); load("res://core/save_store.gd").dir = "user://blades_%d/" % OS.get_process_id(); var G = root.get_node("Game"); G.create(0, "Rowan", false, "Knight", "Normal"); G.profile.highest = int(a[0]) - 1; G.set_floor(int(a[0])); G.begin_trial(5)
	var w = load("res://levels/world.gd").new() if false else load("res://levels/floor1.gd").new(); root.add_child(w); for i in 4: await physics_frame
	for e in w.enemies.duplicate(): w.enemies.erase(e); e.queue_free()
	var p = w.player; p.global_position = Vector3(0, .1, -10)
	for role in a[1].split("+"):
		var e = w.spawn(role, Vector3(0, .1, -22), 0, "x"); await physics_frame; var line: String = "%s %-18s" % [a[0], e.display]
		for k: String in e.def.moves:
			var mv: Dictionary = e.def.moves[k]
			if not mv.has("ac") or float(mv.get("dmg", 0)) <= 0 or not mv.has("reach") or mv.get("shape", "") in ["ring", "none", "shot"] or mv.has("proj"): continue
			e.global_position = Vector3(0, .1, -22); e.ai = 9; e.last_seen = p.global_position; e._begin(k); var far := 0.0; var t := 0
			while t < 260 and e._t < float(mv.su) + float(mv.ac):
				await physics_frame; t += 1
				if e._t < float(mv.su): continue
				var at: Vector3 = e.global_position
				for m: MeshInstance3D in e.rig.weapon_node.find_children("*", "MeshInstance3D", true, false) if e.rig.weapon_node else []:
					var b: AABB = m.get_aabb(); for c in 8: var q: Vector3 = m.global_transform * b.get_endpoint(c) - at; q.y = 0; far = maxf(far, q.length())
			line += "  %s %.2f/%.2f%s" % [k, far, mv.reach, " <<" if far > mv.reach + .30 else ""]
		print("BLADE ", line); w.enemies.erase(e); e.queue_free()
	quit()
