extends SceneTree
## Proves the realistic street changes only what you see:
##   godot --headless --fixed-fps 60 -s tools/slice_test.gd
var bad := 0
func ok(b: bool, t: String) -> void:
	print(("ok   " if b else "FAIL ") + t)
	if not b: bad += 1
func _init(): run.call_deferred()
func path(real: bool, who: String, clip: String) -> Array:
	var RL = load("res://actors/real_look.gd"); RL.on = real; var LK = load("res://actors/looks.gd"); var r = LK.player({"cls": "Knight", "female": false}) if who == "Knight" else LK.make(who); RL.on = false; root.add_child(r); r.set_process(false)
	if who == "Knight": r.set_weapon("w_sword", true); r.combat = true
	for i in 40: r.advance(1.0 / 60.0)
	r.strike(clip, [.28, .14, .42]); var o := []
	for i in 56: r.advance(1.0 / 60.0); var t: Transform3D = r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("RightHand")) * r.weapon_node.transform; o.append(t * Vector3(0, .9, 0))
	r.queue_free(); return o
func run():
	var G = root.get_node("Game"); var SS = load("res://core/save_store.gd"); SS.dir = "user://slice_test_main/"; G.create(0, "Main Save", false, "Ranger", "Hard"); var before := FileAccess.get_file_as_string(SS.path(0)); var RL = load("res://actors/real_look.gd")
	ok(not RL.on, "realistic bodies are off unless the street asks for them")
	for c in ["SlashH_R2L", "SlashH_L2R", "Slash1", "HeavySpin", "Stab1"]:
		var a := path(false, "Knight", c); var b := path(true, "Knight", c); var d := 0.0; var far := 0.0; for i in a.size() - 1: far += a[i].distance_to(a[i + 1])
		for i in a.size(): d = maxf(d, a[i].distance_to(b[i]))
		ok(d < .02 and far > 1.5, "Knight %s: sword tip travels %.1f m on the same path (%.1f mm apart at most)" % [c, far, d * 1000.0])
	for id in ["goblin", "weak", "warrior", "archer", "bomber", "thief"]:
		RL.on = true; var r = load("res://actors/looks.gd").make(id); RL.on = false; root.add_child(r); r.advance(.1); var seen = r.skel.get_children().filter(func(c): return c is MeshInstance3D and c.visible); ok(r.has_meta("real") and seen.size() >= 3 and seen.all(func(c): return String(c.name).begins_with("Real")), "%s wears the new body and none of the old one" % id); r.free()
	RL.on = true; var bs = load("res://actors/looks.gd").make("brute"); ok(not bs.has_meta("real"), "kinds without a new body keep their present look"); bs.free(); RL.on = false
	# the street stands where the town stands
	var town = load("res://levels/town.gd").new(); root.add_child(town); await process_frame; var off := 0
	for s in JSON.parse_string(FileAccess.get_file_as_string("res://assets/slice/street.json")): if s.shop: var t: Dictionary = town.doors[s.id]; if Vector3(s.x, 0, s.z).distance_to(t.c) > .01 or absf(s.w - t.w) > .01 or absf(s.d - t.d) > .01: off += 1
	ok(off == 0, "every shop stands on the town's own footprint"); town.free(); G.close()
	var m = load("res://levels/slice_street.tscn").instantiate(); root.add_child(m); current_scene = m; await create_timer(1.0).timeout; var st = m.stage
	for q in 3: st.look(q); ok(not (root.use_taa and root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2), "%s quality smooths once, not twice" % st.PRESETS[q])
	ok(st.enemies.size() == 3, "three goblins wait in the street"); var g = st.enemies[0]; var hp: float = g.hp; g.take(12.0, {"weapon": "sword"}, 1.0, g.mid()); ok(g.hp < hp, "a goblin can be wounded")
	for e in st.enemies.duplicate(): e.take(9999.0, {"weapon": "sword"}, 1.0, e.mid())
	await create_timer(1.0).timeout; ok(st.enemies.all(func(e): return e.dead), "and killed"); await create_timer(8.0).timeout; ok(st.enemies.size() == 3 and not st.enemies[0].dead, "a new group comes back"); m.quality(0); m._load(); await create_timer(.6).timeout; ok(m.stage.player != null and m.stage.preset == 0, "it starts again after a death, at the chosen quality")
	m.leave(); await create_timer(.6).timeout; ok(not RL.on and SS.dir == "user://slice_test_main/", "leaving puts the normal look and saves back"); ok(FileAccess.get_file_as_string(SS.path(0)) == before, "the real save was not touched")
	print("slice: %s" % ("all good" if bad == 0 else "%d failed" % bad)); quit(1 if bad else 0)
