extends SceneTree
## A line-up of enemies in daylight. -s tools/monsters.gd -- OUT id[:posture|clip] ...
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); var looks=load("res://actors/looks.gd"); root.size=Vector2i(1600,620); var w=Node3D.new(); root.add_child(w)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.62,.76,.92); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color(.8,.86,1); e.environment.ambient_light_energy=.7; w.add_child(e)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-48,28,0); s.light_energy=1.2; w.add_child(s)
	var c=Camera3D.new(); w.add_child(c); var n=a.size()-1; c.fov=32; c.position=Vector3(0,1.05,.6+n*1.02); 
	for i in n:
		for back in 1:
			var q=a[i+1].split(":"); var r=looks.make(q[0]); w.add_child(r); r.position=Vector3((i-(n-1)/2.0)*1.3,0,0); r.rotation.y=-.35 if not q[0].begins_with("-") else 2.8
			if q.size()>1:
				if q[1] in ["horn","beg","doze","salute"]: r.posture=q[1]
				elif q[1]=="back": r.rotation.y=2.6
				else: r.play(q[1],-1,true,0,true)
	for i in 50: await process_frame
	root.get_texture().get_image().save_jpg(a[0],.9); quit()
