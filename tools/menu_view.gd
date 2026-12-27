extends SceneTree
## Quick look at chosen pages without drawing the town. -s tools/menu_view.gd -- status shop_potion class_Reaver ...
func _init(): run.call_deferred()
func run():
	SaveStore.dir="user://mv/"; RenderingServer.render_loop_enabled=false; root.size=Vector2i(1280,720); var G=root.get_node("Game"); var m=load("res://main.tscn").instantiate(); root.add_child(m); m.set_process_unhandled_input(false); var n=0
	await create_timer(1.0).timeout; var pages=OS.get_cmdline_user_args()
	var snap=func(n):
		RenderingServer.render_loop_enabled=true
		for i in 5: await process_frame
		root.get_texture().get_image().save_jpg("/tmp/m%02d.jpg"%n,.9); RenderingServer.render_loop_enabled=false
	for p in pages: if p.begins_with("class_"): m.title._c.cls=p.substr(6); m.title._c.female=n%2==1; m.title.show_class(); await create_timer(1.0).timeout; await snap.call(n); n+=1
	G.create(0,"Rowan Vale",false,OS.get_environment("CLS") if OS.get_environment("CLS")!="" else "Reaver","Easy"); G.profile.lore_seen=true; G.profile.guide_done=true; G.profile.points=4; G.profile.titles=["easy_boss","easy_flawless"]; G.profile.eq_titles=["easy_boss","easy_flawless"]; G.profile.meal="stew"; m._enter(0)
	while m.stage==null or m.stage.player==null: await process_frame
	await create_timer(2.0).timeout; m.stage.visible=false
	for p in pages:
		if p.begins_with("class_"): continue
		if p in ["offer","clear"]: G.profile.offer=G._offers(1,{"mode":"Normal","seed":4},"A")
		for f in ["jailer","freed","walk","sender","hundred","ten_falls"]: G.feat(f)
		var res={"rank":"A","hurt":41.0,"floor":1,"mode":"Normal","xp":420,"gold":380,"kills":9,"items":["The Thrown Shield","Uncommon Iron Axe"],"found":["The hidden cells"],"level0":1,"level1":3,"points":10,"gold0":600,"gold1":980,"titles":["normal_boss"],"feats":["f1_normal","jailer","freed","walk"],"flawless":false,"time":512.0,"spell":true,"xp_now":40,"xp_need":200,"omen":false}
		m._open(p,res if p=="clear" else null); await create_timer(1.0).timeout; await snap.call(n); n+=1; m.panel.free(); m.panel=null
	quit()
