extends SceneTree
## Photographs the realistic street from fixed places:
##   godot --fixed-fps 60 -s tools/slice_shots.gd -- OUT quality [view ...]
## Views: street, shop, knight, goblin, fight, up. Default is street, shop and knight.
const VIEWS := {"street": [Vector3(1.2, 1.75, 108.5), Vector3(-.6, 3.2, 70), 62.0], "shop": [Vector3(2.2, 1.7, 94.5), Vector3(-9, 2.5, 86.5), 60.0], "right": [Vector3(-3.5, 1.7, 98), Vector3(9, 2.6, 87), 62.0], "up": [Vector3(0, 1.7, 84), Vector3(0, 22, 0), 72.0], "back": [Vector3(-1, 1.8, 73), Vector3(2, 3, 110), 62.0]}
func _init(): run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args(); var q := int(a[1]) if a.size() > 1 else 2; var vs := a.slice(2) if a.size() > 2 else PackedStringArray(["street", "shop", "knight"]); root.size = Vector2i(1280, 720); RenderingServer.render_loop_enabled = false
	var m = load("res://levels/slice_street.tscn").instantiate(); root.add_child(m); m._read.visible = false; m.hud.visible = false; var s = m.stage; s.look(q); s.set_foes(false); await create_timer(1.0).timeout; var c := Camera3D.new(); c.far = 900; root.add_child(c)
	for v in vs:
		var p = s.player; s.set_foes(false); p.global_position = Vector3(-1.4, 0, 101.5); p.facing = PI; p.frozen = true
		if v == "knight" or v == "face": p.facing = .5
		if v in ["goblin", "gobface", "fight"]:
			var e = s.spawn("goblin", Vector3(.6, 0, 97.2) if v == "fight" else Vector3(1.0, 0, 100), .3 if v != "fight" else 0.0, "shot"); if v != "fight": e.ai = 0; e.set_physics_process(false)
		if v == "fight": p.frozen = false; p.global_position = Vector3(.2, 0, 99.0); p.facing = PI
		p.reset_physics_interpolation(); await create_timer(1.2).timeout
		if v == "fight": p.rig.strike("SlashH_R2L", [.30, .16, .5]) if p.rig.swings else null; await create_timer(.34).timeout
		if VIEWS.has(v): c.fov = VIEWS[v][2]; c.global_position = VIEWS[v][0]; c.look_at(VIEWS[v][1])
		else:
			var h: Vector3 = p.global_position + Vector3(0, 1.15, 0); match v:
				"knight": c.fov = 40; c.global_position = h + Vector3(1.9, .35, 3.0); c.look_at(h + Vector3(0, -.12, 0))
				"face": c.fov = 26; c.global_position = p.global_position + Vector3(.95, 1.74, 1.5); c.look_at(p.global_position + Vector3(0, 1.66, 0))
				"goblin": c.fov = 40; c.global_position = Vector3(2.4, 1.4, 102.7); c.look_at(Vector3(1.0, .82, 100))
				"gobface": c.fov = 26; c.global_position = Vector3(1.75, 1.42, 101.5); c.look_at(Vector3(1.0, 1.28, 100.12))
				"fight": c.fov = 44; c.global_position = Vector3(3.4, 1.5, 101.4); c.look_at(Vector3(.3, .95, 98.4))
		c.make_current(); RenderingServer.render_loop_enabled = true; paused = v in ["fight"]
		for i in (26 if q else 10): await process_frame
		root.get_texture().get_image().save_jpg("%s_%s.jpg" % [a[0], v], .92); RenderingServer.render_loop_enabled = false; paused = false
	quit()
