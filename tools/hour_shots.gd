extends SceneTree
## The city at any hour and in any weather: godot -s tools/hour_shots.gd -- OUT "hour,weather,x,y,z,look_x,look_y,look_z" ...
## The first figure printed for each is the average frame time in milliseconds while it stood there.
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); load("res://core/save_store.gd").dir = "user://hs/"; root.size = Vector2i(1280, 720); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var G = root.get_node("Game")
	G.create(0, "Rowan Vale", false, "Knight", "Normal"); G.profile.lore_seen = true; G.profile.guide_done = true; G.profile.fight_done = true
	var w = load("res://levels/town.gd").new(); root.add_child(w); await create_timer(2.5).timeout; w.hours.hold = true; var c = Camera3D.new(); c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; c.fov = 62; c.far = 3000; root.add_child(c)
	var n = 0
	for s in a.slice(1):
		var q = s.split(","); w.hours.set_to(float(q[0]), q[1]); var p = Vector3(float(q[2]), float(q[3]), float(q[4])); w.player.global_position = Vector3(p.x, .1, p.z) + Vector3(0, 0, -.1); w.player.visible = false; c.look_at_from_position(p, Vector3(float(q[5]), float(q[6]), float(q[7]))); c.make_current(); w.hours._lamp_t = 0
		for i in 50: await process_frame
		var t = Time.get_ticks_usec(); for i in 40: await process_frame
		print("%s %s  %.1f ms  %d draws" % [q[0], q[1], (Time.get_ticks_usec() - t) / 40000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]); root.get_texture().get_image().save_png("%s%d.png" % [a[0], n]); n += 1
	quit()
