class_name Floors
extends RefCounted
## Every floor above the first, as a recipe. TowerFloor turns one into a playable level.
##
## rooms: [kind, name, pack, door in, door out]. Doors are metres left (-) or right (+) of the room's middle.
##   kinds: hall, cover, lane, dais, crypt, chains, thorns, seals
##   pack:  k watchman, g goblin, w warrior, a archer, s shaman, b brute, l stalker. Written for Normal;
##          TowerFloor.pack() eases or hardens it for the other modes.
## secret: which room hides the walled alcove. chest: which room has the open chest.

const FIRST := {"name": "The Castle Below", "page": "Edric Holloway, tanner. Titles: Conqueror. Reached the ring and climbed no further."}

const LIST := [
	{"name": "The Cellars", "hint": "Low rooms, long shadows. Things down here sleep lightly.", "goal": "Go down before you go up",
		"theme": {"dado": Color(.36, .33, .27), "trim": Color(.58, .38, .24), "carpet": Color(.36, .24, .16), "stone": Color(.90, .88, .78), "floor": Color(.70, .72, .62), "fog": Color(.08, .12, .09), "amb": Color(.40, .47, .42), "flame": Color(1, .70, .34), "shaft": Color(.70, .82, .68)},
		"rooms": [["crypt", "The Cold Store", "kgkk", 0, 3], ["hall", "The Cooperage", "kc", -4, 5], ["casks", "The Cask Run", "", 0, 0], ["chains", "The Winch Room", "gl", -3, 0]],
		"asleep": [1], "adds": "kk", "addline": "Two cages swing open behind it.",
		"secret": 2, "chest": 4, "boss": "warden_keys", "signs": {1: "They only just got off to sleep. Please.", 4: "Two chains. One gate. Bring a friend."},
		"page": "Wenna Coldwater, brewer. She marked the days on a barrel until somebody drank the barrel."},
	{"name": "The Long Stair", "hint": "It is a pair of scales. Everything on it weighs something, and that includes you.", "goal": "Follow the stair up",
		"theme": {"stone": Color(.88, .92, 1.06), "floor": Color(.80, .85, .98), "fog": Color(.09, .12, .19), "amb": Color(.42, .48, .62), "flame": Color(1, .64, .38), "shaft": Color(.58, .74, 1)},
		"rooms": [["dais", "The Landing", "gl", 0, -5], ["cover", "The Fallen Flight", "lgk", 4, 5], ["thorns", "Every Third Step", "", 0, 0], ["lane", "The Overlook", "gla", 0, 0]],
		"secret": 1, "chest": 4, "boss": "warden_sitter", "signs": {2: "Every third step was a lie. We learned them all.", 4: "He only sat down for a moment."},
		"page": "The brothers Aldous and Pim. One went ahead to look. The ledger only has room for the one who waited."},
	{"name": "The Kitchens", "hint": "Hot, close and loud. The big ones swing slowly, and once is enough.", "goal": "Get past the ovens",
		"theme": {"stone": Color(1.10, .86, .74), "floor": Color(.92, .74, .64), "fog": Color(.20, .09, .04), "amb": Color(.58, .43, .36), "flame": Color(1, .48, .20), "shaft": Color(1, .72, .50)},
		"rooms": [["hall", "The Scullery", "gpk", 0, 6], ["cover", "The Ovens", "bgg", -5, -4], ["seals", "The Spice Room", "", 0, 0], ["dais", "The Carving Floor", "bgg", 3, 0]],
		"order": ["sun", "moon", "star"], "riddle": "Bread at dawn. Broth at dusk. Nothing at all by starlight.",
		"secret": 2, "chest": 4, "boss": "warden_cook", "signs": {1: "Scraps for the ones who still answer to a name.", 4: "The big ones were cooks. They remember the chopping."},
		"page": "Marguerite Oake, cook. Asked for salt in every letter. No letter was ever sent."},
	{"name": "The Bell Loft", "hint": "Noise carries here. When the bell goes, they all come.", "goal": "Reach the bell",
		"theme": {"stone": Color(1.04, .98, .84), "floor": Color(.94, .86, .70), "fog": Color(.17, .13, .07), "amb": Color(.54, .50, .42), "flame": Color(1, .74, .36), "shaft": Color(1, .86, .60)},
		"rooms": [["lane", "The Rope Walk", "ggah", 0, -6], ["chains", "The Counterweights", "wgl", 5, 4], ["thorns", "The Clockwork", "", 0, 0], ["cover", "The Belfry Stair", "wgpg", -4, 0]],
		"secret": 1, "chest": 2, "boss": "warden_bell", "adds": "kk", "signs": {1: "Do not ring it. Do not ring it. Do not", 4: "He rings for the dead, and they are always on time."},
		"page": "Osric Fenn, ringer. Deaf by the second year. He said it was the kindest thing the Tower gave him."},
	{"name": "The Unlit Gallery", "hint": "Dark enough to hide in. That works both ways.", "goal": "Cross the dark",
		"theme": {"stone": Color(.56, .58, .74), "floor": Color(.48, .50, .66), "fog": Color(.03, .035, .07), "amb": Color(.27, .29, .44), "flame": Color(.44, .60, 1), "shaft": Color(.44, .54, 1), "witch": true},
		"rooms": [["crypt", "The Covered Portraits", "lgg", 0, -3], ["hall", "The Blind Hall", "llag", 5, -5], ["crypt", "The Sitting Room", "lgw", 3, 3], ["lane", "The Shooting Gallery", "aagl", 0, 0]],
		"secret": 3, "chest": 2, "boss": "warden_blind", "signs": {1: "We covered the faces so they would stop asking.", 3: "Walk. It cannot hear you if you walk."},
		"page": "Lady Isaura Venn, painter. Her last portrait has no face. The brush was still wet."},
	{"name": "The Candle Chapel", "hint": "Prayers that burn, and prayers that mend. Reach the one who mends.", "goal": "Pass the altar",
		"theme": {"stone": Color(.92, .84, 1.0), "floor": Color(.80, .72, .90), "fog": Color(.13, .07, .15), "amb": Color(.50, .42, .56), "flame": Color(.92, .42, 1), "shaft": Color(.90, .68, 1), "witch": true},
		"rooms": [["hall", "The Nave", "wgs", 0, 0], ["seals", "The Three Lamps", "", 0, 0], ["crypt", "The Ossuary", "sgl", -3, 3], ["dais", "The High Altar", "wsg", 0, 0]],
		"order": ["star", "sun", "moon"], "riddle": "What came before the light? What came with it? What was left when it went?",
		"secret": 3, "chest": 1, "boss": "warden_candle", "signs": {1: "Blessed are the nameless, for nobody will call them.", 4: "It eats the light first."},
		"page": "Brother Anselm, chandler. He made nine hundred candles and one confession. Only the candles were kept."},
	{"name": "The Broken Barracks", "hint": "These ones were soldiers. They still hold a line.", "goal": "Break the line",
		"theme": {"stone": Color(1.02, .82, .78), "floor": Color(.86, .72, .68), "fog": Color(.15, .08, .07), "amb": Color(.52, .43, .42), "flame": Color(1, .56, .30), "shaft": Color(.96, .76, .66)},
		"rooms": [["cover", "The Drill Yard", "wgh", 0, 6], ["hall", "The Mess", "wag", -5, 0], ["thorns", "The Punishment Walk", "", 0, 0], ["lane", "The Rampart", "waa", 0, -4], ["chains", "The Gatehouse", "bgg", 4, 0]],
		"secret": 2, "chest": 4, "boss": "warden_captain", "signs": {1: "Shields up. Eyes down. Do not learn their names.", 5: "The captain broke before the wall did."},
		"page": "Sergeant Hale Brannock. Held the gate alone for a night. In the morning they asked him which side he had been on."},
	{"name": "The Quiet Ward", "hint": "Fast, silent, and closer than you think.", "goal": "Do not wake the ward",
		"theme": {"stone": Color(.80, 1.0, .98), "floor": Color(.70, .88, .86), "fog": Color(.06, .13, .13), "amb": Color(.40, .52, .52), "flame": Color(.42, 1, .74), "shaft": Color(.66, 1, .92), "witch": true},
		"rooms": [["crypt", "The Long Beds", "llgg", 0, 4], ["dais", "The Theatre", "llsb", -4, -4], ["seals", "The Dispensary", "", 0, 0], ["cover", "The Washroom", "bllgg", 3, -5], ["crypt", "The Last Bed", "llsg", 0, 0]],
		"order": ["moon", "star", "sun"], "riddle": "At night we count them. By the smallest light we count again. In the morning there are fewer.",
		"asleep": [1, 2, 4], "secret": 1, "chest": 4, "boss": "warden_quiet", "signs": {1: "Hush. Hush. Hush. Hush.", 5: "This bed has your name on it. Somebody has tried to rub it out."},
		"page": "Nurse Tamsin Grey. She learned to walk without a sound so they could sleep. Then she learned to stop breathing."},
	{"name": "The Castellan's Hall", "hint": "The master of the lower Tower. He was told you were coming.", "goal": "Take the hall",
		"theme": {"stone": Color(1.02, .95, .88), "floor": Color(.86, .60, .56), "fog": Color(.17, .06, .05), "amb": Color(.55, .46, .44), "flame": Color(1, .60, .30), "shaft": Color(1, .80, .56)},
		"rooms": [["hall", "The Petitioners", "wgl", 0, -5], ["lane", "The Gallery of Arms", "wgaal", 4, 0], ["thorns", "The Red Carpet", "", 0, 0], ["dais", "The Judgement Floor", "bgg", 0, 5], ["cover", "The Household Guard", "wbs", -5, 0]],
		"secret": 4, "chest": 2, "boss": "warden_castellan", "adds": "gg", "signs": {1: "State your name. State your business. State your name.", 4: "Guilty. Guilty. Guilty. Not here."},
		"page": "This one is not scratched out. It says: Lord Castellan. Under it, in the same hand: what was I called?"},
]

## Floors players can reach.
static var released := 10
static func drafted() -> int: return LIST.size() + 1
static func count() -> int: return clampi(released, 1, drafted())
static func get_floor(f: int) -> Dictionary: return FIRST if f <= 1 else LIST[mini(f - 2, LIST.size() - 1)]
static func title(f: int) -> String: return get_floor(f).name
static func page(f: int) -> String: return get_floor(f).page

## Enemies grow with height: gently on the first two floors, then by a clear step on every floor after. No single blow passes 40, whatever the floor.
static func hp_mult(f: int) -> float: return 1.0 + .06 * (mini(f, 2) - 1) + .12 * maxi(0, f - 2)
static func dmg_mult(f: int) -> float: return 1.0 + .03 * (mini(f, 2) - 1) + .055 * maxi(0, f - 2)
## The harder watches also stand longer from Floor 3 up, because by then a climber wears what those watches drop.
static func mode_mult(f: int, m: String) -> float: return 1.0 if f < 3 else {"Hard": 1.05, "Nightmare": 1.15, "Hell": 1.2}.get(m, 1.0)
## A Warden is one person, and grows by its own table; this is what height adds on top.
static func warden_mult(f: int) -> float: return 1.0 + .07 * maxi(0, f - 2)
