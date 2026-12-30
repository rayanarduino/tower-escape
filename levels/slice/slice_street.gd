class_name SliceStreet
extends Floor1
## Forty metres of South Avenue, rebuilt to look real. Same footprints, heights and street width as the town; the player, goblins and rules are the game's own.
## Left of the street is west (x < 0), the Tower stands north at the origin, as in the town.

const Z0 := 70.0; const Z1 := 111.0      ## how far you can walk
const PRESETS := ["Laptop", "Medium", "High"]
static var start := -1                 ## quality picked on the title page, or -1
var foes := true; var preset := 1; var scene: StreetScene; var _back := 0.0

func _build() -> void:
	mode = "Normal"; safe = false; rng.seed = 5; kit.begin("slice"); kit.col_box(Vector3(0, -2, 90), Vector3(120, 4, 140)); depth = -3.0
	for x: float in [-1.0, 1.0]: # the pavement, with its curb eased so nobody trips; then the shop fronts
		kit.col_box(Vector3(x * 7.9, StreetKit.LIFT_HIGH - .5, 90), Vector3(2.8, 1.0, 60)); kit.col_box(Vector3(x * 6.44, -.045, 90), Vector3(.5, .1, 60), Vector3(0, 0, x * atan2(StreetKit.LIFT_HIGH, .42)))
		kit.col_box(Vector3(x * 9.12, 6, 90), Vector3(.9, 12, 60))
	kit.col_box(Vector3(0, 6, Z0 - .5), Vector3(24, 12, 1)); kit.col_box(Vector3(0, 6, Z1 + .5), Vector3(24, 12, 1))
	for q in scene.solids: _solid_thing(q[0], q[1], q[2])
	if scene.use_kit: _market()
## Solid for whoever bumps into it, and a plain block for whoever plans a way round. Low steps only do the first.
func _solid_thing(c: Vector3, s: Vector3, yaw: float) -> void:
	var b := BoxShape3D.new(); b.size = s; kit.fine_shape(b, c, yaw)
	if s.y > .25: kit.plan(c, s, Vector3(0, yaw, 0))
## The fruit stall and the hand cart. They stand on the road, clear of the doors.
func _market() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 904; var k := StallKit.new(); var a := Vector3(-5.0, 0, 94.3); var b := Vector3(-4.9, 0, 84.2)
	k.stall(a, PI / 2, "cloth_red", "cloth_cream", r); k.cart(b, .35, r); var m := k.done(); m.add_to_group("slice_detail"); kit.room.add_child(m)
	_solid_thing(a + Vector3(0, 1, 0), Vector3(3.0, 2.0, 1.3), PI / 2); _solid_thing(b + Vector3(0, .6, 0), Vector3(1.6, 1.2, 2.4), .35)
func spawn_at(_r: int) -> Vector3: return Vector3(0, 0, 107)
func boss_id() -> String: return ""
func room_name(_i: int) -> String: return "South Avenue"
func first_goal() -> String: return "Try the realistic street"
func goal() -> Variant: return null
func tense() -> bool: return true
func _visibility(_all := false) -> void: pass
func _progress() -> void: pass
func _boss_flow(_dt: float) -> void: pass
func _breathe(_dt: float) -> void: pass
func _music(_dt: float) -> void: Sfx.music("hub")
func bake_nav(root: Node3D) -> void: nav_area = AABB(Vector3(-9, -1, Z0), Vector3(18, 4, Z1 - Z0)); super(root)
func _ready() -> void:
	super(); cam.cam.far = 900.0
	for l in cam.cam.get_children(): if l is OmniLight3D: l.light_energy *= .12       # the painted rim light belongs to the drawn style
	set_foes(foes)
	for id in ["goblin", "weak", "warrior", "archer", "bomber"]: Looks.make(id).free()      # nothing to load in the middle of a fight

# ================================================================ light
func _environment() -> void: amb = "amb_town"; scene = StreetScene.new(); scene.preset = PRESETS[preset].to_lower(); add_child(scene); env = scene.world_env
func look(q: int) -> void: preset = q; scene.set_preset(PRESETS[q].to_lower())

# ================================================================ goblins
func set_foes(yes: bool) -> void:
	foes = yes; for e in enemies.duplicate(): enemies.erase(e); e.queue_free()
	if yes: _wave_in()
func _wave_in() -> void:
	for q in [["goblin", Vector3(-1.6, 0, 92.5)], ["weak", Vector3(2.4, 0, 88.0)], ["warrior", Vector3(.4, 0, 80.5)]]: spawn(q[0], q[1], 0.0, "slice")
func _process(dt: float) -> void:
	super(dt); if not foes or player == null or player.dead: return
	if enemies.any(func(e: Enemy) -> bool: return not e.dead): _back = 0.0; return
	_back += dt; if _back > 7.0: _back = 0.0; for e in enemies.duplicate(): enemies.erase(e); e.queue_free()
	if _back == 0.0: player.hp = player.st.max_hp; player.hp_changed.emit(); _wave_in()
