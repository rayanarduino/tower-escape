class_name Rig
extends Node3D
## Animated humanoid. Locomotion is a 2D blend space, actions are time-mapped clips driven by the
## combat simulation so the visible contact pose always lands inside the simulated active window.

const LIB := preload("res://assets/anim/MeleeLib.res")
const GAITS := preload("res://assets/anim/Gaits.res")
const RUN_SPEED := 4.5
const LAYER := 2                     ## extra render layer that only the character lights reach
static func tag(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D: n.layers |= LAYER
	for c in n.get_children(): tag(c)
const UPPER := ["Chest","UpperChest","Neck","Head","Jaw","LeftShoulder","LeftUpperArm","LeftLowerArm","LeftHand","RightShoulder","RightUpperArm","RightLowerArm","RightHand"]

## Contact window of each clip in clip seconds: [contact start, contact end, useful end]
const CONTACT := {
	"Slash1": [.42, .58, .83], "Slash2": [.38, .58, .9], "Slash3": [.55, .78, 1.3], "SlashH_R2L": [.30, .50, .77], "SlashH_L2R": [.30, .50, .77],
	"Heavy1": [.58, .84, 1.6], "Heavy2": [.5, .8, 1.4], "HeavyRelease": [.30, .55, 1.5], "HeavySpin": [.75, 1.5, 2.2], "HeavyUppercut": [.8, 1.2, 2.1],
	"Stab1": [.42, .62, 1.0], "ShieldBash": [.36, .55, .95], "SprintAttack1": [.28, .45, .7], "SlashRelease": [.30, .55, 1.3], "SlashUppercut": [.4, .65, 1.0],
	"BowShoot": [.05, .12, .43], "ThrowR": [.6, .8, 1.4], "HeavyJumpAttack": [.15, .3, .43], "SlashL1": [.4, .65, 1.15],
}

var skel: Skeleton3D
var tree: AnimationTree
var body: MeshInstance3D
var sock_r: Node3D
var sock_l: Node3D
var weapon_node: Node3D
var shield_node: Node3D
var speed_scale := 1.0
var hunch := 0.0
var aim_pitch := 0.0        ## radians, bends the chest while aiming
var lean := 0.0
var look := {}
var worn: Array = []             ## outfit pieces, see Outfit
var drapes: Array = []           ## [pivot, hangs in front, length]
var orbit: Node3D
var load_: Node3D                ## whatever is being carried
var _bt: AnimationNodeBlendTree
var _slot := 0
var _xf := 0.0
var _act := ""
var _act_t := 0.0           ## clip time
var _full := 0.0
var _upper := 0.0
var _want := 0.0
var _moving := 0.0
var _hold := false
var _loco := Vector2.ZERO
var _fade := 12.0
var _phase: Array = []      ## [[real_dur, clip_from, clip_to], ...]
var _phase_t := 0.0
var _scales := {}
var _chest := -1
var _uchest := -1
var _neck := -1
var _mats: Array[StandardMaterial3D] = []
var _flash := 0.0
var two_hand := ""          ## left-hand grip style: hammer, spear or bow
var grip_l := 0.0            ## left hand IK weight
var thrust := 0.0            ## levels a spear with the facing direction

func build(female := false, lk := {}) -> void:
	look = lk; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF     # it moves at screen rate, inside a body that glides
	var s: Node3D = load("res://assets/characters/%s.glb" % ("minnyquin" if female else "mannyquin")).instantiate()
	add_child(s)
	skel = s.find_children("*", "Skeleton3D", true, false)[0]
	s.get_node("AnimationPlayer").free()
	var ap := AnimationPlayer.new(); ap.name = "AP"; s.add_child(ap)
	ap.add_animation_library("", LIB); ap.add_animation_library("g", GAITS)
	human = not lk.get("goblin", false)
	_dress(female)
	_build_tree(s, ap)
	sock_r = _socket("RightHand"); sock_l = _socket("LeftHand")
	_chest = skel.find_bone("Chest"); _uchest = skel.find_bone("UpperChest"); _neck = skel.find_bone("Neck")

func _socket(bone: String) -> Node3D:
	var b := BoneAttachment3D.new(); b.bone_name = bone; skel.add_child(b); return b

func attach(bone: String, node: Node3D) -> void:
	_socket(bone).add_child(node); tag(node)

func scale_bone(b: String, s: Vector3) -> void:
	skel.set_bone_pose_scale(skel.find_bone(b), s)

func _tint(tex_mat: String, tint: Color, rough := -1.0, metal := -1.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.mat(tex_mat).duplicate()
	m.albedo_color = tint
	if rough >= 0: m.roughness = rough
	if metal >= 0: m.metallic = metal
	m.uv1_triplanar = true
	_mats.append(m)
	return m

func _dress(female: bool) -> void:
	var g := func(n: String) -> MeshInstance3D: return skel.get_node(n)
	body = g.call("MinnyQuinn" if female else "MannyQuinn")
	var skin := StandardMaterial3D.new()
	var sx := "feminine" if female else "masculine"
	if look.get("goblin", false):
		skin = _tint("hide", look.get("skin", Color(.42, .5, .24)))
		skin.uv1_scale = Vector3.ONE * 2.2
	else:
		skin.albedo_texture = load("res://assets/characters/%s_albedo.png" % sx)
		skin.normal_enabled = true; skin.normal_texture = load("res://assets/characters/%s_normals.png" % sx); skin.normal_scale = .4
		skin.albedo_color = look.get("skin", Color(.93, .86, .82)); skin.roughness = .68
		_mats.append(skin)
	var shirt := _tint(look.get("shirt_mat", "cloth_bone"), look.get("shirt", Color(.42, .37, .30)))
	var pants := _tint(look.get("pants_mat", "leather_brown"), look.get("pants", Color(.40, .32, .25)))
	var boots := _tint("leather_dark", look.get("boots", Color(.36, .26, .19)))
	var order: Array = [skin, pants, boots, shirt] if female else [skin, boots, pants, shirt]
	for i in body.mesh.get_surface_count(): body.set_surface_override_material(i, order[i])
	var tunic := _tint(look.get("tunic_mat", "cloth_red"), look.get("tunic", Color(.33, .07, .05)))
	tunic.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not look.has("shirt"):
		body.set_surface_override_material(3, tunic)
	var parts := {"Tunic": tunic, "Skirt": tunic if not look.has("skirt") else _tint(look.get("tunic_mat", "cloth_red"), look.skirt), "Belt": boots, "Boots": boots, "Bracers": boots}
	var hood := _tint(look.get("hood_mat", "cloth_grey"), look.get("hood_col", Color(.2, .19, .2)))
	hood.cull_mode = BaseMaterial3D.CULL_DISABLED; hood.grow = true; hood.grow_amount = .055; tunic.grow = true; tunic.grow_amount = .007
	parts["Hood"] = hood; parts["Mantle"] = hood
	for k in parts:
		var mi: MeshInstance3D = g.call(k)
		mi.material_override = parts[k]
		mi.visible = not look.get("hide", []).has(k) and (k not in ["Hood", "Mantle"] or look.get("hood", false) or (k == "Mantle" and look.get("mantle", false)))
	var hair := StandardMaterial3D.new()
	hair.albedo_color = look.get("hair", Color(.10, .065, .045)); hair.roughness = .6; hair.normal_enabled = true
	hair.normal_texture = load("res://assets/characters/hair_normals.png"); hair.normal_scale = 3.0; hair.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.call("Hair").material_override = hair
	g.call("Hair").visible = not look.get("bald", false) and not look.get("helm", false)
	var lash := StandardMaterial3D.new(); lash.albedo_color = Color(.05, .03, .03); lash.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.call("Lashes").material_override = lash
	var eye := StandardMaterial3D.new(); eye.albedo_color = look.get("eye", Color(.75, .73, .7)); eye.roughness = .15
	if look.get("eye_glow", 0.0) > 0: eye.emission_enabled = true; eye.emission = look.eye; eye.emission_energy_multiplier = look.eye_glow
	g.call("Eyes").material_override = eye
	set_armor(look.get("armor", false), look.get("helm", false))
	for m in _mats: Kit.toon(m, m.metallic > .3); m.next_pass = Kit.ink()
	Kit.toon(hair); hair.next_pass = Kit.ink(); hair.roughness = .8
	# The hit flash only changes a number. Toggling emission would rebuild the shader mid-fight.
	for m in _mats: _flashable(m)
	if human: _irises(female)

static func _flashable(m: StandardMaterial3D) -> void: m.emission_enabled = true; m.emission = Color(1, .75, .6); m.emission_energy_multiplier = 0.0

func _irises(female: bool) -> void:
	var b := _socket("Head"); var c: Color = look.get("iris", Color(.22, .15, .09))
	for s in [-1.0, 1.0]:
		for q in [[.0082, c, .0], [.0040, Color(.01, .01, .01), .0006]]:
			var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = q[0]; cy.bottom_radius = q[0]; cy.height = .0012; cy.radial_segments = 16; cy.rings = 0; m.mesh = cy; var mt := StandardMaterial3D.new(); mt.albedo_color = q[1]; mt.roughness = .15; m.material_override = mt
			m.rotation_degrees = Vector3(90, 0, 0); m.position = Vector3(s * .0322, .0965, (.0775 if female else .0692) + q[2]); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 14; b.add_child(m)

func set_armor(chest: bool, helm: bool, tint := Color(0, 0, 0, 0)) -> void:
	var c: Color = tint if tint.a > 0 else look.get("armor_tint", Color(.62, .62, .66))
	var a: MeshInstance3D = skel.get_node("Armor"); var h: MeshInstance3D = skel.get_node("Helm")
	var m := _tint(look.get("armor_mat", "steel"), c)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; Kit.toon(m, true); m.next_pass = Kit.ink(); _flashable(m)
	a.material_override = m; h.material_override = m
	a.visible = chest or look.get("armor", false); h.visible = helm
	for p in worn: if p.get_parent() is BoneAttachment3D and p.get_parent().bone_name == "Head": p.visible = not helm
	if not look.get("goblin", false): skel.get_node("Mantle").visible = look.get("mantle", false) and not chest
	skel.get_node("Hair").visible = not helm and not look.get("bald", false) and (human or not look.get("hood", false))
	if look.get("hood", false): skel.get_node("Hood").visible = not helm
	if has_meta("people"): People.tidy(self); People.helm(self, helm)
	elif has_meta("real"): RealLook.tidy(self)

func drop_mantle() -> void: for n in ["Mantle", "RealMantle", "RealShadeMantle"]: if skel.has_node(n): skel.get_node(n).visible = false; if has_meta("near"): get_meta("near").erase(skel.get_node(n))
func set_weapon(prop: String, shield := false) -> void:
	if weapon_node: weapon_node.queue_free(); weapon_node = null
	if shield_node: shield_node.queue_free(); shield_node = null
	if prop != "":
		var hold := Node3D.new(); var w := Kit.prop(prop)
		hold.add_child(w)
		is_bow = prop == "w_bow"
		if prop == "w_bow":
			sock_l.add_child(hold); hold.position = Vector3(0, .085, .02); hold.rotation_degrees = Vector3(0, 0, 0)
			hold.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
			var bs := BowString.new(); hold.add_child(bs); hold.set_meta("string", bs)
		else:
			sock_r.add_child(hold)
			hold.position = Vector3(0, .085, .025); hold.rotation_degrees = Vector3(90, 0, 0)
			if look.get("weapon_scale", 1.0) != 1.0: hold.scale = Vector3.ONE * look.weapon_scale
		weapon_node = hold; _prop = prop; _hold0 = hold.transform
	two_hand = {"w_hammer": "hammer", "w_spear": "spear", "w_greatsword": "great", "w_staff": "spear"}.get(prop, "") if not shield else ""
	if shield:
		var sh := Kit.prop("w_shield"); var n := Node3D.new(); n.add_child(sh)
		if human: _sock_f = _sock_f if _sock_f else _socket("LeftLowerArm"); _sock_f.add_child(n); n.position = Vector3(0, .17, -.075)
		else: sock_l.add_child(n); n.position = Vector3(0, .0, -.075)
		n.basis = Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1))
		shield_node = n
	if has_meta("real") and not has_meta("people"): RealLook.arm(self)
	tag(self)

func _build_tree(s: Node3D, ap: AnimationPlayer) -> void:
	_bt = AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace2D.new()
	bs.min_space = Vector2(-1.7, -1.7); bs.max_space = Vector2(1.7, 1.7); bs.sync = true
	var heavy: bool = look.get("heavy", false)
	var p := "Heavy" if heavy else "Light"
	var pts := [[p + "Idle", 0, 0, 0], [p + "Walking", 0, .42, 0], [p + "Running", 0, 1, 0], ["Sprint", 0, 1.56, 0], [p + "StrafeL", 1, 0, 0], [p + "StrafeR", -1, 0, 0],
		[p + "Strafe45L", .72, .72, 0], [p + "Strafe45R", -.72, .72, 0], [p + "Walking", 0, -.42, 1], [p + "Running", 0, -1, 1], [p + "Strafe45R", .72, -.72, 1], [p + "Strafe45L", -.72, -.72, 1]]
	if human:
		p = "Light"
		pts = [["g/Stand", 0, 0, 0], ["g/Walk", 0, WALK, 0], ["g/Jog", 0, 1, 0], ["g/Dash", 0, 1.56, 0], ["LightStrafeLwalk", WALK, 0, 0], ["LightStrafeRwalk", -WALK, 0, 0], ["LightStrafeL", 1, 0, 0], ["LightStrafeR", -1, 0, 0],
			["LightStrafe45L", .72, .72, 0], ["LightStrafe45R", -.72, .72, 0], ["g/Walk", 0, -WALK, 1], ["g/Jog", 0, -1, 1], ["LightStrafe45R", .72, -.72, 1], ["LightStrafe45L", -.72, -.72, 1]]
	for q in pts:
		var an := AnimationNodeAnimation.new(); an.animation = q[0]
		_loco_nodes.append(an)
		if q[3]: an.play_mode = AnimationNodeAnimation.PLAY_MODE_BACKWARD
		bs.add_blend_point(an, Vector2(q[1], q[2]))
	_bt.add_node("loco", bs)
	_bt.add_node("ts", AnimationNodeTimeScale.new()); _bt.connect_node("ts", 0, "loco")
	for k in ["u", "f"]:
		for i in 2:
			var an := AnimationNodeAnimation.new(); an.animation = p + "Idle"
			_bt.add_node("a%s%d" % [k, i], an)
			_bt.add_node("s%s%d" % [k, i], AnimationNodeTimeSeek.new()); _bt.connect_node("s%s%d" % [k, i], 0, "a%s%d" % [k, i])
		_bt.add_node("x" + k, AnimationNodeBlend2.new())
		_bt.connect_node("x" + k, 0, "s%s0" % k); _bt.connect_node("x" + k, 1, "s%s1" % k)
	var up := AnimationNodeBlend2.new(); up.filter_enabled = true
	for i in skel.get_bone_count():
		var b := i; var inside := false
		while b >= 0:
			if skel.get_bone_name(b) == "Chest": inside = true; break
			b = skel.get_bone_parent(b)
		if inside: up.set_filter_path(NodePath("%GeneralSkeleton:" + skel.get_bone_name(i)), true)
	_bt.add_node("upper", up); _bt.connect_node("upper", 0, "ts"); _bt.connect_node("upper", 1, "xu")
	_bt.add_node("full", AnimationNodeBlend2.new()); _bt.connect_node("full", 0, "upper"); _bt.connect_node("full", 1, "xf")
	_bt.connect_node("output", 0, "full")
	tree = AnimationTree.new()
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	s.add_child(tree)
	tree.root_node = NodePath("..")
	tree.anim_player = tree.get_path_to(ap)
	tree.tree_root = _bt
	tree.active = true

## Horizontal velocity in the character's own space (x = left, y = forward), m/s.
func motion(v: Vector2) -> void:
	_loco = v / RUN_SPEED

## Play a clip through mapped phases. durs = [startup, active, recovery] real seconds.
func strike(clip: String, durs: Array, full := true) -> void:
	var sw := Swings.pick(_prop, clip) if swings and weapon_node else ""
	if sw != "": _act = clip; _phase = [[durs[0] + durs[1] + durs[2], 0.0, 1.0]]; _phase_t = 0.0; _hold = false; _fade = 16.0; _want = 0.0; _act_full = full; _swing(sw, durs); return
	var c: Array = CONTACT.get(clip, [.3, .5, .8])
	_begin(clip, [[durs[0], 0.0, c[0]], [durs[1], c[0], c[1]], [durs[2], c[1], c[2]]], full, 16.0)

## Play a clip so that it lasts `dur` seconds in total.
func play(clip: String, dur := -1.0, full := true, from := 0.0, hold := false, fade := 12.0) -> void:
	var l: float = LIB.get_animation(clip).length
	_begin(clip, [[dur if dur > 0 else l - from, from, l]], full, fade)
	_hold = hold
	if swings and weapon_node and not is_bow:
		if clip == "GuardParry" and not shield_node and _prop != "w_staff": _want = 0.0; _swing("parry", [dur * .3, dur * .35, dur * .35])
		elif clip in ["Guarding", "GuardBlocked", "GuardParry"]: _want = 0.0; _knock = 1.0 if clip == "GuardBlocked" else _knock; _bash = 1.0 if clip == "GuardParry" else _bash
		elif clip != "Hurt2": _sw = []

func _begin(clip: String, phases: Array, full: bool, fade: float) -> void:
	_slot = 1 - _slot; _act = clip; _phase = phases; _phase_t = 0; _hold = false; _fade = fade
	for k in ["u", "f"]: (_bt.get_node("a%s%d" % [k, _slot]) as AnimationNodeAnimation).animation = clip
	if _want <= 0.01: _xf = float(_slot)
	_want = 1.0; _act_full = full; _act_t = phases[0][1]

var human := false
const WALK := .467                  ## 2.1 m/s as a share of jogging speed
var ready_ := 0.0                   ## 0 at ease, 1 weapon up
var combat := false
var _act_full := true
var _loco_nodes: Array[AnimationNodeAnimation] = []

## Two-handed weapons use the heavier locomotion set.
func set_stance(heavy: bool) -> void:
	if human: return
	for an in _loco_nodes:
		var n := String(an.animation)
		if n == "Sprint": continue
		an.animation = ("Heavy" if heavy else "Light") + n.trim_prefix("Heavy").trim_prefix("Light")

func stop(fade := 9.0) -> void:
	_want = 0.0; _fade = fade; _act = ""

func acting() -> bool: return _act != ""
func action() -> String: return _act

func flash(amount := 1.0) -> void: _flash = amount

func _process(dt: float) -> void:
	if tree == null: return
	advance(dt)

func advance(dt: float) -> void:
	var sdt := dt * speed_scale
	if _act != "":
		_phase_t += sdt
		var t := _phase_t; var done := true
		for ph in _phase:
			if t < ph[0]:
				_act_t = lerpf(ph[1], ph[2], t / ph[0]); done = false; break
			t -= ph[0]
		if done:
			_act_t = _phase[-1][2]
			if not _hold: stop()
	_moving = move_toward(_moving, 1.0 if _loco.length() > .12 else 0.0, dt * 7.0)
	if not _sw.is_empty(): _sw_t += sdt; if _sw_t >= _sw_len: _sw = []
	var f := _want * (1.0 - _moving if not _act_full else 1.0)
	_full = move_toward(_full, f, dt * _fade); _upper = move_toward(_upper, _want, dt * _fade)
	_xf = move_toward(_xf, float(_slot), dt * 14.0)
	var sp := _loco.length()
	tree["parameters/loco/blend_position"] = tree["parameters/loco/blend_position"].lerp(_loco.limit_length(1.56), 1.0 - exp(-14.0 * dt))
	tree["parameters/ts/scale"] = speed_scale * _pace(sp)
	tree["parameters/xu/blend_amount"] = _xf; tree["parameters/xf/blend_amount"] = _xf
	tree["parameters/full/blend_amount"] = smoothstep(0, 1, _full); tree["parameters/upper/blend_amount"] = smoothstep(0, 1, _upper)
	if _want > 0:
		for k in ["u", "f"]: tree["parameters/s%s%d/seek_request" % [k, _slot]] = _act_t
	tree.advance(dt)
	if hunch != 0:
		skel.set_bone_pose_rotation(_chest, skel.get_bone_pose_rotation(_chest) * Quaternion(Vector3.RIGHT, hunch))
		skel.set_bone_pose_rotation(_neck, skel.get_bone_pose_rotation(_neck) * Quaternion(Vector3.RIGHT, -hunch * .9))
	if aim_pitch != 0:
		skel.set_bone_pose_rotation(_uchest, skel.get_bone_pose_rotation(_uchest) * Quaternion(Vector3.RIGHT, -aim_pitch))
	if human: _leap(dt)
	if posture != "" or _pw > .01: _pose(dt)
	if human and (_look_w > .01 or look_at_ != null): _regard(dt)
	if swings: _body(dt)
	if human and weapon_node and not (_pk == "hammer" and _pw > .02): _carry(dt)
	if swings: _off_hand(dt)
	if human: _fists(dt)
	if not drapes.is_empty() or orbit: _hang(dt)
	if not human and weapon_node and look.get("heavy", false): _shoulder(dt)
	if two_hand != "" and weapon_node: _two_hands(dt)
	if is_bow and weapon_node: _hold_bow(dt)
	if has_meta("real"): RealMotion.step(self, dt)
	if _flash > 0:
		_flash = maxf(0, _flash - dt * 5.0)
		for m in _mats: m.emission_energy_multiplier = _flash * .35

# ---------------------------------------------------------------- jumping
## The jump is posed from the body's real speed, so it always matches the arc: push off, tuck, reach for the ground, absorb.
var airborne := false
var air_v := 0.0                    ## vertical speed
var air_run := 0.0                  ## forward speed, 0 standing to 1 running
var _air_w := 0.0
var _air_t := 0.0
var _lead := 1.0
var _land_t := 9.0
var _land_a := 0.0
func leap(run: float) -> void: airborne = true; _air_t = 0.0; air_run = run; _lead = -_lead; _land_t = 9.0
func land(amount: float) -> void: _land_t = 0.0; _land_a = clampf(amount, 0.0, 1.0)

func _leap(dt: float) -> void:
	_air_t += dt; _land_t += dt
	_air_w = move_toward(_air_w, 1.0 if airborne else 0.0, dt * (14.0 if airborne else 8.0)); var w := smoothstep(0, 1, _air_w) * (1.0 - smoothstep(0, 1, _full))
	if w > .01:
		skel.force_update_all_bone_transforms()
		# 0 at the push, 1 at the top, 2 while dropping
		var ph := clampf(1.0 - air_v / 5.6, 0.0, 2.0); var r := clampf(air_run, 0, 1)
		var pose := func(a: Vector3, b: Vector3, c: Vector3) -> Vector3: return a.lerp(b, smoothstep(0, 1, ph)) if ph < 1.0 else b.lerp(c, smoothstep(0, 1, ph - 1.0))
		# thigh lift, knee bend, toe drop, in degrees
		var front: Vector3 = pose.call(Vector3(lerpf(8, 52, r), lerpf(14, 74, r), 38), Vector3(lerpf(62, 78, r), lerpf(92, 84, r), 24), Vector3(lerpf(26, 38, r), lerpf(38, 26, r), 6))
		var rear: Vector3 = pose.call(Vector3(lerpf(-4, -34, r), lerpf(8, 14, r), 52), Vector3(lerpf(44, 4, r), lerpf(86, 78, r), 34), Vector3(lerpf(14, -8, r), lerpf(34, 46, r), 16))
		for q in [["Left" if _lead > 0 else "Right", front], ["Right" if _lead > 0 else "Left", rear]]:
			var v: Vector3 = q[1]; var s: String = q[0]; var th := deg_to_rad(-v.x); var sh := th + deg_to_rad(v.y); var ft := sh + deg_to_rad(v.z)
			for k in [["UpperLeg", th], ["LowerLeg", sh], ["Foot", ft]]:
				var i := skel.find_bone(s + k[0]); _rot_global(i, Basis(Vector3.RIGHT, k[1]) * skel.get_bone_global_rest(i).basis, w)
		var lean: float = pose.call(Vector3(-4, 0, 0), Vector3(15, 0, 0), Vector3(6, 0, 0)).x + 6.0 * r
		for k in ["Spine", "Chest"]: var i := skel.find_bone(k); _rot_global(i, Basis(Vector3.RIGHT, deg_to_rad(lean * .5) * w) * skel.get_bone_global_pose(i).basis, 1.0)
		# arms rise for balance; the weapon hand is settled again afterwards
		for s in ["Left", "Right"]:
			var up: float = pose.call(Vector3(18, 0, 0), Vector3(46, 0, 0), Vector3(34, 0, 0)).x * (1.0 if s == "Left" else .5); var i := skel.find_bone(s + "UpperArm")
			_rot_global(i, Basis(Vector3.BACK, deg_to_rad(up if s == "Left" else -up) * w) * skel.get_bone_global_pose(i).basis, 1.0)
	if _land_t < .34:
		var u := _land_t / .34; var a := _land_a * (smoothstep(0, .22, u) if u < .22 else 1.0 - smoothstep(.22, 1.0, u)) * (1.0 - w)
		if a > .01:
			skel.force_update_all_bone_transforms(); var hip := skel.find_bone("Hips"); var k := deg_to_rad(62.0 * a); var fl := []
			var leg := skel.get_bone_global_pose(skel.find_bone("LeftUpperLeg")).origin.y - skel.get_bone_global_pose(skel.find_bone("LeftFoot")).origin.y
			for s in ["Left", "Right"]: fl.append(skel.get_bone_global_pose(skel.find_bone(s + "Foot")).basis)
			for j in 2:
				var s: String = ["Left", "Right"][j]; var iu := skel.find_bone(s + "UpperLeg"); var il := skel.find_bone(s + "LowerLeg"); var bl := skel.get_bone_global_pose(il).basis
				_rot_global(iu, Basis(Vector3.RIGHT, -k) * skel.get_bone_global_pose(iu).basis, 1.0); _rot_global(il, Basis(Vector3.RIGHT, k) * bl, 1.0); _rot_global(skel.find_bone(s + "Foot"), fl[j], 1.0)
			skel.set_bone_pose_position(hip, skel.get_bone_pose_position(hip) - Vector3(0, leg * (1.0 - cos(k)) , 0))
			var sp := skel.find_bone("Spine"); _rot_global(sp, Basis(Vector3.RIGHT, deg_to_rad(20.0 * a)) * skel.get_bone_global_pose(sp).basis, 1.0)

## 0 close, 1 across the street, 2 far. Outlines, eyelashes and shadows are only drawn where they can be seen.
var _detail := -1
func detail(n: int) -> void:
	if n == _detail: return
	var was := _detail; _detail = n
	if has_meta("far"): People.detail(self, n); return
	if n > 0 or was > 0: for m in _mats: m.next_pass = Kit.ink() if n == 0 else null
	for c in ["Eyes", "Lashes", "Belt", "Bracers"]: (skel.get_node(c) as Node3D).visible = n < 2 and not look.get("hide", []).has(c)
	if has_meta("real"): # a realistic body casts from its light copies alone
		for g in skel.get_children(): if String(g.name).begins_with("RealShade"): g.visible = n < 2
		return
	# the shapes that make the shadow, and not the eyelashes; far off, only the clothes
	var solid: Array = [["MinnyQuinn", "Body", "Skirt", "Tunic", "Hair", "Hood", "Helm", "Mantle", "Armor"], ["Skirt", "Tunic"], []][n]
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(g.name) in solid or n == 0 and g is MeshInstance3D and g.get_aabb().size.length() > .55 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for w in worn: w.material_override = null if n == 0 else Outfit.plain()

# ---------------------------------------------------------------- body language for townsfolk
## What the body is doing when the clips have nothing to say: sit, talk, wave, fold, pray, carry, sweep, serve, cower, salute, drink, gaze.
var posture := ""
var seat := .47                      ## height of whatever is being sat on
var _pw := 0.0
var _pt := 0.0
var _pk := ""
var look_at_: Variant = null         ## a point the head turns toward
var _look_w := 0.0
var _look_v := Vector2.ZERO
func _pose(dt: float) -> void:
	if posture != "" and posture != _pk:
		if _pw < .05: _pk = posture; _pt = randf() * 3.0
		else: _pw = maxf(0.0, _pw - dt * 5.0)
	else: _pw = move_toward(_pw, 1.0 if posture != "" else 0.0, dt * 3.5)
	_pt += dt; var w := smoothstep(0, 1, _pw) * (1.0 - _full); if w < .01: return
	skel.force_update_all_bone_transforms(); var t := _pt; var hp := skel.find_bone("Hips"); var hip := skel.get_bone_global_pose(hp).origin; var o := Vector3(hip.x, 0, hip.z)
	match _pk:
		"sit":
			var drop := maxf(0.0, hip.y - seat - .10) * w; skel.set_bone_pose_position(hp, skel.get_bone_pose_position(hp) - Vector3(0, drop, 0)); skel.force_update_all_bone_transforms()
			for s in ["Left", "Right"]:
				var k := 1.0 if s == "Left" else -1.0; var th := Basis(Vector3.UP, k * .13) * Basis(Vector3.RIGHT, -1.46); var i := skel.find_bone(s + "UpperLeg"); _rot_global(i, th * skel.get_bone_global_rest(i).basis, w); i = skel.find_bone(s + "LowerLeg"); _rot_global(i, Basis(Vector3.RIGHT, .06) * skel.get_bone_global_rest(i).basis, w); i = skel.find_bone(s + "Foot"); _rot_global(i, skel.get_bone_global_rest(i).basis, w)
				_ik(s, o + Vector3(k * .13, seat + .20, .34 + sin(t * .7 + k) * .01), w)
		"talk": _ik("Right", o + Vector3(-.20 + sin(t * 1.9) * .07, 1.10 + sin(t * 2.7) * .07, .30 + cos(t * 1.7) * .04), w); _ik("Left", o + Vector3(.21 + sin(t * 1.3 + 1.0) * .05, 1.00 + maxf(0.0, sin(t * 1.1)) * .12, .27), w * (.55 + .45 * sin(t * .5)))
		"wave": _ik("Right", o + Vector3(-.40 + sin(t * 9.0) * .10, 1.72, .12), w)
		"fold": _ik("Right", o + Vector3(.10, 1.16, .23), w); _ik("Left", o + Vector3(-.09, 1.20, .19), w)
		"hips": _ik("Right", o + Vector3(-.27, 1.0, .03), w); _ik("Left", o + Vector3(.27, 1.0, .03), w)
		"pray": _ik("Right", o + Vector3(-.025, 1.26, .25), w); _ik("Left", o + Vector3(.025, 1.26, .25), w); _nod(.42, w)
		"carry": _ik("Right", o + Vector3(-.24, .98, .34), w); _ik("Left", o + Vector3(.24, .98, .34), w)
		"sweep": var q := sin(t * 2.6); _ik("Right", o + Vector3(-.16 + q * .10, 1.18, .28), w); _ik("Left", o + Vector3(.06 + q * .18, .90, .36), w); _twist(q * .22 * w)
		"serve": var q := sin(t * 1.4); _ik("Right", o + Vector3(-.18 + q * .10, 1.13, .36), w); _ik("Left", o + Vector3(.22, 1.12, .36 + cos(t * .9) * .03), w)
		"cower": _ik("Right", o + Vector3(-.13, 1.52, .24), w); _ik("Left", o + Vector3(.13, 1.46, .27), w); _nod(-.25, w)
		"salute": _ik("Right", o + Vector3(.06, 1.32, .17), w)
		"drink": var u := smoothstep(.55, .75, fmod(t, 4.5) / 4.5) * (1.0 - smoothstep(.88, 1.0, fmod(t, 4.5) / 4.5)); _ik("Right", o + Vector3(-.20, 1.05, .32).lerp(Vector3(-.05, 1.52, .20), u), w)
		"gaze": _nod(-.55, w)
		"point": _ik("Right", o + Vector3(-.22, 1.42, .55), w)
		"horn": _ik("Right", o + Vector3(-.04, 1.50, .24), w); _ik("Left", o + Vector3(.05, 1.42, .30), w); _nod(-.30, w)
		"beg":
			skel.set_bone_pose_position(hp, skel.get_bone_pose_position(hp) - Vector3(0, .42 * w, 0)); skel.force_update_all_bone_transforms()
			for s in ["Left", "Right"]:
				var k := 1.0 if s == "Left" else -1.0; var i := skel.find_bone(s + "UpperLeg"); _rot_global(i, Basis(Vector3.UP, k * .16) * Basis(Vector3.RIGHT, -.10) * skel.get_bone_global_rest(i).basis, w); i = skel.find_bone(s + "LowerLeg"); _rot_global(i, Basis(Vector3.RIGHT, 1.50) * skel.get_bone_global_rest(i).basis, w)
				_ik(s, o + Vector3(k * .16, 1.16 + sin(t * 9.0 + k) * .015, .30), w)
			_nod(.30, w)
		"doze":
			var drop := maxf(0.0, hip.y - .17) * w; skel.set_bone_pose_position(hp, skel.get_bone_pose_position(hp) - Vector3(0, drop, 0)); skel.force_update_all_bone_transforms()
			for s in ["Left", "Right"]:
				var k := 1.0 if s == "Left" else -1.0; var i := skel.find_bone(s + "UpperLeg"); _rot_global(i, Basis(Vector3.UP, k * .30) * Basis(Vector3.RIGHT, -1.95) * skel.get_bone_global_rest(i).basis, w); i = skel.find_bone(s + "LowerLeg"); _rot_global(i, Basis(Vector3.UP, k * .30) * Basis(Vector3.RIGHT, -.55) * skel.get_bone_global_rest(i).basis, w); i = skel.find_bone(s + "Foot"); _rot_global(i, skel.get_bone_global_rest(i).basis, w)
				_ik(s, o + Vector3(k * .16, .50, .30), w)
			_nod(.55 + sin(t * 1.1) * .07, w)
		"hammer": var q := fmod(t, 1.3) / 1.3; var up := smoothstep(.0, .55, q) * (1.0 - smoothstep(.62, .74, q)); _ik("Right", o + Vector3(-.16, 1.02 + up * .62, .46 - up * .22), w); _ik("Left", o + Vector3(.18, 1.06, .42), w); _nod(.30 - up * .15, w)
		"read": _ik("Right", o + Vector3(-.11, 1.18, .30), w); _ik("Left", o + Vector3(.11, 1.18, .30), w); _nod(.35, w)
func _nod(a: float, w: float) -> void:
	for b in ["Neck", "Head"]: var i := skel.find_bone(b); _rot_global(i, Basis(Vector3.RIGHT, a * .5 * w) * skel.get_bone_global_pose(i).basis, 1.0)
func _twist(a: float) -> void: var i := skel.find_bone("Spine"); _rot_global(i, Basis(Vector3.UP, a) * skel.get_bone_global_pose(i).basis, 1.0)
func _regard(dt: float) -> void:
	var on := false
	if look_at_ != null:
		var l: Vector3 = global_transform.affine_inverse() * (look_at_ as Vector3); var h := l - Vector3(0, 1.62, 0); var yaw := atan2(h.x, h.z)
		if absf(yaw) < 1.75: on = true; _look_v = _look_v.lerp(Vector2(clampf(yaw, -1.15, 1.15), clampf(-atan2(h.y, Vector2(h.x, h.z).length()), -.45, .45)), 1.0 - exp(-6.0 * dt))
	_look_w = move_toward(_look_w, 1.0 if on else 0.0, dt * 2.6); var w := smoothstep(0, 1, _look_w); if w < .01: return
	for q in [["Neck", .38], ["Head", .62]]: var i := skel.find_bone(q[0]); _rot_global(i, Basis(Vector3.UP, _look_v.x * q[1] * w) * Basis(Vector3.RIGHT, _look_v.y * q[1] * w) * skel.get_bone_global_pose(i).basis, 1.0)

var _sway := 0.0
var _hang_t := 0.0
var _cape_out := 0.0
## Capes and tabards hang straight down whatever the back is doing, and lift with speed.
func _hang(dt: float) -> void:
	_hang_t += dt; var sp := _loco.length(); _sway = lerpf(_sway, clampf(sp, 0, 1.6) + (absf(air_v) * .12 if airborne else 0.0), 1.0 - exp(-6.0 * dt)); var y := global_basis.orthonormalized()
	for d in drapes:
		var n: Node3D = d[0]; var lift: float = (.05 + _sway * .42 + sin(_hang_t * (2.0 + _sway * 6.0)) * (.02 + .05 * _sway)) if not d[1] else -(.31 + _sway * .22 + sin(_hang_t * 7.0) * .06 * _sway)
		if not d[1] and has_meta("people"): # a cape leans back as far as the hips and the rear leg, with the skirt it pushes, stand out behind the shoulders
			var h := skel.find_bone("Hips"); var at: Vector3 = skel.global_transform.affine_inverse() * n.global_position; var hip := skel.get_bone_global_pose(h).origin; var out := (at.z - hip.z) - (-.128 - skel.get_bone_global_rest(h).origin.z); out += .06 + .9 * maxf(0, hip.z - minf(skel.get_bone_global_pose(skel.find_bone("LeftLowerLeg")).origin.z, skel.get_bone_global_pose(skel.find_bone("RightLowerLeg")).origin.z)); _cape_out = lerpf(_cape_out, maxf(out, 0), 1.0 - exp(-9.0 * dt)); lift = maxf(lift, .05 + atan2(_cape_out, maxf(at.y - hip.y, .2)))
		var s := n.global_basis.get_scale(); n.global_basis = (y * Basis(Vector3.RIGHT, lift)).scaled_local(s) 
	if orbit: orbit.global_position = global_position + y * Vector3(-.42 + sin(_hang_t * .9) * .05, 1.62 + sin(_hang_t * 1.7) * .05, -.10); orbit.global_basis = Basis(Vector3.UP, _hang_t * 1.4)

var is_bow := false
var _bow_up := 0.0
## Stand the bow upright along the line of the shot while it is drawn.
func _hold_bow(dt: float) -> void:
	_bow_up = move_toward(_bow_up, 1.0 if _act in ["BowAiming", "BowShoot"] else 0.0, dt * 9.0)
	var rest := sock_l.global_basis.orthonormalized() * Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
	var f := (global_basis.z.normalized() + Vector3.UP * tan(aim_pitch)).normalized(); var side := f.cross(Vector3.UP).normalized(); var up := side.cross(f)
	var q := rest.get_rotation_quaternion().slerp(Basis(f, up, f.cross(up)).get_rotation_quaternion(), _bow_up)
	weapon_node.global_basis = Basis(q).scaled(Vector3.ONE * global_basis.get_scale().x)

## Playback rate that keeps the planted foot still at the current ground speed.
func _pace(sp: float) -> float:
	if not human: return clampf(sp / .42, .7, 1.25) if sp > .1 and sp < .55 else 1.0
	if sp < .06: return 1.0
	var v := sp * RUN_SPEED
	if sp <= WALK: return clampf(v / 1.33, .55, 1.6)
	if sp <= 1.0: return lerpf(1.58, 1.16, (sp - WALK) / (1.0 - WALK))
	return lerpf(1.16, 1.42, clampf((sp - 1.0) / .56, 0, 1))

const HOLD := {
	# at ease: [hand, direction, both hands], weapon up: [hand, direction, both hands]. Character space, +X is left.
	"w_sword": [[null, Vector3(-.16, -.40, .90), false], [Vector3(-.24, 1.00, .32), Vector3(.14, .84, .52), false]],
	"w_axe": [[null, Vector3(-.14, -.42, .90), false], [Vector3(-.26, 1.00, .30), Vector3(.10, .88, .46), false]],
	"w_hammer": [[Vector3(-.21, 1.42, .25), Vector3(-.26, .50, -.82), false], [Vector3(-.14, 1.04, .34), Vector3(-.58, .80, -.10), true]],
	"w_spear": [[Vector3(-.36, 1.02, .16), Vector3(-.04, .975, .21), false], [Vector3(-.25, 1.02, .08), Vector3(.48, .30, .82), true]],
	"w_staff": [[Vector3(-.36, 1.00, .18), Vector3(-.04, .98, .18), false], [Vector3(-.30, 1.08, .30), Vector3(-.02, .93, .36), false]],
	"w_bow": [[null, Vector3(.08, .42, .90), false], [Vector3(.24, 1.08, .30), Vector3(.06, .80, .59), false]],
}
var _prop := ""
var _sock_f: Node3D
var _hold0 := Transform3D()

## Settle the weapon into a believable grip whenever no action owns the arms.
func _carry(dt: float) -> void:
	ready_ = move_toward(ready_, 1.0 if combat else 0.0, dt * 3.5)
	var w := 1.0 - smoothstep(0, 1, maxf(_full, _upper))
	if not HOLD.has(_prop): return
	skel.force_update_all_bone_transforms()
	var bow := _prop == "w_bow"; var side := "Left" if bow else "Right"
	var k := smoothstep(0, 1, ready_); var a: Array = HOLD[_prop][0]; var b: Array = HOLD[_prop][1]
	var dir := (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), k)
	var ih := skel.find_bone(side + "Hand"); var hip := skel.get_bone_global_pose(skel.find_bone("Hips")).origin
	var nat := skel.get_bone_global_pose(ih).origin
	var bob := Vector3(hip.x * .6, (hip.y - .93) * .8, hip.z * .6)
	if swings and GUARD_ACTS.has(_act) or _gw > .01:
		_gw = move_toward(_gw, 1.0 if GUARD_ACTS.has(_act) else 0.0, dt * 9.0)
	var pa: Vector3 = nat if a[0] == null else (a[0] as Vector3) + bob; var pb: Vector3 = nat if b[0] == null else (b[0] as Vector3) + bob
	var goal := pa.lerp(pb, k)
	if _gw > .01 and Swings.GUARD.has(_prop) and not shield_node:
		var gk := smoothstep(0, 1, _gw); var gp: Array = Swings.GUARD[_prop]; goal = goal.lerp((gp[0] as Vector3) + bob - Vector3(0, .03, .10) * _knock, gk); dir = dir.slerp((gp[1] as Vector3).normalized(), gk)
	if _sw_w > .001: goal = goal.lerp(_sw_now[0] + Vector3(hip.x * .5, hip.y - .93 + _sink, hip.z * .5), _sw_w); dir = _slerp_dir(dir, _sw_now[1], _sw_w)
	if w > .5: _cur_g = goal - Vector3(hip.x * .5, hip.y - .93 + _sink, hip.z * .5); _cur_d = dir
	else: _cur_g = nat; _cur_d = (skel.get_bone_global_pose(ih).basis.orthonormalized() * _hold0.basis.y).normalized()
	if w > .01 and goal.distance_to(nat) > .004: _ik(side, goal, w)
	# a staff leads with its crystal through every cast
	if _prop == "w_staff" and _act in ["ThrowR", "HeavyRelease", "GuardParry", "Guarding", "GuardBlocked", "Hurt2"]:
		var thr := smoothstep(.45, .65, _act_t) if _act == "ThrowR" else 0.0
		dir = dir.slerp(Vector3(-.10, .95, .15).slerp(Vector3(.0, .34, .94), thr).normalized(), 1.0 - w); w = 1.0
	if w > .01:
		var hp := skel.get_bone_global_pose(ih); var ax := (hp.basis.orthonormalized() * _hold0.basis.y).normalized()
		var q := Quaternion.IDENTITY.slerp(Quaternion(ax, dir), w)
		var nb := Basis(q) * hp.basis.orthonormalized()
		# the knuckles follow the forearm, so the wrist never folds and the palm closes from the side
		if not bow:
			var fa := (skel.get_bone_global_pose(ih).origin - skel.get_bone_global_pose(skel.find_bone(side + "LowerArm")).origin).normalized(); var ax2 := (nb * _hold0.basis.y).normalized()
			var want_y := (fa - ax2 * fa.dot(ax2)); var cur := (nb.y - ax2 * nb.y.dot(ax2))
			if want_y.length() > .15 and cur.length() > .15: nb = Basis(ax2, cur.normalized().signed_angle_to(want_y.normalized(), ax2) * w) * nb
		_rot_global(ih, nb, 1.0)
	# turn the weapon inside the fist so its edge leads
	if not bow:
		var hb := skel.get_bone_global_pose(ih).basis.orthonormalized() * _hold0.basis; var y := hb.y.normalized()
		var want := (Vector3(0, -1, .25) - y * Vector3(0, -1, .25).dot(y)).normalized()
		if _sw_w > .5 and not _sw.is_empty():
			var tg := (Swings.at(_sw, _sw_t + .02)[1] - Swings.at(_sw, _sw_t - .02)[1]) as Vector3; tg -= y * tg.dot(y)
			want = _edge if tg.length() < .06 else tg.normalized()
			want = (want - y * want.dot(y)).normalized() if absf(want.normalized().dot(y)) < .98 else want
		var roll := hb.x.normalized().signed_angle_to(want, y)
		if swings:
			_edge = want; var near := _roll + wrapf(roll - _roll, -PI, PI)
			if _prop == "w_sword": near = _roll + wrapf(roll - _roll, -PI / 2, PI / 2)      # either edge will do
			_roll = lerpf(_roll, near, 1.0 - exp(-24.0 * dt)); roll = _roll
		weapon_node.basis = _hold0.basis * Basis(Vector3.UP, roll * w) 
	var both: bool = b[2] if ready_ > .5 else a[2]
	if swings and _prop in ["w_hammer", "w_spear", "w_staff"] and (_gw > .3 or _sw_w > .2 and _prop != "w_staff"): both = true
	_twin = move_toward(_twin, 1.0 if both else 0.0, dt * (10.0 if swings else 6.0))
	pass
var _twin := 0.0
var _fr := 0.0; var _fl := 0.0
## A hand that owns a grip stays closed on it. Clips leave the fingers half open.
func _fists(dt: float) -> void:
	var open_: bool = _act in ["UsePotion", "OpenChest", "OpenGeneric", "OpenGate", "OpenDoor"]
	var r := 1.0 if weapon_node and not is_bow and not open_ else (.75 if weapon_node and is_bow and _act == "BowAiming" else 0.0); var l := 1.0 if (shield_node or is_bow) and weapon_node else 0.0
	_fr = move_toward(_fr, r, dt * 8.0); _fl = move_toward(_fl, l, dt * 8.0)
	if _fr > .01: _curl("Right", _fr); _thumb("Right", _fr)
	if _fl > .01: _curl("Left", _fl); _thumb("Left", _fl)
func _thumb(side: String, amt: float) -> void:
	for p in [["Metacarpal", .35], ["Proximal", .45], ["Distal", .55]]:
		var i := skel.find_bone(side + "Thumb" + p[0])
		if i >= 0: skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(CURL_AXIS, p[1]), amt))

## Close the fingers around a grip.
func _curl(side: String, amt := 1.0) -> void:
	for f in ["Index", "Middle", "Ring", "Little"]:
		for p in [["Proximal", 1.15], ["Intermediate", 1.45], ["Distal", .75]]:
			var i := skel.find_bone(side + f + p[0])
			if i >= 0: skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(CURL_AXIS, p[1]), amt))
const CURL_AXIS := Vector3(1, 0, 0)

var _sh := 0.0
## Between blows a big creature lays its weapon back over the shoulder, so its face is seen. The blows themselves are untouched.
func _shoulder(dt: float) -> void:
	var was := _sh; _sh = move_toward(_sh, 1.0 if _act == "" else 0.0, dt * (4.0 if _act == "" else 14.0))
	if _sh < .01: if was >= .01: weapon_node.transform = _hold0
	if _sh < .01: return
	weapon_node.transform = _hold0; var f := global_basis.z.normalized(); var r := -global_basis.x.normalized(); var d := (-f * .62 + Vector3.UP * .70 + r * .36).normalized(); var side := Vector3.UP.cross(d).normalized(); var k := weapon_node.global_basis.get_scale()
	weapon_node.global_basis = Basis(weapon_node.global_basis.orthonormalized().get_rotation_quaternion().slerp(Basis(side, d, side.cross(d)).get_rotation_quaternion(), smoothstep(0, 1, _sh))).scaled_local(k)
func _two_hands(dt: float) -> void:
	skel.force_update_all_bone_transforms()
	var gx := skel.global_transform
	var hr := gx * skel.get_bone_global_pose(skel.find_bone("RightHand"))
	if human:
		if _act in ["Stab1", "SprintAttack1"] or thrust > 0: pass
		else: thrust = 0.0
	if two_hand == "spear" and not swings and (not human or _act in ["Stab1", "SprintAttack1"] or thrust > 0):
		# keep the shaft along the facing line in combat, angled up at rest
		thrust = move_toward(thrust, 1.0 if _act in ["Stab1", "SprintAttack1"] else 0.0, dt * 8.0)
		var f := global_basis.z.normalized(); var up := Vector3.UP
		var d := (f + up * lerpf(.55, .03, thrust)).normalized()
		if _act in ["Stab1", "SprintAttack1", ""] or thrust > 0:
			var side := up.cross(d).normalized()
			weapon_node.global_basis = Basis(side, d, side.cross(d)).orthonormalized().scaled(Vector3.ONE * look.get("weapon_scale", 1.0))
	var free: bool = _act in ["UsePotion", "Die1", "Roll", "ThrowL", "Hurt1", "Parried", "LandHard", "OpenChest", "OpenGeneric", "Spawn"] or _act == "GuardParry" and not swings
	if human and _act == "" or swings and not free: free = _twin < .5
	elif two_hand != "spear" and _act == "": free = true
	grip_l = move_toward(grip_l, 0.0 if free else 1.0, dt * 7.0)
	if grip_l < .01: return
	var along: float = {"hammer": .34, "spear": .36 if human else .52, "great": -.13}[two_hand]
	# from the skeleton itself: the attachment node is one frame behind
	var wt := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("RightHand")) * weapon_node.transform; if weapon_node.top_level or thrust > 0: wt = weapon_node.global_transform
	if swings:
		along = {"hammer": -.25, "spear": .40}[two_hand]
		if two_hand == "hammer" and _gw > .01: along = lerpf(along, .50, smoothstep(0, 1, _gw) * (1.0 - _sw_w))
		var sh := gx * skel.get_bone_global_pose(skel.find_bone("LeftUpperArm")).origin; var k := global_basis.get_scale().x
		while along > .08 and (wt.origin + wt.basis.y * along).distance_to(sh) > .60 * k: along -= .03     # the guiding hand slides back rather than letting go
	_ik_left(wt.origin + wt.basis.y * along, wt.basis.y.normalized(), grip_l)

func _ik_left(tgt: Vector3, axis: Vector3, w: float) -> void:
	# decide the finished hand first: thumb toward the weapon head, knuckles along the reach, palm on the shaft
	var t := skel.global_transform.affine_inverse() * tgt; var z := (skel.global_basis.inverse() * axis).normalized()
	var sh := skel.get_bone_global_pose(skel.find_bone("LeftUpperArm")).origin; var d := (t - sh).normalized() + Vector3(-.35, .1, .25); var y := d - z * d.dot(z)
	if y.length() < .1: return
	y = y.normalized(); var hb := Basis(y.cross(z), y, z)
	_ik("Left", t - y * .080, w); _rot_global(skel.find_bone("LeftHand"), hb, w)
	_curl("Left", w); _thumb("Left", w)

# ---------------------------------------------------------------- authored swings
var swings := false                  ## the player's own weapon work, see Swings
var _sw: Array = []; var _sw_t := 0.0; var _sw_len := 0.0; var _sw_fade := 0.0; var _sw_w := 0.0; var _sw_spin := 0.0; var _sw_d: Array = []
var _sw_now: Array = [Vector3.ZERO, Vector3.UP, 0.0, 0.0, 0.0, 0.0]
var _cur_g := Vector3(-.3, 1, .2); var _cur_d := Vector3(0, .8, .6); var _turn := 0.0; var _bend := 0.0; var _stride := 0.0; var _sink := 0.0; var _step_v := 0.0
var _edge := Vector3.DOWN; var _roll := 0.0; var _gw := 0.0; var _knock := 0.0; var _bash := 0.0; var _legs := 0.0
var turn_rate := 0.0; var _acc := Vector2.ZERO; var _loco0 := Vector2.ZERO; var _tilt := Vector2.ZERO
var hold_plunge := false             ## a falling blow waits at its lowest reach until the ground arrives
const GUARD_ACTS := ["Guarding", "GuardBlocked"]
static func _slerp_dir(a: Vector3, b: Vector3, w: float) -> Vector3: return a.slerp(b, w).normalized() if a.dot(b) > -.98 else b

func _swing(id: String, durs: Array) -> void:
	_sw = Swings.path(id, durs, [_cur_g, _cur_d, _turn, _bend, _stride, _sink]); _sw_t = 0.0; _sw_d = durs; _sw_len = durs[0] + durs[1] + durs[2]; _sw_fade = durs[0] + durs[1] + durs[2] * .42; _sw_w = 1.0; _sw_spin = float(Swings.SPIN.get(id, 0.0))

## The torso turns and bends with the blow, the hips sink, and the feet step into it when the climber is standing.
func _body(dt: float) -> void:
	_knock = move_toward(_knock, 0.0, dt * 5.0); _bash = move_toward(_bash, 0.0, dt * 4.0); var stp := 0.0
	if _sw.is_empty(): _sw_w = move_toward(_sw_w, 0.0, dt * 6.0)
	else:
		if hold_plunge and airborne: _sw_t = minf(_sw_t, _sw_d[0] + _sw_d[1] * .30)
		_sw_now = Swings.at(_sw, _sw_t); _sw_w = 1.0 - smoothstep(_sw_fade, _sw_len, _sw_t)
	var gd := _gw * (1.0 - _sw_w); var r := 1.0 - exp(-30.0 * dt)
	_turn = lerpf(_turn, _sw_now[2] * _sw_w + (12.0 if shield_node else -8.0) * gd, r); _bend = lerpf(_bend, _sw_now[3] * _sw_w + 7.0 * gd - 6.0 * _knock, r)
	stp = _sw_now[4] * _sw_w + .45 * gd; _step_v = lerpf(_step_v, absf(stp - _stride) / maxf(dt, .001), 1.0 - exp(-20.0 * dt)); _stride = lerpf(_stride, stp, r); _sink = lerpf(_sink, _sw_now[5] * _sw_w + .06 * gd + .03 * _knock, r)
	var sp := 0.0
	if _sw_spin != 0 and not _sw.is_empty(): sp = _sw_spin * smoothstep(_sw_d[0] * .8, _sw_d[0] + _sw_d[1], _sw_t)
	# the whole body leans into a turn and into a change of pace
	_acc = _acc.lerp((_loco - _loco0) / maxf(dt, .001), 1.0 - exp(-10.0 * dt)); _loco0 = _loco; var fast := minf(_loco.length(), 1.6)
	var on := 0.0 if airborne else 1.0; _tilt = _tilt.lerp(Vector2(clampf(_acc.y * .9 + maxf(0.0, _loco.y - .5) * 2.4, -6, 7), clampf(turn_rate * fast * 1.15, -9, 9)) * on, 1.0 - exp(-9.0 * dt))
	(get_child(0) as Node3D).rotation = Vector3(deg_to_rad(_tilt.x), deg_to_rad(sp), deg_to_rad(-_tilt.y))
	if absf(_turn) + absf(_bend) > .2:
		skel.force_update_all_bone_transforms()
		for q in [["Spine", .3], ["Chest", .35], ["UpperChest", .35]]: var i := skel.find_bone(q[0]); _rot_global(i, Basis(Vector3.UP, deg_to_rad(_turn * q[1])) * Basis(Vector3.RIGHT, deg_to_rad(_bend * q[1])) * skel.get_bone_global_pose(i).basis, 1.0)
		for q in [["Neck", .35], ["Head", .40]]: var i := skel.find_bone(q[0]); _rot_global(i, Basis(Vector3.UP, deg_to_rad(-_turn * q[1])) * Basis(Vector3.RIGHT, deg_to_rad(-_bend * q[1] * .8)) * skel.get_bone_global_pose(i).basis, 1.0)
	var lw := maxf(_sw_w if not _sw.is_empty() or _sw_w > .01 else 0.0, _gw); _legs = move_toward(_legs, lw * (1.0 - _moving) * (0.0 if airborne or _full > .3 else 1.0), dt * 9.0)
	var hp := skel.find_bone("Hips")
	if _legs < .01:
		if _sink > .01 and not airborne: _squat(_sink * .7)
		return
	skel.force_update_all_bone_transforms(); var w := smoothstep(0, 1, _legs); var h0 := skel.get_bone_global_pose(hp).origin
	var zl := lerpf(.10, .42, _stride); var zr := lerpf(-.12, -.34, _stride); var hop := clampf(_step_v * .022, 0, .10)
	var hy := lerpf(h0.y, .925 - _sink - .05 * _stride, w); skel.set_bone_pose_position(hp, skel.get_bone_pose_position(hp) + Vector3(-h0.x * w, hy - h0.y, ((zl + zr) * .5 + .04 * _stride - h0.z) * w))
	_rot_global(hp, Basis(Vector3.UP, deg_to_rad(_turn * .30 * w)) * skel.get_bone_global_pose(hp).basis, 1.0); skel.force_update_all_bone_transforms()
	_leg("Left", Vector3(.13, .104 + hop, zl), .18, w); _leg("Right", Vector3(-.15, .104, zr), -.55, w)

## Bend the knees without moving the feet from where the stride put them.
func _squat(d: float) -> void:
	skel.force_update_all_bone_transforms(); var hp := skel.find_bone("Hips"); var f := {}
	for s in ["Left", "Right"]: f[s] = skel.get_bone_global_pose(skel.find_bone(s + "Foot"))
	skel.set_bone_pose_position(hp, skel.get_bone_pose_position(hp) - Vector3(0, d, 0)); skel.force_update_all_bone_transforms()
	for s in ["Left", "Right"]: _leg(s, f[s].origin, 0.0, 1.0, f[s].basis)
func _leg(side: String, t: Vector3, yaw: float, w: float, keep: Variant = null) -> void:
	var iu := skel.find_bone(side + "UpperLeg"); var il := skel.find_bone(side + "LowerLeg"); var ih := skel.find_bone(side + "Foot")
	var pu := skel.get_bone_global_pose(iu); var pl := skel.get_bone_global_pose(il); var ph := skel.get_bone_global_pose(ih); t = ph.origin.lerp(t, w)
	var a := pu.origin.distance_to(pl.origin); var b := pl.origin.distance_to(ph.origin); var d := t - pu.origin; var L := clampf(d.length(), .12, (a + b) * .998); d = d.normalized()
	var pole := Vector3(sin(yaw) * .8, 0, 1.0); pole = (pole - d * pole.dot(d)).normalized(); var ca := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1, 1)
	var knee := pu.origin + d * a * ca + pole * a * sqrt(1.0 - ca * ca)
	_rot_global(iu, Basis(Quaternion((pl.origin - pu.origin).normalized(), (knee - pu.origin).normalized())) * pu.basis, 1.0)
	pl = skel.get_bone_global_pose(il); ph = skel.get_bone_global_pose(ih)
	_rot_global(il, Basis(Quaternion((ph.origin - pl.origin).normalized(), (pu.origin + d * L - pl.origin).normalized())) * pl.basis, 1.0)
	_rot_global(ih, keep if keep != null else Basis(Vector3.UP, yaw) * skel.get_bone_global_rest(ih).basis, 1.0 if keep != null else w)

## [hand, which way the shield faces]: at ease, ready, held up, thrown forward, tucked away while the sword works.
const SHIELD := [[Vector3(.34, .98, .16), Vector3(.88, .04, .46)], [Vector3(.27, 1.10, .32), Vector3(.52, .06, .85)], [Vector3(.10, 1.26, .44), Vector3(.10, .04, 1.0)], [Vector3(.06, 1.30, .60), Vector3(.0, .0, 1.0)], [Vector3(.36, 1.12, .20), Vector3(.80, .06, .60)]]
var _shw := 1.0
## The free arm: a shield is strapped along the forearm and always faces outward; an empty hand balances the swing.
func _off_hand(dt: float) -> void:
	if is_bow or weapon_node == null: return
	skel.force_update_all_bone_transforms()
	if shield_node:
		var busy: bool = _act in ["UsePotion", "Die1", "Roll", "LandHard", "OpenChest", "OpenGeneric", "LightFalling", "ItemUseFail"]; _shw = move_toward(_shw, 0.0 if busy else 1.0, dt * 8.0); var w := smoothstep(0, 1, _shw)
		var k := smoothstep(0, 1, ready_); var g := smoothstep(0, 1, _gw); var hp := skel.get_bone_global_pose(skel.find_bone("Hips")).origin; var t: Vector3 = SHIELD[0][0].lerp(SHIELD[1][0], k); var n: Vector3 = SHIELD[0][1].lerp(SHIELD[1][1], k)
		t = t.lerp(SHIELD[4][0], _sw_w); n = n.lerp(SHIELD[4][1], _sw_w); t = t.lerp(SHIELD[2][0], g); n = n.lerp(SHIELD[2][1], g); var bs := sin(clampf(_bash, 0, 1) * PI); t = t.lerp(SHIELD[3][0], bs); n = n.lerp(SHIELD[3][1], bs)
		t += Vector3(hip_sway(hp.x), (hp.y - .93) * .8, hp.z * .6 - .07 * _knock); var ub := Basis(Vector3.UP, deg_to_rad(_turn * .5 * (1.0 - g))); t = ub * t; n = (ub * n).normalized()
		if w > .01: _ik("Left", t, w)
		var fa := skel.get_bone_global_pose(skel.find_bone("LeftLowerArm")); var ha := skel.get_bone_global_pose(skel.find_bone("LeftHand")); var mid := fa.origin.lerp(ha.origin, .62)
		var u := (Vector3.UP - n * n.y).normalized(); var want := Basis(u.cross(n), u, n); var rest := fa.basis.orthonormalized() * _sh0
		var b := Basis(rest.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)); shield_node.transform = fa.affine_inverse() * Transform3D(b, mid + b.z * .075 + b.y * .02)
	elif two_hand == "" or two_hand == "spear" and _twin < .5 and _prop == "w_staff":
		if _sw_w > .01: var side := clampf(_turn / 40.0, -1, 1); _ik("Left", Vector3(.40 + .06 * side, 1.04 + .10 * absf(side), .16 - .26 * side), _sw_w * .85)
func hip_sway(x: float) -> float: return x * .6
const _sh0 := Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1))

func _ik(side: String, t: Vector3, w: float) -> void:
	var iu := skel.find_bone(side + "UpperArm"); var il := skel.find_bone(side + "LowerArm"); var ih := skel.find_bone(side + "Hand")
	var pu := skel.get_bone_global_pose(iu); var pl := skel.get_bone_global_pose(il); var ph := skel.get_bone_global_pose(ih)
	var a := pu.origin.distance_to(pl.origin); var b := pl.origin.distance_to(ph.origin)
	var d := t - pu.origin; var L := clampf(d.length(), .08, (a + b) * .995); d = d.normalized()
	if not swings and (t - pu.origin).length() > (a + b) * 1.25: return
	var pole := Vector3(.7 if side == "Left" else -.7, -1.0, -.35).normalized()
	pole = (pole - d * pole.dot(d)).normalized()
	var ca := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1, 1)
	var elbow := pu.origin + d * a * ca + pole * a * sqrt(1.0 - ca * ca)
	var hand := pu.origin + d * L
	var q1 := Quaternion((pl.origin - pu.origin).normalized(), (elbow - pu.origin).normalized())
	_rot_global(iu, Basis(q1) * pu.basis, w)
	pl = skel.get_bone_global_pose(il); ph = skel.get_bone_global_pose(ih)
	var q2 := Quaternion((ph.origin - pl.origin).normalized(), (hand - pl.origin).normalized())
	_rot_global(il, Basis(q2) * pl.basis, w)

func _rot_global(b: int, basis_: Basis, w: float) -> void:
	var par := skel.get_bone_parent(b)
	var pb := skel.get_bone_global_pose(par).basis if par >= 0 else Basis()
	var loc := (pb.inverse() * basis_).orthonormalized().get_rotation_quaternion()
	skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(loc, w))

var _trail: Trail
## Ribbon behind the weapon during the live part of a swing.
func trail(delay: float, dur: float) -> void:
	if weapon_node == null: return
	if _trail == null: _trail = Trail.new(); add_child(_trail)
	_trail.start(weapon_node, delay, dur)

class Trail extends MeshInstance3D:
	const LIFE := .16
	var src: Node3D
	var t := 9.0
	var d0 := 0.0
	var d1 := 0.0
	var pts: Array = []
	func _init() -> void:
		mesh = ImmediateMesh.new(); top_level = true; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; material_override = m
	func start(s: Node3D, delay: float, dur: float) -> void: src = s; t = 0.0; d0 = delay; d1 = delay + dur; pts = []
	func _process(dt: float) -> void:
		if t > d1 + .2: if pts.size(): pts = []; (mesh as ImmediateMesh).clear_surfaces()
		if t > d1 + .3: return
		t += dt; global_transform = Transform3D()
		if is_instance_valid(src) and t >= d0 - .04 and t <= d1 + .03:
			var ab := (src.get_child(0) as MeshInstance3D).get_aabb(); var top := ab.position.y + ab.size.y
			var gx := src.get_global_transform_interpolated(); pts.push_front([gx * Vector3(0, top * .42, 0), gx * Vector3(0, top * .98, 0), t])
		while pts.size() and t - pts[-1][2] > LIFE: pts.pop_back()
		var im := mesh as ImmediateMesh; im.clear_surfaces()
		if pts.size() < 2: return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		# a curve through the last few places the weapon was, so a fast cut leaves an arc and not a fan of corners
		for i in pts.size():
			var p: Array = pts[i]
			for k in (4 if i + 1 < pts.size() else 1):
				var f := k / 4.0; var u: Vector3 = p[0]; var v: Vector3 = p[1]; var tm: float = p[2]
				if f > 0: var q: Array = pts[i + 1]; var pr: Array = pts[maxi(0, i - 1)]; var po: Array = pts[mini(pts.size() - 1, i + 2)]; u = u.cubic_interpolate(q[0], pr[0], po[0], f); v = v.cubic_interpolate(q[1], pr[1], po[1], f); tm = lerpf(tm, q[2], f)
				var a := clampf(1.0 - (t - tm) / LIFE, 0, 1); u = u.lerp(v, (1.0 - a) * .6)
				im.surface_set_color(Color(.55, .72, 1.0, a * a * .10)); im.surface_add_vertex(u); im.surface_set_color(Color(.90, .95, 1, a * a * .62)); im.surface_add_vertex(v)
		im.surface_end()

class BowString extends MeshInstance3D:
	var pull := 0.0
	var arrow: Node3D
	func _ready() -> void:
		mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new(); m.albedo_color = Color(.8, .75, .6); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material_override = m
		arrow = Kit.prop("w_arrow"); add_child(arrow); arrow.rotation_degrees.z = -90; arrow.visible = false
		draw(0)
	func draw(p: float) -> void:
		pull = p
		var im := mesh as ImmediateMesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for q in [Vector3(-.22, .7, 0), Vector3(-.22 - p * .42, 0, 0), Vector3(-.22, -.7, 0)]:
			im.surface_add_vertex(q + Vector3(0, 0, -.003)); im.surface_add_vertex(q + Vector3(0, 0, .003))
		im.surface_end()
		arrow.visible = p > .02; arrow.position = Vector3(.16 - p * .42, 0, 0)
