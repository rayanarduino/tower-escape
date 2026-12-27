extends SceneTree
## Close-ups of every grip. -s tools/grip_view.gd
func _init(): run.call_deferred()
func run():
	root.size=Vector2i(480,540); var w=Node3D.new(); root.add_child(w); var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.6,.7,.85); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color.WHITE; e.environment.ambient_light_energy=.7; w.add_child(e); var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-40,30,0); w.add_child(l); var c=Camera3D.new(); w.add_child(c); c.fov=24
	var n=0
	for q in [["Knight","w_sword",true],["Reaver","w_axe",false],["Vanguard","w_hammer",false],["Sentinel","w_spear",false],["Ranger","w_bow",false],["Mage","w_staff",false]]:
		for rd in [true,false]:
			if not rd and n>7: continue
			var r=Looks.player({"cls":q[0],"female":n%4>1}); w.add_child(r); r.set_weapon(q[1],q[2]); r.combat=rd; r.set_process(false); for i in 90: r.advance(1/60.0)
			r.set_process(true); for i in 3: await process_frame
			c.look_at_from_position(Vector3(-1.1 if q[1]!="w_bow" else 1.1,1.25,2.6),Vector3(-.08 if q[1]!="w_bow" else .1,1.05,.1)); for i in 3: await process_frame
			root.get_texture().get_image().save_jpg("/tmp/g%02d.jpg"%n,.92); n+=1; r.queue_free(); await process_frame
	quit()
