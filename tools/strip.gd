extends SceneTree
## Filmstrip of one action. godot -s tools/strip.gd -- OUT.jpg CLASS ACTION YAW [frames] [zoom]
## ACTION: idle ready walk run sprint light0 light1 heavy air airheavy block <clip>. YAW 0 = seen from the front, 180 from behind, 90 from its left.
func _init(): run.call_deferred()
func run():
	var a = OS.get_cmdline_user_args(); var out = a[0]; var jobs = []; var n = 8
	for q in a.slice(1): jobs.append(q.split(","))
	var G = root.get_node("Game"); root.size = Vector2i(260 * n, 340 * jobs.size()); root.msaa_3d = Viewport.MSAA_4X; var D = load("res://core/data.gd"); var Lk = load("res://actors/looks.gd")
	var r = Node3D.new(); root.add_child(r); var cam = Camera3D.new(); cam.projection = 1; cam.size = 3.1 * jobs.size(); r.add_child(cam); cam.position = Vector3(0, 0, 30); cam.rotation.x = 0; var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -35, 0); l.light_energy = 1.1; r.add_child(l)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.44, .50, .60); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.75, .78, .88); r.add_child(e)
	var rigs = []; var W = 3.1 * jobs.size() * root.size.x / root.size.y
	for j in jobs.size():
		var cls = jobs[j][0]; var act = jobs[j][1]; var w = D.CLASSES[cls].weapon
		for i in n:
			var g = Lk.player({"cls": cls, "female": jobs[j].size() > 3 and jobs[j][3] == "f"}); var piv = Node3D.new(); r.add_child(piv); piv.add_child(g); piv.position = Vector3((i + .5 - n / 2.0) * W / n, (jobs.size() / 2.0 - j - 1) * 3.1 + .55, 0); piv.rotation_degrees = Vector3(12, 0, 0); g.rotation_degrees.y = float(jobs[j][2]); g.set_weapon(D.WEAPONS[w].prop, cls == "Knight"); g.set_process(false); rigs.append([g, act, w, i])
	await process_frame
	for q in rigs:
		var g = q[0]; var act = q[1]; var w = D.WEAPONS[q[2]]; var i = q[3]; var dt = 1.0 / 60; g.combat = act != "idle" and act not in ["walk", "run", "sprint"]
		if act in ["walk", "run", "sprint"]: g.motion(Vector2(0, {"walk": 2.1, "run": 4.5, "sprint": 7.0}[act]))
		if act == "cwalk": g.motion(Vector2(0, 2.1))
		if act == "crun": g.motion(Vector2(0, 4.5))
		for k in 70: g.advance(dt)
		var T = 1.0; var ph = []
		if act.begins_with("light") or act == "heavy":
			var m = w.heavy if act == "heavy" else w.light[int(act.right(1)) % w.light.size()]; var H = D.HEAVY; var hv = act == "heavy"; ph = [w.su * (H.su if hv else 1.0), w.ac, w.re * (H.re if hv else 1.0)]; T = ph[0] + ph[1] + ph[2]; g.strike(m.clip, ph, true)
			var marks = [0.12, ph[0] * .55, ph[0] * .92, ph[0] + ph[1] * .35, ph[0] + ph[1] * .7, ph[0] + ph[1] + .03, ph[0] + ph[1] + ph[2] * .45, T * .97]
			for k in int(marks[i] / dt): g.advance(dt)
		elif act in ["air", "airheavy"]:
			g.leap(.8); g.airborne = true; var hv = act == "airheavy"; g.hold_plunge = hv; g.strike("AirHeavy" if hv else "AirLight", [.25, .2, .3], true)
			for k in int(i * (.10 if hv else .085) / dt):
				g.air_v = 5.5 - k * dt * 19
				if hv and k > 30 and g.airborne: g.airborne = false; g.land(.6)
				g.advance(dt)
		elif act == "block": g.play("Guarding", -1, false, 0, true, 16); for k in i * 4: g.advance(dt)
		elif act in ["idle", "ready"]: g.rotation_degrees.y += i * 45; for k in 20: g.advance(dt)
		else: for k in int(i * (.62 if act in ["run", "crun", "sprint"] else 1.0) / n / dt): g.advance(dt)
	for k in 4: await process_frame
	root.get_texture().get_image().save_jpg(out, .9); quit()
