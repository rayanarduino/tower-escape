class_name Volley
extends Node3D
## A line of arrow slits across the corridor. Every line fires on the same clock, forever, so the walk can be learned.
## low: jump it.  high: roll under it.  mid: wait it out.  A guard raised at the last moment turns any of them.
var world: World; var kind := "low"; var period := 3.0; var phase := 0.0; var warn := .75; var half := Vector2(2.7, .62); var dmg := 16.0
var _t := 0.0; var _st := 0; var _done := false; var _eyes: Array = []; var _arrows: Array = []; var _bar: MeshInstance3D; var _side := 1.0; var _roll := false
const FLY := .20
const Y := {"low": .34, "mid": .98, "high": 1.52}
const COL := {"low": Color(.35, .80, 1.0), "mid": Color(1.0, .80, .30), "high": Color(1.0, .38, .30)}
static func make(w: World, parent: Node3D, z: float, k: String, per: float, ph: float, wn: float, side := 1.0) -> Volley:
	var s := Volley.new(); s.world = w; s.kind = k; s.period = per; s.phase = ph; s.warn = wn; s._side = side; s.position = Vector3(0, 0, z); parent.add_child(s); s._make(); return s
func _make() -> void:
	for x in [-1.0, 1.0]:
		var b := MeshInstance3D.new(); b.mesh = LevelKit._box_mesh(Vector3(.44, 1.95, 1.5)); b.material_override = Kit.variant("stone_world", "slot", func(m: StandardMaterial3D) -> void: m.albedo_color = Color(.62, .68, .82)); b.position = Vector3(x * 2.86, .98, 0); add_child(b)
		for k in Y:
			var e := MeshInstance3D.new(); e.mesh = LevelKit._box_mesh(Vector3(.03, .09, 1.24)); e.position = Vector3(x * 2.635, Y[k], 0); e.material_override = Kit.mat("dark"); add_child(e)
			if k == kind: var g := MeshInstance3D.new(); g.mesh = LevelKit._box_mesh(Vector3(.05, .13, 1.28)); g.position = e.position; g.material_override = Fx.glow(COL[k], 1.0); g.visible = false; add_child(g); _eyes.append(g)
	_bar = MeshInstance3D.new(); _bar.mesh = LevelKit._box_mesh(Vector3(5.6, .015, 1.24)); _bar.position.y = .012; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(COL[kind], .16); _bar.material_override = m; _bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_bar)
	for i in 4:
		var a := Kit.prop("w_arrow"); a.rotation_degrees = Vector3(0, 0, 90.0 * _side); a.position = Vector3(0, Y[kind], -.45 + i * .30); a.visible = false; add_child(a); _arrows.append(a)
		var q := MeshInstance3D.new(); q.mesh = LevelKit._box_mesh(Vector3(.016, 1.5, .016)); q.position.y = -.8; q.material_override = Fx.glow(COL[kind], .7); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(q)
func near() -> bool: return world.player != null and absf(world.player.global_position.z - global_position.z) < 26
func hits(p: Player) -> bool:
	var l := p.global_position - global_position
	if absf(l.z) > half.y + p.RADIUS * .7 or absf(l.x) > 3.2: return false
	match kind:
		"low": return l.y < .46
		"high": return p.state != Player.S.ROLL and l.y > -.4
	return l.y < .95
func _show(on: bool, a := 1.0) -> void:
	for e in _eyes: e.visible = on
	(_bar.material_override as StandardMaterial3D).albedo_color = Color(COL[kind], a if on else .16)
func _physics_process(dt: float) -> void:
	if world == null or world.player == null: return
	_t += dt
	match _st:
		0: if fposmod(world.now - phase, period) < dt * 1.5: _st = 1; _t = 0; _done = false; if near(): Sfx.at("click_plate", global_position + Vector3(0, 1, 0), -2)
		1:
			_show(true, .18 + .42 * _t / warn)
			if _t >= warn:
				_st = 2; _t = 0; for a in _arrows: a.visible = true
				if near(): Sfx.at("bow_shoot", global_position + Vector3(0, 1, 0), 0)
		2:
			var x := lerpf(-3.0, 3.0, _t / FLY) * _side; for a in _arrows: a.position.x = x
			var p := world.player
			if not _done and not p.dead and hits(p) and _t > FLY * .3:
				_done = true; var pt := p.global_position + Vector3(0, Y[kind], 0)
				if p.blocking and p.now() - p._block_t <= .40: Sfx.at("block", pt); world.fx(pt, "spark"); p._kick(Vector3(_side, 0, 0), .25)
				else: p.hurt(dmg * Rules.armor_mult(p.st.armor * .5), "The Arrow Walk", pt, Vector3(_side, 0, 0))
			if _t >= FLY:
				_st = 3; _t = 0; for a in _arrows: a.visible = false
				if near(): Sfx.at("arrow_stone", global_position + Vector3(3 * _side, 1, 0), -4)
				_show(false)
		3: if _t >= .25: _st = 0; _t = 0
