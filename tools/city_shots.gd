extends SceneTree
## Photographs of a city outside. -- OUT CITY HOUR "x,y,z,tx,ty,tz" ...   (camera, then what it looks at)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(960, 540); await process_frame; var g: Node = root.get_node("Game"); load("res://core/save_store.gd").dir = "user://look2/"; g.create(0, "Rowan", false, "Knight", "Normal"); g.profile.lore_seen = true; g.profile.guide_done = true; g.profile.fight_done = true
	g.profile.highest = 10; g.profile.story["city"] = a[1]; g.profile.story["hour"] = float(a[2]); g.profile.story["day"] = 0
	var t0 := Time.get_ticks_msec(); var c: Node = load("res://core/roads.gd").make(); root.add_child(c); print("built in %d ms" % (Time.get_ticks_msec() - t0)); c.hours.hold = true
	for i in 30: await process_frame
	for i in range(3, a.size()):
		var v := a[i].split_floats(","); c.cam.override_xf = Transform3D(Basis(), Vector3(v[0], v[1], v[2])).looking_at(Vector3(v[3], v[4], v[5]), Vector3.UP); c.player.visible = false
		for k in 24: await process_frame
		root.get_texture().get_image().save_png("%s_%02d.png" % [a[0], i - 3]); print("%d: draws %d, triangles %d, frame %.1f ms" % [i - 3, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), 1000.0 / Engine.get_frames_per_second()])
	quit()
