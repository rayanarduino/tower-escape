extends SceneTree
## Town beauty shots. godot --fixed-fps 60 -s tools/town_shots.gd -- OUT QUALITY "x,y,z,yaw,pitch" ...   ("p,x,z,yaw,pitch" keeps the player camera)
func _init(): run.call_deferred()
func run():
	SaveStore.dir="user://town/"; var a=OS.get_cmdline_user_args(); var S=root.get_node("Settings"); S.v.quality=int(a[1]); S.apply(); root.size=Vector2i(960,540) if OS.get_environment("BIG")=="" else Vector2i(1920,1080); var G=root.get_node("Game")
	G.create(0,"Rowan Vale",false,OS.get_environment("CLS") if OS.get_environment("CLS")!="" else "Reaver","Normal"); G.profile.guide_done=true; RenderingServer.render_loop_enabled=false
	var t0=Time.get_ticks_msec(); var w=load("res://levels/town.gd").new(); root.add_child(w); print("load ms ",Time.get_ticks_msec()-t0); for i in 900: await process_frame
	var n=0
	for i in range(2,a.size()):
		var q=a[i].split(",")
		if q[0]=="p": w.player.global_position=Vector3(float(q[1]),0,float(q[2])); w.cam.override_xf=null; w.cam._ov=0.0; w.cam.yaw=deg_to_rad(float(q[3])); w.cam.pitch=deg_to_rad(float(q[4])); w.cam.snap()
		elif q[0]=="w": w.player.global_position=Vector3(sin(deg_to_rad(float(q[1])))*151.2,9.2,cos(deg_to_rad(float(q[1])))*151.2); w.player.reset_physics_interpolation(); w.cam.override_xf=null; w.cam._ov=0.0; w.cam.yaw=deg_to_rad(float(q[2])); w.cam.pitch=deg_to_rad(float(q[3])); w.cam.snap()
		else: w.cam.override_xf=Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(q[4])),deg_to_rad(float(q[3])),0)),Vector3(float(q[0]),float(q[1]),float(q[2]))); w.cam._ov=1.0
		for k in 40: await process_frame
		if not q[0] in ["p","w"]: w.cam._ov=1.0
		RenderingServer.render_loop_enabled=true; for k in 4: await process_frame
		if OS.get_environment("NOCROWD")!="": w.crowd.visible=false; for pp in w.crowd.folk: pp.visible=false
		if OS.get_environment("NOCROWD")!="": for ii in 3: await process_frame
		root.get_texture().get_image().save_jpg(a[0]+"%d.jpg"%n,.92); n+=1; print("draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); RenderingServer.render_loop_enabled=false
	quit()
