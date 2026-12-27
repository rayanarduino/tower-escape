extends SceneTree
# Capture fixed views. args: prefix quality "x,y,z,yaw,pitch" ...
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); SaveStore.dir="user://shots/"
	var S=root.get_node("Settings"); var G=root.get_node("Game"); S.v.quality=int(a[1]); S.v.captions=false; S.apply()
	root.size=Vector2i(960,540)
	G.create(0,"Rowan Vale",false,"Knight",OS.get_environment("MODE") if OS.get_environment("MODE")!="" else "Easy"); G.buy("sword"); G.buy("shield"); G.buy("chest"); G.profile.deaths=4
	if OS.get_environment("TRIAL")!="": G.begin_trial(5)
	var t0=Time.get_ticks_msec()
	var w=load("res://levels/floor1.gd").new(); root.add_child(w); print("build ms ",Time.get_ticks_msec()-t0)
	RenderingServer.render_loop_enabled=false # needs --fixed-fps 60: draws only the frames near each shot
	for i in 10: await process_frame
	var n=0
	for s in a.slice(2):
		var p=s.split(","); w.player.global_position=Vector3(float(p[0]),float(p[1]),float(p[2])); w.player.reset_physics_interpolation(); w.cam.yaw=deg_to_rad(float(p[3])); w.cam.pitch=deg_to_rad(float(p[4])); w.player.facing=w.cam.yaw+PI; w.cam.snap()
		for i in 90: await process_frame
		RenderingServer.render_loop_enabled=true; for i in 5: await process_frame
		root.get_texture().get_image().save_jpg("%s%d.jpg"%[a[0],n],.88); n+=1; RenderingServer.render_loop_enabled=false
	print("draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
