extends SceneTree
## The south avenue of the real town, old look and new, from the same places:
##   godot --fixed-fps 60 -s tools/avenue_shots.gd -- OUT [real=1] [up=0] [hour=10] [weather=clear] [views=street,shop,inside,roofs] [size=1280x720]
const VIEWS := {"street": [Vector3(1.5, 1.8, 112), Vector3(-.5, 3.2, 80), 68.0], "shop": [Vector3(-1.4, 1.7, 94), Vector3(-8.7, 2.2, 87.5), 62.0], "inside": [Vector3(-9.8, 1.7, 86.0), Vector3(-15.5, 1.4, 89.5), 72.0], "roofs": [Vector3(.5, 19, 130), Vector3(-1, 3, 84), 62.0], "plaza": [Vector3(9, 1.8, 38), Vector3(-4, 5, 0), 70.0], "arcade": [Vector3(26, 1.8, 30), Vector3(40, 3, 38), 68.0], "above": [Vector3(20, 34, 74), Vector3(0, 4, 0), 62.0], "market": [Vector3(84, 1.8, 9), Vector3(102, 1.6, -4), 70.0], "market_above": [Vector3(76, 17, 26), Vector3(102, 0, -3), 62.0], "gate": [Vector3(-1, 1.8, 70), Vector3(.5, 3, 120), 68.0]}
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); var o = {"real": "1", "hour": "10", "weather": "clear", "views": "street,shop,inside,roofs", "size": "1280x720", "people": "1"}
	for s in a.slice(1): if "=" in s: o[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var G = root.get_node("Game"); var St = root.get_node("Settings"); G.create(0, "Rowan Vale", false, "Knight", "Normal"); G.profile.lore_seen = true; G.profile.guide_done = true; St.v.real_street = o.real == "1"; St.v.upscale = o.get("up", "0") == "1"; St.apply()
	var z := Vector2i(int(o.size.get_slice("x", 0)), int(o.size.get_slice("x", 1))); root.size = z; RenderingServer.render_loop_enabled = false; var t0 = Time.get_ticks_msec()
	var w = load("res://levels/town.gd").new(); root.add_child(w); print("built in %d ms" % (Time.get_ticks_msec() - t0)); root.size = z; w.player.frozen = true; w.player.global_position = Vector3(-3.4, .05, 96); w.player.reset_physics_interpolation(); w.hours.hold = true; w.hours.set_to(float(o.hour), o.weather); await create_timer(1.6).timeout
	var c := Camera3D.new(); c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; c.near = .08; c.far = 1500; root.add_child(c); c.make_current()
	for v in o.views.split(",", false):
		c.fov = VIEWS[v][2]; c.look_at_from_position(VIEWS[v][0], VIEWS[v][1]); RenderingServer.render_loop_enabled = true; paused = true; for i in (5 if o.get("up", "0") == "0" else 14): await process_frame      # upscaling needs a few frames to gather
		var t = Time.get_ticks_usec(); await process_frame; print("%s: %d draws, %.2f M triangles, %d ms" % [v, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, (Time.get_ticks_usec() - t) / 1000])
		root.get_texture().get_image().save_jpg("%s_%s.jpg" % [a[0], v], .92); paused = false; RenderingServer.render_loop_enabled = false; await create_timer(.1).timeout
	quit()
