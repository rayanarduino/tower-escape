class_name SaveStore
extends RefCounted
## Versioned, checksummed JSON slots with a temp write, a verified backup and recovery.

const HOME := "user://tower_escape_v1/"
static var dir := home(OS.get_cmdline_args())
## The player's own saves, unless a test or a tool was started: those get a throwaway folder of their own, whether or not they remember to ask for one.
static func home(args: PackedStringArray) -> String:
	for a in args: var b := a.replace("\\", "/").trim_prefix("res://"); if a in ["-s", "--script"] or b.begins_with("tests/") or b.begins_with("tools/"): return "user://scratch_%d/" % OS.get_process_id()
	return HOME

static func path(slot: int) -> String: return dir + "slot_%d.json" % slot

static func write(slot: int, data: Dictionary) -> bool: return write_file(path(slot), data)

static func write_file(p: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var body := JSON.stringify(data)
	var text := JSON.stringify({"schema": Data.VERSION, "sha": body.sha256_text(), "body": body})
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(text); f.flush(); f.close()
	if _read(p + ".tmp").is_empty(): return false
	var g := func(x: String) -> String: return ProjectSettings.globalize_path(x)
	if FileAccess.file_exists(p) and not _read(p).is_empty():
		if FileAccess.file_exists(p + ".bak"): DirAccess.remove_absolute(g.call(p + ".bak"))
		DirAccess.rename_absolute(g.call(p), g.call(p + ".bak"))
	elif FileAccess.file_exists(p):
		DirAccess.rename_absolute(g.call(p), g.call(p + ".corrupt"))
	return DirAccess.rename_absolute(g.call(p + ".tmp"), g.call(p)) == OK

static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK: return {}
	var o: Variant = j.data
	if typeof(o) != TYPE_DICTIONARY or not o.has("body") or not o.has("sha"): return {}
	if String(o.body).sha256_text() != o.sha: return {}
	if j.parse(o.body) != OK or typeof(j.data) != TYPE_DICTIONARY: return {}
	return j.data

## Returns {} when the slot is empty or unrecoverable. Falls back to the backup without touching the main file.
static func read(slot: int) -> Dictionary: return read_file(path(slot))

static func read_file(p: String) -> Dictionary:
	for q in [p, p + ".bak"]:
		var d := _read(q)
		if not d.is_empty(): return migrate(d)
	return {}

static func read_plain(p: String) -> Dictionary:
	for q in [p, p + ".bak"]:
		var d := _read(q)
		if not d.is_empty(): return d
	return {}

static func damaged(slot: int) -> bool:
	return FileAccess.file_exists(path(slot)) and _read(path(slot)).is_empty()

static func erase(slot: int) -> void:
	for s in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path(slot) + s): DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot) + s))

static func migrate(d: Dictionary) -> Dictionary:
	var base := blank("", false, "Knight")
	_fill(d, base)
	# a climb under way carries its own copies of the climber
	if typeof(d.get("trial")) == TYPE_DICTIONARY:
		for t: Variant in [d.trial, d.trial.get("cp")]: if typeof(t) == TYPE_DICTIONARY and typeof(t.get("work")) == TYPE_DICTIONARY: _fill(t.work, base, ["trial"])
	return d

## Adds what is missing, at every depth, and never touches what is there.
static func _fill(d: Dictionary, base: Dictionary, skip := []) -> void:
	for k in base:
		if k in skip: continue
		if not d.has(k): d[k] = base[k].duplicate(true) if base[k] is Dictionary or base[k] is Array else base[k]
		elif d[k] is Dictionary and base[k] is Dictionary: _fill(d[k], base[k])

static func blank(pname: String, female: bool, cls: String) -> Dictionary:
	return {"v": Data.VERSION, "name": pname, "female": female, "cls": cls, "level": 1, "xp": 0, "gold": 600, "points": 0,
		"attr": {"vit": 0, "str": 0, "dex": 0, "int": 0, "agi": 0, "def": 0}, "inv": [], "next_uid": 1, "equip": {}, "potions": {"health": 0, "mana": 0, "full": 0}, "sel_potion": "health",
		"mastery": {}, "skills": [], "passives": [], "loadout": {}, "titles": [], "eq_titles": [], "clears": {}, "deaths": 0, "ledger": [], "found": [], "difficulty": "Easy",
		"trial": null, "tx": 0, "guide_done": false, "fight_done": false, "lore_seen": false, "claim": [], "meal": "", "highest": 0, "floor": 1, "marks": {}, "notes": {}, "fell": {}, "ranks": {}, "saved": 0, "feats": {}, "tally": {}, "story": {}, "relics": [], "offer": [], "owed_xp": 0}
