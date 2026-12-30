extends SceneTree
## Named pictures of every creature:  godot -s tools/people_art/bestiary.gd -- OUTDIR   (one sheet for each group)
const SHEETS := [
	["goblins", "Goblins  (floors 1 to 4)", [["weak", 1, "Goblin Runt", "all floors"], ["goblin", 1, "Goblin Raider", "floors 1-3"], ["warrior", 1, "Shield Goblin", "floors 1-2"], ["archer", 1, "Goblin Archer", "floors 1-4"], ["shaman", 1, "Goblin Shaman", "floors 1-5"]]],
	["goblins2", "Goblin specialists", [["bomber", 1, "Powder Goblin", "all floors"], ["horn", 1, "Goblin Hornblower", "all floors"], ["thief", 1, "Goblin Cutpurse", "all floors"], ["duelist", 1, "Knight Goblin", "floor 1 duel"], ["golden", 1, "Golden Goblin", "rare, any floor"]]],
	["hobgoblins", "Gloom Goblin, Hobgoblins and Bugbear  (floors 2 to 10)", [["stalker", 3, "Gloom Goblin", "floors 2-6"], ["goblin", 5, "Hobgoblin Raider", "floors 4-6"], ["warrior", 5, "Hobgoblin Soldier", "floors 3-6"], ["archer", 6, "Hobgoblin Archer", "floors 5-10"], ["stalker", 9, "Bugbear", "floors 7-10"]]],
	["orcs", "Orcs  (floors 2 to 10)", [["brute", 2, "Orc Butcher", "floors 2-4"], ["goblin", 9, "Orc Raider", "floors 7-10"], ["warrior", 9, "Orc Guard", "floors 7-10"], ["shaman", 9, "Orc Shaman", "floors 6-10"]]],
	["giants", "Trolls and Ogres  (floors 5 to 10)", [["brute", 6, "Stone Troll", "floors 5-7"], ["brute", 9, "Ogre", "floors 8-10"], ["cooper", 9, "Ogre Cooper", "cellars"], ["jailer", 1, "Ogre Jailer", "floor 1 cells"]]],
	["wardens1", "Wardens, floor 1  (one for each difficulty)", [["warden_easy", 1, "The Goblin Warden", "Easy"], ["warden_iron", 1, "The Iron Warden", "Normal"], ["warden_ash", 1, "Ash Bow", "Hard"], ["warden_shaman", 1, "The Mending Voice", "Nightmare"]]],
	["wardens2", "Wardens, floors 2 to 6", [["warden_keys", 2, "Goblin Chieftain", "The Keeper of Keys, floor 2"], ["warden_sitter", 3, "The Sitter", "troll, floor 3"], ["warden_cook", 4, "The Carver", "ogre, floor 4"], ["warden_bell", 5, "The Bell Ringer", "troll, floor 5"], ["warden_blind", 6, "The Blind Marksman", "gloom goblin, floor 6"]]],
	["wardens3", "Wardens, floors 7 to 10", [["warden_candle", 7, "The Candle Eater", "goblin hexer, floor 7"], ["warden_captain", 8, "The Broken Captain", "orc, floor 8"], ["warden_quiet", 9, "The Quiet One", "gloom goblin, floor 9"], ["warden_castellan", 10, "The Castellan", "orc warlord, floor 10"], ["warden_sister", 10, "The Long Sister", "gloom goblin, floor 3"]]]]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	root.size = Vector2i(1600, 900)
	for i in 20: await process_frame
	var out: String = OS.get_cmdline_user_args()[0]; var only := OS.get_cmdline_user_args().slice(1); var Lk = load("res://actors/looks.gd"); var P = load("res://actors/people.gd"); root.msaa_3d = Viewport.MSAA_4X
	var r := Node3D.new(); root.add_child(r); var cam := Camera3D.new(); cam.projection = 1; cam.keep_aspect = Camera3D.KEEP_WIDTH; r.add_child(cam)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-36, 38, 0); l.light_energy = 1.25; l.light_color = Color(1, .94, .84); l.shadow_enabled = true; r.add_child(l)
	var l2 := DirectionalLight3D.new(); l2.rotation_degrees = Vector3(-18, -150, 0); l2.light_energy = .7; l2.light_color = Color(.65, .78, 1); r.add_child(l2)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.17, .19, .23); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(.55, .60, .70); e.environment.ambient_light_energy = .55; e.environment.tonemap_mode = 3; r.add_child(e)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(60, 60); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.24, .26, .30); fm.roughness = .95; fl.material_override = fm; r.add_child(fl); fl.position.y = -.01
	var ui := CanvasLayer.new(); root.add_child(ui)
	var want: Array = SHEETS.filter(func(s: Array) -> bool: return only.is_empty() or s[0] in only); want.push_front(want[0]) # the first one is taken before the window has settled, so take it twice
	for s: Array in want:
		var n: int = s[2].size(); var step := 2.15; var tall: bool = s[0] in ["orcs", "giants", "wardens1", "wardens2", "wardens3"]; step = 1.95 if tall else 1.55; root.size = Vector2i(1600, 900); await process_frame; var v := root.get_visible_rect().size; var cw := v.x / n; cam.size = step * n; cam.position = Vector3(0, 1.10 if tall else .92, 14); var born: Array = []
		var t := _label(s[1], 34, Vector2(0, 14), v.x); ui.add_child(t); born.append(t)
		for i in n:
			var q: Array = s[2][i]; var g = Lk.make(q[0], q[1]); r.add_child(g); g.position.x = (i + .5 - n / 2.0) * step; g.rotation_degrees.y = 24; born.append(g)
			for k in 90: g.advance(1.0 / 60)
			var a := _label(q[2], 27 if n < 5 else (24 if n == 5 else 20), Vector2(cw * i, v.y - 92), cw); var b := _label(q[3], 19, Vector2(cw * i, v.y - 50), cw); b.modulate = Color(.75, .80, .88); ui.add_child(a); ui.add_child(b); born.append(a); born.append(b)
		for i in 14: await process_frame
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, s[0]], .92); for b in born: b.queue_free()
		await process_frame
	quit()
func _label(text: String, size: int, at: Vector2, w: float) -> Label:
	var a := Label.new(); a.text = text; a.position = at; a.size.x = w; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; a.add_theme_font_size_override("font_size", size); a.add_theme_color_override("font_outline_color", Color(0, 0, 0)); a.add_theme_constant_override("outline_size", 6); return a
