extends Node
## Autoload. Owns the banked profile, the working trial copy and every transaction between them.

signal changed
signal notice(text: String, tone: String)
signal unlocked(kind: String, id: String)

var slot := -1
var profile: Dictionary = {}
var suspended_hp := -1.0

func has_profile() -> bool: return not profile.is_empty()
func trial() -> Variant: return profile.get("trial")
func in_trial() -> bool: return has_profile() and profile.trial != null
## The state gameplay reads and writes: the working copy during a trial, otherwise the bank.
func cur() -> Dictionary: return profile.trial.work if in_trial() else profile

# ---------------------------------------------------------------- slots
func create(s: int, pname: String, female: bool, cls: String, diff: String) -> void:
	slot = s; profile = SaveStore.blank(clean_name(pname), female, cls); profile.difficulty = diff
	if cls == "Mage":
		for k in ["ember_lance", "frost_ring"]: profile.skills.append(k); _auto_assign(profile, k)
	arm_class(); profile.potions.health = 2
	save()

## Every class begins with its own weapon in hand, and keeps it. A Knight also carries a shield.
func arm_class() -> void:
	var id: String = Data.CLASSES[profile.cls].weapon; var have := false
	for it in profile.inv: if it.id == id: have = true
	if not have:
		var it := add_item(profile, id); it["bound"] = true
		if profile.inv.has(it) and (equipped("main").is_empty() or equipped("main").id == "practice"): profile.equip["main"] = it.uid; if two_handed(id): profile.equip["off"] = 0
	if profile.cls == "Knight" and not have and not profile.inv.any(func(i: Dictionary) -> bool: return i.id == "shield"):
		var sh := add_item(profile, "shield"); sh["bound"] = true
		if profile.inv.has(sh) and equipped("main").get("id", "") == "sword" and profile.equip.get("off", 0) == 0: profile.equip["off"] = sh.uid

static func clean_name(n: String) -> String:
	var o := ""
	for c in n.strip_edges(): if c != "[" and c != "]" and c.unicode_at(0) >= 32: o += c
	while o.contains("  "): o = o.replace("  ", " ")
	return o.substr(0, 18).strip_edges()

func open(s: int) -> bool:
	var d := SaveStore.read(s)
	if d.is_empty(): return false
	_ints(d); slot = s; profile = d; _rewind()
	if not in_trial(): arm_class()
	return true

## A climb that was interrupted goes on from its last doorway, with exactly what it held there. Damage and stains stay.
func _rewind() -> void:
	if not in_trial() or typeof(profile.trial.get("cp")) != TYPE_DICTIONARY: return
	var t: Dictionary = profile.trial; var b: Dictionary = t.cp.duplicate(true)
	b.lives = t.lives; b.flawless = t.flawless; b.hurt = t.get("hurt", 0.0); b.cp = t.cp; profile.trial = b

func close() -> void: profile = {}; slot = -1

func save() -> bool:
	if slot < 0: return true
	profile.saved = int(Time.get_unix_time_from_system())
	var ok := SaveStore.write(slot, profile)
	if not ok: notice.emit("Saving failed. Your last save is still intact.", "bad")
	return ok

## JSON turns integers into floats. Restore the ones used as keys, ids and counts.
static func _ints(d: Dictionary) -> void:
	for k in ["level", "xp", "gold", "points", "deaths", "next_uid", "tx", "highest", "v", "owed_xp", "floor"]: if d.has(k): d[k] = int(d[k])
	for k in ["attr", "potions", "equip"]: for q in d.get(k, {}): d[k][q] = int(d[k][q])
	for it in d.get("inv", []) + d.get("claim", []): it.uid = int(it.uid); it.rar = int(it.rar)
	if d.get("trial") != null:
		var t: Dictionary = d.trial
		_climb_ints(t)
		if t.get("cp") != null and typeof(t.cp) == TYPE_DICTIONARY and t.cp.has("work"): _climb_ints(t.cp)
static func _climb_ints(t: Dictionary) -> void:
	_ints(t.work)
	for k in ["lives", "seed", "room", "floor"]: if t.has(k): t[k] = int(t[k])
	for k in ["xp", "gold", "kills"]: if t.get("gain", {}).has(k): t.gain[k] = int(t.gain[k])

# ---------------------------------------------------------------- secrets shared by every slot
func _acc() -> Dictionary: return SaveStore.read_plain(SaveStore.dir + "unlocks.json")
func secret(id: String) -> bool: return _acc().get(id, false) == true
func unlock_secret(id: String) -> bool:
	var a := _acc()
	if a.get(id, false): return false
	a[id] = true; SaveStore.write_file(SaveStore.dir + "unlocks.json", a); return true

## Weapons this climber can buy, use and master.
func weapons() -> Array:
	var o: Array = Data.WEAPON_ORDER.duplicate()
	if secret("mage") or has_profile() and cur().inv.any(func(i: Dictionary) -> bool: return i.id == "staff"): o.append("staff")
	return o

# ---------------------------------------------------------------- items
func item(uid: int, d: Dictionary = {}) -> Dictionary:
	for it in (d if not d.is_empty() else cur()).inv: if it.uid == uid: return it
	return {}

func equipped(sl: String) -> Dictionary:
	var u: int = cur().equip.get(sl, 0)
	return item(u) if u else {}

static func item_name(it: Dictionary) -> String:
	var b: String = Data.WEAPONS[it.id].name if Data.WEAPONS.has(it.id) else Data.ITEMS[it.id].name
	return b if it.rar == 0 else "%s %s" % [Data.RARITY[it.rar], b]

static func slot_of(id: String) -> String: return "main" if Data.WEAPONS.has(id) else Data.ITEMS[id].slot

func add_item(d: Dictionary, id: String, rar := 0) -> Dictionary:
	var it := {"uid": d.next_uid, "id": id, "rar": rar, "dur": 100.0}
	d.next_uid += 1
	if d.inv.size() < 50: d.inv.append(it)
	else: d.claim.append(it)
	return it

static func two_handed(id: String) -> bool: return Data.WEAPONS.has(id) and Data.WEAPONS[id].hands == 2

func can_equip(uid: int, sl: String) -> String:
	var it := item(uid)
	if it.is_empty(): return "You no longer own that."
	var want := slot_of(it.id)
	if want == "main" and sl not in ["main", "alt"]: return "Weapons go in hand."
	if want == "acc" and sl not in ["acc1", "acc2"]: return "That is an accessory."
	if want not in ["main", "acc"] and sl != want: return "It does not fit there."
	if want == "off" and (cur().equip.get("main", 0) == 0 or two_handed(equipped("main").id) or equipped("main").id == "practice"): return "A shield needs a sword or axe in hand."
	return ""

func equip(uid: int, sl := "") -> String:
	var it := item(uid)
	if it.is_empty(): return "You no longer own that."
	if sl == "":
		sl = slot_of(it.id)
		if sl == "acc": sl = "acc1" if cur().equip.get("acc1", 0) == 0 else "acc2"
		if sl == "main" and cur().equip.get("main", 0) != 0 and cur().equip.get("alt", 0) == 0 and equipped("main").id != "practice" and cur().equip.main != uid: sl = "alt"
	var e := can_equip(uid, sl)
	if e != "": return e
	var c := cur()
	for k in c.equip.keys(): if c.equip[k] == uid: c.equip[k] = 0
	c.equip[sl] = uid
	if c.equip.get("main", 0) == 0: c.equip["off"] = 0
	if sl == "main" and two_handed(it.id): c.equip["off"] = 0
	_commit_hub()
	return ""

func unequip(sl: String) -> void:
	cur().equip[sl] = 0
	if sl == "main": cur().equip["off"] = 0
	_commit_hub()

func swap_weapon() -> bool:
	var c := cur(); var a: int = c.equip.get("main", 0); var b: int = c.equip.get("alt", 0)
	if b == 0: return false
	c.equip.main = b; c.equip.alt = a
	var off: int = c.equip.get("off", 0)
	if two_handed(item(b).id):
		if off: c["stowed_off"] = off; c.equip.off = 0
	elif off == 0 and c.get("stowed_off", 0) and not item(int(c.stowed_off)).is_empty():
		c.equip.off = int(c.stowed_off); c["stowed_off"] = 0
	changed.emit()
	return true

func _commit_hub() -> void:
	if not in_trial(): save()
	changed.emit()

static func price_of(id: String) -> int: return Data.WEAPONS[id].price if Data.WEAPONS.has(id) else (Data.POTIONS[id].price if Data.POTIONS.has(id) else Data.ITEMS[id].price)

## Purchases happen only against banked gold at the hub.
func buy(id: String, count := 1) -> String:
	if in_trial(): return "The town only trades with climbers who have come back down."
	if count <= 0: return "Choose a quantity."
	var cost := price_of(id) * count
	if cost > profile.gold: return "You need %d more gold." % (cost - profile.gold)
	if Data.POTIONS.has(id):
		if profile.potions[id] + count > 99 * 5: return "You cannot carry more."
		profile.gold -= cost; profile.potions[id] += count
	else:
		if profile.inv.size() + count > 50: return "Your pack is full."
		profile.gold -= cost
		for i in count:
			var it := add_item(profile, id)
			var s := slot_of(id)
			var tgt := "acc1" if s == "acc" else s
			if profile.equip.get(tgt, 0) == 0 or (s == "main" and equipped("main").id == "practice"): equip(it.uid, tgt)
	profile.tx += 1
	_commit_hub()
	return ""

## A meal is paid for and eaten on the spot. It replaces whatever was eaten before.
func eat(id: String) -> String:
	if in_trial(): return "There is no kitchen in here."
	if profile.meal == id: return "You have already eaten that."
	var p: int = Data.MEALS[id].price
	if p > profile.gold: return "You need %d more gold." % (p - profile.gold)
	profile.gold -= p; profile.meal = id; profile.tx += 1; tally("meals"); _commit_hub(); return ""

func sell_value(it: Dictionary) -> int:
	var base := price_of(it.id)
	if base == 0 and it.id != "practice": base = 60
	return int(base * Data.RARITY_MULT[it.rar] * .35 * (.4 + .6 * it.dur / 100.0))

func sell(uid: int) -> String:
	if in_trial(): return "The town only trades with climbers who have come back down."
	var it := item(uid)
	if it.is_empty(): return "You no longer own that."
	if Data.ITEMS.get(it.id, {}).has("rule"): return "Nobody in town would dare buy that."
	if it.id == "practice" or it.get("bound", false): return "It is bound to you."
	profile.gold += sell_value(it); profile.inv.erase(it)
	for k in profile.equip.keys(): if profile.equip[k] == uid: profile.equip[k] = 0
	if profile.equip.get("main", 0) == 0: profile.equip["off"] = 0
	profile.tx += 1; _commit_hub()
	return ""

func repair_cost() -> int:
	var c := 0
	for it in profile.inv: c += int(ceil(100.0 - it.dur))
	return c

func repair_all() -> String:
	var c := repair_cost()
	if in_trial(): return "Repairs wait at the forge in town."
	if c == 0: return "Nothing needs repair."
	if c > profile.gold: return "You need %d more gold." % (c - profile.gold)
	profile.gold -= c
	for it in profile.inv: it.dur = 100.0
	_commit_hub(); return ""

func wear(sl: String, amount := .05) -> void:
	var it := equipped(sl)
	if not it.is_empty(): it.dur = maxf(0.0, it.dur - amount)

## Nobody walks to the Tower empty-handed.
func ensure_weapon() -> void:
	if equipped("main").is_empty():
		for it in profile.inv:
			if Data.WEAPONS.has(it.id): equip(it.uid, "main"); return
		arm_class(); _commit_hub()

func claim_all() -> int:
	var n := 0
	while profile.claim.size() > 0 and profile.inv.size() < 50: profile.inv.append(profile.claim.pop_front()); n += 1
	if n: _commit_hub()
	return n

# ---------------------------------------------------------------- stats
func gear(sl: String) -> float:
	var it := equipped(sl)
	if it.is_empty(): return 0.0
	return Data.RARITY_MULT[it.rar] * (.7 if it.dur <= 0 else 1.0)

func stats() -> Dictionary:
	var c := cur(); var a := edge(); var s := {}
	var acc := func(k: String) -> float:
		var t := 0.0
		for sl in ["acc1", "acc2"]:
			var it := equipped(sl)
			if not it.is_empty(): t += float(Data.ITEMS[it.id].get(k, 0.0)) * gear(sl)
		return t
	var ti: Array = c.eq_titles; var ml: Dictionary = Data.MEALS.get(c.get("meal", ""), {})
	s.max_hp = 100.0 + 5.0 * a.vit + Rules.title_sum(ti, "hp") + acc.call("hp") + mark_val("grave") + ml.get("hp", 0)
	s.max_mp = 50.0 + 4.0 * a.int + Rules.title_sum(ti, "mp") + acc.call("mp") + ml.get("mp", 0)
	var ar: float = 4.0 * a.def
	for sl in ["head", "chest", "legs", "boots"]:
		var it := equipped(sl)
		if not it.is_empty(): ar += float(Data.ITEMS[it.id].get("armor", 0)) * gear(sl)
	s.armor = maxf(0.0, ar + ml.get("armor", 0))
	s.ward = maxf(0.0, 3.0 * (a.int + 4.0) + 1.5 * a.def)      # magical defense, on the same curve as armor
	s.move = 1.0 + clampf(.006 * a.agi, -.04, .20) + Rules.title_sum(ti, "move") + acc.call("move") + ml.get("move", 0.0)
	s.aspd = 1.0 + clampf(.006 * a.agi, -.04, .15) + Rules.title_sum(ti, "aspd")
	s.dmg_pct = acc.call("dmg_pct") + Rules.title_sum(ti, "dmg")
	s.goblin = Rules.title_sum(ti, "goblin"); s.weak = Rules.title_sum(ti, "weak"); s.res = Rules.title_sum(ti, "res")
	s.spell = 1.0 + .02 * a.int
	var w := equipped("main"); s.weapon = w.get("id", "")
	s.dmg_mult = weapon_mult(s.weapon) * (1.0 + s.dmg_pct) * (gear("main") if not w.is_empty() else 1.0)
	s.shield = not equipped("off").is_empty()
	s.spell_gear = s.spell * (gear("main") if s.weapon == "staff" else 1.0) * (1.0 + s.dmg_pct)
	s.mp_cost = .75 if c.cls == "Mage" else 1.0
	return s

## What a climber is made of: the class, plus every point spent since.
func attr(k: String) -> int: return int(Data.CLASSES[cur().cls].base[k]) + int(cur().attr[k])
## The same, measured from an ordinary person. Only the difference changes anything.
func edge() -> Dictionary:
	var o := {}
	for k in Data.ATTRS: o[k] = attr(k) - Data.ATTR_MID
	return o

func weapon_mult(id: String) -> float:
	var a := edge()
	match id:
		"bow": return 1.0 + .02 * a.dex
		"sword", "spear", "practice": return 1.0 + .02 * a.str + .01 * a.dex
		_: return 1.0 + .02 * a.str

func allocate(add: Dictionary) -> String:
	if in_trial(): return "Set your strengths before the gate."
	var n := 0
	for k in add:
		if add[k] < 0: return "Nothing to take back that way."
		n += int(add[k])
	if n > profile.points: return "Not enough points."
	for k in add: profile.attr[k] += int(add[k])
	profile.points -= n; _commit_hub(); return ""

func respec() -> void:
	if in_trial(): return
	for k in profile.attr: profile.points += profile.attr[k]; profile.attr[k] = 0
	_commit_hub()

# ---------------------------------------------------------------- mastery
func wkey(id: String) -> String: return "sword" if id == "practice" else id

func count(w: String, key: String, n := 1.0) -> void:
	if not in_trial(): return
	var m: Dictionary = cur().mastery
	if not m.has(w): m[w] = {}
	m[w][key] = m[w].get(key, 0.0) + n
	_check_unlocks(w)

func peak(w: String, key: String, v: float) -> void:
	if not in_trial(): return
	var m: Dictionary = cur().mastery
	if not m.has(w): m[w] = {}
	if v > m[w].get(key, 0.0): m[w][key] = v; _check_unlocks(w)

func progress(w: String, key: String) -> float: return cur().mastery.get(w, {}).get(key, 0.0)

func _check_unlocks(w: String) -> void:
	var c := cur()
	for id in Data.SKILLS:
		var s: Dictionary = Data.SKILLS[id]
		if s.w == w and id not in c.skills and progress(w, s.req[0]) >= s.req[1]:
			c.skills.append(id); _auto_assign(c, id); unlocked.emit("skill", id)
	if w == "*":
		for id in Data.PASSIVES:
			if id not in c.passives and progress("*", Data.PASSIVES[id].req[0]) >= Data.PASSIVES[id].req[1]:
				c.passives.append(id); unlocked.emit("passive", id)

func _auto_assign(c: Dictionary, id: String) -> void:
	var ws: Array = [Data.SKILLS[id].w] if Data.SKILLS[id].w != "*" else Data.WEAPON_ORDER + ["staff"]
	for w in ws:
		if not c.loadout.has(w): c.loadout[w] = ["", "", "", ""]
		var i: int = c.loadout[w].find("")
		if i >= 0 and id not in c.loadout[w]: c.loadout[w][i] = id

func loadout() -> Array:
	var w := wkey(String(equipped("main").get("id", "sword")))
	return cur().loadout.get(w, ["", "", "", ""])

func assign(w: String, i: int, id: String) -> void:
	var c := cur()
	if not c.loadout.has(w): c.loadout[w] = ["", "", "", ""]
	var old: int = c.loadout[w].find(id)
	if old >= 0 and id != "": c.loadout[w][old] = c.loadout[w][i]
	c.loadout[w][i] = id
	_commit_hub()

func passive(id: String) -> bool: return id in cur().passives

# ---------------------------------------------------------------- titles
func toggle_title(id: String) -> String:
	if in_trial(): return "Titles are set at the hub."
	if id in profile.eq_titles: profile.eq_titles.erase(id)
	elif profile.eq_titles.size() >= title_slots(): return "All %d title slots are in use." % title_slots()
	elif id in profile.titles: profile.eq_titles.append(id)
	_commit_hub(); return ""

func title_slots() -> int: return Data.DIFF[profile.difficulty].titles

# ---------------------------------------------------------------- marks, notes and the last fall
## These live on the profile itself, outside the trial's working copy, so a failed climb still teaches.
func mark(id: String) -> int: return Data.mark_level(id, float(profile.marks.get(id, 0.0))) if has_profile() else 0
func mark_val(id: String) -> float: return mark(id) * float(Data.MARKS[id].val)
func suffer(id: String, pts: float) -> void:
	if not in_trial() or pts <= 0: return
	var was := mark(id); profile.marks[id] = float(profile.marks.get(id, 0.0)) + pts; var is_ := mark(id)
	if is_ > was: written.emit(id, is_); changed.emit()
signal written(id: String, level: int)

func note(who: String, key: String, n := 1) -> void:
	if not in_trial() or who == "": return
	if not profile.notes.has(who): profile.notes[who] = {"moves": {}, "kills": 0, "falls": 0}
	var q: Dictionary = profile.notes[who]
	if key in ["kills", "falls"]: q[key] = int(q[key]) + n
	else: q.moves[key] = int(q.moves.get(key, 0)) + n; if q.moves[key] == 1: check_student()

## Where the last lost trial ended, and a third of the gold that was still pending.
func remember_fall(pos: Vector3, room: int, cause: String) -> void:
	if not in_trial(): return
	var last: bool = profile.trial.lives <= 1 or profile.trial.cp == null
	if last: profile.fell = {"floor": trial_floor(), "room": room, "x": pos.x, "y": pos.y, "z": pos.z, "cause": cause, "gold": int(profile.trial.gain.gold * .34)}

## The Tower's verdict on a clear.
static func rank_of(t: Dictionary, lives: int, secrets: int) -> String:
	var p := 100.0 - float(t.get("hurt", 0.0)) * .22 - (lives - int(t.lives)) * 18.0 - maxf(0, float(t.time) - 420.0) / 14.0 + secrets * 4.0
	if t.flawless: return "S"
	return "A" if p >= 82 else ("B" if p >= 62 else ("C" if p >= 40 else "D"))

func trial_floor() -> int: return int(profile.trial.get("floor", 1)) if in_trial() else 1
## Highest floor this climber may enter: one above the best clear, on any difficulty.
func top_floor() -> int: return clampi(int(profile.highest) + 1, 1, Floors.count())
func set_floor(f: int) -> void:
	if in_trial(): return
	profile.floor = clampi(f, 1, top_floor()); _commit_hub()

## Hell is never listed, named or hinted at until this climber has cleared Floor 1 on Nightmare without taking any damage.
func hell_open() -> bool: return has_profile() and profile.clears.get("1:Nightmare", {}).get("flawless", false) == true
func modes() -> Array: return Data.MODES.filter(func(k: String) -> bool: return k != "Hell" or hell_open())

func set_difficulty(m: String) -> void:
	if in_trial() or m not in modes(): return
	profile.difficulty = m
	while profile.eq_titles.size() > title_slots(): profile.eq_titles.pop_back()
	_commit_hub()

# ---------------------------------------------------------------- deeds
signal deed(id: String)
## Counts something for good. Lost climbs do not lose it.
func tally(k: String, n := 1.0) -> void:
	if not has_profile(): return
	profile.tally[k] = float(profile.tally.get(k, 0.0)) + n
	for id in Deeds.LIST: var q: Array = Deeds.LIST[id].get("tally", []); if not q.is_empty() and q[0] == k and profile.tally[k] >= q[1]: feat(id)
func tallied(k: String) -> int: return int(profile.tally.get(k, 0.0)) if has_profile() else 0
## Awards an achievement once, with its XP and its title.
func feat(id: String) -> bool:
	if not has_profile() or profile.feats.has(id) or not Deeds.LIST.has(id): return false
	var d: Dictionary = Deeds.LIST[id]; profile.feats[id] = int(Time.get_unix_time_from_system()); grant_xp(Deeds.XP)
	if d.has("title"): give_title(d.title)
	deed.emit(id)
	if not in_trial(): save()
	return true
func give_title(id: String) -> void:
	for d in [profile, cur()]: if id not in d.titles: d.titles.append(id)
	if in_trial() and profile.trial.get("cp") != null and id not in profile.trial.cp.work.titles: profile.trial.cp.work.titles.append(id)
## A climb that was lost still pays for what it proved.
func _settle() -> void: var n := int(profile.get("owed_xp", 0)); profile.owed_xp = 0; if n > 0: grant_xp(n)
## XP for a deed done inside is owed until the climb ends, however it ends. XP earned in town counts at once.
func grant_xp(n: int) -> void:
	if in_trial(): profile.owed_xp = int(profile.get("owed_xp", 0)) + n; changed.emit(); return
	profile.xp += n
	while profile.xp >= Data.xp_to_next(profile.level): profile.xp -= Data.xp_to_next(profile.level); profile.level += 1; profile.points += Data.DIFF[profile.difficulty].points; notice.emit("Level %d" % profile.level, "gold")
	changed.emit()
func check_trades() -> void:
	var n := 0
	for w in Data.WEAPONS: if tallied("warden_with_" + w) > 0: n += 1
	if n >= 5: feat("trades")
func check_student() -> void:
	for id in ["weak", "goblin", "warrior"]:
		for m in Data.EN[id].moves: if not profile.notes.get(id, {}).get("moves", {}).has(m): return
	feat("student")
## Does something worn carry this rule?
func rule(k: String) -> bool:
	for sl in ["off", "chest", "boots", "acc1", "acc2"]: var it := equipped(sl); if not it.is_empty() and Data.ITEMS.get(it.id, {}).get("rule", "") == k: return true
	return false
## Things true of this climb only.
func run(k: String, n := 0.0) -> float:
	if not in_trial(): return 0.0
	var r: Dictionary = profile.trial.get_or_add("run", {}); if n != 0.0: r[k] = float(r.get(k, 0.0)) + n
	return float(r.get(k, 0.0))

## Remembers how hurt the climber was at a doorway, in the climb itself, so that closing the game changes nothing.
func note_hurt(k: String) -> void: if in_trial(): (profile.trial.get_or_add("run", {}) as Dictionary)["hurt_" + k] = float(profile.trial.get("hurt", 0.0))
func unhurt_since(k: String) -> bool: return in_trial() and profile.trial.get("run", {}).has("hurt_" + k) and float(profile.trial.get("hurt", 0.0)) <= float(profile.trial.run["hurt_" + k]) + .01
## The same, but a death does not take it back.
func spend_once(k: String) -> bool:
	if run(k) > 0 or not in_trial(): return false
	run(k, 1); if profile.trial.get("cp") != null: (profile.trial.cp.get_or_add("run", {}) as Dictionary)[k] = 1.0
	save(); return true

## What a finished climb says about how it was done.
func _judge(floor_id: int, t: Dictionary) -> void:
	var mode: String = t.mode; var r: Dictionary = t.get("run", {}); var fl: Dictionary = t.flags
	if floor_id == 1:
		feat("f1_" + mode.to_lower()); if t.flawless: feat("f1_clean")
		if t.time < 300.0 and int(t.lives) == int(Data.DIFF[mode].lives): feat("swift")
		if float(r.get("potion", 0)) == 0 and not fl.get("spring", false): feat("dry")
		if mode != "Easy" and float(r.get("dressed", 0)) == 0: feat("bare")
		if ["Easy", "Normal", "Hard", "Nightmare"].all(func(m: String) -> bool: return profile.feats.has("f1_" + m.to_lower())): feat("f1_four")
		if ["f1_cells", "f1_star", "ledger1"].all(func(k: String) -> bool: return k in cur().found) and (fl.get("tamsin_free", false) or fl.get("tamsin_robbed", false) or profile.story.has("tamsin")): feat("thorough")
		if fl.get("cat", false): profile.story["cat"] = 1
		if t.flawless: profile.story["quiet"] = 1
		if fl.get("tamsin_free", false): profile.story["tamsin"] = "freed"
		elif fl.get("tamsin_robbed", false): profile.story["tamsin"] = "robbed"
	elif Deeds.LIST.has("f%d_clear" % floor_id): feat("f%d_clear" % floor_id)

## Three things, one hand. Kept until a choice is made, even if the game closes first.
func _offers(floor_id: int, t: Dictionary, rk: String) -> Array:
	var d: Dictionary = Data.DIFF[t.mode]; var r := RandomNumberGenerator.new(); r.seed = hash("offer%d%d" % [int(t.seed), floor_id]); var rar := mini(int(d.rarity) + (1 if rk in ["S", "A"] else 0), 4); var main: Dictionary = equipped("main"); var id: String = main.get("id", "sword")
	if not Data.WEAPONS.has(id) or id == "practice": id = Data.CLASSES[profile.cls].weapon
	if int(main.get("rar", 0)) >= rar: id = (["head", "chest", "legs", "boots", "ring_keen", "ring_hale", "charm_wit", "charm_swift"] as Array)[r.randi() % 8]
	var pts := 2 + (1 if rk in ["S", "A"] else 0)
	return [{"kind": "item", "id": id, "rar": rar, "name": item_name({"id": id, "rar": rar}), "desc": "%s, made for the hand that won it." % Data.RARITY[rar] if Data.WEAPONS.has(id) else String(Data.ITEMS[id].get("desc", "+%d armor" % int(Data.ITEMS[id].get("armor", 0))))},
		{"kind": "points", "n": pts, "name": "%d AP" % pts, "desc": "Strength of your own, to spend as you like."},
		{"kind": "supplies", "n": 1, "gold": 120 + 60 * d.rarity, "name": "A climber's satchel", "desc": "%d gold, two Health Potions and one Full Recovery." % (120 + 60 * int(d.rarity))}]
func take_offer(i: int) -> String:
	if in_trial() or i < 0 or i >= profile.offer.size(): return ""
	var o: Dictionary = profile.offer[i]; profile.offer = []; profile.tx += 1
	match o.kind:
		"item": add_item(profile, o.id, int(o.rar))
		"points": profile.points += int(o.n)
		"supplies": profile.gold += int(o.gold); profile.potions.health += 2; profile.potions.full += 1
	save(); changed.emit(); return o.name

# ---------------------------------------------------------------- trial transactions
func begin_trial(seed_value := -1) -> void:
	ensure_weapon()
	var work: Dictionary = profile.duplicate(true); work.erase("trial")
	profile.trial = {"floor": clampi(int(profile.floor), 1, top_floor()), "mode": profile.difficulty, "lives": Data.DIFF[profile.difficulty].lives, "seed": seed_value if seed_value >= 0 else randi() % 1000000, "room": 0, "flawless": true, "hurt": 0.0, "marks0": profile.marks.duplicate(), "work": work,
		"flags": {}, "gain": {"xp": 0, "gold": 0, "kills": 0, "items": [], "found": []}, "hp": -1.0, "mp": -1.0, "time": 0.0, "cp": null, "run": {}}
	checkpoint(0, -1.0, -1.0)

## Record a consistent room boundary. Easy deaths and unexpected closures resume here.
func checkpoint(room: int, hp: float, mp: float) -> void:
	if not in_trial(): return
	for sl in ["off", "head", "chest", "legs", "boots"]: if not equipped(sl).is_empty() and run("dressed") == 0: run("dressed", 1)
	var t: Dictionary = profile.trial
	t.room = room; t.hp = hp; t.mp = mp; t.cp = null
	var snap: Dictionary = t.duplicate(true); snap.erase("cp")
	t.cp = snap
	save()

func flag(k: String) -> bool: return in_trial() and profile.trial.flags.get(k, false)
func set_flag(k: String) -> void: if in_trial(): profile.trial.flags[k] = true

## Damage outlives a crash: a stained run stays stained even if the game closes before the next room.
func stain() -> void:
	if in_trial() and profile.trial.flawless:
		profile.trial.flawless = false
		if profile.trial.cp != null: profile.trial.cp.flawless = false
		save()

func gain_xp(n: int) -> void:
	if in_trial(): profile.trial.gain.xp += roundi(n * 1.1) if n > 0 and rule("signet") else n; changed.emit()
func gain_gold(n: int) -> void:
	if not in_trial(): return
	if n > 0: n = roundi(n * (1.0 + Rules.title_sum(cur().eq_titles, "gold")))
	profile.trial.gain.gold = maxi(0, int(profile.trial.gain.gold) + n); changed.emit()

func gain_item(id: String, rar := 0) -> Dictionary:
	var it := add_item(cur(), id, rar)
	profile.trial.gain.items.append(item_name(it))
	changed.emit()
	return it

func gain_potion(id: String, n := 1) -> void: cur().potions[id] += n; changed.emit()

## First-time discoveries pay XP once per profile.
func discover(id: String, label: String, xp: int) -> bool:
	if not in_trial() or id in cur().found: return false
	cur().found.append(id); profile.trial.gain.found.append(label); gain_xp(xp)
	return true

## Returns "respawn" when a life remains, otherwise "ended". Recorded to disk before anything else happens.
func die() -> String:
	if not in_trial(): return "ended"
	var t: Dictionary = profile.trial
	profile.deaths += 1; profile.tx += 1; tally("falls")
	var lives: int = t.lives - 1
	if lives > 0 and t.cp != null:
		var back: Dictionary = t.cp.duplicate(true)
		back.lives = lives; back.flawless = false; back.cp = null
		back.work.deaths = profile.deaths
		profile.trial = back
		var snap: Dictionary = back.duplicate(true); snap.erase("cp"); profile.trial.cp = snap
		save(); return "respawn"
	profile.trial = null; profile.meal = ""; _settle()
	save(); return "ended"

func abandon() -> void: profile.trial = null; profile.meal = ""; _settle(); save(); changed.emit()

## Commits the working copy and every reward in one write. Safe to call twice.
func bank(_unused := 1) -> Dictionary:
	if not in_trial(): return {}
	var floor_id := trial_floor(); var fresh: Array = profile.feats.keys(); _judge(floor_id, profile.trial)
	var t: Dictionary = profile.trial; var mode: String = t.mode; var d: Dictionary = Data.DIFF[mode]
	var before := {"level": profile.level, "gold": profile.gold, "points": profile.points}
	var w: Dictionary = t.work.duplicate(true)
	w.deaths = profile.deaths; w.tx = profile.tx + 1
	for k in ["marks", "notes", "fell", "feats", "tally", "story"]: w[k] = profile[k]
	var rk := rank_of(t, d.lives, t.gain.found.size())
	t.gain.xp += int(profile.get("owed_xp", 0)); w.owed_xp = 0
	w.gold += int(t.gain.gold); w.xp += int(t.gain.xp)
	while w.xp >= Data.xp_to_next(w.level):
		w.xp -= Data.xp_to_next(w.level); w.level += 1; w.points += d.points
	var titles: Array = []
	for k in ["boss", "flawless"]:
		var id := "%s_%s" % [mode.to_lower(), k]
		if floor_id == 1 and (k == "boss" or t.flawless) and Data.TITLES.has(id) and id not in w.titles:
			w.titles.append(id); titles.append(id)
			if w.eq_titles.size() < d.titles: w.eq_titles.append(id)
	var key := "%d:%s" % [floor_id, mode]
	var knew := hell_open()
	var cl: Dictionary = w.clears.get(key, {"n": 0, "flawless": false, "best": 0.0})
	cl.n += 1; cl.flawless = cl.flawless or t.flawless
	cl.best = t.time if cl.best <= 0 else minf(cl.best, t.time)
	if "SABCD".find(rk) < "SABCD".find(str(w.ranks.get(key, "D"))) or not w.ranks.has(key): w.ranks[key] = rk
	w.clears[key] = cl; w.highest = maxi(w.highest, floor_id)
	var spell := false
	if "ember_lance" not in w.skills: w.skills.append("ember_lance"); _auto_assign(w, "ember_lance"); spell = true
	w.meal = ""; w.trial = null; w.floor = mini(floor_id + 1, Floors.count())
	var res := {"rank": rk, "hurt": float(t.get("hurt", 0.0)), "floor": floor_id, "mode": mode, "xp": t.gain.xp, "gold": t.gain.gold, "kills": t.gain.kills, "items": t.gain.items, "found": t.gain.found, "level0": before.level, "level1": w.level, "points": w.points - before.points,
		"gold0": before.gold, "gold1": w.gold, "titles": titles, "flawless": t.flawless, "time": t.time, "spell": spell, "xp_now": w.xp, "xp_need": Data.xp_to_next(w.level)}
	w["offer"] = _offers(floor_id, t, rk); res["offers"] = w.offer; res["feats"] = w.feats.keys().filter(func(k: String) -> bool: return k not in fresh)
	profile = w
	res["omen"] = hell_open() and not knew
	save(); changed.emit()
	return res
