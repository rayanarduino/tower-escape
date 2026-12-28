extends SceneTree
## The realistic street from the same three places every time, and what a frame costs at each quality.
##   godot -s tools/slice_shots.gd -- OUT [blocks] [presets=laptop,medium,high] [shots=high] [frames=12] [settle=40] [views=street,shopfront,roofs]
## Saves OUT_street.jpg, OUT_shopfront.jpg, OUT_roofs.jpg at the `shots` quality; prints one "frame time" line for each preset.
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); var o = {"presets": "laptop,medium,high", "shots": "high", "frames": "12", "settle": "40", "views": "street,shopfront,roofs"}
	for s in a.slice(1): if "=" in s: o[s.get_slice("=", 0)] = s.get_slice("=", 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(1280, 720)
	var s = load("res://levels/slice_street.tscn").instantiate()
	if not "VIEWS" in s: push_error("the street did not load"); quit(1); return
	s.hands_on = false; root.add_child(s); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); root.size = Vector2i(1280, 720)
	print("built in %d ms" % (Time.get_ticks_msec())); var kind = "kit" if s.use_kit else "blocks"; print("slice: %s, %s, %s" % [kind, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	for p in o.presets.split(",", false):
		s.set_preset(p); s.view(0)
		for i in 6: await process_frame      # shaders and buffers
		var t = []
		for i in int(o.frames): var t0 = Time.get_ticks_usec(); await process_frame; t.append((Time.get_ticks_usec() - t0) / 1000.0)
		t.sort(); print("frame time: %s %-7s %.1f ms middle, %.1f ms slowest, %d frames at 1280x720; %d draws, %.2f M triangles" % [kind, p, t[t.size() / 2], t[-1], t.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	if o.shots != "none":
		s.set_preset(o.shots)
		var first = true
		for i in s.VIEWS.size():
			if not s.VIEWS[i][0] in o.views.split(","): continue
			s.view(i)
			for k in int(o.settle) if first else int(o.settle) / 2: await process_frame     # bounced light and FSR 2 need a while to settle
			root.get_texture().get_image().save_jpg("%s_%s.jpg" % [a[0], s.VIEWS[i][0]], .92); first = false
	s.queue_free(); await process_frame; quit()
