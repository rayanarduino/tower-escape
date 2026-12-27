class_name Totem
extends Dummy
## Feeds the Nightmare Shaman. Breaking it opens a safe approach.
var hp := 40.0; var world: World
static func make(w: World, p: Vector3) -> Totem:
	var t := Totem.new(); t.world = w; w.add_child(t); t.global_position = p; w._dummies.append(t); w.ward = .6; return t
func _ready() -> void:
	radius = .4; height = 2.0; _m = Kit.prop("w_staff", Vector3(0, .82, 0), 0, Vector3.ONE * 1.6); add_child(_m); add_child(Kit.prop("rubble", Vector3.ZERO, 0, Vector3.ONE * .5))
	var l := OmniLight3D.new(); l.light_color = Color(.3, 1, .5); l.omni_range = 5; l.light_energy = 2; l.position.y = 2; add_child(l)
func struck(a: Dictionary, pt: Vector3) -> void:
	hp -= a.dmg * a.get("mult", 1.0); _w = 1; Sfx.at("stone_hit", pt); Fx.burst(world, pt, "spark")
	if hp <= 0 and not dead:
		dead = true; world._dummies.erase(self); Fx.burst(world, mid(), "slam"); Sfx.at("slam", global_position)
		var left := 0
		for d in world._dummies: if d is Totem: left += 1
		if left == 0: world.ward = 0.0; world.boss_phase.emit("The last totem breaks. The Shaman is exposed.")
		queue_free()
func _physics_process(dt: float) -> void:
	for e in world.enemies: if e.boss and not e.dead and e.engaged() and e.hp < e.max_hp: e.hp = minf(e.max_hp, e.hp + dt * .6)
