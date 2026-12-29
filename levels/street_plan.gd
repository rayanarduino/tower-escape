class_name StreetPlan
extends RefCounted
## Where every shop and house of Aldermere stands, how big it is and what colour. The town builds from this, and so does the street kit,
## so the two can never disagree. Change a building here and both follow.
## A plot is {id, name, c, yaw, w, d, floors, roof, wall, awning, base, seed, tall}. Local +Z is the street side.

const FRONT := 8.7                     ## the shop fronts of the south avenue stand this far from its middle
const STOREY := 3.0                    ## height of one floor of a house
const SHOP_H := 3.7                    ## height of a shop's ground floor
const DOOR := Vector2(1.7, 2.65)       ## a shop's doorway
const SILL := .95                      ## bottom and top of a shop's window
const HEAD := 2.65
const BUNTING := [70.0, 82.0, 94.5, 108.0, 124.0]
## Things that stand about and can be knocked over: x, z, what.
const LOOSE := [[-7.4, 81.8, "barrel"], [-7.2, 82.8, "crate"], [-7.9, 82.4, "basket"], [7.3, 82.4, "crate"], [7.4, 83.3, "crate"], [7.1, 82.8, "pot"], [-7.6, 94.4, "basket"], [-7.2, 95.0, "pot"], [7.4, 95.0, "barrel"], [7.2, 96.0, "barrel"], [-7.6, 105.2, "barrel"], [-7.0, 105.4, "crate"], [7.2, 111.0, "pot"], [6.9, 118.0, "crate"], [7.6, 118.4, "basket"], [6.7, 125.2, "crate"], [5.9, 125.4, "basket"], [-6.8, 126.0, "barrel"], [-6.2, 126.8, "crate"], [-20.0, 13.2, "crate"], [-18.6, 27.0, "barrel"]]
const KINDS := 12                      ## different shapes of house

## The seven shops of the south avenue.
static func shops() -> Dictionary:
	var R := PI / 2; var X := FRONT; var ro := Town.ROOFS; var wa := Town.WALLS; var none := Color.TRANSPARENT; var o := {}
	for q in [
		# left as you walk toward the Tower
		["mara", "Mara's Stores", Vector3(-X - 4.5, 0, 75.5), R, 10.5, 9.0, ro[0], wa[0], 1, Color("4d86c6")],
		["potion", "The Green Bottle", Vector3(-X - 4.5, 0, 88.0), R, 10.5, 9.0, Color("4f8a72"), Color("eef2e2"), 1, Color("58a86a")],
		["bakery", "Pell's Bakery", Vector3(-X - 4.5, 0, 100.0), R, 9.5, 9.0, ro[7], wa[3], 1, Color("e9a13f")],
		["inn", "The Last Lantern", Vector3(-X - 5.5, 0, 114.0), R, 16.0, 11.0, ro[1], wa[1], 2, none],
		# right as you walk toward the Tower
		["smith", "The Cinder Anvil", Vector3(X + 4.5, 0, 76.0), -R, 11.5, 9.0, ro[4], Color("d8cfc0"), 1, none],
		["armor", "Hale and Daughter", Vector3(X + 4.5, 0, 88.5), -R, 10.5, 9.0, ro[3], wa[4], 1, Color("b5544a")],
		["guild", "Climbers' Guild", Vector3(X + 5.5, 0, 103.0), -R, 14.0, 11.0, Color("5b4a86"), wa[2], 2, none]]:
		o[q[0]] = {"id": q[0], "name": q[1], "c": q[2], "yaw": q[3], "w": q[4], "d": q[5], "roof": q[6], "wall": q[7], "floors": q[8], "awning": q[9], "base": SHOP_H + .2, "seed": hash(q[0]) % 900 + 7, "tall": 1.0}
	return o

## The two houses on the avenue behind the market stalls.
static func row() -> Array:
	var o := []
	for z in [115.0, 122.0]: o.append({"id": "", "name": "", "c": Vector3(13.2, 0, z), "yaw": -PI / 2, "w": 7.4, "d": 7.6, "floors": 2, "roof": Town.ROOFS[int(z) % 8], "wall": Town.WALLS[int(z) % 5], "awning": Color.TRANSPARENT, "base": 0.0, "seed": int(z), "tall": 1.0})
	return o

## Width, depth and floors of each kind of house.
static func kinds() -> Array:
	var o := []; for k in KINDS: o.append([6.4 + (k * 37 % 10) * .2, 6.6 + (k * 23 % 8) * .22, 2 + (1 if k % 3 == 0 else 0)])
	return o

## Every other house in the city: along the eight avenues, then the rings between them.
static func houses() -> Array:
	var rr := RandomNumberGenerator.new(); rr.seed = 4; var dims := kinds(); var o := []
	var put := func(p: Vector3, yaw: float) -> void:
		var k := rr.randi() % KINDS; var tall: float = [.95, 1.0, 1.05, 1.11][rr.randi() % 4]
		o.append({"id": "", "name": "", "c": p, "yaw": yaw, "w": dims[k][0], "d": dims[k][1], "floors": dims[k][2], "roof": Town.ROOFS[k % Town.ROOFS.size()], "wall": Town.WALLS[k % Town.WALLS.size()], "awning": Color.TRANSPARENT, "base": 0.0, "seed": 100 + k, "tall": tall, "kind": k})
	for i in 8:
		var a := TAU * i / 8; var dir := Vector3(sin(a), 0, cos(a)); var side := Vector3(cos(a), 0, -sin(a)); var r := Town.QUAY + 5.0
		while r < 138:
			for s in [-1.0, 1.0]: var p: Vector3 = dir * r + side * s * (Town.AVE + 4.6); if not Town._taken(Vector2(p.x, p.z)) and not Town._cross(r): put.call(p, a - s * PI / 2)
			r += 8.4
	for z in [126.5, 135.0]: for s in [-1.0, 1.0]: put.call(Vector3(s * 13.0, 0, z), -s * PI / 2)
	for ring in [72.0, 99.0, 126.0]:
		for row_ in 2:
			var r: float = ring + row_ * 9.6; var n := int(TAU * r / 8.8); var off := rr.randf()
			for j in n:
				var a := TAU * (j + off) / n; var p := Vector2(sin(a), cos(a)) * r
				if not Town._clear_of_avenues(p, Town.AVE + 9.5) or Town._taken(p): continue
				put.call(Vector3(p.x, 0, p.y), a + (PI if row_ == 0 else 0.0))
	return o

## Every plot whose middle lies inside a rectangle of the ground (x, z). Pass the whole map for the whole city.
static func plots(area: Rect2) -> Array:
	return (shops().values() + row() + houses()).filter(func(q: Dictionary) -> bool: return area.has_point(Vector2(q.c.x, q.c.z)))

## The middle of a shop's doorway along its own front.
static func door_x(w: float) -> float: return -w * .5 + 1.9

## From where to where a shop's windows run along its front.
static func shop_windows(w: float) -> Array:
	var x := door_x(w) + DOOR.x / 2; var hw := w / 2; return [[x + .7, hw - .8]] if w < 13 else [[x + .7, x + 4.6], [hw - 5.4, hw - 1.0]]

## Lamp posts of one of the eight avenues (0 is south), stepped aside from the shop doors and left out where a square or the castle opens.
static func lamps(i: int) -> Array:
	var a := TAU * i / 8; var o := []; var ds := shops().values(); var back := Basis(Vector3.UP, a) * Vector3.BACK
	for r in [70.0, 82.0, 98.0, 110.0, 125.0, 137.0]:
		if i == 4 and r > 86 or i in [2, 6] and r > 72 and r < 126 or i == 5 and r > 80 and r < 122: continue
		for s in [-1.0, 1.0]:
			var p := Basis(Vector3.UP, a) * Vector3(s * 7.6, 0, r)
			for k in 12:
				var hit := false
				for q in ds: var l: Vector3 = Basis(Vector3.UP, q.yaw).inverse() * (p - (q.c + Basis(Vector3.UP, q.yaw) * Vector3(door_x(q.w), 0, q.d / 2 - 1.6))); if absf(l.x) < 1.7 and l.z > -.5 and l.z < 6.0: hit = true
				if not hit: break
				p += back * .4
			o.append(p)
	return o
