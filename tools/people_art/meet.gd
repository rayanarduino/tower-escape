extends SceneTree
## A floor's own creatures standing in its first rooms, with a hero in front:  --fixed-fps 60 -s tools/people_art/meet.gd -- OUT "floor,class,id+id+id" ...
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args(); load("res://core/save_store.gd").dir = "user://ps/"; root.size = Vector2i(1280, 720); var G = root.get_node("Game")
	for i in range(1, a.size()):
		var q := a[i].split(","); var f := int(q[0]); G.create(0, "Rowan Vale", false, q[1], "Normal"); G.profile.lore_seen = true; G.profile.guide_done = true; G.profile.fight_done = true
		for k in range(1, f): G.profile.clears["%d:Normal" % k] = {"n": 1, "flawless": false, "best": 300.0}
		G.profile.highest = f - 1; G.set_floor(f); G.begin_trial(5); G.save(); G.close(); var m = load("res://main.tscn").instantiate(); root.add_child(m); await create_timer(.4).timeout; m._enter(0); await create_timer(4.0).timeout
		var p = m.stage.player; var c: Vector3 = p.global_position; p.cam.yaw = p.facing + PI; p.cam.pitch = -.10; var fw := Vector3(sin(p.facing), 0, cos(p.facing)); var n := q[2].split("+")
		for j in n.size():
			var e = m.stage.spawn(n[j], c + fw * 3.4 + fw.cross(Vector3.UP) * (j - (n.size() - 1) / 2.0) * 1.5, p.facing + PI, "x"); e.set_physics_process(false); print(e.display, " ", e.height)
		p.cam.snap(); await create_timer(.7).timeout; root.get_texture().get_image().save_jpg("%s%d.jpg" % [a[0], i], .9); m.queue_free(); await create_timer(.3).timeout
	quit()
