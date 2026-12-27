extends SceneTree
func _init(): run.call_deferred()
class B:
	var mv=Vector2(0,-1); var h={}; var p={}
	func move(): return mv
	func pressed(a):
		if p.has(a): p.erase(a); return true
		return false
	func held(a): return h.has(a)
func run():
	SaveStore.dir="user://shots/"; var G=root.get_node("Game"); var S=root.get_node("Settings"); S.v.quality=1; S.apply(); root.size=Vector2i(960,540); var n=0
	var from:=int(OS.get_environment("FROM"))
	for q in [["Knight","sword","walk",0.6],["Sentinel","spear","walk",-0.9],["Vanguard","hammer","jog",0.8],["Ranger","bow","walk",0.7],["Mage","staff","light",0.5],["Mage","staff","heavy",-0.8],["Reaver","axe","sprint",0.9],["Knight","sword","wall",0]]:
		G.create(0,"R",n%2==1,q[0],"Easy") if n>=from else null
		if n<from: n+=1; continue
		G.add_item(G.profile,q[1]); G.equip(G.profile.inv[-1].uid,"main"); if q[1]=="sword": G.buy("shield")
		G.begin_trial(5); G.set_flag("hall_done"); var w=load("res://levels/floor1.gd").new(); root.add_child(w); RenderingServer.render_loop_enabled=false
		for i in 3: await physics_frame
		for e in w.enemies.duplicate(): w.enemies.erase(e); e.queue_free()
		var p=w.player; var b=B.new(); p.brain=b; p.global_position=Vector3(0,0,-20); p.facing=PI; p.cam.yaw=0; p.cam.pitch=-.1; p.cam.snap(); p.reset_physics_interpolation()
		if q[2]=="sprint": b.h={"sprint":1}
		if q[2]=="jog": p._tense_t=99
		if q[2] in ["light","heavy"]: b.mv=Vector2.ZERO; b.p={q[2]:1}; for i in (24 if q[2]=="light" else 46): await physics_frame
		elif q[2]=="wall": p.global_position=Vector3(0,0,-13.0); b.mv=Vector2.ZERO; for i in 40: await physics_frame
		else: for i in 34: await physics_frame
		if q[3]!=0: var t=p.global_position+Vector3(sin(q[3])*-2.6,1.35,-2.0*cos(q[3])); p.cam.override_xf=Transform3D(Basis(),t).looking_at(p.global_position+Vector3(0,1.0,0)); p.cam._ov=1.0
		RenderingServer.render_loop_enabled=true
		for i in 5: await process_frame
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT")+"k%d.jpg"%n,.9); w.queue_free(); await process_frame; n+=1
	quit()
