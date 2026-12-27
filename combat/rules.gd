class_name Rules
extends RefCounted
## Pure combat maths. Everything here is deterministic and covered by tests/run_tests.gd.

const BLOCK_WINDOW := .30
const PERFECT_BLOCK := .05
const PARRY_WINDOW := .10
const PARRY_TIGHT := .07
const STUN := 2.0
const EPS := .0001

static func block_reduction(elapsed: float) -> float:
	if elapsed < -EPS or elapsed > BLOCK_WINDOW + EPS: return 0.0
	return .98 - .23 * clampf(elapsed, 0, BLOCK_WINDOW) / BLOCK_WINDOW

static func in_front(facing: Vector3, to_attacker: Vector3, cone_deg: float) -> bool:
	var a := Vector2(facing.x, facing.z); var b := Vector2(to_attacker.x, to_attacker.z)
	if b.length() < .001: return true
	return absf(rad_to_deg(a.angle_to(b))) <= cone_deg * .5 + .01

static func armor_mult(armor: float) -> float: return 100.0 / (100.0 + maxf(armor, 0))

## Result: {"parry": bool, "perfect": bool, "mult": float, "block": bool, "perfect_block": bool}
static func defend(block_age: float, parry_age: float, atk: Dictionary, front: bool, front_block: bool, training := false) -> Dictionary:
	var out := {"parry": false, "perfect": false, "mult": 1.0, "block": false, "perfect_block": false}
	if atk.get("parry", true) and front and parry_age >= -EPS:
		var w := PARRY_TIGHT if atk.get("tight", false) else PARRY_WINDOW
		if parry_age <= w + EPS: out.parry = true; out.perfect = true; out.mult = 0.0; return out
		if training and parry_age <= w + .033 + EPS: out.parry = true; out.mult = 0.0; return out
	if atk.get("block", true) and front_block:
		var r := block_reduction(block_age)
		if r > 0: out.block = true; out.mult = 1.0 - r; out.perfect_block = block_age <= PERFECT_BLOCK + EPS
	return out

## Signed angle in degrees from forward, positive to the attacker's right. Forward is +Z of `basis`.
static func bearing(origin: Vector3, fwd: Vector3, p: Vector3) -> float:
	var d := Vector2(p.x - origin.x, p.z - origin.z)
	if d.length() < .0001: return 0.0
	return rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(d))

## Does a swing covering progress p0..p1 of its active window touch a standing cylinder?
## Returns the distance to the body surface, or -1 for no contact.
static func swing_contact(shape: String, a0: float, a1: float, reach: float, p0: float, p1: float, origin: Vector3, fwd: Vector3, target: Vector3, radius: float, height: float) -> float:
	var flat := Vector2(target.x - origin.x, target.z - origin.z)
	var dist := flat.length(); var surf := dist - radius
	var dy := target.y - origin.y
	if surf > reach: return -1.0
	match shape:
		"ring":
			return maxf(surf, 0) if absf(dy) < .9 else -1.0
		"thrust":
			if dy > 1.7 or dy < -height - .2: return -1.0
			var f := Vector2(fwd.x, fwd.z).normalized()
			var along := flat.dot(f); var off := absf(flat.cross(f))
			if along < -radius * .5 or off > radius + .10: return -1.0
			var ext := reach * clampf(p1 * 1.35, 0, 1)
			return maxf(along - radius, 0) if along - radius <= ext else -1.0
		_:
			if dy > 1.7 or dy < -height - .2: return -1.0
			var half := rad_to_deg(asin(clampf(radius / maxf(dist, radius + .001), 0, 1)))
			if dist <= radius + .15: half = 90.0
			var b := bearing(origin, fwd, target)
			var lo := minf(lerpf(a0, a1, p0), lerpf(a0, a1, p1)) - half; var hi := maxf(lerpf(a0, a1, p0), lerpf(a0, a1, p1)) + half
			for k in [-360.0, 0.0, 360.0]:
				if b + k >= lo and b + k <= hi: return maxf(surf, 0)
			return -1.0

## Closest approach of a segment to a vertical capsule axis. Returns [distance, height at contact, t].
static func seg_capsule(a: Vector3, b: Vector3, foot: Vector3, height: float, radius: float) -> Array:
	var top := foot + Vector3(0, height - radius, 0); var bot := foot + Vector3(0, radius, 0)
	var r := Geometry3D.get_closest_points_between_segments(a, b, bot, top)
	var L := a.distance_to(b)
	return [r[0].distance_to(r[1]), r[0].y - foot.y, (a.distance_to(r[0]) / L) if L > 0 else 0.0, r[0]]

static func title_sum(titles: Array, key: String) -> float:
	var s := 0.0
	for t in titles: s += Data.TITLES.get(t, {}).get(key, 0.0)
	return s
