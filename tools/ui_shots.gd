extends SceneTree
func _init(): run.call_deferred()
var n=0
func shot(k=6):
	for i in k: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/u%d.jpg"%n,.85); n+=1
func run():
	SaveStore.dir="user://ui_shots/"; for i in 3: SaveStore.erase(i)
	root.size=Vector2i(1280,720) if OS.get_environment("WIDE")=="" else Vector2i(2560,1080); var G=root.get_node("Game"); var S=root.get_node("Settings"); S.v.quality=1; S.apply()
	var m=load("res://main.tscn").instantiate(); root.add_child(m); m.set_process_unhandled_input(false)
	await create_timer(1.2).timeout; await shot()
	var only=OS.get_environment("ONLY").split(",",false); var t=m.title; t._c.name="Rowan Vale"
	if only.is_empty() or "title" in only:
		t.show_slots(true); await create_timer(.4).timeout; await shot()
		t.show_identity(); await create_timer(.6).timeout; await shot()
	if only.is_empty() or "class" in only:
		for c in ["Knight","Vanguard","Reaver","Sentinel","Ranger"]:
			t._c.cls=c; t._c.female=c in ["Reaver"]; t.show_class(); await create_timer(1.2).timeout; await shot()
		t._c.cls="Knight"; t.show_diff(); await create_timer(.4).timeout; await shot()
	if only.size()==1 and only[0] in ["class","title"]: quit(); return
	G.create(0,"Rowan Vale",false,"Knight","Easy"); G.profile.lore_seen=true; G.profile.guide_done=true; m._enter(0); await create_timer(2.5).timeout; await shot()
	m._open("lore"); await create_timer(1.2).timeout; await shot()
	if "pages" in only: m.stage.visible=false
	m.panel.tab=2; m.panel._build(); await create_timer(1.2).timeout; await shot()
	m.stage.visible=false; G.profile.points=3; G.profile.marks={"thorn":60.0,"iron":30.0}; G.profile.notes={"goblin":{"moves":{"quick":2},"kills":4,"falls":1}}
	for k in ["pause","status","inventory","character","marks","notes","titles","shop","gate","mirror"]: m.panel.kind=k; m.panel._build(); await create_timer(.25).timeout; await shot()
	for i in 6: m.panel.kind="settings"; m.panel.tab=i; m.panel._build(); await create_timer(.25).timeout; await shot()
	G.begin_trial(3); G.gain_xp(260); G.gain_gold(140); G.discover("f1_cells","The hidden cells",25); var r=G.bank(1); m.panel.kind="clear"; m.panel._build(r); await create_timer(1.8).timeout; await shot()
	G.begin_trial(3); m.panel.kind="death"; m.panel._build({"result":"ended","cause":"Goblin","xp":40,"gold":22,"items":0,"foe":"goblin","move":"quick","marks0":{}}); await create_timer(.4).timeout; await shot()
	quit()
