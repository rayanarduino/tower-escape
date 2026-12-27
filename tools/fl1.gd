extends SceneTree
## Staged pictures of Floor 1. -s tools/fl1.gd -- OUT MODE SEED scene ...
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); var G=root.get_node("Game"); load("res://core/save_store.gd").dir="user://fl1/"; root.size=Vector2i(1280,720)
	G.create(0,"Shot",OS.get_environment("FEM")!="",OS.get_environment("CLS") if OS.get_environment("CLS")!="" else "Knight",a[1]); var two=OS.get_environment("FLOOR")=="2"; if two: G.profile.highest=1; G.profile.floor=2
	G.begin_trial(int(a[2])); G.profile.fight_done=true; var w; var n=0; RenderingServer.render_loop_enabled=false # needs --fixed-fps
	for sc in a.slice(3):
		var q=sc.split(","); G.profile.trial.flags=({"boss":true} if q[0]=="arena" else {}) ; w=load("res://levels/tower_floor.gd" if two else "res://levels/floor1.gd").new(); root.add_child(w); var hud=load("res://ui/hud.gd").new(); var cl=CanvasLayer.new(); root.add_child(cl); cl.add_child(hud); hud.setup(w)
		for i in 8: await process_frame
		var p=w.player; var put=func(v,yaw,pitch): p.global_position=v; p.reset_physics_interpolation(); p.facing=yaw+PI; w.cam.yaw=yaw; w.cam.pitch=pitch; w.cam.snap()
		if q[0]=="r": var rm=w.plan[int(q[1])]; put.call(w.at(rm,float(q[2]),float(q[3])),deg_to_rad(float(q[4])),deg_to_rad(float(q[5])))
		elif q[0]=="rc": put.call(w.rc+Vector3(float(q[1]),0,float(q[3])),deg_to_rad(float(q[4])),deg_to_rad(float(q[5])))
		else: put.call(Vector3(float(q[1]),float(q[2]),float(q[3])),deg_to_rad(float(q[4])),deg_to_rad(float(q[5])))
		var kind=q[6] if q.size()>6 else ""; var ticks=int(q[7]) if q.size()>7 else 60
		if kind=="boss": w._begin_boss() if w.boss else null
		for e in w.enemies:
			if kind=="alert": e.alert()
			elif kind.begins_with("late") : pass
		if kind.begins_with("late"):
			var id=kind.split(":")[1]; var e=w.spawn(id,p.global_position+Vector3(0,0,-4.5),0,"x"); e.ai=3; e._see=true; e._seen_t=w.now; e.hp=e.max_hp*.45; e.last_seen=p.global_position
		elif kind.begins_with("free"): G.set_flag("cell_key"); G.set_flag("barrels"); w._free_her(w._use(Vector3.ZERO,"",func(): pass))
		elif kind.begins_with("beg"): var e=w.spawn("weak",p.global_position+Vector3(0,0,-2.6),0,"x"); e._mode(10); e.rig.posture="beg"
		for i in ticks:
			for e in w.enemies: if e.ai in [3,4]: e._seen_t=w.now
			p.hp=maxf(p.hp,60); await physics_frame
		RenderingServer.render_loop_enabled=true
		for i in 6: await process_frame
		root.get_texture().get_image().save_jpg("%s%d.jpg"%[a[0],n],.9); n+=1; RenderingServer.render_loop_enabled=false; w.queue_free(); cl.queue_free(); await process_frame
	quit()
