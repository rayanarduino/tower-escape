class_name Cellars
extends TowerFloor
## Floor 2. Everybody down here is asleep. Waking them is a choice, and usually the worse one. (docs/floors/02.md)

const HAM := Color("a8563f"); const CHEESE := Color("e2b95a"); const ICE := Color("bfe2ee"); const OAK := Color("8a5a34"); const PALE := Color("c79a62"); const ROPE := Color("a98a58"); const BRASS := Color("d9b24a"); const WINE := Color("6d1f33")
const TUNE := [1.0, 1.26, 1.5, 1.26, 1.68, 1.5, 1.26, 1.12]     # the same eight notes
const TAP := Vector3(6.2, 0, 15.0)

## Said in their sleep. Drafted by the Nemotron worker, chosen and edited here.
const MUMBLE := ["...the big cheese needs turning...", "...left boot. Always the left boot...", "...one sock. There were two...", "...he said good night. Once...", "...ham number four hangs too high...", "...the tap is dripping. Not me...", "...I did hang up my apron...",
	"...cork twelve is in my pocket...", "...mind the beam...", "...same corner. Every night, the same corner...", "...the empty ones roll...", "...I dream about sitting down...", "...seven bottles. There were eight...", "...save me a bun...", "...cold steps...", "...third rung. Do not trust it..."]
var _mumble := 4.0; var _said := -1

static func oddity(s: int) -> String: return ["", "barrel", "", "lamps"][absi(hash("cellar%d" % s)) % 4]
static func emptied() -> bool: return Game.profile.story.get("keys", "") == "left"

var _box_at := Vector3.ZERO; var _box: Node3D; var _box_t := 0.0; var _note := 0; var _wound := 0.0; var _box_use: Interactable
var _cages: Array = []               ## [middle, bars, solid shape, who is in it]
var _tun_at := Vector3.ZERO; var _pour: Node3D; var _round: Array = []; var _round_t := 0.0; var _hider: Node3D; var _hide_at := Vector3.ZERO; var _shelf := -1.0

func _mesh(t: TownMesh, p: Vector3, yaw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = t.done(); m.position = p; m.rotation_degrees.y = yaw; kit.room.add_child(m); return m

# ================================================================ how it looks
func _dress(i: int, q: Dictionary, L: float) -> void:
	_beams(q, L)
	if i == 0: _hams(q, [[-3.4, 3.2], [-2.6, 6.2], [3.0, 5.2]]); _puddle(at(q, -2.6, 4.4), 1.0); return
	match q.kind:
		"crypt": pass
		"casks": _puddle(at(q, 1.1, 12.0), .8); _puddle(at(q, -1.4, 19.0), .6)
		"chains": _row(q, [14.8, 12.4], i); _puddle(at(q, -2.0, 7.0), 1.2)
		"hall": _row(q, [20.4], i); _puddle(at(q, -1.6, 17.6), 1.1)

## Oak across every ceiling, on posts where the room is wide.
func _beams(q: Dictionary, L: float) -> void:
	var h: float = KIND[q.kind][2]; var wide: bool = q.hw > 8; var y := h - (1.5 if wide else .35); var n := maxi(2, int(L / (6.0 if wide else 3.6)))
	for k in n:
		var z: float = L * (k + .5) / n if not wide else [6.0, 12.0, 18.0, 22.0][mini(k, 3)]
		if z > L - .6: continue
		kit.box("wood", at(q, 0, z, y), Vector3(q.hw * 2 + .1, .38 if wide else .26, .34), false, Vector3.ZERO, .03)
		for s in [-1.0, 1.0]: kit.box("wood", at(q, s * (q.hw - .55), z, y - .55), Vector3(1.3, .18, .2), false, Vector3(0, 0, s * .75))
	if wide: for x in [-2.6, 2.6]: kit.box("wood", at(q, x, L / 2, y + .28), Vector3(.24, .22, L), false)

func _hams(q: Dictionary, spots: Array) -> void:
	var y: float = KIND[q.kind][2] - .4; var t := TownMesh.new(); var k := 0
	for s in spots:
		var p := at(q, s[0], s[1]); k += 1; var d := .75 + .25 * sin(k * 2.1)
		t.box(p + Vector3(0, y - d / 2, 0), Vector3(.03, d, .03), ROPE)
		if k % 3 == 2: for g in 4: t.ball(p + Vector3(.07 * sin(g * 2.0), y - d - .08 - g * .13, .07 * cos(g * 2.0)), Vector3.ONE * .085, Color("e9dcc0"), 6, 4)
		else: t.cone(p + Vector3(0, y - d - .44, 0), .165, .05, .40, HAM, 9, false, k); t.ball(p + Vector3(.02, y - d - .45, 0), Vector3(.17, .14, .16), HAM.darkened(.08), 9, 5); t.cone(p + Vector3(0, y - d - .06, 0), .035, .045, .12, Color("efe4cf"), 6); t.cone(p + Vector3(0, y - d - .30, 0), .125, .118, .025, ROPE, 9, false)
	_mesh(t, Vector3.ZERO)

func _puddle(p: Vector3, r: float) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = .008; c.radial_segments = 18; m.mesh = c; m.scale = Vector3(1, 1, .62); m.position = p + Vector3(0, .008, 0); m.rotation.y = p.x + p.z
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.20, .26, .24, .72); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.roughness = .08; mt.metallic_specular = .8; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kit.room.add_child(m)

## Casks on their sides along the east wall, a tap and a stain to each.
func _row(q: Dictionary, zs: Array, i: int) -> void:
	for z in zs:
		if recipe.chest == i and absf(z - KIND[q.kind][1] * .42) < 2.0: continue
		var x: float = q.hw - .9; var b := kit.prop("barrel", at(q, x + .7, z, .92)); b.rotation_degrees = Vector3(0, 0, 90); b.scale = Vector3(1.9, 1.5, 1.9); kit.col_box(at(q, x, z, .9), Vector3(1.6, 1.8, 1.7))
		for s in [-.55, .55]: kit.box("wood", at(q, x, z + s, .12), Vector3(1.5, .24, .18), false)
		kit.box("trim", at(q, x - .84, z, .62), Vector3(.16, .07, .07), false); kit.box("dark", at(q, x - .86, z, .012), Vector3(.5, .012, .5), false)

# ---------------------------------------------------------------- the Cold Store
func _k_crypt(i: int, q: Dictionary, L: float) -> void:
	for s in [[-6.0, 3.6, 90], [-6.0, 9.4, 90], [6.0, 5.4, -90], [6.0, 15.4, -90]]:
		kit.plan(at(q, s[0] * 1.105, s[1], 1.1), Vector3(1.9, 2.2, .5), Vector3(0, deg_to_rad(s[2]), 0)); kit.col_box(at(q, s[0] * 1.105, s[1], 1.1), Vector3(1.9, 2.2, .5), Vector3(0, deg_to_rad(s[2]), 0)); var t := TownMesh.new()
		for x in [-.92, .92]: for z in [-.2, .2]: t.box(Vector3(x, 1.1, z), Vector3(.08, 2.2, .08), OAK)
		for y in 3: t.box(Vector3(0, .50 + y * .62, 0), Vector3(1.9, .06, .5), OAK.lightened(.08))
		for y in 3: for k in 3: t.cone(Vector3(-.58 + k * .56, .53 + y * .62, .02), .19, .18, .17, CHEESE if (k + y) % 3 else Color("c9743c"), 11)
		_mesh(t, at(q, s[0] * 1.105, s[1]), s[2])
	# river ice under straw, cut in blocks
	var ice := TownMesh.new(); var k := 0
	for b in [[0, 0, 0], [.92, 0, .05], [.45, .56, 0], [0, 0, .95], [.9, 0, .98]]: ice.box(Vector3(b[0], .28 + b[1], b[2]), Vector3(.86, .54, .88), ICE.darkened(.05 * (k % 3)), Basis(Vector3.UP, .06 * sin(k * 3.0))); k += 1
	var im := ice.done()
	for p in [at(q, 5.0, 9.4), at(q, -6.2, 14.4)]: var m := MeshInstance3D.new(); m.mesh = im; m.position = p; kit.room.add_child(m)
	kit.col_box(at(q, 5.45, 8.9, .5), Vector3(1.9, 1.0, 2.0)); kit.col_box(at(q, -5.75, 13.9, .5), Vector3(1.9, 1.0, 2.0)); kit.light(at(q, 5.2, 9.0, 1.7), Color(.62, .86, 1.0), .7, 4.0, false, false)
	for c in [[-4.6, 6.4, 90], [4.9, 12.7, 80], [-2.6, 16.4, 0]]: kit.prop("cot", at(q, c[0], c[1]), c[2], Vector3.ONE, Vector3(2, .6, .9))
	_hams(q, [[-1.8, 3.4], [2.4, 4.6], [-.4, 7.3], [3.2, 7.4], [-3.4, 9.0], [.8, 11.2], [-1.6, 14.6], [3.4, 16.2]]); _puddle(at(q, 3.6, 10.2), .9)
	for s in [[-6.2, 1.6], [6.2, 1.8], [-6.2, 16.6]]: kit.prop("candles", at(q, s[0], s[1]), s[1] * 30); kit.light(at(q, s[0] * .93, s[1], .7), kit.flame, 1.1, 4.5)
	dark_spots.append([at(q, 0, 6.0), 4.0]); dark_spots.append([at(q, 0, 13.0), 4.0])
	kit.prop("book", at(q, 5.2, 2.0, .03), 25); _use(at(q, 5.0, 2.2), "Read the loose page", func() -> void: var pg := Pages.left(2, int(Game.profile.trial.seed) if Game.in_trial() else 0); line.emit(pg[0], pg[1]), 1.6)
	_box_at = at(q, -3.5, 11.6); kit.prop("stool", _box_at)
	if Game.flag("box"): return
	var bx := TownMesh.new(); bx.box(Vector3(0, .09, 0), Vector3(.30, .18, .20), WINE); bx.box(Vector3(0, .185, 0), Vector3(.33, .03, .23), BRASS); bx.box(Vector3(0, .32, -.11), Vector3(.30, .24, .02), WINE.lightened(.1)); bx.cone(Vector3(0, .20, 0), .035, .035, .16, BRASS, 8); bx.box(Vector3(.19, .10, 0), Vector3(.10, .02, .02), BRASS); bx.box(Vector3(.235, .13, 0), Vector3(.02, .08, .02), BRASS)
	_box = _mesh(bx, _box_at + Vector3(0, .5, 0), 60); kit.light(_box_at + Vector3(.2, 1.1, .2), Color(1, .84, .56), .8, 2.6, false, false)
	_box_use = _use(_box_at + Vector3(.6, 0, 0), "Wind the musical box", _touch_box, 1.6)
func _touch_box() -> void:
	if Game.flag("box") or not Game.in_trial(): return
	if _wound <= 0 and _box_use.prompt.begins_with("Wind"):
		_wound = 40.0; _box_t = 0; Sfx.at("click_plate", _box_at, -8, 1.6); _box_use.prompt = "Take the musical box"; line.emit("", "It was nearly run down. Somebody has been winding it. While it plays, nothing here will hear you."); return
	Game.set_flag("box"); _wound = 0; _box.visible = false; _box_use.enabled = false; Sfx.at("click_plate", _box_at, -4, .9); player.event.emit("good", "The musical box"); line.emit("", "It stops. The room notices.")
	var near: Enemy = null
	for e in enemies: if e.asleep and not e.dead and e.encounter == "r1" and (near == null or e.global_position.distance_to(_box_at) < near.global_position.distance_to(_box_at)): near = e
	if near: var t := near.create_tween(); t.tween_interval(2.4); t.tween_callback(func() -> void: if near.asleep: near._stir(1.0))

# ---------------------------------------------------------------- the Cooperage
func _k_hall(i: int, q: Dictionary, _L: float) -> void:
	_pillars(q, [-5.6, 5.6], [6.0, 12.0, 18.0]); kit.brazier(at(q, 8.0, 2.6), true); _wall_torch(q, 7.0); _wall_torch(q, 19.6); _wall_torch(q, 15.0, false); _clutter(q, [[-8.6, 2.2], [-8.6, 20.4]])
	kit.prop("chandelier", at(q, 0, 9.0, 5.1), 0, Vector3.ONE * 1.3); kit.light(at(q, 0, 9.0, 4.7), kit.flame, 1.7, 13)
	# the Great Tun, lying in its cradle with its face to the room
	_tun_at = at(q, TAP.x, TAP.z); var c := at(q, 10.0, 15.0, 2.75); var b := kit.prop("barrel", c); b.rotation_degrees = Vector3(0, 0, 90); b.scale = Vector3(6.3, 3.1, 6.3)
	kit.col_box(at(q, 8.6, 15, 2.7), Vector3(3.2, 5.4, 4.4)); for z in [13.2, 16.8]: kit.box("wood", at(q, 8.5, z, .35), Vector3(3.0, .7, .5), false, Vector3.ZERO, .04)
	kit.sign_text("THE GREAT TUN\nlaid down before the Tower", at(q, 6.86, 15.0, 3.3), -90, 44, Color(.93, .80, .52), 700)
	var t := TownMesh.new(); t.box(Vector3(-.16, 1.0, 0), Vector3(.40, .11, .11), BRASS); t.box(Vector3(-.24, 1.14, 0), Vector3(.05, .20, .05), BRASS); t.box(Vector3(-.24, 1.25, 0), Vector3(.05, .05, .26), BRASS); t.box(Vector3(-.33, .93, 0), Vector3(.09, .12, .09), BRASS); _mesh(t, at(q, 6.9, 15.0))
	# a cooper's work: half-made casks, staves, hoops on the wall
	var w := TownMesh.new()
	for k in 14: var a := TAU * k / 14.0; if k % 7 != 3: w.box(Vector3(cos(a) * .52, .60, sin(a) * .52), Vector3(.05, 1.15, .20), PALE.darkened(.06 * (k % 3)), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -.16))
	w.cone(Vector3(0, .24, 0), .50, .50, .05, Color("5c5f66"), 14, false); _mesh(w, at(q, -4.4, 8.8)); kit.plan(at(q, -4.4, 8.8, .5), Vector3(1.2, 1.0, 1.2)); kit.col_box(at(q, -4.4, 8.8, .5), Vector3(1.0, 1.0, 1.0))
	var st := TownMesh.new(); for k in 12: st.box(Vector3((k % 4) * .17, .05 + int(k / 4) * .07, .04 * sin(k * 2.0)), Vector3(.13, .05, 1.5), PALE.darkened(.05 * (k % 4)), Basis(Vector3.UP, .05 * sin(k * 5.0)))
	_mesh(st, at(q, -8.4, 7.2), 12); kit.prop("table", at(q, 1.6, 4.6), 14, Vector3.ONE, Vector3(2, .85, .8)); kit.prop("stool", at(q, .4, 4.0)); kit.prop("candles", at(q, 1.9, 4.6, .84))
	for k in 3: var r := kit.prop("ring", at(q, -9.9, 6.0 + k * 1.5, 2.2 + .2 * (k % 2)), 0, Vector3.ONE * (.42 + .06 * k)); r.rotation_degrees = Vector3(0, 0, 90); r.material_override = Kit.mat("iron")
	# a cord runs over the beams, from the tap to behind the first pillar
	var cd := TownMesh.new(); cd.box(at(q, 7.1, 6.2, 2.9), Vector3(.035, 3.6, .035), ROPE); cd.box(at(q, 7.1, 10.6, 4.7), Vector3(.035, .035, 8.8), ROPE); cd.box(at(q, 6.9, 15.0, 3.0), Vector3(.035, 3.5, .035), ROPE); cd.ball(at(q, 7.1, 6.2, 1.08), Vector3(.07, .10, .07), Color("c8402f"), 7, 5); _mesh(cd, Vector3.ZERO)
	_pour = Node3D.new(); kit.room.add_child(_pour); _pour.position = at(q, 6.57, 15.0); _pour.visible = Game.flag("tun")
	var f := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .035; cy.bottom_radius = .055; cy.height = .86; f.mesh = cy; f.position.y = .44; var wm := StandardMaterial3D.new(); wm.albedo_color = Color(.55, .10, .20); wm.roughness = .1; f.material_override = wm; _pour.add_child(f)
	var pd := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 1.0; pc.bottom_radius = 1.0; pc.height = .012; pd.mesh = pc; pd.scale = Vector3(.9, 1, 1.5); pd.position.y = .01; pd.material_override = wm; _pour.add_child(pd)
	if not Game.flag("tun") and not Game.flag("r%d" % i): var u := _use(at(q, 7.1, 5.5), "Pull the cord", func() -> void: pass, 1.6); u.used.connect(_open_tun.bind(u))
	if recipe.secret == i and oddity(int(Game.profile.trial.seed)) == "lamps" and Game.in_trial(): (func() -> void: for l in kit.flames: if String(l[0].get_parent().name) == "r%d" % i: l[1] *= .2).call_deferred()

## Wine on the floor. Nobody who works down here can leave that alone.
func _open_tun(u: Interactable) -> void:
	if in_combat(): line.emit("", "Not with them at your back."); return
	if Game.flag("tun"): return
	Game.set_flag("tun"); u.enabled = false; Sfx.at("creak", _tun_at, 2); Sfx.at("slosh", _tun_at, 4, .7); _pour.visible = true; _pour.scale = Vector3(1, 1, .2); _pour.create_tween().tween_property(_pour, "scale:z", 1.0, 5.0)
	line.emit("", "Somewhere ahead, a great deal of wine begins to be wasted."); var k := 0
	for e in enemies:
		if e.dead or e.encounter != "r2" or e.engaged(): continue
		_round.append([e, nav_point(_tun_at + Vector3(-.5 - .5 * (k % 2), 0, -1.1 + 1.0 * k)), 0.0]); k += 1; e._mode(Enemy.A.IDLE)

func _drink(dt: float) -> void:
	if _round.is_empty(): return
	_round_t -= dt; var tick := _round_t <= 0; if tick: _round_t = 1.3
	var left := false; var fought := false
	for r in _round:
		if not is_instance_valid(r[0]) or r[0].dead: fought = true; continue
		var e: Enemy = r[0]
		if e.asleep: continue
		left = true
		if e.engaged() or e.ai in [Enemy.A.BEG, Enemy.A.FLEE]: fought = true; continue
		var crowded := e._stuck > .6 or _round.any(func(q: Array) -> bool: return is_instance_valid(q[0]) and q[0].asleep)      # the first to nod off lie in front of the tap: drink from behind them
		var far := e.global_position.distance_to(r[1]); if r[2] <= 0 and far > (2.4 if crowded else 1.0): e.home = r[1]; e._pi = 0; e.patrol = [r[1]]; e._wait = 0 if e.ai == Enemy.A.IDLE else e._wait; continue
		e.patrol = []; e.home_yaw = atan2(_tun_at.x + .4 - e.global_position.x, _tun_at.z - e.global_position.z); r[2] += dt
		if tick: Sfx.at("slosh", e.mid(), -6, 1.3); e.rig.play("OpenChest", 1.1)
		if r[2] > 7.0: e.asleep = true; e._aware = 0; Sfx.at("gob_hurt", e.eye(), -12, .6)
	if left: return
	_round = []
	if Game.flag("r2") or _alive("r2") and enemies.any(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.dead and e.encounter == "r2" and not e.asleep): return
	if not fought: Game.feat("round")
	line.emit("", "One of them is snoring in the key of the door hinge. The way on is open."); _finish(2)

# ---------------------------------------------------------------- the ring
func _ring() -> void:
	super()
	for s in [-1.0, 1.0]:
		var p: Vector3 = RC + Vector3(9.9 * s, 0, -5.4); var yaw: float = -90.0 * s; var b := Basis(Vector3.UP, deg_to_rad(yaw))
		kit.box("wood", p + Vector3(0, .05, 0), Vector3(2.1, .1, 2.1), false); kit.box("iron", p + Vector3(0, 2.84, 0), Vector3(2.16, .1, 2.16), false)
		for a in [90.0, -90.0, 180.0]: var bb := Basis(Vector3.UP, deg_to_rad(yaw + a)); kit.prop("cell_bars", p + bb * Vector3(0, 0, 1.03), yaw + a); kit.col_box(p + bb * Vector3(0, 1.4, 1.03), Vector3(2.1, 2.8, .1), Vector3(0, deg_to_rad(yaw + a), 0))
		var piv := Node3D.new(); piv.position = p + b * Vector3(-1.03, 0, 1.03); piv.rotation_degrees.y = yaw; kit.room.add_child(piv); piv.add_child(Kit.prop("cell_bars", Vector3(1.03, 0, 0)))
		var sb := StaticBody3D.new(); sb.collision_layer = 16; kit.room.add_child(sb); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(2.1, 2.8, .12); cs.shape = bs; cs.position = p + b * Vector3(0, 1.4, 1.03); cs.rotation.y = deg_to_rad(yaw); sb.add_child(cs)
		kit.prop("sacks", p + b * Vector3(.55, .1, -.6), 40, Vector3.ONE * .6); kit.prop("candles", p + b * Vector3(1.7, 0, .9)); _cages.append([p, piv, cs, null, yaw])
		if emptied() or Game.flag("boss"): piv.rotation_degrees.y = yaw - 100; cs.set_deferred("disabled", true)

func _lock_up() -> void:
	if emptied() or Game.flag("boss") or _filled.has("cages"): return
	_filled["cages"] = true; var k := 0
	for c in _cages:
		var p: Vector3 = c[0] + rc - RC; var e := spawn("weak", p + Vector3(0, .1, 0), deg_to_rad(c[4]), "adds"); e.calm = true; e.ai = Enemy.A.SCRIPT; c[3] = e; k += 1
func _swing(c: Array, open: bool) -> void:
	c[2].set_deferred("disabled", open); c[1].create_tween().tween_property(c[1], "rotation_degrees:y", c[4] - (100.0 if open else 0.0), .8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Sfx.at("gate", c[1].global_position, -2, 1.3)

func _call_adds(_t: String) -> void:
	if _filled.has("adds"): return
	_filled["adds"] = true; _play_box()
	if emptied(): line.emit("", "It looks at two empty cages for longer than it should."); return
	if mode == "Easy": return
	Sfx.ui("bell"); line.emit("", recipe.addline)
	for c in _cages:
		_swing(c, true); var e: Enemy = c[3]
		if is_instance_valid(e) and not e.dead: e.calm = false; e._mode(Enemy.A.IDLE); e.call_deferred("called", player.global_position)

## The box in your pack has been waiting for a loud noise.
func _play_box() -> void:
	if not Game.flag("box") or not is_instance_valid(boss): return
	var b := boss; var t := b.create_tween(); t.tween_interval(1.6); t.tween_callback(func() -> void:
		if b.dead: return
		_wound = 3.4; _box_t = 0; b.stun(3.0); line.emit("", "The musical box has started up in your pack. The Keeper stops to listen."))

func _on_cleared(enc: String) -> void:
	if enc != "boss": super(enc); return
	var kept: Array = []
	for c in _cages: if is_instance_valid(c[3]) and not c[3].dead: kept.append(c)
	for c in kept: var e: Enemy = c[3]; e.encounter = "kept"; e.calm = true; e._atk = {}; e._mode(Enemy.A.IDLE if e.ai != Enemy.A.SCRIPT else Enemy.A.SCRIPT); e._pi = 0; e.patrol = [c[0] + rc - RC]; e.home = e.patrol[0]
	super(enc); if not emptied(): _keys(kept)

func _keys(kept: Array) -> void:
	_into("ring"); var t := TownMesh.new(); for k in 5: t.box(Vector3(.09 * cos(k * 1.2), .02 + k * .012, .09 * sin(k * 1.2)), Vector3(.20, .015, .04), BRASS.darkened(.08 * (k % 3)), Basis(Vector3.UP, -k * 1.2))
	t.ring_wall(.05, .07, .02, .05, Color("5c5f66"), 12); var p := nav_point(rc + Vector3(0, 0, -7.6)); var m := _mesh(t, p - (rc - RC) + Vector3(0, .01, 0)); m.scale = Vector3.ONE * 1.6
	if not Game.in_trial(): return
	var done := false; var home := func() -> bool: return kept.all(func(c: Array) -> bool: return not is_instance_valid(c[3]) or c[3].dead or c[3].global_position.distance_to(c[0] + rc - RC) < .9)
	for k in 26:
		await get_tree().create_timer(.5, false).timeout
		if not is_inside_tree(): return
		if home.call(): done = true; break
	if done and not kept.is_empty():
		for c in kept: if is_instance_valid(c[3]) and not c[3].dead: c[3]._mode(Enemy.A.SCRIPT); if mode != "Easy": _swing(c, false)
		line.emit("", "The doors are open. They have shut them again." if mode != "Easy" else "They have not moved. They are looking at the keys, and then at you, and then at the floor.")
	if kept.is_empty(): return
	var u := _use(p - (rc - RC), "Leave the keys within their reach", func() -> void: pass, 1.9, _room_named("ring")); u.once = true
	u.used.connect(func() -> void:
		if not Game.in_trial(): return
		var c: Array = kept[0]; Game.cur().story["keys"] = "left"; Game.feat("keys_left"); Sfx.at("coin", p, 0, .7); m.create_tween().tween_property(m, "position", c[0] + Basis(Vector3.UP, deg_to_rad(c[4])) * Vector3(0, .02, 1.5), .7).set_trans(Tween.TRANS_CUBIC)
		line.emit("", "You put them down a hand's width from the bars. Nobody reaches for them. Not while you are looking."))
func _room_named(n: String) -> Node3D:
	for r in kit.rooms: if String(r.name) == n: return r
	return kit.room

# ================================================================ what happens
func _fill(i: int) -> void:
	var fresh: bool = not _filled.has(i); super(i)
	if i == boss_room: _lock_up()
	if not fresh or i != 4 or Game.flag("r4") or not Game.in_trial() or oddity(int(Game.profile.trial.seed)) != "barrel": return
	_into("r4"); _hide_at = nav_point(at(plan[4], 3.4, 6.4)); _hider = kit.prop("barrel", _hide_at, 20, Vector3(1.05, 1.0, 1.05))

func _hidden(dt: float) -> void:
	if not is_instance_valid(_hider) or _shelf >= 0: return
	var d := player.global_position.distance_to(_hide_at); _hider.rotation.z = sin(now * 23.0) * .03 * float(d < 6.0 and fmod(now, 2.2) < .35)
	if d > 2.3 or dt <= 0: return
	_shelf = 1.0; Sfx.at("creak", _hide_at, 3, 1.4); _hider.create_tween().tween_property(_hider, "position", _hider.position + Vector3(.9, .25, .5), .35); _hider.create_tween().tween_property(_hider, "rotation:x", 1.5, .4)
	var e := spawn("weak", _hide_at, atan2(player.global_position.x - _hide_at.x, player.global_position.z - _hide_at.z), "r4"); line.emit("", "One of these is not a barrel."); e.call_deferred("alert")

func _murmur(dt: float) -> void:
	_mumble -= dt
	if _mumble > 0: return
	_mumble = 1.0; var who: Enemy = null; var best := 7.5
	for e in enemies:
		if not is_instance_valid(e) or e.dead or not e.asleep: continue
		var d := e.global_position.distance_to(player.global_position); if d < best and los(player.chest(), e.eye()): best = d; who = e
	if who == null or in_combat(): return
	_mumble = randf_range(7.0, 11.0); _said = (_said + 1 + randi() % 5) % MUMBLE.size(); var l := Label3D.new(); l.text = MUMBLE[_said]; l.font = preload("res://assets/fonts/sys.ttf"); l.font_size = 44; l.pixel_size = .0042; l.outline_size = 12; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color(.86, .90, .80, 0); l.outline_modulate = Color(.05, .07, .06, 0)
	who.add_child(l); l.position.y = who.height * .8; Sfx.at("gob_hurt", who.eye(), -20, .55); var t := l.create_tween(); t.tween_property(l, "modulate:a", .95, .5); t.parallel().tween_property(l, "outline_modulate:a", .9, .5); t.parallel().tween_property(l, "position:y", l.position.y + .25, 3.8)
	t.tween_property(l, "modulate:a", 0.0, .7); t.parallel().tween_property(l, "outline_modulate:a", 0.0, .7); t.tween_callback(l.queue_free)

func _tune(dt: float) -> void:
	var here: bool = room_i <= 1 and not Game.flag("box") and is_instance_valid(_box)
	if _wound > 0:
		_wound -= dt; if here: for e in enemies: if e.asleep: e._aware = 0
		if _wound <= 0 and here and not Game.flag("box"): _box_use.prompt = "Wind the musical box"
	elif not here: return
	_box_t -= dt
	if _box_t > 0: return
	_box_t = .34 if _wound > 0 else 1.15; Sfx.at("bell", _box_at if here else player.chest(), -13 if _wound > 0 else -19, 2.6 * TUNE[_note % 8], 0.0); _note += 1

func _physics_process(dt: float) -> void:
	super(dt)
	if player == null or player.dead: return
	_tune(dt); _drink(dt); _hidden(dt); _murmur(dt)
