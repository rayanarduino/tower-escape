class_name Entrance
extends RefCounted
## How each Warden is met. Three and a half seconds that say who it is, and the player may cut them short at any time.
## beat() is called every tick of it with the time gone by; view() says where the camera stands.

const LONG := 3.5
## What the ring turns into at half its health: light on the walls, colour of the air, colour of the fires.
const TURN := {
	"warden_easy": [Color(1.0, .56, .46), Color(.75, .20, .12), Color(1.0, .36, .12)],
	"warden_iron": [Color(.62, .70, .92), Color(.16, .22, .40), Color(1.0, .74, .46)],
	"warden_ash": [Color(1.0, .66, .36), Color(.80, .34, .08), Color(1.0, .60, .16)],
	"warden_shaman": [Color(.56, .98, .70), Color(.10, .52, .26), Color(.34, 1.0, .50)]}
static func turn(id: String) -> Array: return TURN.get(id, [Color(1.0, .52, .44), Color(.75, .18, .12), Color(1.0, .40, .14)])

static func beat(w: Floor1, b: Enemy, t: float, dt: float) -> void:
	var now := func(x: float) -> bool: return t >= x and t - dt < x
	var feet := w.player.global_position
	if t <= dt * 1.5: w.ring_light(1.0)      # so the fires know what to come back to
	match b.id:
		"warden_easy": # hunched under a coat that was never its own; it straightens up
			if t <= dt * 1.5: b.rig.posture = "beg"
			if now.call(1.3): b.rig.posture = ""; Sfx.at("cloth", b.mid(), 2, .7)
			if now.call(1.9): Sfx.at("boss_roar", b.eye(), 3, 1.18)
		"warden_iron": # three slow blows on its own shield
			for x: float in [.6, 1.15, 1.7]: if now.call(x): b.rig.play("GuardBlocked", .4, false, 0, false, 30); Sfx.at("clang", b.mid(), 4, .62); w.fx(b.mid() + b.fwd() * .5, "spark")
			if now.call(2.4): Sfx.at("boss_roar", b.eye(), 3, .78)
		"warden_ash": # you hear the bow before you see who holds it
			if now.call(.35): Sfx.at("bow_draw", b.mid(), 4, .9); b.rig.play("BowAiming", 1.1, false)
			if now.call(1.35): Sfx.at("bow_shoot", b.mid(), 5)
			if now.call(1.5):
				Sfx.at("arrow_stone", feet, 5); w.fx(feet + Vector3(.5, .05, -.9), "dust"); var a := Kit.prop("w_arrow"); w.add_child(a); a.global_position = feet + Vector3(.5, .32, -.9); a.rotation = Vector3(.9, 0, .1)
		"warden_shaman": # the fires go out one after another, and come back another colour
			var f := w.ring_fires(); for i in f.size(): if now.call(.35 + i * .35): f[i][1] = .05; Sfx.at("dodge", (f[i][0] as Node3D).global_position, 4, .6)
			if now.call(2.1): w.ring_light(1.0, turn(b.id)[2]); Sfx.at("cast", b.eye(), 4, .7); w.fx(b.eye(), "ember")
			if now.call(2.4): Sfx.at("boss_roar", b.eye(), 1, 1.3)
		_: if now.call(1.0): Sfx.at("boss_roar", b.eye(), 3)

static func view(w: Floor1, b: Enemy, t: float) -> Transform3D:
	var c := w.rc; var face := b.global_position + Vector3(0, b.height * .62, 0); var from := c + Vector3(2.6 - t * .5, 1.5, 1.6 - t * .5); var to := face
	match b.id:
		"warden_easy": from = face + Vector3(-1.5 + t * .22, -.55 + t * .10, 3.3 - t * .36); to = b.global_position + Vector3(0, b.height * lerpf(.45, .72, smoothstep(1.2, 2.2, t)), 0)
		"warden_iron": var a := .9 - t * .22; from = b.global_position + Vector3(sin(a) * 2.7, .8, cos(a) * 2.7)
		"warden_ash":
			if t < 1.75: var d := w.player.global_position - b.global_position; d.y = 0; d = d.normalized(); from = b.eye() - d * 1.9 + d.cross(Vector3.UP) * .75 + Vector3(0, .15, 0); to = w.player.global_position + Vector3(0, .8, 0)
			else: from = face + Vector3(.7, .0, 2.5 - (t - 1.75) * .25)
		"warden_shaman": from = b.global_position + Vector3(1.0, 5.2 - t * 1.05, 6.4 - t * 1.12)
	return Transform3D(Basis(), from).looking_at(to, Vector3.UP)
