class_name Stepper
extends RefCounted
## Lets a walking body climb a low ledge it has just bumped into.
static func step(b: CharacterBody3D, want: Vector3, dt: float, h := .34) -> bool:
	if not b.is_on_floor() or not b.is_on_wall(): return false
	var m := Vector3(want.x, 0, want.z) * dt
	if m.length() < .004: return false
	m = m.normalized() * maxf(m.length(), .20)
	var xf := b.global_transform
	if b.test_move(xf, Vector3.UP * h): return false
	var up := xf.translated(Vector3.UP * h)
	if b.test_move(up, m): return false
	var over := up.translated(m); var c := KinematicCollision3D.new()
	if not b.test_move(over, Vector3.DOWN * h, c) or c.get_normal().y < .65: return false
	var y := over.origin.y + c.get_travel().y
	if y - xf.origin.y < .02: return false
	b.global_position = Vector3(over.origin.x, y + .005, over.origin.z)
	return true

## Caught by the edge of something in mid-jump: if the feet are nearly over it, they find it. Returns how far the body rose, or 0.
static func mount(b: CharacterBody3D, want: Vector3, h := .52) -> float:
	var m := Vector3(want.x, 0, want.z)
	if m.length() < .3: return 0.0
	m = m.normalized() * .30; var xf := b.global_transform
	if not b.test_move(xf, m * .4): return 0.0
	if b.test_move(xf, Vector3.UP * h): return 0.0
	var up := xf.translated(Vector3.UP * h)
	if b.test_move(up, m): return 0.0
	var over := up.translated(m); var c := KinematicCollision3D.new()
	if not b.test_move(over, Vector3.DOWN * h, c) or c.get_normal().y < .70: return 0.0
	if c.get_collider() is Person or c.get_collider() is CharacterBody3D: return 0.0      # nobody is furniture
	var y := over.origin.y + c.get_travel().y - xf.origin.y
	if y < .03: return 0.0
	b.global_position += Vector3(m.x, y + .005, m.z); return y
