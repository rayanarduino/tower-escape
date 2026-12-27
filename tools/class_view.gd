extends SceneTree
## Every class, front and back. -s tools/class_view.gd
func _init(): run.call_deferred()
func run():
	root.size=Vector2i(1800,1000); RenderingServer.render_loop_enabled=false; var w=Node3D.new(); root.add_child(w); var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=Environment.BG_COLOR; e.environment.background_color=Color(.62,.72,.86); e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color=Color(.75,.85,1); e.environment.ambient_light_energy=.6; w.add_child(e); var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-40,25,0); l.light_energy=1.1; w.add_child(l); var c=Camera3D.new(); w.add_child(c); c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=4.4; c.look_at_from_position(Vector3(0,1.95,12),Vector3(0,1.95,0))
	var i=0
	for k in Data.CLASSES:
		for b in 2:
			for f in 2:
				var r=Looks.player({"cls":k,"female":f==1}); w.add_child(r); r.position=Vector3(-3.35+i*1.24+f*.60,2.05-b*2.0,0); r.rotation.y=.25+b*PI; r.set_weapon(Data.WEAPONS[Data.CLASSES[k].weapon].prop if f==0 else "",k=="Knight" and f==0); r.set_armor(false,false); r.set_process(false)
				for q in 40: r.advance(1/60.0)
		i+=1
	RenderingServer.render_loop_enabled=true
	for q in 5: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/cls.jpg",.92); quit()
