extends SceneTree
## A jump, frame by frame. -s tools/jump_view.gd -- RUN WEAPON
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args(); var run_=float(a[0]); root.size=Vector2i(300,400); var w=Node3D.new(); root.add_child(w); var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.6,.7,.85); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color.WHITE; e.environment.ambient_light_energy=.7; w.add_child(e); var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-40,30,0); w.add_child(l); var c=Camera3D.new(); w.add_child(c); c.fov=32
	var g=MeshInstance3D.new(); g.mesh=BoxMesh.new(); g.mesh.size=Vector3(6,.1,6); g.position.y=-.05; w.add_child(g)
	var wp=Data.WEAPONS[a[1]].prop; var r=Looks.player({"cls":{"sword":"Knight","axe":"Reaver","hammer":"Vanguard","spear":"Sentinel","bow":"Ranger","staff":"Mage"}[a[1]],"female":false}); w.add_child(r); r.set_weapon(wp,a[1]=="sword"); r.set_process(false); r.motion(Vector2(0,5.2*run_)); for i in 60: r.advance(1/60.0)
	c.look_at_from_position(Vector3(-4.4,1.3,1.6),Vector3(0,1.25,0)); var v=6.35; var y=0.0; var n=0; r.leap(run_)
	for i in 66:
		if y>=0 and (i==0 or y>0): v-=(18.0 if v>0 else 21.0)/60; y+=v/60; r.air_v=v
		if y<=0 and r.airborne and i>2: y=0; r.airborne=false; r.land(.5 if run_<.3 else .3)
		r.position.y=maxf(y,0); r.set_process(false); r.advance(1/60.0)
		if i in [1,4,8,14,20,26,32,38,42,46,50,58]:
			for k in 2: await process_frame
			root.get_texture().get_image().save_jpg("/tmp/j%02d.jpg"%n,.92); n+=1
	quit()
