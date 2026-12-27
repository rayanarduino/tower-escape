extends SceneTree
func _init(): run.call_deferred()
func run():
	var r=Node3D.new(); root.add_child(r); root.size=Vector2i(1600,900)
	var cam=Camera3D.new(); cam.projection=1; cam.size=2.3; r.add_child(cam); cam.position=Vector3(0,1.15,8); var l=DirectionalLight3D.new(); l.rotation_degrees=Vector3(-35,-40,0); r.add_child(l)
	var e=WorldEnvironment.new(); e.environment=Environment.new(); e.environment.background_mode=1; e.environment.background_color=Color(.2,.21,.25); e.environment.ambient_light_source=2;e.environment.ambient_light_color=Color(.6,.6,.7); r.add_child(e)
	var i=0
	for q in [["body",200],["Tunic",200],["Skirt",200],["body",20],["Tunic",20]]:
		var g=Rig.new(); r.add_child(g); g.build(i%2==1 and false,{"tunic":Color(.3,.4,.62)}); g.set_weapon("w_spear"); g.combat=true; g.position.x=(i-2)*.85; g.rotation_degrees.y=q[1]
		for m in g.skel.get_children(): if m is MeshInstance3D: m.visible=(m==g.body if q[0]=="body" else m.name==q[0])
		i+=1
	for k in 45: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/cl.jpg"); quit()
