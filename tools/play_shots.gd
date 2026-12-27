extends SceneTree
## The real game with its display: godot --fixed-fps 60 -s tools/play_shots.gd -- OUT "town|1|2,class,x,z,yaw,pitch[,panel]" ...
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); load("res://core/save_store.gd").dir = "user://ps/"; root.size = Vector2i(1280, 720); var G = root.get_node("Game"); var n = 0
	for s in a.slice(1):
		var q = s.split(","); G.create(0, "Rowan Vale", false, q[1], "Normal"); G.profile.lore_seen = true; G.profile.guide_done = true; G.profile.fight_done = true
		if q[0] == "2": G.profile.clears["1:Easy"] = {"n": 1, "flawless": false, "best": 300.0}; G.profile.highest = 1; G.set_floor(2)
		if q[0] != "town": G.begin_trial(5)
		G.save(); G.close(); RenderingServer.render_loop_enabled = false     # needs --fixed-fps
		var m = load("res://main.tscn").instantiate(); root.add_child(m); await create_timer(.4).timeout; m._enter(0); await create_timer(3.5).timeout
		var p = m.stage.player; p.global_position = Vector3(float(q[2]), .1, float(q[3])); p.reset_physics_interpolation(); p.cam.yaw = deg_to_rad(float(q[4])); p.cam.pitch = deg_to_rad(float(q[5])); p.facing = p.cam.yaw + PI; p.cam.snap(); await create_timer(.8).timeout
		if q.size() > 6: m._open(q[6])
		await create_timer(.6).timeout; RenderingServer.render_loop_enabled = true
		for i in 8: await process_frame
		root.get_texture().get_image().save_jpg(a[0] + "%d.jpg" % n, .92); n += 1; m.queue_free(); await process_frame; await process_frame
	quit()
