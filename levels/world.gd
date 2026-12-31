class_name World
extends Node3D
## Combat authority for one loaded level: queries, contacts, sound, pressure and rewards.

signal boss_hp(e: Enemy)
signal boss_phase(text: String)
signal encounter_cleared(id: String)

var player: Player
var cam: CameraRig
var enemies: Array[Enemy] = []
var mode := "Easy"
var now := 0.0
var rng := RandomNumberGenerator.new()
var nav_area := AABB()               ## limits navigation to one yard in very large places
var nav_map: RID
var _nav_region: RID
var _nav_mesh: NavigationMesh
var _tokens: Array[Enemy] = []
var depth := -14.0                  ## anyone below this has fallen out of the world, and is put back
var safe := false                   ## hub: contacts teach but never wound
var _habit: Array[String] = []
var _num_t := 0.0
var ward := 0.0                     ## share of damage a standing totem takes for its Shaman
var spotted := 0                    ## times an enemy saw the player before being struck
var woken := 0                      ## sleepers disturbed on this floor
var dark_spots: Array = []          ## [center, radius]

## Scenery and effects move at screen rate. Only bodies that move on the physics tick are smoothed between ticks.
func _init() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
func _physics_process(dt: float) -> void: now += dt

# ---------------------------------------------------------------- queries
const SOLID := 17 | 64               ## masonry, doors and furniture
func ray(a: Vector3, b: Vector3, mask := SOLID) -> Dictionary:
	if a.is_equal_approx(b): return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))

func los(a: Vector3, b: Vector3) -> bool: return ray(a, b).is_empty()
func clear(from: Vector3, dir: Vector3, d: float) -> bool: return ray(from + Vector3(0, .6, 0), from + Vector3(0, .6, 0) + dir * d).is_empty()
func exposure(p: Vector3) -> float:
	for s in dark_spots: if p.distance_to(s[0]) < s[1]: return .6
	return 1.0

func bake_nav(root: Node3D) -> void:
	nav_map = NavigationServer3D.map_create(); NavigationServer3D.map_set_active(nav_map, true)
	NavigationServer3D.map_set_cell_size(nav_map, .2); NavigationServer3D.map_set_cell_height(nav_map, .15)
	var m := NavigationMesh.new(); m.cell_size = .2; m.cell_height = .15; m.agent_radius = .4; m.agent_height = 1.65; m.agent_max_climb = .3; m.agent_max_slope = 46
	m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; m.geometry_collision_mask = 1 | 64
	if nav_area.size != Vector3.ZERO: m.filter_baking_aabb = nav_area
	var g := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(m, g, root); NavigationServer3D.bake_from_source_geometry_data(m, g)
	_nav_mesh = m
	NavigationServer3D.map_set_use_async_iterations(nav_map, false)      # answers must be ready in the frame the floor is built: patrols are planned at once
	_nav_region = NavigationServer3D.region_create(); NavigationServer3D.region_set_map(_nav_region, nav_map); NavigationServer3D.region_set_navigation_mesh(_nav_region, m); NavigationServer3D.map_force_update(nav_map)

func _exit_tree() -> void:
	if _nav_region.is_valid(): NavigationServer3D.free_rid(_nav_region)
	if nav_map.is_valid(): NavigationServer3D.free_rid(nav_map)

func path(a: Vector3, b: Vector3) -> PackedVector3Array: return NavigationServer3D.map_get_path(nav_map, a, b, true)
func nav_point(p: Vector3) -> Vector3: return NavigationServer3D.map_get_closest_point(nav_map, p)

# ---------------------------------------------------------------- pressure
func may_attack(e: Enemy) -> bool:
	_tokens = _tokens.filter(func(x: Enemy) -> bool: return is_instance_valid(x) and not x.dead)
	if e in _tokens: return true
	if _tokens.size() >= Data.DIFF[mode].attackers: return false
	# the nearest waiting enemies are next in line
	var n := 0; var L := e.global_position.distance_to(player.global_position)
	for o in enemies: if o != e and not o.dead and o.engaged() and o not in _tokens and o._cool <= .3 and not o.def.get("ranged", false) and o.global_position.distance_to(player.global_position) < L - .3: n += 1
	return n < Data.DIFF[mode].attackers - _tokens.size()

var _impacts := {}
## Reserve a turn. Two enemies never plan to land within 0.35 s of each other.
func claim(e: Enemy, su := .5) -> bool:
	if _tokens.size() >= Data.DIFF[mode].attackers and e not in _tokens: return false
	for o in _impacts.keys():
		if not is_instance_valid(o) or _impacts[o] < now: _impacts.erase(o)
		elif o != e and absf(_impacts[o] - now - su) < .35: return false
	if e not in _tokens: _tokens.append(e)
	_impacts[e] = now + su; return true

func release(e: Enemy) -> void: _tokens.erase(e)
func in_combat() -> bool:
	for e in enemies: if not e.dead and e.engaged(): return true
	return false

## True while the player should be moving with intent.
func tense() -> bool: return in_combat()

func habit(k: String) -> void:
	_habit.append(k)
	if _habit.size() > 6: _habit.pop_front()
func habits() -> Dictionary:
	var o := {"parry": 0.0, "block": 0.0, "roll": 0.0, "retreat": 0.0, "hit": 0.0, "still": 0.0}; var w := 1.0; var tot := 0.0
	for i in range(_habit.size() - 1, -1, -1): o[_habit[i]] += w; tot += w; w *= .75
	if tot > 0: for k in o: o[k] /= maxf(tot, 2.0)
	return o

func wounded_ally(me: Enemy) -> Enemy:
	for e in enemies: if e != me and not e.dead and e.hp < e.max_hp * .7 and e.global_position.distance_to(me.global_position) < 14 and los(me.eye(), e.eye()): return e
	return null
func zones() -> int:
	var n := 0
	for c in get_children(): if c is Zone: n += 1
	return n

func pots() -> int:
	var n := 0
	for c in get_children(): if c is Pot or c is Blast: n += 1
	return n
## True when e is the only one of its watch still standing, and the watch was once more than one.
var _size := {}
func last_of(e: Enemy) -> bool:
	if int(_size.get(e.encounter, 1)) < 2: return false
	for o in enemies: if o != e and not o.dead and o.encounter == e.encounter: return false
	return true
## The fight is over: nothing already in the air, on the floor or in the blood gets to change the result.
func hush() -> void:
	for c in get_children(): if c is Zone or c is Arrow or c is Blast or c is Wave or c is Pot or c is Cask: c.queue_free(); if "dead" in c: c.dead = true
	for c in get_children(): c.set_physics_process(false) if c is Zone or c is Arrow or c is Blast or c is Wave or c is Pot or c is Cask else null
	player.statuses.clear(); player.hp_changed.emit()
## Someone has left the fight on their feet. If that was the last of them, the room is won.
func let_go(e: Enemy) -> void: var enc := e.encounter; e.encounter = ""; _after(enc)
func gone(e: Enemy) -> void: var enc := e.encounter; e.encounter = ""; _after(enc)
func _after(enc: String) -> void:
	if enc == "": return
	for o in enemies: if not o.dead and o.encounter == enc: return
	player.encounter_done(); encounter_cleared.emit(enc)
## The horn: everyone who can hear it comes, and fights harder for a while.
func rouse(by: Enemy) -> void:
	player.event.emit("bad", "The horn is answered")
	for e in enemies:
		if e == by or e.dead or e.encounter != by.encounter: continue
		e._roused = 9.0; e.asleep = false; e.called(player.global_position)
func call_choir(_by: Enemy) -> void: pass

# ---------------------------------------------------------------- sound
func make_noise(pos: Vector3, r: float, kind: String) -> void:
	for e in enemies:
		if e.dead or e.engaged(): continue
		var L := e.global_position.distance_to(pos)
		if L < r * (1.0 if los(e.eye(), pos + Vector3(0, .8, 0)) else .6): e.hear(pos, kind)

# ---------------------------------------------------------------- player contacts
func player_swing(p: Player, a: Dictionary, p0: float, p1: float, hit: Dictionary) -> void:
	var n := 0
	for k in hit: if hit[k] != null: n += 1
	for e in enemies + _dummies:
		if e.dead or hit.has(e): continue
		if a.has("max") and n >= a.max: return
		var c := Rules.swing_contact(a.shape, a.get("a0", 0.0), a.get("a1", 0.0), a.reach, p0, p1, p.global_position, p.fwd(), e.global_position, e.radius, e.height)
		if c < 0 or not los(p.chest(), e.mid()): continue
		var pt: Vector3 = e.mid() + (p.global_position - e.global_position).normalized() * e.radius; pt.y = p.global_position.y + 1.1
		if e is Dummy or e is Loose or e is Pot or e is Cask: hit[e] = null; e.struck(a, pt); continue
		if e.in_stance():
			hit[e] = null; Sfx.at("parry", pt, 0, .8); fx(pt, "parry"); p.event.emit("bad", "Turned aside"); hitstop(.06); e.call_deferred("riposte"); continue
		if e.guarding_from(p.global_position) and a.shape != "ring":
			hit[e] = null; Sfx.at("block", pt, 1); fx(pt, "spark"); e.rig.play("GuardBlocked", .3, false, 0, false, 30); e._guard = true
			if e.def.moves.has("retaliate") and randf() < .35 and claim(e): e.call_deferred("_begin", "retaliate")
			else: e._guard_t = 1.1; e.call_deferred("_raise", false)
			continue
		var off := absf(Rules.bearing(p.global_position, p.fwd(), e.global_position))
		var head: bool = (a.shape == "chop" and off < 6.0 and c < a.reach * .8) or (a.shape == "thrust" and off < 4.0 and absf(p.cam.pitch + .1) < .25)
		var info := {"tip": c >= a.reach * .85, "others": n, "moving": Vector2(e.velocity.x, e.velocity.z).length() > .8}
		hit[e] = resolve_hit(e, a, head, pt, p.global_position, info); n += 1

var _dummies: Array = []

## The world holds its breath for a few hundredths of a second when a blow lands. Weight, without slowing anyone's hands.
func hitstop(t: float) -> void:
	if not Settings.v.hitstop or Engine.time_scale < 1.0 or not is_inside_tree(): return
	Engine.time_scale = .05; await get_tree().create_timer(t, true, false, true).timeout
	if is_equal_approx(Engine.time_scale, .05): Engine.time_scale = 1.0
func resolve_hit(e: Enemy, a: Dictionary, head: bool, pt: Vector3, from: Vector3, info := {}) -> Dictionary:
	var unseen := not e.aware(); var loc := e.location(from, head, unseen)
	var dmg := player.damage_to(e, a, loc, info); info["dealt"] = minf(dmg, e.hp); info["weak"] = loc >= 1.5; info["unseen"] = unseen
	var w: String = a.get("weapon", "")
	Sfx.at("hit_blunt" if w == "hammer" else ("arrow_hit" if a.has("arrow") else "hit_metal" if e.def.has("shield") else "hit_wet"), pt, 1 if loc > 1 else -1, .85 if loc > 1 else 1.0)
	if a.has("slow"): e.slow(a.slow[0], a.slow[1])
	if a.get("spell", "") == "burn": e._burn = 4.0; e._burn_tick = 1.0; fx(pt, "ember")
	info["killed"] = e.take(dmg, a, loc, pt)
	player.on_hit(e, a, info)
	if not a.get("status", false) and not a.has("dot"): fx(pt, "impact"); if not a.has("spell") and not a.has("splash"): hitstop(.10 if info.killed else (.075 if a.get("heavy", false) or loc >= 1.5 else .045))
	if unseen and loc >= 1.5 and not a.get("status", false): player.event.emit("good", "Unseen strike")
	return info

## Area damage from a spell. Cover still counts.
func splash(p: Player, a: Dictionary, c: Vector3, r: float, skip: Enemy = null) -> void:
	for e in enemies.duplicate():
		if e.dead or e == skip or Vector2(e.global_position.x - c.x, e.global_position.z - c.z).length() > r + e.radius or absf(e.global_position.y - c.y) > 2.2: continue
		if los(c + Vector3(0, .6, 0), e.mid()): resolve_hit(e, a, false, e.mid(), p.global_position, {"moving": false})

func lightning(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var im := ImmediateMesh.new(); m.mesh = im; m.material_override = Fx.glow(Color(.5, .8, 1), 1.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_transform = Transform3D(); var side := (b - a).cross(Vector3.UP).normalized() * .035; if side.length() < .01: side = Vector3.RIGHT * .05
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := maxi(4, int(a.distance_to(b) * 3))
	for i in n + 1: var p := a.lerp(b, float(i) / n) + (Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * .14 if i > 0 and i < n else Vector3.ZERO); im.surface_add_vertex(p - side); im.surface_add_vertex(p + side)
	im.surface_end(); get_tree().create_timer(.13, false).timeout.connect(m.queue_free)

func on_enemy_dead(e: Enemy) -> void:
	if not Game.in_trial(): return
	var g: Dictionary = Game.profile.trial.gain; g.kills += 1
	if e.boss:
		var d: Dictionary = Data.DIFF[mode]; var fl := 1.0 + .10 * (Game.trial_floor() - 1); Game.gain_xp(int(d.xp * fl)); Game.gain_gold(int(d.gold * fl)); _warden_gear(d.rarity)
	else: Game.gain_xp(e.def.xp); Game.gain_gold(e.def.gold)
	Game.tally("kills")
	if e.boss: Game.tally("warden_with_" + player.wid()); Game.check_trades()
	if Game.rule("thread") and player.hp > 0 and player.hp < player.st.max_hp: player.hp = minf(player.st.max_hp, player.hp + 4.0); player.hp_changed.emit(); fx(player.chest(), "heal")
	var left := 0
	for o in enemies: if not o.dead and o.encounter == e.encounter: left += 1
	_loot(e)
	if left == 0 and e.encounter != "": player.encounter_done(); encounter_cleared.emit(e.encounter)

## Guaranteed gear at the mode's rarity, with a 15% chance of one more piece a tier higher.
func _warden_gear(rar: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash("warden%d" % (int(Game.profile.trial.seed) + 7919 * (Game.trial_floor() - 1))); var pool: Array = Data.WEAPON_ORDER + ["shield", "head", "chest", "legs", "boots", "ring_keen", "ring_hale", "charm_wit", "charm_swift"]
	var rl: String = Deeds.RELIC.get(boss_look(), "")
	if rl != "" and not Game.cur().inv.any(func(i: Dictionary) -> bool: return i.id == rl) and rl not in Game.cur().get("relics", []): Game.cur().get_or_add("relics", []).append(rl); Game.gain_item(rl, 0); Game.notice.emit("Relic: %s" % Data.ITEMS[rl].name, "gold")
	Game.notice.emit("Won from the Warden: %s" % Game.item_name(Game.gain_item(pool[r.randi() % pool.size()], rar)), "gold")
	if r.randf() < .15: Game.notice.emit("And beneath it: %s" % Game.item_name(Game.gain_item(pool[r.randi() % pool.size()], mini(rar + 1, 4))), "gold")

func boss_look() -> String: return ""
func _loot(e: Enemy) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash("%s%d%s" % [e.encounter, int(Game.profile.trial.seed), e.name])
	if e.boss: return
	if r.randf() < .12: Pickup.drop(self, e.global_position, "potion", "health" if r.randf() < .7 else "mana")
	if r.randf() < .04: Pickup.drop(self, e.global_position + Vector3(.5, 0, 0), "item", ["head", "chest", "legs", "boots", "ring_keen", "charm_swift"][r.randi() % 6], mini(1, Data.DIFF[mode].rarity))

# ---------------------------------------------------------------- effects
func fx(pos: Vector3, kind: String, dir := Vector3.UP) -> void: Fx.burst(self, pos, kind, dir)

## The damage a hit did, rising off the enemy.
func number(p: Vector3, n: float, loc: float) -> void:
	if not Settings.v.numbers or n < .5: return
	var big := loc > 1.0
	var l := Label3D.new(); l.text = str(roundi(n)); l.font = preload("res://assets/fonts/sys.ttf"); l.font_size = 64 if big else 46; l.pixel_size = .0052; l.modulate = Color(1, .84, .42) if big else Color(1, 1, 1); l.outline_size = 14; l.outline_modulate = Color(.05, .08, .16, .85); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; add_child(l)
	l.global_position = p + Vector3(randf_range(-.25, .25), .45, 0); var t := l.create_tween(); t.set_parallel(); t.tween_property(l, "position:y", l.position.y + .75, .7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(l, "scale", Vector3.ONE, .12).from(Vector3.ONE * (1.6 if big else 1.3)); t.tween_property(l, "modulate:a", 0.0, .25).set_delay(.45); t.tween_property(l, "outline_modulate:a", 0.0, .25).set_delay(.45); t.chain().tween_callback(l.queue_free)

func spawn(eid: String, pos: Vector3, yaw := 0.0, enc := "") -> Enemy:
	var e := Enemy.new().setup(self, eid, pos, yaw); e.encounter = enc; e.name = "%s_%s_%d" % [enc, eid, enemies.size()]
	_size[enc] = int(_size.get(enc, 0)) + 1; enemies.append(e); add_child(e); e.reset_physics_interpolation()
	return e

# ---------------------------------------------------------------- warm-up
var _warm: Node3D
func extra_looks() -> Array: return []
## Draw one of everything a fight can show while the screen is still black. The originals stay alive but
## hidden, which keeps their compiled shaders in memory.
func warm_up(boss_look := "") -> void:
	Sfx.preload_all(); _warm = Node3D.new(); add_child(_warm); var c := cam.cam.global_transform; _warm.global_transform = c.translated_local(Vector3(0, 0, -3))
	var i := 0
	for k in ["spark", "parry", "blood", "dust", "slam", "heal", "ember", "ash", "gold", "frost"]: Fx.burst(_warm, _warm.global_position + c.basis.x * (i * .12 - .6), k); i += 1
	for q in [[Fx.telegraph(self, _warm.global_position, 1.0, .2)], [Fx.telegraph(self, _warm.global_position, 1.0, .2, Color(.9, .75, .5))]]: q[0].reparent(_warm)
	number(_warm.global_position, 12, 1.0); number(_warm.global_position, 12, 1.5)
	for t in ["noparry", "alert", "stun"]: var s := Sprite3D.new(); s.texture = load("res://assets/textures/icon_%s.png" % t); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.no_depth_test = true; s.fixed_size = true; s.pixel_size = .0005; s.shaded = false; _warm.add_child(s)
	var looks := ["weak", "goblin", "warrior", "archer", "shaman", "bomber", "horn", "thief"] + extra_looks() if boss_look != "" else ["weak"]
	if boss_look != "": looks.append(boss_look)
	for l in looks: var r := Looks.make(l, Game.trial_floor()); _warm.add_child(r); r.position = Vector3(randf_range(-1, 1), -1, -1); r.trail(0, .3); r.flash()
	for n in ["w_arrow", "potion", "spike"]: _warm.add_child(Kit.prop(n))
	for col in [Color(.3, 1, .5), Color(1, .45, .12), Color(.5, .8, 1), Color(.35, .9, .2), Color(.4, .55, 1)]:
		for al in [1.0, .35, .5, .9, .10]: var m := MeshInstance3D.new(); m.mesh = SphereMesh.new(); m.scale = Vector3.ONE * .1; m.material_override = Fx.glow(col, al); _warm.add_child(m)
	player.rig.trail(0, .3)
	for n in 10: await get_tree().process_frame
	if is_instance_valid(_warm): _warm.visible = false; _warm.process_mode = PROCESS_MODE_DISABLED
