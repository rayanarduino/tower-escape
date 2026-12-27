extends SceneTree
# Staged close views of each enemy attacking, forward renderer.
func _init(): run.call_deferred()
func run():
	SaveStore.dir="user://shots/"; var G=root.get_node("Game"); var S=root.get_node("Settings"); S.v.quality=1; S.apply(); root.size=Vector2i(1280,720)
	var n=0
	for q in [["sword","weak","heavy",.45],["spear","goblin","overhead",.7],["bow","archer","aimed",.8],["axe","warrior","cleave",.55],["hammer","warden_easy","quick",.3],["sword","champion","breaker",.8],["bow","shaman","burst",.9]]:
		if n<int(OS.get_environment("FROM")): n+=1; continue
		G.create(0,"Rowan",n%2==1,["Knight","Sentinel","Ranger","Reaver","Vanguard","Knight","Ranger"][n],"Easy"); G.buy(q[0]); G.buy("chest"); G.begin_trial(5); G.set_flag("hall_done")
		var w=load("res://levels/floor1.gd").new(); root.add_child(w); for i in 3: await physics_frame
		for e in w.enemies.duplicate(): w.enemies.erase(e); e.queue_free()
		var p=w.player; var c=Vector3(0,0,-112) if n>3 else Vector3(0,0,-22); p.global_position=c; p.facing=PI; p.cam.yaw=.35; p.cam.pitch=-.12; p.cam.snap(); p.reset_physics_interpolation()
		w._boss_state=9; var e=w.spawn(q[1],c+Vector3(.1,0,-2.1 if q[0]!="bow" else -3.6),0,"x"); e.ai=9; e.last_seen=p.global_position
		await physics_frame; e._begin(q[2]); 
		if q[0]=="bow": p._begin_draw(false); p._draw_need=99
		else: p._swing(false)
		var t=0.0
		while e._t<q[3]: await physics_frame
		for i in 2: await process_frame
		root.get_texture().get_image().save_jpg("/tmp/f%d.jpg"%n,.9); w.queue_free(); await process_frame; n+=1
	quit()
