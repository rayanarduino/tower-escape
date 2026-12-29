class_name FireJet
extends Node3D
## An oven that breathes out on a beat you can see coming. It has no favourites: goblins burn better than climbers do.
var world: World; var reach := 7.5; var period := 5.0; var phase := 0.0; var dmg := 20.0; var foe_dmg := 34.0
var _t := 0.0; var _st := 0; var _hit := {}; var _strip: MeshInstance3D; var _fire: CPUParticles3D; var _glow: OmniLight3D
const WARN := 1.05
const LIVE := .85
const HALF := .95
static func make(w: World, parent: Node3D, p: Vector3, yaw: float, reach_: float, period_: float, phase_: float, dm := 1.0) -> FireJet:
	var j := FireJet.new(); j.world = w; j.reach = reach_; j.period = period_; j.phase = phase_; j.dmg = 20.0 * dm; j.position = p; j.rotation_degrees.y = yaw; parent.add_child(j)
	var a := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(HALF * 2, .015, reach_); a.mesh = b; a.position = Vector3(0, .02, reach_ / 2); a.material_override = Fx.glow(Color(1, .36, .10), .32); a.visible = false; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; j.add_child(a); j._strip = a
	var q := CPUParticles3D.new(); q.amount = 70; q.lifetime = .55; q.emitting = false; q.mesh = Fx._quad(Color(1, .45, .12, .8), .95); q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; q.emission_sphere_radius = .3; q.direction = Vector3(0, 0, 1); q.spread = 7; q.gravity = Vector3(0, 1.4, 0); q.initial_velocity_min = reach_ * 1.45; q.initial_velocity_max = reach_ * 1.9
	var c := Curve.new(); c.add_point(Vector2(0, .35)); c.add_point(Vector2(.5, 1)); c.add_point(Vector2(1, .2)); q.scale_amount_curve = c; var g := Gradient.new(); g.set_color(0, Color(1, .92, .65)); g.set_color(1, Color(.75, .12, .02, 0)); g.add_point(.45, Color(1, .52, .18)); q.color_ramp = g; q.position = Vector3(0, .95, .2); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; j.add_child(q); j._fire = q
	var l := OmniLight3D.new(); l.light_color = Color(1, .5, .2); l.omni_range = 7.0; l.light_energy = .5; l.position = Vector3(0, 1.1, 1.0); l.distance_fade_enabled = true; l.distance_fade_begin = 30; j.add_child(l); j._glow = l
	return j
func _in(p: Vector3, r: float) -> bool: var l := global_transform.affine_inverse() * p; return absf(l.x) < HALF + r * .6 and l.z > -.2 and l.z < reach + r * .4 and l.y < 1.9 and l.y > -1.0
func _physics_process(dt: float) -> void:
	if world == null or world.player == null or not is_visible_in_tree(): return
	_t += dt
	match _st:
		0:
			_glow.light_energy = lerpf(_glow.light_energy, .5, dt * 5)
			if fmod(world.now + phase, period) < dt * 1.5: _st = 1; _t = 0; _strip.visible = true; Sfx.at("cast", global_position, -4, .6)
		1:
			_glow.light_energy = .5 + 4.0 * _t / WARN; _strip.scale = Vector3(1, 1, minf(1.0, _t / WARN * 1.15)); _strip.position.z = reach / 2 * _strip.scale.z
			if _t >= WARN: _st = 2; _t = 0; _hit = {}; _fire.emitting = true; Sfx.at("fire_burst", global_position, 0, .8)
		2:
			var p: Player = world.player
			if _t > .1 and not _hit.has(p) and not p.dead and _in(p.global_position, p.RADIUS): _hit[p] = 1; p.hurt(dmg * Rules.armor_mult(p.st.armor * .5), "The Ovens", p.global_position + Vector3(0, .8, 0), global_transform.basis.z)
			for e: Enemy in world.enemies.duplicate():
				if not is_instance_valid(e) or e.dead or e.calm or _hit.has(e) or _t < .1 or not _in(e.global_position, e.radius): continue
				_hit[e] = 1; if not e.boss: e.ignite(); e._burn = 3.0
				if e.take(foe_dmg * (.5 if e.boss else 1.0), {"weapon": "", "status": true}, 1.0, e.mid()): Game.feat("well_done")
			if _t >= LIVE: _st = 0; _t = 0; _strip.visible = false; _fire.emitting = false
