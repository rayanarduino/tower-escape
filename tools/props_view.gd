extends SceneTree
func _init(): run.call_deferred()
func run():
	var r=Node3D.new(); root.add_child(r); root.size=Vector2i(1800,1100)
	var cam=Camera3D.new(); r.add_child(cam); cam.fov=40
	var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-45,35,0); l.shadow_enabled=true; l.light_color=Color(1,.85,.65); l.light_energy=1.6; r.add_child(l)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.12,.13,.16); e.environment.ambient_light_source=2;e.environment.ambient_light_color=Color(.5,.55,.7);e.environment.ambient_light_energy=.8; e.environment.tonemap_mode=3; r.add_child(e)
	var names=Kit.names(); var i=0; var cols=11
	for n in names:
		var ab:AABB=Kit.mesh(n).get_aabb(); var s=1.7/max(ab.size.x,ab.size.y,ab.size.z)
		var m=Kit.prop(n); r.add_child(m); m.scale=Vector3.ONE*s; m.rotation_degrees.y=25
		m.position=Vector3((i%cols-5)*2.1,-(i/cols-2.5)*2.05,0)-m.basis*ab.get_center()
		i+=1
	cam.position=Vector3(0,0,19.5)
	for k in 6: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/p.jpg"); quit()
