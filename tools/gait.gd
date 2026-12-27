extends SceneTree
# rows of clips sampled over a cycle, seen from the side
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); var r=Node3D.new(); root.add_child(r); root.size=Vector2i(1500,int(a.size()-1)*250)
	var cam=Camera3D.new(); cam.projection=1; r.add_child(cam); var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-35,-40,0); r.add_child(l)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.2,.21,.25); e.environment.ambient_light_source=2;e.environment.ambient_light_color=Color(.6,.6,.7); r.add_child(e)
	var rows=a.size()-1
	for i in rows:
		var L=Rig.LIB.get_animation(a[i+1]).length
		for k in 7:
			var g=Rig.new(); r.add_child(g); g.build(false,{"tunic":Color(.3,.4,.6)}); g.position=Vector3(k*1.7,-i*2.1,0); g.rotation_degrees.y=90; g.play(a[i+1],-1,true,0,true); g._full=1;g._upper=1;g._xf=g._slot; g._phase=[[1000.0,L*k/7,L*k/7]]
	cam.size=rows*2.1; cam.position=Vector3(5.1,-(rows-1)*1.05+.95,8)
	for i in 6: await process_frame
	root.get_texture().get_image().save_jpg(a[0]); 
	# ground speed of the planted foot
	for n in ["LightWalking","HeavyWalking","LightRunning","HeavyRunning","Sprint"]:
		var g=Rig.new(); r.add_child(g); g.build(false,{}); var L=Rig.LIB.get_animation(n).length; var mx=0.0; var prev=null; var sp=[]; var chest=0.0
		for k in 41:
			g.play(n,-1,true,0,true); g._full=1;g._upper=1;g._xf=g._slot; g._phase=[[1000.0,L*k/40,L*k/40]]; g.advance(0.0001); g.skel.force_update_all_bone_transforms()
			var fl=g.skel.get_bone_global_pose(g.skel.find_bone("LeftFoot")).origin; var ch=g.skel.get_bone_global_pose(g.skel.find_bone("Neck")).origin-g.skel.get_bone_global_pose(g.skel.find_bone("Hips")).origin; chest+=rad_to_deg(atan2(ch.z,ch.y))/41
			if prev!=null and fl.y<.17: sp.append((prev.z-fl.z)/(L/40)); 
			prev=fl
		sp.sort(); print(n," foot m/s ",sp[sp.size()/2] if sp.size() else -1," lean deg ",chest)
	quit()
