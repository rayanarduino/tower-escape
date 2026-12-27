extends SceneTree
# args: out yaw zoom "look:weapon:shield:clip@t" ...
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); var r=Node3D.new(); root.add_child(r); root.size=Vector2i(1700,850)
	var cam=Camera3D.new(); r.add_child(cam); cam.fov=30
	var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-35,30,0); l.shadow_enabled=true; l.light_color=Color(1,.86,.7); l.light_energy=1.7; r.add_child(l)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.16,.17,.2); e.environment.ambient_light_source=2;e.environment.ambient_light_color=Color(.5,.55,.7);e.environment.ambient_light_energy=.9; e.environment.tonemap_mode=3; r.add_child(e)
	var n=a.size()-3
	for i in n:
		var p=a[3+i].split(":"); var g:Node3D
		if p[0] in ["m","f"]: g=Rig.new(); r.add_child(g); g.build(p[0]=="f",{"tunic":Color(.3,.4,.62),"mantle":true})
		else: g=load("res://actors/looks.gd").make(p[0]); r.add_child(g)
		g.position=Vector3((i-(n-1)/2.0)*1.75,0,0); g.rotation_degrees.y=float(a[1])
		if p.size()>1 and p[1]!="": g.set_weapon(p[1],p.size()>2 and p[2]=="1")
		if p.size()>3 and p[3]!="":
			var q=p[3].split("@"); g.play(q[0],-1,true,0,true); g._full=1;g._upper=1;g._xf=g._slot; g._phase=[[1000.0,float(q[1]),float(q[1])]]
	for i in n:
		var q=a[3+i].split(':'); if q.size()>4: var gg=r.get_child(3+i); gg.combat=q[4].contains('r'); gg.motion(Vector2(0,2.1 if q[4].contains('w') else (4.5 if q[4].contains('j') else (7.0 if q[4].contains('s') else 0.0))))
	cam.position=Vector3(0,1.0,n*1.75/2.0/tan(deg_to_rad(27))/float(a[2])+.4)
	for k in (45 if n<9 else 8): await process_frame
	root.get_texture().get_image().save_jpg(a[0]); quit()
