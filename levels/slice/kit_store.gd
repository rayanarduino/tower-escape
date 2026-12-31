class_name KitStore
extends RefCounted
## Remembers the finished buildings of the realistic avenue on this computer. Carving them takes seconds and always comes out the same, so it is done once for each version of the game.
## Only shapes are kept. Surfaces are given again by the kit, which knows the weather. If the file is missing or damaged, the buildings are simply made again.
const DIR := "user://kit/"
const FORM := 1                        ## raise this when the kit draws something differently without a new version of the game

static func key(of: Array) -> String:
	var src := ""; for f in ["street_kit", "kit_mesh", "street_plan", "town_mesh"]: src += FileAccess.get_md5("res://levels/%s.gd" % f)      # empty in the finished game, where the version answers for them
	return "%s%x_%x.res" % [DIR, hash(src + str(FORM) + str(ProjectSettings.get_setting("application/config/version")) + Engine.get_version_info().string), hash(var_to_str(of))]
static func keep(path: String, kit: StreetKit, nodes: Array) -> void:
	var box := Node3D.new(); var par: Node = nodes[0].get_parent() if not nodes.is_empty() else null; if par == null: box.free(); return
	box.set_meta("kit", [kit.solids, kit._decals, kit._tubs]); var seen := {}
	for n: Node in nodes:
		par.remove_child(n); box.add_child(n); n.owner = box; n.set_meta("sets", n.get_groups())
		if n is MeshInstance3D and not seen.has(n.mesh): seen[n.mesh] = range(n.mesh.get_surface_count()).map(func(i: int) -> Material: return n.mesh.surface_get_material(i)); for i in n.mesh.get_surface_count(): n.mesh.surface_set_material(i, null)
	var ps := PackedScene.new(); if ps.pack(box) == OK:
		DirAccess.make_dir_recursive_absolute(DIR); for f in DirAccess.get_files_at(DIR): if not ".new" in f and f.get_slice("_", 0) != path.get_file().get_slice("_", 0): DirAccess.remove_absolute(DIR + f)      # what an older version left
		var tmp := "%s.%d.new.res" % [path, OS.get_process_id()]; if ResourceSaver.save(ps, tmp, ResourceSaver.FLAG_COMPRESS) == OK: DirAccess.rename_absolute(tmp, path)
	for m: ArrayMesh in seen: for i in seen[m].size(): m.surface_set_material(i, seen[m][i])
	for n in nodes: n.owner = null; n.remove_meta("sets"); box.remove_child(n); par.add_child(n)
	box.free()
static func fetch(path: String, kit: StreetKit) -> bool:
	if not FileAccess.file_exists(path): return false
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene; if ps == null or not ps.can_instantiate(): return false
	var box := ps.instantiate(); var q: Variant = box.get_meta("kit", null); if not q is Array or q.size() != 3 or box.get_child_count() == 0: box.free(); return false
	var done := {}
	for n in box.get_children():
		if n is MeshInstance3D and n.mesh != null and not done.has(n.mesh):
			done[n.mesh] = true; for i in n.mesh.get_surface_count(): var k: String = n.mesh.surface_get_name(i); if kit._mats.has(k): n.mesh.surface_set_material(i, kit._mats[k])
		for g in n.get_meta("sets", []): n.add_to_group(g)
		# a name of its own: the engine hands out numbered names without looking whether a kept piece already has one, and the piece that loses is never cleared away
		n.remove_meta("sets"); n.owner = null; box.remove_child(n); n.name = "Kept_%s_%d" % [path.get_file().get_basename(), kit._root.get_child_count()]; kit._root.add_child(n)
	kit.solids.assign(q[0]); kit._decals.assign(q[1]); kit._tubs.assign(q[2]); box.free(); return true
