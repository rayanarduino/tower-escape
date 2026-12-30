class_name HighFloor
extends TowerFloor
## What Floors 3 to 10 share: things that breathe, toll, burn, mend and stand, and ways to be let past. Each floor's own idea is in its own file.
## Rule for all of them: a new way through is a gift. Fighting still opens every gate.

const IRON := Color("5c5f66"); const PALE := Color("cfd3dc"); const BRASS := Color("d9b24a"); const STONE := Color("9aa3b5"); const RED := Color("c8402f"); const WAX := Color("f1e6c8"); const WOOD := Color("8a5a34"); const LINEN := Color("e6e2d6"); const DARK := Color("33302f")
## Three clear places in each kind of room, away from walls' own furniture and from the way through.
const SPOT3 := {"hall": [[-8.2, 4.2], [8.2, 12.6], [-2.4, 19.2]], "cover": [[0.4, 4.4], [8.8, 9.2], [-9.2, 17.2]], "lane": [[-4.4, 5.0], [3.0, 12.6], [-8.6, 20.4]], "dais": [[-8.6, 7.4], [8.6, 7.4], [-6.0, 20.6]], "crypt": [[-3.0, 2.6], [2.8, 11.2], [-3.0, 16.2]], "chains": [[-8.4, 9.4], [8.4, 6.0], [0.6, 17.6]]}

func extra_looks() -> Array: return super() + ["bomber", "horn"]

# ================================================================ making things
func shape(t: TownMesh, p: Vector3, yaw := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = p; m.rotation_degrees.y = yaw; (parent if parent else kit.room).add_child(m); return m
## A block of the Tower's own masonry, not solid.
func slab(m: String, s: Vector3, p: Vector3, parent: Node3D = null, bevel := .05) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = LevelKit._bevel_box(s, bevel); mi.material_override = Kit.mat(m); mi.position = p; (parent if parent else kit.room).add_child(mi); return mi
## Somewhere in the ring, in the ring's own measure (it is built at RC, and carried to where the floor ends).
func ring_at(x: float, z: float, y := 0.0) -> Vector3: return RC + Vector3(x, y, z)
## A solid thing only the player and loose objects feel, so nobody's route changes.
func soft_box(parent: Node3D, c: Vector3, s: Vector3) -> CollisionShape3D:
	var b := StaticBody3D.new(); b.collision_layer = 32; b.collision_mask = 0; parent.add_child(b); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s; cs.shape = bs; cs.position = c; b.add_child(cs); return cs
func living() -> Array: return enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead and not e.calm)
func of(enc: String) -> Array: return enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.dead and e.encounter == enc)
func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func heat() -> float: return Floors.dmg_mult(fl)
func fighting_warden() -> bool: return _boss_state == 3 and is_instance_valid(boss) and not boss.dead and not boss.calm

# ================================================================ being let past
## Opens a room that nobody fought for.
func pass_by(i: int, words: String, feat_ := "") -> void:
	if Game.flag("r%d" % i): return
	line.emit("", words); if feat_ != "" and _alive("r%d" % i): Game.feat(feat_)
	_finish(i)
## Everybody in the room has something better to do. They cannot be hurt, and do not want to hurt you.
func settle(i: int, poses: Array) -> void:
	var k := 0
	for e: Enemy in of("r%d" % i): e._mode(Enemy.A.SCRIPT); e.calm = true; e._atk = {}; e._atk_id = ""; e.velocity = Vector3.ZERO; e.rig.stop(); e._icon.visible = false; e._bar.visible = false; e.rig.posture = poses[k % poses.size()]; k += 1
	player.encounter_done()
func told(k: String) -> String: return String(Game.cur().story.get(k, "")) if Game.has_profile() else ""
func remember(k: String, v: String) -> void: if Game.in_trial(): Game.cur().story[k] = v
## The Warden stops fighting, alive. The floor is won all the same, with everything a win brings.
func stand_down(words: String, key: String, pose := "") -> void:
	if not fighting_warden(): return
	var b := boss; b.calm = true; b._atk = {}; b._atk_id = ""; b._stun = 0; b._mode(Enemy.A.SCRIPT); b.velocity = Vector3.ZERO; b.rig.stop(); b.rig.visible = true; b.rig.posture = pose; b._icon.visible = false; Game.feat("let_" + key); remember(key, "relieved"); line.emit("", words)
	b.encounter = ""; ward = 0.0; player.encounter_done(); player.lock_target = null
	if Game.in_trial(): var d: Dictionary = Data.DIFF[mode]; var f := 1.0 + .10 * (fl - 1); Game.gain_xp(int(d.xp * f)); Game.gain_gold(int(d.gold * f)); _warden_gear(d.rarity)
	encounter_cleared.emit("boss")

# ================================================================ ovens
func oven(p: Vector3, yaw: float, reach_: float, phase: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw)); var s := Vector3(2.3, 2.0, .9); kit.box("wall", p + b * Vector3(0, 1.0, .35), s, true, Vector3(0, deg_to_rad(yaw), 0), .06); kit.box("stone_world", p + b * Vector3(0, 2.08, .38), Vector3(2.5, .18, 1.1), false, Vector3(0, deg_to_rad(yaw), 0), .04)
	kit.box("dark", p + b * Vector3(0, .95, .80), Vector3(1.35, 1.05, .06), false, Vector3(0, deg_to_rad(yaw), 0)); kit.box("coal", p + b * Vector3(0, .56, .82), Vector3(1.2, .22, .08), false, Vector3(0, deg_to_rad(yaw), 0)); kit.box("iron", p + b * Vector3(0, 1.52, .84), Vector3(1.6, .10, .12), false, Vector3(0, deg_to_rad(yaw), 0))
	var hard: bool = mode in ["Hard", "Nightmare", "Hell"]; FireJet.make(self, kit.room, p + b * Vector3(0, 0, .85), yaw, reach_, 4.4 if hard else 5.4, phase, heat())
## Two ovens facing each other across a big room, breathing in turn.
func ovens(q: Dictionary) -> void:
	var z: Array = {"hall": [8.0, 20.0], "cover": [9.0, 18.4], "dais": [9.6, 20.0], "chains": [8.4, 13.0], "lane": [11.4, 25.4]}.get(q.kind, []); if z.is_empty(): return
	oven(at(q, -q.hw, z[0]), 90, 7.0, 0.0); if q.kind != "lane": oven(at(q, q.hw, z[1] - (8.6 if q.kind == "hall" else 0.0)), -90, 7.0, 2.6)

# ================================================================ the great bell
var _toll := 0.0; var _toll_every := 0.0; var _tolls: Array = []; var _toll_warn := false; var _braced := 0
## Hangs a bell in the roof of a room. `y` is where its rope ends.
func bell_at(p: Vector3, size := 1.0) -> Node3D:
	var n := Node3D.new(); n.position = p; kit.room.add_child(n); var t := TownMesh.new(); t.cone(Vector3(0, -1.5, 0), 1.0, .62, 1.0, BRASS.darkened(.18), 16, false); t.cone(Vector3(0, -.5, 0), .62, .34, .5, BRASS.darkened(.10), 16); t.cone(Vector3(0, -1.6, 0), 1.10, 1.0, .12, BRASS, 16, false); t.ball(Vector3(0, -1.55, 0), Vector3(.2, .22, .2), IRON, 8, 6); t.box(Vector3(0, .25, 0), Vector3(.14, .6, .14), IRON); t.box(Vector3(0, .55, 0), Vector3(2.6, .22, .26), WOOD)
	var m := shape(t, Vector3.ZERO, 0, n); m.scale = Vector3.ONE * size; n.set_meta("bell", m); _tolls.append(n); return n
## Sound with weight. Whoever holds a guard, or has left the ground, keeps their feet.
func toll(by_hand := false) -> void:
	_toll = _toll_every; _toll_warn = false; Sfx.ui("bell", 4, .8); if player.cam: player.cam.kick(Vector3(0, 0, 1), .5)
	for n: Node3D in _tolls:
		if n.is_visible_in_tree(): var m: Node3D = n.get_meta("bell"); var tw := m.create_tween(); for a in [.42, -.34, .24, -.14, 0.0]: tw.tween_property(m, "rotation:x", a, .42).set_trans(Tween.TRANS_SINE)
	if player.blocking or player.state == Player.S.PARRY or not player.is_on_floor():
		_braced += 1; player.event.emit("good", "Braced")
		if _braced >= 5: Game.feat("braced")
	else: player.apply_status("slow"); player.hurt(7.0 * heat(), "The Bell", player.chest(), Vector3.UP)
	var n2 := 0
	for e: Enemy in living(): if flat(e.global_position, player.global_position) < 26.0 and not e._guard and e.id not in ["warden_bell"]: e.stun((1.0 if e.boss else 1.9)); n2 += 1
	_after_toll(by_hand, n2)
func _after_toll(_by_hand: bool, _n: int) -> void: pass
func _tick_bell(dt: float) -> void:
	if _toll_every <= 0 or _tolls.is_empty(): return
	if not in_combat(): _toll = maxf(_toll, 6.0); _toll_warn = false; return
	_toll -= dt
	if _toll < 2.0 and not _toll_warn: _toll_warn = true; Sfx.ui("creak", 3, .55); player.event.emit("bad", "The bell draws back. Guard, or jump."); for n: Node3D in _tolls: if n.is_visible_in_tree(): var m: Node3D = n.get_meta("bell"); m.create_tween().tween_property(m, "rotation:x", -.5, 1.9).set_trans(Tween.TRANS_SINE)
	if _toll <= 0: toll()

# ================================================================ lamps: what lives in the dark will not come in
var _lamps: Array = []         ## {p, room, left, light, flame, use}
const LAMP_R := 4.2
var lamp_burns := 26.0
func lamp_at(p: Vector3, room: int) -> void:
	var n := Node3D.new(); n.position = p; kit.room.add_child(n); var t := TownMesh.new(); t.cone(Vector3.ZERO, .30, .20, .12, IRON, 10); t.box(Vector3(0, .75, 0), Vector3(.07, 1.4, .07), IRON); t.cone(Vector3(0, 1.40, 0), .10, .24, .12, BRASS, 10); shape(t, Vector3.ZERO, 0, n); soft_box(n, Vector3(0, .7, 0), Vector3(.4, 1.4, .4))
	var f := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .15; s.height = .40; f.mesh = s; f.position.y = 1.72; f.material_override = Fx.glow(Color(1, .78, .40), .95); f.visible = false; n.add_child(f)
	var l := OmniLight3D.new(); l.light_color = Color(1, .80, .50); l.omni_range = 7.5; l.light_energy = 0; l.position.y = 1.9; n.add_child(l)
	var d := MeshInstance3D.new(); var c := TorusMesh.new(); c.inner_radius = LAMP_R - .06; c.outer_radius = LAMP_R; c.rings = 48; c.ring_segments = 4; d.mesh = c; d.scale.y = .1; d.position.y = .03; d.material_override = Fx.glow(Color(1, .74, .36), .55); d.visible = false; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(d)
	var u := _use(Vector3.ZERO, "Light the lamp", func() -> void: pass, 2.0, n); var L := {"n": n, "room": room, "left": 0.0, "light": l, "flame": f, "ring": d, "use": u}; _lamps.append(L)
	u.used.connect(func() -> void: L.left = lamp_burns; u.enabled = false; f.visible = true; d.visible = true; Sfx.at("cast", n.global_position, -2, 1.3); fx(n.global_position + Vector3(0, 1.7, 0), "ember"); if _lamps.all(func(o: Dictionary) -> bool: return o.room != room or o.left > 0): _all_lit(room))
func _all_lit(_room_: int) -> void: pass
func _tick_lamps(dt: float) -> void:
	for L in _lamps:
		if L.left <= 0: continue
		L.left -= dt; L.light.light_energy = 3.4 * clampf(L.left / 4.0, .25, 1.0) * (1.0 + .06 * sin(now * 9.0 + L.room))
		if L.left <= 0: L.light.light_energy = 0; L.flame.visible = false; L.ring.visible = false; L.use.enabled = true; Sfx.at("cloth", L.n.global_position, 0, .8); continue
		for e: Enemy in living():
			var d: Vector3 = e.global_position - L.n.global_position; d.y = 0; var r: float = LAMP_R + (.5 if not e.boss else 0.0)
			if d.length() < r and e.ai != Enemy.A.SCRIPT: e.move_and_collide(d.normalized() * minf(r - d.length(), 5.5 * dt) if d.length() > .1 else Vector3(0, 0, 5.5 * dt))

# ================================================================ candles that mend
var _wicks: Array = []         ## {n, room, lit, h, light, flame, use, back}
var _mend_t := 1.0; var wick_heal := .035
func candle_at(p: Vector3, room: int, h: float) -> void:
	var n := Node3D.new(); n.position = p; kit.room.add_child(n); var t := TownMesh.new(); t.cone(Vector3.ZERO, .42, .34, .16, BRASS.darkened(.2), 12); t.cone(Vector3(0, .16, 0), .20, .18, h, WAX, 12); t.ball(Vector3(.14, .16 + h * .7, .08), Vector3(.05, .16, .05), WAX.lightened(.1), 6, 4); shape(t, Vector3.ZERO, 0, n); soft_box(n, Vector3(0, .5, 0), Vector3(.45, 1.0, .45))
	var f := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .10; s.height = .34; f.mesh = s; f.position.y = h + .36; f.material_override = Fx.glow(Color(.95, .60, 1.0), .95); n.add_child(f); var l := OmniLight3D.new(); l.light_color = Color(.92, .60, 1); l.omni_range = 5.0; l.light_energy = 1.6; l.position.y = h + .5; n.add_child(l)
	var u := _use(Vector3.ZERO, "Snuff the candle", func() -> void: pass, 1.9, n); var W := {"n": n, "room": room, "lit": true, "h": h, "light": l, "flame": f, "use": u, "back": 0.0}; _wicks.append(W); u.used.connect(func() -> void: snuff(W))
func snuff(W: Dictionary) -> void:
	if not W.lit: return
	W.lit = false; W.use.enabled = false; W.flame.visible = false; W.light.light_energy = 0; Sfx.at("cloth", W.n.global_position, 2, 1.4); fx(W.n.global_position + Vector3(0, W.h + .3, 0), "ash"); _snuffed(W)
func relight(W: Dictionary) -> void: W.lit = true; W.use.enabled = true; W.flame.visible = true; W.light.light_energy = 1.6; W.back = 0.0
func lit_in(room: int) -> int: return _wicks.filter(func(W: Dictionary) -> bool: return W.room == room and W.lit).size()
func _snuffed(_w: Dictionary) -> void: pass
func _tick_wicks(dt: float) -> void:
	for W in _wicks: if W.back > 0: W.back -= dt; if W.back <= 0: relight(W); fx(W.n.global_position + Vector3(0, W.h + .3, 0), "ember")
	_mend_t -= dt; if _mend_t > 0 or _wicks.is_empty(): return
	_mend_t = 1.0; var n := lit_in(room_i); if n == 0: return
	var worst: Enemy = null
	for e: Enemy in living(): if not e.boss and e.engaged() and e.hp < e.max_hp and (worst == null or e.hp / e.max_hp < worst.hp / worst.max_hp): worst = e
	if worst: worst.hp = minf(worst.max_hp, worst.hp + worst.max_hp * wick_heal * n); worst._refresh_bar(); fx(worst.mid(), "heal")

# ================================================================ standards: while it stands, so do they
class Standard extends Dummy:
	var world: HighFloor; var room := 0; var hp := 60.0; var enc := ""
	func _ready() -> void:
		radius = .35; height = 2.6; _m = MeshInstance3D.new(); var t := TownMesh.new(); t.cone(Vector3.ZERO, .5, .3, .26, HighFloor.WOOD, 8); t.box(Vector3(0, 1.5, 0), Vector3(.09, 2.9, .09), HighFloor.WOOD.darkened(.2)); t.box(Vector3(0, 2.75, 0), Vector3(1.3, .08, .08), HighFloor.WOOD); t.box(Vector3(0, 2.05, .05), Vector3(1.15, 1.3, .03), HighFloor.RED); t.box(Vector3(0, 2.15, .07), Vector3(.62, .62, .03), HighFloor.BRASS, Basis(Vector3(0, 0, 1), PI / 4)); t.cone(Vector3(0, 2.95, 0), .10, 0, .3, HighFloor.BRASS, 6); _m.mesh = t.done(); add_child(_m)
		var l := OmniLight3D.new(); l.light_color = Color(1, .62, .36); l.omni_range = 5; l.light_energy = 1.2; l.position.y = 2.4; add_child(l)
	func struck(a: Dictionary, pt: Vector3) -> void:
		hp -= a.dmg * a.get("mult", 1.0); _w = 1; Sfx.at("hit_blunt", pt); Fx.burst(world, pt, "spark")
		if hp <= 0: fall()
	func fall() -> void:
		if dead: return
		dead = true; world._dummies.erase(self); Sfx.at("slam", global_position, 0, 1.1); Fx.burst(world, global_position + Vector3(0, .4, 0), "slam"); var tw := create_tween(); tw.tween_property(self, "rotation:x", 1.45, .7).set_trans(Tween.TRANS_BOUNCE)
		for e in world.enemies: if is_instance_valid(e) and not e.dead and e.encounter == enc: e.sheltered = 0.0; if e.engaged(): e.stun(1.4)
		world._standard_down(self)
	func _physics_process(_dt: float) -> void:
		if dead: return
		for e in world.enemies: if is_instance_valid(e) and not e.dead and e.encounter == enc: e.sheltered = .40 if world.flat(e.global_position, global_position) < 11.0 else 0.0
func standard_at(p: Vector3, room: int, enc := "") -> Standard:
	var s := Standard.new(); s.world = self; s.room = room; s.enc = enc if enc != "" else "r%d" % room; s.hp = 45.0 * Floors.hp_mult(fl); s.position = p; kit.room.add_child(s); _dummies.append(s); return s
func _standard_down(_s: Standard) -> void: pass

# ================================================================ a landing to rest on, every fifth floor
func _ascent() -> void:
	super(); if fl % 5 != 0: return
	kit.prop("cot", Vector3(-3.6, 0, -131.4), 90, Vector3.ONE, Vector3(2, .6, .9)); kit.prop("candles", Vector3(-4.7, 0, -133.0)); kit.light(Vector3(-3.6, 1.8, -131.6), Color(1, .76, .46), 1.6, 5.0); var t := TownMesh.new(); t.box(Vector3(0, .012, 0), Vector3(2.4, .02, 1.6), Color("8c3b3b")); t.box(Vector3(0, .024, 0), Vector3(2.0, .02, 1.2), Color("c98a4a")); shape(t, Vector3(3.2, 0, -131.6), 90)
	kit.prop("crate", Vector3(4.4, 0, -130.4), 12, Vector3.ONE, Vector3(.8, .8, .8)); kit.prop("potion", Vector3(4.3, .82, -130.4)); kit.prop("sacks", Vector3(4.5, 0, -133.2)); var r := Looks.make("goblin"); r.position = Vector3(3.4, 0, -131.6); r.rotation.y = PI * 1.5; kit.room.add_child(r); r.posture = "sit" if r.has_method("detail") else ""; r.seat = .02
	_use(Vector3(-2.6, 0, -131.4), "Sleep for a while", func() -> void: player.hp = player.st.max_hp; player.mp = player.st.max_mp; player.statuses.clear(); player.hp_changed.emit(); Sfx.ui("heal"); line.emit("", "You sleep. Nothing happens. It is wonderful."), 2.0).once = true
	_use(Vector3(2.4, 0, -131.6), "Buy a Health Potion (45 gold)", func() -> void:
		if not Game.in_trial() or int(Game.profile.trial.gain.gold) < 45: line.emit("The one with the blanket", ["I am not with them. I am with the blanket.", "Forty-five. The stairs are included."][randi() % 2]); return
		Game.gain_gold(-45); Game.gain_potion("health"); Sfx.ui("coin"); line.emit("The one with the blanket", ["Drink it before the fight. Everyone says during.", "A pleasure. Mind the next floor. I do.", "No refunds. No returns, mostly."][randi() % 3]), 2.0)

func _physics_process(dt: float) -> void:
	super(dt)
	if player == null or player.dead: return
	_tick_bell(dt); _tick_lamps(dt); _tick_wicks(dt); _tick_mutter(dt); _tick_own(dt)
func _tick_own(_dt: float) -> void: pass
## What a Warden says under its breath while it is trying to hit you. Never the same thing twice running.
var mutter: Array = []; var _say_t := 6.0; var _muttered := -1
func _tick_mutter(dt: float) -> void:
	if mutter.is_empty() or not fighting_warden(): return
	_say_t -= dt
	if _say_t > 0: return
	_say_t = randf_range(9.0, 14.0); _muttered = (_muttered + 1 + randi() % maxi(1, mutter.size() - 1)) % mutter.size(); Gossip.float_over(boss, mutter[_muttered], 2.6)
