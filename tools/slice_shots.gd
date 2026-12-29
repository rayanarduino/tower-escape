extends SceneTree
## The realistic street from the same places every time, and what a frame costs at each quality.
##   godot -s tools/slice_shots.gd -- OUT [blocks] [presets=laptop,medium,high] [shots=high] [frames=12] [settle=40] [views=street,shopfront,roofs]
## More views: market, knight, goblin, fight. The Knight and three goblins are in the street while it is timed. `presets=` or `shots=none` leaves that half out.
const SCRIPTED := 9      # Enemy.A.SCRIPT: stands where it is put
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); var o = {"presets": "laptop,medium,high", "shots": "high", "frames": "12", "settle": "40", "views": "street,shopfront,roofs"}
	for s in a.slice(1): if "=" in s: o[s.get_slice("=", 0)] = s.get_slice("=", 1)
	root.size = Vector2i(1280, 720); var m = load("res://levels/slice_street.tscn").instantiate()
	if not "stage" in m: push_error("the street did not load"); quit(1); return
	root.add_child(m); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(1280, 720); m._read.visible = false; m.hud.visible = false
	var st = m.stage; var S = st.scene; var p = st.player; p.frozen = true; for e in st.enemies: e.ai = SCRIPTED
	var c := Camera3D.new(); c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; c.near = .08; c.far = 1200; root.add_child(c); var all = {}; for v in S.VIEWS: all[v[0]] = [v[1], v[2], 62.0]
	all["market"] = [Vector3(-.6, 1.7, 98.6), Vector3(-5.6, 1.1, 93.6), 58.0]
	var aim = func(v): c.fov = all[v][2]; c.look_at_from_position(all[v][0], all[v][1]); c.make_current()
	var kind = "kit" if S.use_kit else "blocks"; print("slice: %s, %s, %s" % [kind, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	for q in o.presets.split(",", false):
		st.look(S.PRESETS.find(q)); aim.call("street"); for i in 6: await process_frame      # shaders and buffers
		var t = []; for i in int(o.frames): var t0 = Time.get_ticks_usec(); await process_frame; t.append((Time.get_ticks_usec() - t0) / 1000.0)
		t.sort(); print("frame time: %s %-7s %.1f ms middle, %.1f ms slowest, %d frames at 1280x720; %d draws, %.2f M triangles" % [kind, q, t[t.size() / 2], t[-1], t.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	if o.shots != "none":
		st.look(S.PRESETS.find(o.shots)); st.set_foes(false); var first = true
		for v in o.views.split(",", false):
			st.set_foes(false); paused = false; p.global_position = Vector3(-1.4, 0, 101.5); p.facing = PI
			if v == "knight": p.facing = .5
			if v == "goblin": var e = st.spawn("goblin", Vector3(1.0, 0, 100), .3, "shot"); e.ai = SCRIPTED
			if v == "fight": p.global_position = Vector3(.2, 0, 99.0); var e = st.spawn("goblin", Vector3(.6, 0, 97.3), 0.0, "shot"); e.ai = SCRIPTED
			p.reset_physics_interpolation(); RenderingServer.render_loop_enabled = false; await create_timer(1.0).timeout
			if v == "fight": p.rig.strike("SlashH_R2L", [.30, .16, .5]); await create_timer(.34).timeout
			RenderingServer.render_loop_enabled = true; paused = true      # everybody holds still while light and smoothing settle
			var h: Vector3 = p.global_position + Vector3(0, 1.15, 0); all["knight"] = [h + Vector3(1.9, .35, 3.0), h + Vector3(0, -.12, 0), 40.0]; all["goblin"] = [Vector3(2.4, 1.4, 102.7), Vector3(1.0, .82, 100), 40.0]; all["fight"] = [Vector3(3.4, 1.5, 101.4), Vector3(.3, .95, 98.4), 44.0]
			if not all.has(v): print("no view called ", v); continue
			aim.call(v); for k in int(o.settle) if first else int(o.settle) / 2: await process_frame
			root.get_texture().get_image().save_jpg("%s_%s.jpg" % [a[0], v], .92); first = false
	paused = false; m.queue_free(); await process_frame; quit()
