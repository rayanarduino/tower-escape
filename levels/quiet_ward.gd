class_name QuietWard
extends HighFloor
## Floor 9. Running is heard. Walking is not. The Quiet One was a nurse, and would like you to stop making that noise.
const TALK := [["Shh.", "I did not say anything.", "You said that."], ["How is the patient?", "Asleep.", "Good. Do not cure it."], ["Count the beds.", "Eleven.", "There were ten."], ["Whose slippers?", "Mine.", "They walked in by themselves."], ["Are you cold?", "Only my left foot.", "Then we warm the left."], ["Did the bell ring?", "No. The cat walked by.", "Then the cat is the bell."]]
const MUTTER := ["Shh.", "They are asleep.", "Lights out."]
var _boards: Array = []; var _creak_t := 0.0; var _hush := 0.0; var _said := 0
func _build() -> void: super(); _gossip.talk = TALK; mutter = MUTTER
func _dress(i: int, q: Dictionary, L: float) -> void:
	if i == 0: kit.panel(at(q, -5.9, 5.0, 1.8), 90, "[ Visiting Hours ]\nPlease walk.\nThe old boards\ntell on everyone.", Vector2(2.2, 1.15)); return
	if q.pack == "": return
	for z in ([4.0, 12.0] if q.kind == "crypt" else [3.6, 21.6]): # boards across the way, with a gap for those who look
		var x := 1.6 if int(z) % 8 == 4 else -1.6; var t := TownMesh.new(); var w: float = q.hw * 1.1; for k in 5: t.box(Vector3(0, .02, (k - 2) * .28), Vector3(w, .035, .25), WOOD.darkened(.05 * (k % 3))); shape(t, at(q, x, z)); _boards.append([at(q, x, z), Vector2(w / 2, .72)])
	if q.kind != "crypt": for s in [[-1.0, 5.2], [1.0, 5.6], [-1.0, 19.0]]:
		var bx: float = s[0] * (q.hw - 1.5); kit.prop("cot", at(q, bx, s[1]), 90, Vector3.ONE, Vector3(2, .6, .9))
	var c := TownMesh.new(); var y: float = KIND[q.kind][2] - .3 # curtains on a rail
	for s in [-1.0, 1.0]: var x: float = s * (q.hw - .25); for k in 7: c.box(Vector3(x, y - 1.5, -(L * .5 + (k - 3) * .30)), Vector3(.05 + .05 * (k % 2), 2.6, .27), LINEN.darkened(.06 * (k % 2)))
	if recipe.secret != i: shape(c, Vector3(q.cx, 0, q.z0))
func make_noise(pos: Vector3, r: float, kind: String) -> void:
	super(pos, r * (1.35 if kind == "step" and r > 4.0 else 1.0), kind); if kind != "step": _hush = 0.0
func _tick_own(dt: float) -> void:
	_creak_t -= dt; var sp := Vector2(player.velocity.x, player.velocity.z).length()
	if sp > 3.2 and _creak_t <= 0 and player.is_on_floor(): for b in _boards: if absf(player.global_position.x - b[0].x) < b[1].x and absf(player.global_position.z - b[0].z) < b[1].y: _creak_t = .9; Sfx.at("creak", player.global_position, 3); super.make_noise(player.global_position, 11.0, "creak")
	if not fighting_warden(): return
	# half the time, once it stops pretending, it is not there
	boss.rig.visible = not boss._phase2 or boss.ai == Enemy.A.ATTACK or boss.ai == Enemy.A.STUN or flat(boss.global_position, player.global_position) < 2.6 or fmod(now, 6.0) < 2.4
	if not boss.rig.visible and fmod(now, .5) < dt: fx(boss.global_position, "dust")
	if sp > 3.3: _hush = maxf(0, _hush - 5.0 * dt); _said = mini(_said, 0 if _hush < 1 else _said); return
	var want := {"Easy": 14.0, "Normal": 18.0}.get(mode, 22.0) as float; _hush += dt
	if _hush > want * .33 and _said == 0: _said = 1; line.emit("", "You are walking. It has slowed down, to listen to you not making a sound.")
	if _hush > want * .7 and _said == 1: _said = 2; line.emit("", "\"That is better,\" says nobody.")
	if _hush >= want: stand_down("It counts you, by the smallest light, and gets the number it wanted. It tucks in a corner of the dark, and goes on with its rounds.", "nurse", "read")
