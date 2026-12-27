class_name Swings
extends RefCounted
## Every swing of a player's weapon, authored as a path. The hands follow the weapon, the back follows the hands, the feet carry the weight.
## Character space: +X is the climber's left, +Z is forward, +Y is up.
## A key is [when, main hand, direction the weapon points, turn of the torso, bend forward, stride, how far the hips sink].
## `when` runs 0..1 through the wind-up, 1..2 while the blow is live, 2..3 through the recovery.

const FOR := {
	"sword": {"SlashH_R2L": "s_right", "SlashH_L2R": "s_left", "Slash1": "s_down", "SlashRelease": "s_down", "HeavySpin": "s_spin", "Stab1": "s_thrust", "AirLight": "s_air", "AirHeavy": "s_plunge"},
	"axe": {"SlashH_R2L": "a_right", "SlashH_L2R": "a_left", "Slash2": "a_right", "Slash3": "a_heavy", "Slash1": "a_down", "HeavySpin": "s_spin", "AirLight": "s_air", "AirHeavy": "s_plunge"},
	"hammer": {"Heavy1": "h_down", "Sweep": "h_sweep", "HeavyRelease": "h_smash", "AirLight": "h_air", "AirHeavy": "h_plunge"},
	"spear": {"Stab1": "p_thrust", "Stab2": "p_high", "StabHeavy": "p_lunge", "AirLight": "p_air", "AirHeavy": "p_plunge"},
	"staff": {"HeavyRelease": "t_slam", "AirLight": "t_air", "AirHeavy": "t_slam"},
}
static func pick(prop: String, clip: String) -> String: return FOR.get(prop.trim_prefix("w_"), {}).get(clip, "")

const TWO := ["w_hammer", "w_spear"]
const SPIN := {"s_spin": -360.0}

const KEYS := {
	# ---- sword
	"s_right": [
		[.62, Vector3(-.40, 1.46, -.06), Vector3(-.42, .72, -.55), -40, -3, .25, .03], [1.0, Vector3(-.45, 1.42, .16), Vector3(-.80, .48, .30), -24, 2, .75, .06],
		[1.38, Vector3(-.18, 1.26, .50), Vector3(-.18, .10, .98), 4, 9, 1.0, .10], [1.7, Vector3(.14, 1.08, .44), Vector3(.76, -.22, .60), 26, 11, 1.0, .11], [2.0, Vector3(.28, .98, .26), Vector3(.93, -.34, -.10), 38, 9, 1.0, .10], [2.5, Vector3(.26, 1.00, .20), Vector3(.82, -.28, -.50), 34, 6, .8, .07]],
	"s_left": [
		[.55, Vector3(.28, 1.24, .20), Vector3(.72, .42, -.55), 42, 2, .45, .05], [1.0, Vector3(.26, 1.26, .36), Vector3(.94, .24, .24), 28, 4, .8, .08],
		[1.36, Vector3(.00, 1.24, .54), Vector3(.36, .06, .93), 4, 7, 1.0, .10], [1.7, Vector3(-.32, 1.22, .42), Vector3(-.60, .00, .80), -22, 6, 1.0, .10], [2.0, Vector3(-.48, 1.20, .18), Vector3(-.97, .06, .20), -40, 3, 1.0, .08], [2.5, Vector3(-.46, 1.18, .06), Vector3(-.90, .16, -.40), -38, 1, .7, .05]],
	"s_down": [
		[.40, Vector3(-.36, 1.10, .02), Vector3(-.40, .20, -.88), -44, 4, .15, .08], [.75, Vector3(-.18, 1.72, -.04), Vector3(-.12, .50, -.86), -16, -13, .2, .0], [1.0, Vector3(-.12, 1.78, .22), Vector3(-.04, .98, -.10), -8, -6, .85, .04],
		[1.4, Vector3(-.07, 1.42, .54), Vector3(.02, .44, .90), 2, 13, 1.1, .12], [1.75, Vector3(-.02, 1.02, .54), Vector3(.06, -.34, .94), 8, 26, 1.15, .20], [2.0, Vector3(.04, .92, .48), Vector3(.12, -.56, .82), 12, 28, 1.15, .22], [2.5, Vector3(.02, .96, .44), Vector3(.12, -.48, .86), 10, 20, 1.0, .15]],
	"s_spin": [
		[.6, Vector3(-.36, 1.16, -.02), Vector3(-.70, .10, -.70), -46, 6, .4, .12], [1.0, Vector3(-.44, 1.14, .24), Vector3(-.92, .02, .38), -20, 8, .7, .12], [1.3, Vector3(-.40, 1.12, .38), Vector3(-.70, -.04, .72), 0, 10, .8, .14], [2.0, Vector3(-.36, 1.12, .40), Vector3(-.62, -.02, .78), 10, 10, .9, .14], [2.45, Vector3(-.10, 1.08, .42), Vector3(.40, -.10, .90), 20, 8, .9, .10]],
	"s_thrust": [
		[.65, Vector3(-.34, 1.16, -.12), Vector3(.12, .02, .99), -38, 2, .2, .06], [1.0, Vector3(-.28, 1.20, .14), Vector3(.05, .02, 1.0), -22, 6, .8, .10], [1.6, Vector3(-.06, 1.28, .62), Vector3(.0, .0, 1.0), 20, 14, 1.25, .16], [2.0, Vector3(-.06, 1.28, .62), Vector3(.0, .0, 1.0), 20, 14, 1.25, .16], [2.5, Vector3(-.18, 1.16, .36), Vector3(.05, .20, .97), 0, 8, .9, .08]],
	"s_air": [
		[.6, Vector3(-.36, 1.62, .00), Vector3(-.40, .74, -.52), -34, -6, 0, 0], [1.0, Vector3(-.34, 1.60, .24), Vector3(-.60, .75, .28), -20, 0, 0, 0], [1.4, Vector3(-.10, 1.34, .52), Vector3(-.05, .18, .98), 6, 14, 0, 0], [1.75, Vector3(.14, 1.04, .44), Vector3(.55, -.50, .66), 24, 20, 0, 0], [2.0, Vector3(.24, .92, .26), Vector3(.74, -.66, .06), 34, 20, 0, 0], [2.5, Vector3(.22, .96, .24), Vector3(.72, -.55, -.20), 28, 14, 0, 0]],
	"s_plunge": [
		[.5, Vector3(-.14, 1.74, .00), Vector3(-.08, .60, -.80), -12, -14, 0, 0], [1.0, Vector3(-.08, 1.80, .16), Vector3(-.02, .90, -.42), -4, -12, 0, 0], [1.15, Vector3(-.06, 1.62, .42), Vector3(.0, .60, .80), 0, 8, 0, 0], [1.35, Vector3(-.04, 1.20, .52), Vector3(.02, -.10, .99), 2, 24, .4, .06], [2.0, Vector3(-.02, .98, .50), Vector3(.04, -.46, .88), 4, 32, 1.0, .26], [2.45, Vector3(-.02, .94, .46), Vector3(.05, -.50, .86), 4, 28, 1.0, .24]],
	# ---- axe: heavier head, wider arc, more hip
	"a_right": [
		[.62, Vector3(-.40, 1.40, -.12), Vector3(-.55, .50, -.66), -52, -2, .2, .06], [1.0, Vector3(-.48, 1.34, .14), Vector3(-.94, .22, .24), -30, 4, .8, .10],
		[1.38, Vector3(-.18, 1.18, .52), Vector3(-.26, .0, .97), 4, 12, 1.1, .15], [1.7, Vector3(.16, 1.06, .44), Vector3(.76, -.10, .64), 30, 13, 1.1, .16], [2.0, Vector3(.30, 1.04, .20), Vector3(.97, -.06, -.22), 48, 10, 1.1, .14], [2.5, Vector3(.24, 1.10, .16), Vector3(.72, .18, -.66), 44, 5, .8, .08]],
	"a_left": [
		[.55, Vector3(.24, 1.20, .16), Vector3(.62, .34, -.70), 50, 2, .4, .06], [1.0, Vector3(.26, 1.18, .36), Vector3(.96, .10, .24), 32, 6, .8, .11],
		[1.36, Vector3(.00, 1.16, .54), Vector3(.36, -.02, .93), 4, 10, 1.05, .15], [1.7, Vector3(-.32, 1.16, .42), Vector3(-.62, .0, .78), -26, 8, 1.05, .14], [2.0, Vector3(-.50, 1.18, .12), Vector3(-.97, .10, .14), -50, 3, 1.0, .10], [2.5, Vector3(-.44, 1.22, -.04), Vector3(-.80, .30, -.52), -46, 0, .7, .05]],
	"a_heavy": [
		[.35, Vector3(-.38, 1.00, -.06), Vector3(-.62, -.10, -.78), -58, 8, .1, .14], [.72, Vector3(-.40, 1.42, -.20), Vector3(-.50, .46, -.74), -64, -4, .2, .06], [1.0, Vector3(-.50, 1.34, .10), Vector3(-.96, .20, .20), -38, 4, .95, .12],
		[1.35, Vector3(-.20, 1.16, .54), Vector3(-.30, -.02, .95), 2, 16, 1.25, .20], [1.65, Vector3(.18, 1.02, .44), Vector3(.74, -.14, .66), 34, 18, 1.3, .22], [2.0, Vector3(.32, 1.02, .12), Vector3(.94, .0, -.34), 62, 13, 1.3, .20], [2.5, Vector3(.24, 1.12, .10), Vector3(.60, .26, -.76), 54, 6, 1.0, .12]],
	"a_down": [
		[.40, Vector3(-.36, 1.06, .0), Vector3(-.44, .10, -.90), -48, 6, .1, .10], [.75, Vector3(-.18, 1.70, -.06), Vector3(-.12, .40, -.91), -14, -14, .2, .0], [1.0, Vector3(-.10, 1.80, .20), Vector3(-.03, .94, -.34), -6, -6, .9, .04],
		[1.4, Vector3(-.06, 1.40, .54), Vector3(.02, .42, .91), 2, 16, 1.15, .14], [1.75, Vector3(-.02, .96, .54), Vector3(.04, -.40, .92), 6, 32, 1.2, .24], [2.0, Vector3(.0, .86, .50), Vector3(.06, -.54, .84), 8, 34, 1.2, .27], [2.5, Vector3(.0, .92, .44), Vector3(.06, -.44, .90), 6, 24, 1.0, .18]],
	# ---- hammer: both hands, the head leads and the body is dragged after it
	"h_down": [
		[.45, Vector3(-.22, 1.34, .10), Vector3(-.38, .30, -.88), -36, -4, .1, .05], [.80, Vector3(-.14, 1.72, .04), Vector3(-.10, .16, -.98), -14, -15, .2, .0], [1.0, Vector3(-.09, 1.78, .22), Vector3(-.03, .78, -.62), -6, -9, .8, .02],
		[1.32, Vector3(-.06, 1.52, .50), Vector3(.0, .70, .71), 0, 10, 1.1, .10], [1.66, Vector3(-.03, 1.02, .54), Vector3(.02, -.16, .98), 3, 28, 1.2, .22], [2.0, Vector3(-.02, .84, .50), Vector3(.03, -.46, .89), 5, 36, 1.2, .28], [2.22, Vector3(-.02, .90, .48), Vector3(.03, -.36, .93), 5, 32, 1.2, .25], [2.55, Vector3(-.03, .92, .44), Vector3(.02, -.30, .95), 4, 24, 1.0, .18]],
	"h_sweep": [
		[.50, Vector3(.16, 1.06, .24), Vector3(.72, .10, -.69), 52, 6, .4, .10], [1.0, Vector3(.18, 1.10, .38), Vector3(.98, .08, .16), 34, 8, .8, .14], [1.36, Vector3(.02, 1.10, .50), Vector3(.38, .02, .92), 6, 12, 1.1, .18], [1.68, Vector3(-.18, 1.12, .44), Vector3(-.56, .06, .83), -22, 10, 1.1, .17], [2.0, Vector3(-.30, 1.18, .22), Vector3(-.95, .16, .12), -46, 5, 1.0, .12], [2.5, Vector3(-.26, 1.26, .12), Vector3(-.72, .46, -.52), -42, 0, .7, .06]],
	"h_smash": [
		[.30, Vector3(-.26, .98, .10), Vector3(-.50, -.24, -.83), -56, 14, .05, .18], [.70, Vector3(-.16, 1.70, .02), Vector3(-.12, .10, -.99), -18, -18, .15, .0], [1.0, Vector3(-.08, 1.86, .20), Vector3(-.02, .80, -.60), -5, -12, .9, .0],
		[1.32, Vector3(-.05, 1.54, .54), Vector3(.0, .66, .75), 0, 14, 1.25, .14], [1.66, Vector3(-.03, .94, .56), Vector3(.0, -.24, .97), 2, 38, 1.35, .30], [2.0, Vector3(-.02, .72, .52), Vector3(.0, -.50, .87), 3, 48, 1.35, .38], [2.22, Vector3(-.02, .80, .50), Vector3(.0, -.38, .92), 3, 44, 1.35, .34], [2.55, Vector3(-.03, .86, .46), Vector3(.0, -.32, .95), 3, 32, 1.1, .24]],
	"h_air": [
		[.6, Vector3(-.16, 1.70, .06), Vector3(-.16, .20, -.97), -22, -12, 0, 0], [1.0, Vector3(-.10, 1.72, .26), Vector3(-.06, .84, -.50), -8, -4, 0, 0], [1.4, Vector3(-.05, 1.36, .54), Vector3(.0, .30, .95), 0, 18, 0, 0], [1.75, Vector3(-.02, 1.00, .52), Vector3(.02, -.42, .91), 4, 32, 0, 0], [2.0, Vector3(.0, .86, .44), Vector3(.04, -.66, .75), 6, 34, 0, 0], [2.5, Vector3(-.02, .92, .42), Vector3(.0, -.5, .85), 4, 24, 0, 0]],
	"h_plunge": [
		[.5, Vector3(-.12, 1.76, .04), Vector3(-.08, .10, -.99), -10, -18, 0, 0], [1.0, Vector3(-.07, 1.84, .16), Vector3(-.02, .60, -.80), -4, -14, 0, 0], [1.14, Vector3(-.05, 1.66, .46), Vector3(.0, .72, .69), 0, 8, 0, 0], [1.34, Vector3(-.03, 1.14, .56), Vector3(.0, -.12, .99), 0, 30, .5, .10], [2.0, Vector3(-.02, .74, .52), Vector3(.0, -.50, .87), 0, 46, 1.1, .38], [2.45, Vector3(-.02, .80, .48), Vector3(.0, -.40, .92), 0, 40, 1.1, .33]],
	# ---- spear: the back hand drives, the front hand guides
	"p_thrust": [
		[.62, Vector3(-.34, 1.10, -.24), Vector3(.16, .08, .98), -40, 2, .25, .07], [1.0, Vector3(-.30, 1.14, -.06), Vector3(.10, .05, .99), -28, 5, .8, .10], [1.5, Vector3(-.12, 1.22, .40), Vector3(.02, .0, 1.0), 14, 12, 1.2, .16], [2.0, Vector3(-.10, 1.22, .44), Vector3(.01, .0, 1.0), 18, 13, 1.2, .16], [2.45, Vector3(-.24, 1.12, .10), Vector3(.14, .10, .98), -10, 6, .8, .08]],
	"p_high": [
		[.55, Vector3(-.36, 1.44, -.14), Vector3(.14, -.06, .99), -36, -2, .3, .03], [1.0, Vector3(-.30, 1.48, .04), Vector3(.09, -.07, .99), -24, 2, .8, .06], [1.5, Vector3(-.12, 1.42, .44), Vector3(.02, -.10, .99), 16, 10, 1.1, .12], [2.0, Vector3(-.10, 1.40, .46), Vector3(.01, -.12, .99), 20, 11, 1.1, .12], [2.45, Vector3(-.26, 1.24, .10), Vector3(.16, .05, .98), -8, 5, .8, .07]],
	"p_lunge": [
		[.45, Vector3(-.36, 1.04, -.30), Vector3(.18, .10, .97), -56, 6, .0, .16], [.80, Vector3(-.36, 1.02, -.34), Vector3(.16, .10, .97), -58, 6, .1, .20], [1.0, Vector3(-.30, 1.08, -.10), Vector3(.08, .06, .99), -34, 10, .9, .20], [1.5, Vector3(-.10, 1.16, .46), Vector3(.0, .02, 1.0), 22, 20, 1.5, .28], [2.0, Vector3(-.08, 1.16, .50), Vector3(.0, .02, 1.0), 26, 21, 1.5, .28], [2.5, Vector3(-.22, 1.10, .14), Vector3(.12, .10, .98), -4, 10, 1.0, .14]],
	"p_air": [
		[.6, Vector3(-.36, 1.56, -.14), Vector3(.12, -.12, .98), -34, -6, 0, 0], [1.0, Vector3(-.30, 1.58, .06), Vector3(.08, -.24, .97), -22, 0, 0, 0], [1.5, Vector3(-.12, 1.36, .44), Vector3(.0, -.40, .92), 14, 18, 0, 0], [2.0, Vector3(-.10, 1.32, .46), Vector3(.0, -.42, .91), 18, 18, 0, 0], [2.5, Vector3(-.24, 1.24, .12), Vector3(.10, -.10, .99), -8, 8, 0, 0]],
	"p_plunge": [
		[.5, Vector3(-.26, 1.72, -.04), Vector3(.08, -.40, .91), -22, -10, 0, 0], [1.0, Vector3(-.18, 1.80, .12), Vector3(.05, -.72, .69), -10, -4, 0, 0], [1.2, Vector3(-.12, 1.56, .36), Vector3(.02, -.80, .60), 0, 12, 0, 0], [2.0, Vector3(-.10, 1.24, .48), Vector3(.0, -.82, .57), 4, 26, .9, .24], [2.45, Vector3(-.12, 1.26, .44), Vector3(.0, -.78, .62), 4, 24, .9, .22]],
	# ---- staff
	"t_air": [
		[.6, Vector3(-.34, 1.56, .04), Vector3(-.10, .70, -.70), -26, -6, 0, 0], [1.0, Vector3(-.26, 1.58, .28), Vector3(-.05, .95, .10), -14, 0, 0, 0], [1.5, Vector3(-.12, 1.36, .52), Vector3(.0, .30, .95), 8, 10, 0, 0], [2.0, Vector3(-.10, 1.30, .52), Vector3(.0, .20, .98), 10, 12, 0, 0], [2.5, Vector3(-.24, 1.16, .34), Vector3(-.02, .80, .5), 0, 4, 0, 0]],
	"t_slam": [
		[.55, Vector3(-.24, 1.60, .20), Vector3(-.04, .99, -.10), -12, -10, .2, .0], [1.0, Vector3(-.20, 1.64, .28), Vector3(-.02, 1.0, .0), -6, -8, .5, .0], [1.4, Vector3(-.14, 1.12, .42), Vector3(.0, .99, .12), 0, 14, .8, .12], [2.0, Vector3(-.14, 1.00, .42), Vector3(.0, .99, .12), 2, 18, .8, .16], [2.5, Vector3(-.20, 1.04, .36), Vector3(-.02, .95, .25), 0, 8, .5, .06]],
	# ---- turning a blow aside
	"parry": [
		[.25, Vector3(-.30, 1.20, .24), Vector3(-.40, .86, .30), -22, 0, .3, .04], [1.0, Vector3(-.20, 1.24, .38), Vector3(-.10, .95, .30), -10, 4, .5, .06], [1.5, Vector3(.06, 1.30, .48), Vector3(.55, .78, .30), 18, 6, .7, .07], [2.0, Vector3(.10, 1.28, .42), Vector3(.66, .70, .26), 24, 5, .6, .06]],
}

## How each weapon is held up against a blow: [main hand, direction, where the other hand rests along the shaft or null].
const GUARD := {
	"w_sword": [Vector3(-.20, 1.16, .40), Vector3(.62, .76, .20)], "w_axe": [Vector3(-.20, 1.12, .40), Vector3(.66, .72, .20)],
	"w_hammer": [Vector3(-.26, 1.20, .42), Vector3(.90, .42, .08)], "w_spear": [Vector3(-.30, 1.18, .40), Vector3(.88, .46, .08)], "w_staff": [Vector3(-.26, 1.20, .42), Vector3(.88, .46, .08)],
}

## The path in real seconds, starting from wherever the weapon is now.
static func path(id: String, durs: Array, from: Array) -> Array:
	var o: Array = [[0.0] + from]
	for k: Array in KEYS[id]:
		var u: float = k[0]; var t: float = durs[0] * u if u <= 1.0 else (durs[0] + durs[1] * (u - 1.0) if u <= 2.0 else durs[0] + durs[1] + durs[2] * (u - 2.0))
		if t < .035: continue
		var d := (k[2] as Vector3).normalized(); o.append([t, k[1], d, float(k[3]), float(k[4]), float(k[5]), float(k[6])])
	return o

## Where the weapon and body are at time t: [hand, direction, turn, bend, stride, sink]. Curves pass smoothly through every key.
static func at(p: Array, t: float) -> Array:
	var i := 0
	while i < p.size() - 2 and t >= p[i + 1][0]: i += 1
	if p.size() < 2: return p[0].slice(1)
	var a: Array = p[i]; var b: Array = p[i + 1]; var pr: Array = p[maxi(0, i - 1)]; var po: Array = p[mini(p.size() - 1, i + 2)]
	var span: float = b[0] - a[0]; var w := clampf((t - a[0]) / span, 0.0, 1.0); var tp: float = pr[0] - a[0] if i > 0 else -span; var tn: float = po[0] - a[0] if i + 2 < p.size() else span * 2.0; var o: Array = []
	for k in range(1, 7):
		var x: Variant = pr[k] if i > 0 else a[k]; var y: Variant = po[k] if i + 2 < p.size() else b[k]
		if k <= 2: o.append((a[k] as Vector3).cubic_interpolate_in_time(b[k], x, y, w, span, tp, tn))
		else: o.append(cubic_interpolate_in_time(a[k], b[k], x, y, w, span, tp, tn))
	var d: Vector3 = o[1]; o[1] = d.normalized() if d.length() > .05 else (b[2] as Vector3)
	return o
