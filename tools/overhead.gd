extends SceneTree
## The city from straight above: godot -s tools/overhead.gd -- out.jpg [span] [x] [z]
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); root.size = Vector2i(1400, 1400); var G = root.get_node("Game"); root.get_node("Settings").v.quality = 0; G.create(0, "Map", false, "Knight", "Easy"); G.profile.lore_seen = true
	RenderingServer.render_loop_enabled = false     # needs --fixed-fps
	var w = load("res://levels/town.gd").new(); root.add_child(w); for i in 40: await process_frame
	for m in w.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 0
	w.set_process(false); w.player.cam.set_process(false); var c = Camera3D.new(); w.add_child(c); c.projection = 1; c.size = float(a[1]) if a.size() > 1 else 316.0; c.far = 600; c.global_position = Vector3(float(a[2]) if a.size() > 2 else 0.0, 250, float(a[3]) if a.size() > 3 else 0.0); c.rotation_degrees.x = -90; c.current = true; w.env.environment.fog_enabled = false
	for m in w.find_children("*", "MeshInstance3D", true, false): if m.mesh is QuadMesh and m.global_position.y > 200: m.visible = false
	for i in 3: await process_frame
	RenderingServer.render_loop_enabled = true; for i in 5: await process_frame
	root.get_texture().get_image().save_jpg(a[0], .9); quit()
