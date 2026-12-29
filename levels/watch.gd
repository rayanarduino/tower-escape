class_name Watch
extends RefCounted
## Who is on duty on Floor 1. Each mode is a different watch with its own habits, not the same one with more health.
##
## hall:  [kind, x, z]      gaunt: [kind, x, z]      late: who answers the bell      sleepers: how many of the hall doze
const LIST := {
	"Easy": {"hall": [["weak", -2.4, -33.5], ["weak", 2.4, -32.5]], "gaunt": [["weak", -2, -88], ["weak", 3, -91]], "late": [], "guard": "doze"},
	"Normal": {"hall": [["weak", -2.4, -33.5], ["goblin", 2.4, -32.5], ["thief", 6.6, -35.0]], "gaunt": [["goblin", -2, -88], ["weak", 3.4, -89]], "late": ["goblin"], "guard": "walk"},
	"Hard": {"hall": [["goblin", -2.4, -33.5], ["archer", 2.4, -34.5]], "gaunt": [["goblin", -2, -88], ["bomber", 3.0, -95], ["archer", 9, -86]], "late": ["warrior"], "guard": "walk"},
	"Nightmare": {"hall": [["goblin", -2.4, -33.5], ["warrior", 2.4, -32.5]], "gaunt": [["warrior", 0, -88], ["goblin", -4, -91], ["shaman", 2, -96.5], ["horn", -8.8, -96.0]], "late": ["archer"], "guard": "walk"},
	"Hell": {"hall": [["warrior", -2.4, -33.5], ["archer", 2.4, -34.5], ["goblin", 0, -30.0], ["thief", 6.6, -35.0]], "gaunt": [["warrior", 0, -88], ["goblin", -4, -91], ["goblin", 4, -91], ["archer", 9, -86], ["shaman", 2, -96.5], ["horn", -8.8, -96.0]], "late": ["warrior", "bomber"], "guard": "walk"},
}
## One thing is different on every climb. Decided by the climb's own seed, so a suspended climb remembers it.
const EVENTS := ["thief", "horn", "duel"]
## Something small and harmless that is there on some climbs and not on others. The golden goblin keeps its own hours, see actors/golden.gd.
static func oddity(seed_: int) -> String: return ["", "dark", "cat", "", "dark", "cat", "spill"][posmod(int(seed_ / 12.0), 7)]
static func event(mode: String, seed_: int) -> String:
	var e: String = EVENTS[posmod(seed_, 3)]
	if e == "thief" and mode in ["Normal", "Hell"]: e = "duel"          # they are already on duty
	if e == "horn" and mode in ["Nightmare", "Hell"]: e = "duel"
	return e
static func hall(mode: String, seed_: int) -> Array:
	var o: Array = LIST[mode].hall.duplicate(); if event(mode, seed_) == "thief": o.append(["thief", 6.6, -35.0])
	return o
static func gauntlet(mode: String, seed_: int) -> Array:
	var o: Array = LIST[mode].gaunt.duplicate(); if event(mode, seed_) == "horn": o.append(["horn", -8.8, -96.0])
	return o
