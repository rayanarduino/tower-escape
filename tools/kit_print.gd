extends SceneTree
## A fingerprint of every triangle the street kit makes, in order, and how long it takes. Run it before and after a change that should alter nothing:
##   godot --headless -s tools/kit_print.gd      (the buildings come from user://kit after the first time; empty that folder to carve them again)
func _init(): run.call_deferred()
func run():
	var SP = load("res://levels/street_plan.gd"); var SK = load("res://levels/street_kit.gd"); var best := 1e9; var r: Node3D; var k
	for n in 3:
		r = Node3D.new(); root.add_child(r); k = SK.new(); k.live = true; var t := Time.get_ticks_usec(); k.build(r, SP.plots(Rect2(-24, 66, 48, 74)), 0, 66.0, 140.0); best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
		if n < 2: r.free()
	var tris := 0; var verts := 0; var sorts := []
	for c in r.get_children():
		var s := "%s %s %s %s" % [c.get_class(), c.transform, c.get_groups(), c.visible]
		if c is MeshInstance3D and c.mesh:
			for i in c.mesh.get_surface_count():
				var a: Array = c.mesh.surface_get_arrays(i); var v := PackedVector3Array(); var cl := PackedColorArray(); var uv := PackedVector2Array(); var ix = a[12] if a[12] != null else PackedInt32Array(range(a[0].size())); verts += a[0].size()
				for z in ix:
					v.append(a[0][z])
					if a[3] != null: cl.append(a[3][z])
					if a[4] != null: uv.append(a[4][z])
				s += " %d %d %d %d %s" % [v.size(), hash(v), hash(cl), hash(uv), k._mats.find_key(c.mesh.surface_get_material(i))]; tris += v.size() / 3
		if c is Label3D: s += c.text
		sorts.append(hash(s))
	sorts.sort(); print("FP nodes %d tris %d corners %d print %d solids %d ms %.0f" % [r.get_child_count(), tris, verts, hash(sorts), hash(k.solids), best]); quit()
