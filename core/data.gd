class_name Data
extends RefCounted
## Static tuning tables. Times are seconds, distances metres. No runtime state lives here.

const VERSION := 1
const MODES := ["Easy", "Normal", "Hard", "Nightmare", "Hell"]

const DIFF := {
	"Easy": {"lives": 3, "points": 3, "titles": 2, "boss": "warden_easy", "xp": 100, "gold": 50, "rarity": 0, "react": .65, "attackers": 1, "desc": "Three lives. Fall and you return to the last cleared room. Enemies hesitate and strike one at a time."},
	"Normal": {"lives": 1, "points": 5, "titles": 2, "boss": "warden_iron", "xp": 150, "gold": 100, "rarity": 1, "react": .48, "attackers": 2, "desc": "One life. Two enemies may press you together. A shielded Warden holds the ring."},
	"Hard": {"lives": 1, "points": 7, "titles": 3, "boss": "warden_ash", "xp": 200, "gold": 150, "rarity": 2, "react": .36, "attackers": 2, "desc": "One life. Archers hold the high ground and the arrows fly closer together."},
	"Nightmare": {"lives": 1, "points": 10, "titles": 4, "boss": "warden_shaman", "xp": 300, "gold": 200, "rarity": 3, "react": .28, "attackers": 3, "desc": "One life. A Shaman mends the line behind its guards. The seals want an order."},
	"Hell": {"lives": 1, "points": 15, "titles": 5, "boss": "champion", "xp": 500, "gold": 500, "rarity": 4, "react": .22, "attackers": 3, "desc": "You were never meant to find this. One life. The Champion waits, and nothing here hesitates."},
}

const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const RARITY_MULT := [1.0, 1.08, 1.17, 1.28, 1.40, 1.40]
const RARITY_COL := [Color("b9b4a8"), Color("7fae78"), Color("6f9ed0"), Color("a583d6"), Color("dca04a"), Color("d8605a")]

const CLASSES := {
	"Knight": {"weapon": "sword", "base": {"vit": 11, "str": 11, "dex": 10, "int": 8, "agi": 9, "def": 15}, "trait": "+10% damage for 2 s after a parry or Perfect Block.", "blurb": "Reads a blow, turns it aside, answers it."},
	"Vanguard": {"weapon": "hammer", "base": {"vit": 13, "str": 17, "dex": 7, "int": 6, "agi": 6, "def": 15}, "trait": "Take 15% less damage during your own heavy wind-up.", "blurb": "Walks through the swing to land a heavier one."},
	"Reaver": {"weapon": "axe", "base": {"vit": 17, "str": 13, "dex": 8, "int": 6, "agi": 8, "def": 12}, "trait": "+5% damage for each extra enemy hit by the same attack, up to +15%.", "blurb": "Happiest when badly outnumbered."},
	"Sentinel": {"weapon": "spear", "base": {"vit": 11, "str": 10, "dex": 16, "int": 8, "agi": 11, "def": 8}, "trait": "+10% melee damage on hits in the outer 15% of your reach.", "blurb": "Owns the ground between here and there."},
	"Ranger": {"weapon": "bow", "base": {"vit": 8, "str": 8, "dex": 17, "int": 8, "agi": 17, "def": 6}, "trait": "Footsteps and weapon noise carry 30% less far.", "blurb": "Is seen last, if at all."},
	"Mage": {"weapon": "staff", "base": {"vit": 8, "str": 6, "dex": 9, "int": 22, "agi": 11, "def": 8}, "trait": "Spells cost a quarter less, and staff hits return twice the MP. Knows two spells from the start.", "blurb": "Asked the star a third time.", "secret": true},
}

## shape: arc (sweep a0->a1 degrees, positive = right to left), chop (narrow overhead), thrust (line)
const WEAPONS := {
	"sword": {"name": "Iron Sword", "price": 240, "dmg": 15.0, "reach": 1.8, "su": .22, "ac": .18, "re": .30, "hands": 1, "prop": "w_sword", "noise": 7.0,
		"light": [{"clip": "SlashH_R2L", "shape": "arc", "a0": 70, "a1": -70}, {"clip": "SlashH_L2R", "shape": "arc", "a0": -70, "a1": 70}], "heavy": {"clip": "Slash1", "shape": "chop", "a0": 24, "a1": -24}, "feel": "Quick alternating cuts and counters."},
	"hammer": {"name": "Stone Hammer", "price": 300, "dmg": 32.0, "reach": 1.9, "su": .58, "ac": .18, "re": .65, "hands": 2, "prop": "w_hammer", "noise": 12.0,
		"light": [{"clip": "Heavy1", "shape": "chop", "a0": 26, "a1": -26}, {"clip": "Sweep", "shape": "arc", "a0": -75, "a1": 75}], "heavy": {"clip": "HeavyRelease", "shape": "chop", "a0": 32, "a1": -32, "slam": 1.1}, "feel": "Slow, final, and heard two rooms away."},
	"axe": {"name": "Iron Axe", "price": 280, "dmg": 22.0, "reach": 1.85, "su": .37, "ac": .18, "re": .46, "hands": 1, "prop": "w_axe", "noise": 8.0,
		"light": [{"clip": "SlashH_R2L", "shape": "arc", "a0": 95, "a1": -95}, {"clip": "SlashH_L2R", "shape": "arc", "a0": -95, "a1": 95}], "heavy": {"clip": "Slash3", "shape": "arc", "a0": 110, "a1": -110}, "feel": "Wide sweeps that punish a crowd."},
	"spear": {"name": "Ash Spear", "price": 260, "dmg": 18.0, "reach": 2.7, "su": .32, "ac": .18, "re": .38, "hands": 2, "prop": "w_spear", "noise": 6.0,
		"light": [{"clip": "Stab1", "shape": "thrust"}, {"clip": "Stab2", "shape": "thrust"}], "heavy": {"clip": "StabHeavy", "shape": "thrust"}, "feel": "Precise thrusts from beyond their reach."},
	"bow": {"name": "Hunting Bow", "price": 260, "dmg": 15.0, "reach": 30.0, "su": .45, "ac": 0.0, "re": .40, "hands": 2, "prop": "w_bow", "noise": 5.0,
		"light": [], "heavy": {}, "feel": "Manual aim. Arrows drop, and cover is cover."},
	"staff": {"name": "Ashen Staff", "price": 280, "dmg": 13.0, "reach": 20.0, "su": .36, "ac": 0.0, "re": .30, "hands": 2, "prop": "w_staff", "noise": 6.0, "secret": true,
		"light": [], "heavy": {}, "feel": "Throws bolts that cost nothing and give back MP."},
	"practice": {"name": "Bound Practice Sword", "price": 0, "dmg": 9.0, "reach": 1.8, "su": .22, "ac": .18, "re": .32, "hands": 1, "prop": "w_sword", "noise": 7.0,
		"light": [{"clip": "SlashH_R2L", "shape": "arc", "a0": 70, "a1": -70}, {"clip": "SlashH_L2R", "shape": "arc", "a0": -70, "a1": 70}], "heavy": {"clip": "Slash1", "shape": "chop", "a0": 24, "a1": -24}, "feel": "Blunt, free and better than nothing."},
}
const WEAPON_ORDER := ["sword", "hammer", "axe", "spear", "bow"]
const HEAVY := {"dmg": 1.65, "su": 1.6, "re": 1.4}
## Staff attacks are casts. Heavy bursts on impact.
const CASTS := {
	"light": {"name": "Bolt", "dmg": 13.0, "su": .36, "re": .30, "vel": 27.0, "range": 20.0, "spell": "arcane", "col": Color(.5, .8, 1), "clip": "ThrowR"},
	"heavy": {"name": "Burst", "dmg": 26.0, "su": .72, "re": .50, "vel": 20.0, "range": 20.0, "spell": "arcane", "col": Color(.5, .8, 1), "splash": 1.8, "mp": 5, "clip": "ThrowR"},
}
const SWAP_TIME := .45

const ITEMS := {
	"shield": {"name": "Kite Shield", "slot": "off", "price": 160, "desc": "Widens your timed block from 110° to 150°. Sword or axe only."},
	"head": {"name": "Iron Helm", "slot": "head", "price": 80, "armor": 2}, "chest": {"name": "Plate Cuirass", "slot": "chest", "price": 180, "armor": 5},
	"legs": {"name": "Leather Greaves", "slot": "legs", "price": 120, "armor": 3}, "boots": {"name": "Hobnail Boots", "slot": "boots", "price": 70, "armor": 2},
	"ring_keen": {"name": "Notched Ring", "slot": "acc", "price": 0, "desc": "+4% damage.", "dmg_pct": .04}, "ring_hale": {"name": "Prisoner's Band", "slot": "acc", "price": 0, "desc": "+12 maximum HP.", "hp": 12},
	"charm_wit": {"name": "Ash Charm", "slot": "acc", "price": 0, "desc": "+10 maximum MP.", "mp": 10}, "charm_swift": {"name": "Watch Whistle", "slot": "acc", "price": 0, "desc": "+3% movement speed.", "move": .03},
	# won from Wardens, one of each. "rule" is read where the thing it changes happens
	"coat": {"name": "Coat of the Forty", "slot": "chest", "price": 0, "armor": 5, "rule": "coat", "desc": "+5 armor. The first blow you take in each room is halved."},
	"bulwark": {"name": "The Thrown Shield", "slot": "off", "price": 0, "rule": "bulwark", "desc": "A shield. Whatever strikes your timed block takes 12 damage."},
	"cinder_ring": {"name": "Cinder Ring", "slot": "acc", "price": 0, "rule": "cinder", "desc": "Every fourth hit sets the enemy alight."},
	"thread": {"name": "Mending Thread", "slot": "acc", "price": 0, "rule": "thread", "desc": "Each enemy you defeat closes 4 HP of your wounds."},
	"belt": {"name": "Belt of the Highest", "slot": "acc", "price": 0, "rule": "belt", "desc": "Below half health, +12% attack speed."},
	"spare_key": {"name": "The Spare Key", "slot": "acc", "price": 0, "rule": "key", "desc": "Chests hold half as much gold again."},
	"cushion": {"name": "The Sitter's Cushion", "slot": "acc", "price": 0, "rule": "cushion", "desc": "Stand still out of a fight, and your wounds close by themselves, up to half your health."},
	"apron": {"name": "The Carver's Apron", "slot": "chest", "price": 0, "armor": 5, "rule": "apron", "desc": "+5 armor. Fire hurts you half as much."},
	"clapper": {"name": "The Bell's Tongue", "slot": "acc", "price": 0, "rule": "clapper", "desc": "For two seconds after you block a blow, yours do 25% more."},
	"blindfold": {"name": "The Marksman's Blindfold", "slot": "acc", "price": 0, "rule": "blindfold", "desc": "For a second and a half after a roll, your blows do 15% more."},
	"last_wick": {"name": "The Last Wick", "slot": "acc", "price": 0, "rule": "wick", "desc": "Potions restore a quarter more."},
	"epaulette": {"name": "The Captain's Shoulder", "slot": "acc", "price": 0, "rule": "epaulette", "desc": "With two or more enemies close to you, you take 12% less."},
	"slippers": {"name": "Ward Slippers", "slot": "boots", "price": 0, "armor": 2, "rule": "slippers", "desc": "+2 armor. You make half the noise."},
	"signet": {"name": "The Castellan's Signet", "slot": "acc", "price": 0, "rule": "signet", "desc": "Everything you learn in the Tower is worth a tenth more XP."},
	"tamsin_knot": {"name": "Tamsin's Knot", "slot": "acc", "price": 0, "rule": "knot", "hp": 8, "desc": "+8 maximum HP. Once per climb, a killing blow leaves you at 1 HP. It stains the climb."},
}
const POTIONS := {
	"health": {"name": "Health Potion", "price": 70, "hp": 40.0, "desc": "Restores 40 HP."}, "mana": {"name": "Mana Potion", "price": 50, "mp": 30.0, "desc": "Restores 30 MP."},
	"full": {"name": "Full Recovery", "price": 220, "hp": 99999.0, "mp": 99999.0, "desc": "Restores all HP and MP."},
}
## Eaten in town, felt for the whole of the next climb. One at a time.
const MEALS := {
	"loaf": {"name": "Honey Loaf", "price": 20, "hp": 8, "desc": "+8 maximum HP on your next climb.", "at": "bakery"},
	"bun": {"name": "Cinnamon Knot", "price": 25, "move": .03, "desc": "+3% movement on your next climb.", "at": "bakery"},
	"stew": {"name": "Lamplighter's Stew", "price": 45, "hp": 16, "desc": "+16 maximum HP on your next climb.", "at": "inn"},
	"pie": {"name": "Mason's Pie", "price": 45, "armor": 8, "desc": "+8 armor on your next climb.", "at": "inn"},
	"tea": {"name": "Starflower Tea", "price": 35, "mp": 14, "desc": "+14 maximum MP on your next climb.", "at": "inn"},
	"chowder": {"name": "Grandmother's Chowder", "price": 65, "hp": 20, "desc": "+20 maximum HP on your next climb. It is the same soup.", "at": "tw_inn"},
	"eelpie": {"name": "Eel Pie", "price": 60, "armor": 10, "desc": "+10 armor on your next climb.", "at": "tw_inn"},
	"kelp": {"name": "Kelp Broth", "price": 55, "mp": 18, "desc": "+18 maximum MP on your next climb.", "at": "tw_inn"},
	"hotpot": {"name": "Miner's Hotpot", "price": 85, "hp": 24, "desc": "+24 maximum HP on your next climb. Hot, and brown.", "at": "hc_inn"},
	"oatcake": {"name": "Slate Oatcake", "price": 75, "armor": 12, "desc": "+12 armor on your next climb. It is not really slate.", "at": "hc_inn"},
	"spruce": {"name": "Spruce Tea", "price": 60, "move": .04, "desc": "+4% movement on your next climb.", "at": "hc_inn"},
}
const STORES := {
	"mara": {"name": "Mara's Stores", "sub": "A little of everything. Prices are fixed, and she writes every sale into the book.", "w": true, "a": true, "p": true},
	"smith": {"name": "The Cinder Anvil", "sub": "Brannoch Vey, blacksmith. Weapons made, mended and argued about.", "w": true},
	"armor": {"name": "Hale and Daughter", "sub": "Shields, helms and plate, fitted while you wait.", "a": true},
	"potion": {"name": "The Green Bottle", "sub": "Odile's potions. She asks that you bring the bottles back. Nobody has yet.", "p": true},
	"bakery": {"name": "Pell's Bakery", "sub": "A good breakfast lasts one whole climb.", "m": true},
	"inn": {"name": "The Last Lantern", "sub": "Hot food for the road up. One meal holds you for one climb.", "m": true},
	"tw_potion": {"name": "The Low Water Bottle", "sub": "Merrin Vane's potions. She does not ask for the bottles back. She has plenty.", "p": true},
	"tw_smith": {"name": "Hook and Hammer", "sub": "Jorun Keel, hooksmith. Everything on the wall has been wiped.", "w": true, "a": true},
	"tw_inn": {"name": "The Standing Herring", "sub": "Bess Crane's kitchen. One meal holds you for one climb.", "m": true},
	"hc_smith": {"name": "The Long Fire", "sub": "Brida Stannic's forge. It has not gone out in a hundred and sixty years.", "w": true},
	"hc_armor": {"name": "Pyne's Coats", "sub": "Garrick Pyne sells coats. Some of them are made of iron.", "a": true, "p": true},
	"hc_inn": {"name": "The Eighty-Six", "sub": "Elsbeth Marl's soup kitchen. She has already counted you.", "m": true},
}
## Spoken by the Tower when a mode is chosen at the gate. Hell says nothing, because nobody was meant to ask.
const WATCH_LINE := {"Easy": "The Drowsy Watch. They sleep on duty, and they scare easily.", "Normal": "The Morning Watch. Shields, blades, and one that wants your purse.", "Hard": "The Hunting Party. Arrows from above, fire from behind.", "Nightmare": "The Choir. A horn, a hymn, and wounds that close. Stop the singing first."}
const POTION_ORDER := ["health", "mana", "full"]
const SLOTS := ["main", "alt", "off", "head", "chest", "legs", "boots", "acc1", "acc2"]
const SLOT_NAMES := {"main": "Main hand", "alt": "Prepared", "off": "Off hand", "head": "Head", "chest": "Chest", "legs": "Legs", "boots": "Boots", "acc1": "Accessory", "acc2": "Accessory"}

## Ten is an ordinary person. A class starts above it in some things and below it in others.
const ATTR_MID := 10
const ATTRS := {
	"vit": ["Vitality", "+5 maximum HP"], "str": ["Strength", "+2% melee damage"], "dex": ["Dexterity", "+2% bow, +1% sword and spear damage"],
	"int": ["Intelligence", "+4 maximum MP, +2% spell damage, magical defense"], "agi": ["Agility", "+0.6% movement and attack speed"], "def": ["Defense", "+4 armor, less physical damage"],
}

## Enemy attacks: su/ac/re, dmg, reach, shape, clip, parry, block, step = forward travel during startup+active
const EN := {
	"weak": {"name": "Watchman", "hp": 30.0, "xp": 10, "gold": 5, "walk": 1.6, "run": 4.6, "h": 1.42, "r": .36, "range": 1.3, "react": 1.0,
		"moves": {
			"quick": {"dmg": 8, "reach": 1.5, "su": .35, "ac": .15, "re": .50, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L"},
			"heavy": {"dmg": 13, "reach": 1.7, "su": .70, "ac": .20, "re": .80, "shape": "chop", "a0": 28, "a1": -28, "clip": "Slash1"},
			"lunge": {"dmg": 10, "reach": 2.5, "su": .50, "ac": .18, "re": .70, "shape": "thrust", "clip": "Stab1", "parry": false, "step": 1.2, "min": 1.7, "max": 3.0},
			"smash": {"dmg": 16, "reach": 1.8, "su": .90, "ac": .20, "re": 1.20, "shape": "chop", "a0": 28, "a1": -28, "clip": "HeavyRelease", "parry": false, "low": true}}},
	"goblin": {"name": "Goblin", "hp": 50.0, "xp": 20, "gold": 10, "walk": 1.8, "run": 5.4, "h": 1.56, "r": .38, "range": 1.4, "circles": .5, "guards": .12,
		"moves": {
			"quick": {"dmg": 10, "reach": 1.6, "su": .35, "ac": .15, "re": .45, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L"},
			"heavy": {"dmg": 16, "reach": 1.8, "su": .70, "ac": .20, "re": .75, "shape": "arc", "a0": 80, "a1": -80, "clip": "Slash2"},
			"advance": {"dmg": 12, "reach": 1.8, "su": .50, "ac": .18, "re": .60, "shape": "arc", "a0": 60, "a1": -60, "clip": "SprintAttack1", "step": 1.7, "min": 1.8, "max": 3.6},
			"double": {"dmg": 8, "reach": 1.7, "su": .40, "ac": .15, "re": .20, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L", "next": "double2"},
			"double2": {"dmg": 10, "reach": 1.7, "su": .35, "ac": .15, "re": .70, "shape": "arc", "a0": -60, "a1": 60, "clip": "SlashH_L2R", "chain": true},
			"overhead": {"dmg": 20, "reach": 1.9, "su": .90, "ac": .20, "re": 1.10, "shape": "chop", "a0": 26, "a1": -26, "clip": "Heavy1"}}},
	"warrior": {"name": "Goblin Warrior", "hp": 90.0, "xp": 35, "gold": 18, "walk": 1.5, "run": 4.4, "h": 1.72, "r": .42, "range": 1.5, "shield": true, "turn": 150.0,
		"moves": {
			"bash": {"dmg": 12, "reach": 1.5, "su": .45, "ac": .15, "re": .60, "shape": "thrust", "clip": "ShieldBash", "parry": false, "step": .7},
			"cleave": {"dmg": 18, "reach": 1.9, "su": .65, "ac": .20, "re": .75, "shape": "arc", "a0": 85, "a1": -85, "clip": "Slash2"},
			"thrust": {"dmg": 15, "reach": 2.2, "su": .50, "ac": .18, "re": .65, "shape": "thrust", "clip": "Stab1", "step": .6, "min": 1.6, "max": 2.9},
			"chop": {"dmg": 24, "reach": 1.9, "su": .95, "su_max": 1.25, "ac": .20, "re": 1.0, "shape": "chop", "a0": 26, "a1": -26, "clip": "Heavy1"},
			"retaliate": {"dmg": 16, "reach": 1.8, "su": .40, "ac": .15, "re": .70, "shape": "arc", "a0": -70, "a1": 70, "clip": "SlashH_L2R", "only": "counter"}}},
	"archer": {"name": "Goblin Archer", "hp": 70.0, "xp": 30, "gold": 15, "walk": 1.7, "run": 5.2, "h": 1.56, "r": .38, "range": 11.0, "ranged": true,
		"moves": {
			"quick": {"dmg": 9, "su": .45, "ac": .02, "re": .60, "arrow": 24.0, "clip": "BowShoot"},
			"aimed": {"dmg": 18, "su": .90, "ac": .02, "re": .80, "arrow": 32.0, "clip": "BowShoot"},
			"double": {"dmg": 8, "su": .60, "ac": .02, "re": .10, "arrow": 26.0, "clip": "BowShoot", "next": "double2"},
			"double2": {"dmg": 8, "su": .40, "ac": .02, "re": .90, "arrow": 26.0, "clip": "BowShoot", "chain": true},
			"retreat": {"dmg": 10, "su": .55, "ac": .02, "re": .70, "arrow": 24.0, "clip": "BowShoot", "step": -2.0, "max": 5.0},
			"precision": {"dmg": 22, "su": 1.5, "ac": .02, "re": 1.1, "arrow": 40.0, "clip": "BowShoot", "min": 7.0},
			"dagger": {"dmg": 8, "reach": 1.4, "su": .40, "ac": .15, "re": .70, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L", "max": 1.6}}},
	"shaman": {"name": "Goblin Shaman", "hp": 70.0, "xp": 40, "gold": 25, "walk": 1.5, "run": 4.2, "h": 1.5, "r": .38, "range": 9.0, "ranged": true,
		"moves": {
			"bolt": {"dmg": 12, "su": .60, "ac": .05, "re": .70, "arrow": 15.0, "bolt": true, "clip": "ThrowR"},
			"pool": {"dmg": 0, "su": .90, "ac": .05, "re": .80, "zone": "poison", "zr": 2.2, "life": 5.0, "clip": "ThrowR", "min": 3.0},
			"sigil": {"dmg": 0, "su": .80, "ac": .05, "re": .80, "zone": "slow", "zr": 2.4, "life": 5.0, "clip": "ThrowR", "min": 3.0},
			"burst": {"dmg": 20, "reach": 3.0, "su": 1.2, "ac": .20, "re": 1.2, "shape": "ring", "clip": "HeavyRelease", "parry": false, "max": 3.2},
			"heal": {"dmg": 0, "su": 1.4, "ac": .05, "re": .6, "heal": 15.0, "cd": 15.0, "clip": "ThrowR", "only": "heal"}}},
	"brute": {"name": "Kitchen Brute", "hp": 120.0, "xp": 50, "gold": 28, "walk": 1.3, "run": 3.7, "h": 1.95, "r": .5, "range": 1.8, "turn": 170.0, "react": 1.2,
		"moves": {
			"swat": {"dmg": 16, "reach": 2.1, "su": .60, "ac": .20, "re": .85, "shape": "arc", "a0": 80, "a1": -80, "clip": "Slash2"},
			"crush": {"dmg": 28, "reach": 2.3, "su": 1.05, "ac": .20, "re": 1.30, "shape": "chop", "a0": 28, "a1": -28, "clip": "Heavy1"},
			"slam": {"dmg": 24, "reach": 3.0, "su": 1.20, "ac": .20, "re": 1.50, "shape": "ring", "clip": "HeavyRelease", "parry": false, "max": 2.8},
			"charge": {"dmg": 18, "reach": 2.0, "su": .80, "ac": .28, "re": 1.10, "shape": "thrust", "clip": "ShieldBash", "parry": false, "step": 3.6, "min": 2.8, "max": 5.6}}},
	"cooper": {"name": "Cellar Cooper", "hp": 115.0, "xp": 55, "gold": 30, "walk": 1.3, "run": 3.5, "h": 1.95, "r": .5, "range": 1.9, "turn": 190.0, "react": 1.2, "tip": "Stand so that a friend of its is behind you when it rolls one.",
		"moves": {
			"swat": {"dmg": 15, "reach": 2.1, "su": .62, "ac": .20, "re": .90, "shape": "arc", "a0": 80, "a1": -80, "clip": "Slash2"},
			"crush": {"dmg": 25, "reach": 2.2, "su": 1.05, "ac": .20, "re": 1.30, "shape": "chop", "a0": 28, "a1": -28, "clip": "Heavy1"},
			"cask": {"dmg": 14, "su": .95, "ac": .05, "re": 1.0, "cask": true, "clip": "HeavyRelease", "parry": false, "min": 3.2, "max": 15.0, "every": 4.0}}},
	"stalker": {"name": "Stalker", "hp": 45.0, "xp": 30, "gold": 16, "walk": 2.0, "run": 6.0, "h": 1.6, "r": .36, "range": 1.9, "circles": .8, "react": .8,
		"moves": {
			"jab": {"dmg": 9, "reach": 2.4, "su": .36, "ac": .14, "re": .45, "shape": "thrust", "clip": "Stab1"},
			"lunge": {"dmg": 14, "reach": 2.7, "su": .55, "ac": .18, "re": .85, "shape": "thrust", "clip": "Stab1", "step": 2.4, "min": 2.4, "max": 5.0},
			"sweep": {"dmg": 11, "reach": 2.2, "su": .50, "ac": .18, "re": .55, "shape": "arc", "a0": 80, "a1": -80, "clip": "SlashH_R2L"},
			"twin": {"dmg": 8, "reach": 2.3, "su": .38, "ac": .13, "re": .18, "shape": "thrust", "clip": "Stab1", "next": "twin2"},
			"twin2": {"dmg": 11, "reach": 2.5, "su": .35, "ac": .14, "re": .85, "shape": "thrust", "clip": "Stab1", "step": .8, "chain": true}}},
	# ---- each of these asks a question the others do not
	"bomber": {"name": "Powder Goblin", "hp": 45.0, "xp": 28, "gold": 16, "walk": 1.6, "run": 4.8, "h": 1.5, "r": .38, "range": 9.0, "ranged": true, "tip": "Hit the pot before the fuse ends, and it is yours.",
		"moves": {
			"lob": {"dmg": 18, "su": .85, "ac": .05, "re": 1.1, "pot": true, "clip": "ThrowR", "parry": false, "min": 3.4, "max": 15.0},
			"drop": {"dmg": 18, "su": .55, "ac": .05, "re": .80, "pot": true, "near": true, "clip": "ThrowR", "parry": false, "step": -2.6, "max": 3.4},
			"slap": {"dmg": 6, "reach": 1.4, "su": .40, "ac": .15, "re": .70, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L", "max": 1.5}}},
	"horn": {"name": "Hornblower", "hp": 40.0, "xp": 30, "gold": 18, "walk": 1.7, "run": 5.0, "h": 1.52, "r": .38, "range": 10.0, "ranged": true, "react": .7, "tip": "Any wound stops the horn. Reach it first.",
		"moves": {
			"horn": {"dmg": 0, "su": 2.2, "ac": .05, "re": .8, "horn": true, "clip": "ThrowR", "only": "horn"},
			"stab": {"dmg": 7, "reach": 1.5, "su": .40, "ac": .15, "re": .70, "shape": "thrust", "clip": "Stab1", "max": 1.7}}},
	"thief": {"name": "Cutpurse", "hp": 30.0, "xp": 22, "gold": 0, "walk": 2.0, "run": 6.1, "h": 1.40, "r": .34, "range": 1.2, "react": .6, "circles": .9, "tip": "It wants your gold, then the way out.",
		"moves": {
			"snatch": {"dmg": 4, "reach": 1.6, "su": .42, "ac": .15, "re": .45, "shape": "arc", "a0": 60, "a1": -60, "clip": "SlashH_R2L", "steal": true, "step": .8, "min": .0, "max": 2.4}}},
	"jailer": {"name": "The Jailer", "hp": 150.0, "xp": 90, "gold": 60, "walk": 1.2, "run": 3.6, "h": 1.98, "r": .5, "range": 2.0, "turn": 170.0, "react": 1.3, "elite": true, "tip": "Slow to turn. The chain pulls, so do not stand at its end.",
		"moves": {
			"swat": {"dmg": 15, "reach": 2.1, "su": .62, "ac": .20, "re": .90, "shape": "arc", "a0": 80, "a1": -80, "clip": "Slash2"},
			"crush": {"dmg": 26, "reach": 2.2, "su": 1.05, "ac": .20, "re": 1.30, "shape": "chop", "a0": 28, "a1": -28, "clip": "Heavy1"},
			"chain": {"dmg": 8, "reach": 5.5, "su": .85, "ac": .16, "re": .75, "shape": "thrust", "clip": "Stab1", "pull": true, "min": 3.0, "max": 5.6},
			"slam": {"dmg": 22, "reach": 3.0, "su": 1.20, "ac": .20, "re": 1.50, "shape": "ring", "clip": "HeavyRelease", "parry": false, "max": 2.8}}},
	"duelist": {"name": "The Old Blade", "hp": 130.0, "xp": 80, "gold": 50, "walk": 1.5, "run": 4.6, "h": 1.80, "r": .40, "range": 1.8, "react": 1.0, "elite": true, "circles": .8, "tip": "When the blade is raised and shining, wait.",
		"moves": {
			"cut": {"dmg": 14, "reach": 2.0, "su": .42, "ac": .15, "re": .50, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L"},
			"pair": {"dmg": 11, "reach": 2.0, "su": .42, "ac": .15, "re": .20, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L", "next": "pair2"},
			"pair2": {"dmg": 14, "reach": 2.0, "su": .38, "ac": .15, "re": .85, "shape": "arc", "a0": -65, "a1": 65, "clip": "SlashH_L2R", "chain": true},
			"heel": {"dmg": 24, "reach": 2.1, "su": .95, "su_max": 1.25, "ac": .18, "re": 1.10, "shape": "chop", "a0": 26, "a1": -26, "clip": "Heavy1"},
			"lunge": {"dmg": 18, "reach": 2.3, "su": .60, "ac": .18, "re": .95, "shape": "thrust", "clip": "Stab1", "parry": false, "step": 2.4, "min": 2.4, "max": 4.8},
			"stance": {"dmg": 0, "su": .35, "ac": 1.25, "re": .55, "stance": true, "clip": "Guarding", "max": 3.2},
			"riposte": {"dmg": 20, "reach": 2.2, "su": .36, "ac": .15, "re": .75, "shape": "arc", "a0": -70, "a1": 70, "clip": "SlashH_L2R", "only": "riposte"}}},
	"castellan": {"name": "Castellan", "hp": 300.0, "xp": 0, "gold": 0, "walk": 1.8, "run": 4.8, "h": 2.05, "r": .5, "range": 2.1,
		"moves": {
			"sweep": {"dmg": 17, "reach": 2.4, "su": .50, "ac": .18, "re": .60, "shape": "arc", "a0": 85, "a1": -85, "clip": "Slash2", "next": "back"},
			"back": {"dmg": 15, "reach": 2.4, "su": .42, "ac": .16, "re": .80, "shape": "arc", "a0": -80, "a1": 80, "clip": "SlashH_L2R", "chain": true},
			"judge": {"dmg": 27, "reach": 2.5, "su": .95, "su_max": 1.35, "ac": .20, "re": 1.05, "shape": "chop", "a0": 26, "a1": -26, "clip": "Heavy1", "tight": true},
			"advance": {"dmg": 20, "reach": 2.6, "su": .62, "ac": .20, "re": 1.0, "shape": "thrust", "clip": "Stab1", "parry": false, "step": 3.2, "min": 2.6, "max": 5.6},
			"sentence": {"dmg": 28, "reach": 4.2, "su": 1.15, "ac": .22, "re": 1.5, "shape": "ring", "clip": "HeavyRelease", "parry": false, "max": 4.0}}},
	"champion": {"name": "Goblin Champion", "hp": 300.0, "xp": 0, "gold": 0, "walk": 2.0, "run": 5.0, "h": 2.05, "r": .5, "range": 2.0, "boss": true,
		"moves": {
			"quick": {"dmg": 18, "reach": 2.2, "su": .35, "ac": .15, "re": .60, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L"},
			"heavy": {"dmg": 28, "reach": 2.5, "su": .75, "ac": .20, "re": .90, "shape": "chop", "a0": 28, "a1": -28, "clip": "Heavy1"},
			"double": {"dmg": 20, "reach": 2.2, "su": .45, "ac": .15, "re": .20, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L", "next": "double2"},
			"double2": {"dmg": 22, "reach": 2.2, "su": .35, "ac": .15, "re": .9, "shape": "arc", "a0": -65, "a1": 65, "clip": "SlashH_L2R", "chain": true},
			"lunge": {"dmg": 25, "reach": 2.4, "su": .60, "ac": .20, "re": 1.2, "shape": "thrust", "clip": "Stab1", "parry": false, "step": 3.0, "min": 2.8, "max": 5.4},
			"delayed": {"dmg": 30, "reach": 2.4, "su": 1.1, "su_max": 1.5, "ac": .20, "re": 1.1, "shape": "chop", "a0": 28, "a1": -28, "clip": "HeavyRelease", "tight": true},
			"breaker": {"dmg": 35, "reach": 5.0, "su": 1.0, "ac": .22, "re": 1.5, "shape": "ring", "clip": "HeavyRelease", "parry": false, "jump": true, "max": 5.0},
			"counter": {"dmg": 24, "reach": 2.3, "su": .40, "ac": .15, "re": .8, "shape": "arc", "a0": -70, "a1": 70, "clip": "SlashH_L2R", "only": "counter"},
			"rush": {"dmg": 12, "reach": 2.0, "su": .70, "ac": .30, "re": .15, "shape": "thrust", "clip": "ShieldBash", "parry": false, "step": 5.0, "next": "rush2", "min": 3.5, "max": 7.5},
			"rush2": {"dmg": 18, "reach": 2.3, "su": .40, "ac": .15, "re": .15, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L", "chain": true, "next": "rush3"},
			"rush3": {"dmg": 20, "reach": 2.3, "su": .40, "ac": .15, "re": .15, "shape": "arc", "a0": -65, "a1": 65, "clip": "SlashH_L2R", "chain": true, "next": "rush4"},
			"rush4": {"dmg": 40, "reach": 2.5, "su": .80, "ac": .20, "re": 1.5, "shape": "chop", "a0": 26, "a1": -26, "clip": "HeavyRelease", "chain": true}}},
}
## Boss versions share a move list and swap the numbers that make them bosses.
const BOSS := {
	"warden_easy": {"base": "goblin", "name": "The Goblin Warden", "hp": 120.0, "h": 1.78, "r": .44, "intro": "It wears a prisoner's coat, too large for it.", "teach": ["quick", "heavy", "advance", "overhead", "double"], "turnline": "The coat comes off.",
		"late": {"leap": {"dmg": 20, "reach": 3.0, "su": 1.05, "ac": .20, "re": 1.35, "shape": "ring", "clip": "HeavyRelease", "parry": false, "step": 3.4, "max": 6.0, "hop": true},
			"frenzy": {"dmg": 8, "reach": 1.9, "su": .46, "ac": .14, "re": .14, "shape": "arc", "a0": 65, "a1": -65, "clip": "SlashH_R2L", "next": "frenzy2", "step": .6},
			"frenzy2": {"dmg": 8, "reach": 1.9, "su": .34, "ac": .14, "re": .14, "shape": "arc", "a0": -65, "a1": 65, "clip": "SlashH_L2R", "chain": true, "next": "frenzy3", "step": .6},
			"frenzy3": {"dmg": 14, "reach": 1.9, "su": .55, "ac": .16, "re": 1.25, "shape": "chop", "a0": 26, "a1": -26, "clip": "Slash1", "chain": true}}},
	"warden_iron": {"base": "warrior", "name": "The Iron Warden", "hp": 160.0, "h": 1.92, "r": .48, "intro": "It has not lowered the shield in years.", "teach": ["cleave", "bash", "thrust", "chop"], "turnline": "It throws the shield away. It has remembered how to run.",
		"late": {"whirl": {"dmg": 18, "reach": 2.4, "su": .75, "ac": .34, "re": 1.10, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false, "step": 1.6},
			"charge": {"dmg": 20, "reach": 2.1, "su": .70, "ac": .26, "re": 1.20, "shape": "thrust", "clip": "SprintAttack1", "parry": false, "step": 4.2, "min": 3.0, "max": 6.6}}},
	"warden_ash": {"base": "archer", "name": "Ash Bow", "hp": 140.0, "h": 1.76, "r": .42, "intro": "It counted your steps on the way in.", "teach": ["aimed", "quick", "double", "precision"], "turnline": "It lights the arrows.",
		"late": {"rain": {"dmg": 12, "su": 1.0, "ac": .05, "re": 1.2, "rain": 5, "clip": "BowAiming", "parry": false, "min": 2.0, "max": 26.0, "every": 9.0}}},
	"warden_shaman": {"base": "shaman", "name": "The Mending Voice", "hp": 180.0, "h": 1.76, "r": .42, "intro": "It is still trying to remember a name.", "teach": ["bolt", "pool", "sigil", "burst"], "turnline": "It finds the name, and says it.",
		"late": {"wail": {"dmg": 12, "su": 1.15, "ac": .05, "re": 1.0, "wave": 9.5, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 0.0, "every": 9.0}}},
	"warden_keys": {"base": "warrior", "name": "The Keeper of Keys", "hp": 190.0, "h": 1.90, "r": .48, "intro": "Every lock in the Tower is on its belt. None of them are for you.", "teach": ["cleave", "thrust", "bash"], "turnline": "It drops the keys. Somewhere, two doors open.",
		"late": {"whirl": {"dmg": 18, "reach": 2.4, "su": .75, "ac": .34, "re": 1.10, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false, "step": 1.6}}},
	"warden_sitter": {"base": "brute", "name": "The Sitter", "hp": 200.0, "h": 2.10, "r": .54, "intro": "They said that it would only be a moment.", "teach": ["swat", "crush", "slam"], "turnline": "He remembers that he is allowed to stand up straight.",
		"late": {"stamp": {"dmg": 16, "su": 1.20, "ac": .05, "re": 1.3, "wave": 9.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 0.0, "every": 8.0}}},
	"warden_sister": {"base": "stalker", "name": "The Long Sister", "hp": 185.0, "h": 1.86, "r": .42, "intro": "She used to count the steps for him.", "teach": ["jab", "lunge", "sweep", "twin"]},
	"warden_cook": {"base": "brute", "name": "The Carver", "hp": 230.0, "h": 2.12, "r": .54, "intro": "Supper was at eight. It has been eight for a long time.", "teach": ["swat", "crush", "slam"], "turnline": "The Carver has remembered pudding.",
		"late": {"flambe": {"dmg": 18, "su": 1.15, "ac": .05, "re": 1.2, "wave": 9.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 0.0, "every": 8.0}, "carve": {"dmg": 19, "reach": 2.5, "su": .70, "ac": .32, "re": 1.05, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false, "step": 1.4}}},
	"warden_bell": {"base": "brute", "name": "The Bell Ringer", "hp": 245.0, "h": 2.08, "r": .52, "intro": "It cannot hear you beg.", "teach": ["crush", "charge", "slam"], "turnline": "He rings with his whole weight now.",
		"late": {"peal": {"dmg": 18, "su": 1.10, "ac": .05, "re": 1.2, "wave": 11.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 0.0, "every": 6.0}}},
	"warden_blind": {"base": "archer", "name": "The Blind Marksman", "hp": 215.0, "h": 1.80, "r": .42, "intro": "It put them out itself. It says the aim improved.", "teach": ["aimed", "double", "precision"], "turnline": "He stops aiming at you, and aims at where you will be.",
		"late": {"rain": {"dmg": 14, "su": 1.0, "ac": .05, "re": 1.1, "rain": 6, "clip": "BowAiming", "parry": false, "min": 2.0, "max": 26.0, "every": 8.0}}},
	"warden_candle": {"base": "shaman", "name": "The Candle Eater", "hp": 235.0, "h": 1.80, "r": .42, "intro": "Its mouth is full of wax and light.", "teach": ["bolt", "pool", "burst"], "turnline": "It swallows, and its ribs light up.",
		"late": {"flare": {"dmg": 17, "su": 1.10, "ac": .05, "re": 1.2, "wave": 9.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 0.0, "every": 8.0}, "spit": {"dmg": 11, "su": .42, "ac": .05, "re": .35, "arrow": 17.0, "bolt": true, "clip": "ThrowR"}}},
	"warden_captain": {"base": "warrior", "name": "The Broken Captain", "hp": 270.0, "h": 1.98, "r": .50, "intro": "It is still waiting for the order to stop.", "teach": ["bash", "cleave", "chop", "thrust"], "turnline": "It has forgotten the rest of the company.",
		"late": {"charge": {"dmg": 20, "reach": 2.2, "su": .72, "ac": .26, "re": 1.0, "shape": "thrust", "clip": "ShieldBash", "parry": false, "step": 3.8, "min": 2.8, "max": 6.0}, "whirl": {"dmg": 19, "reach": 2.4, "su": .72, "ac": .34, "re": 1.0, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false, "step": 1.6}}},
	"warden_quiet": {"base": "stalker", "name": "The Quiet One", "hp": 255.0, "h": 1.84, "r": .42, "intro": "You will not hear it either.", "teach": ["twin", "lunge", "sweep"], "turnline": "The ward goes dark at one end, and then at the other.",
		"late": {"rounds": {"dmg": 16, "reach": 3.0, "su": .48, "ac": .18, "re": .70, "shape": "thrust", "clip": "Stab1", "step": 3.4, "min": 2.6, "max": 6.4}, "last": {"dmg": 15, "reach": 2.3, "su": .55, "ac": .30, "re": .8, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false}}},
	"warden_castellan": {"base": "castellan", "name": "The Castellan", "hp": 340.0, "h": 2.10, "r": .52, "intro": "He stands when you enter. He was raised properly.", "teach": ["sweep", "judge", "advance", "sentence"], "turnline": "The Castellan puts down his gloves, and reads what is written there.",
		"late": {"verdict": {"dmg": 24, "su": 1.10, "ac": .05, "re": 1.2, "wave": 11.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 1.5, "every": 7.0}, "gavel": {"dmg": 22, "reach": 2.6, "su": .68, "ac": .34, "re": .95, "shape": "arc", "a0": 180, "a1": -180, "clip": "HeavySpin", "parry": false, "step": 1.8}}},
	"champion": {"base": "champion", "name": "The Goblin Champion", "hp": 300.0, "h": 2.05, "r": .5, "intro": "It climbed higher than any of them.", "teach": ["heavy", "quick", "lunge", "breaker"], "turnline": "The Champion forgets its caution.",
		"late": {"quake": {"dmg": 22, "su": 1.10, "ac": .05, "re": 1.3, "wave": 11.0, "clip": "HeavyRelease", "parry": false, "max": 26.0, "min": 2.0, "every": 8.0}}},
}

static func enemy(id: String) -> Dictionary:
	if BOSS.has(id):
		var b: Dictionary = BOSS[id]
		var d: Dictionary = EN[b.base].duplicate(true); d.merge(b, true); d["boss"] = true; d["look"] = id; d["role"] = b.base; return d
	var e: Dictionary = EN[id].duplicate(); e["look"] = id; e["role"] = id; return e

## Mastery. req: [counter id, amount]. kind: arc, chop, thrust, ring, dash, shot, buff
const SKILLS := {
	"quick_slash": {"w": "sword", "name": "Quick Slash", "req": ["contacts", 40], "cd": 5, "kind": "arc", "dmg": 25, "reach": 2.25, "su": .16, "ac": .16, "re": .26, "a0": 70, "a1": -70, "clip": "SlashH_R2L", "desc": "25 damage with a longer reach."},
	"counterstrike": {"w": "sword", "name": "Counterstrike", "req": ["perfect_parry", 15], "cd": 8, "kind": "arc", "dmg": 45, "reach": 2.0, "su": .20, "ac": .16, "re": .35, "a0": -70, "a1": 70, "clip": "SlashH_L2R", "counter": true, "desc": "45 damage. Only within 2 s of a parry."},
	"blade_rush": {"w": "sword", "name": "Blade Rush", "req": ["perfect_dodge", 25], "cd": 10, "kind": "thrust", "dmg": 35, "reach": 1.9, "su": .22, "ac": .22, "re": .40, "clip": "Stab1", "dash": 4.0, "desc": "35 damage and a dash of up to 4 m."},
	"whirlwind": {"w": "sword", "name": "Whirlwind", "req": ["kills", 50], "cd": 14, "kind": "arc", "dmg": 30, "reach": 2.0, "su": .35, "ac": .45, "re": .5, "a0": 180, "a1": -180, "clip": "HeavySpin", "max": 5, "desc": "30 damage in a full circle, up to five enemies."},
	"final_cut": {"w": "sword", "name": "Final Cut", "req": ["boss_kills", 1], "cd": 25, "kind": "chop", "dmg": 100, "reach": 2.1, "su": .95, "ac": .18, "re": .9, "a0": 20, "a1": -20, "clip": "SlashRelease", "max": 1, "desc": "100 damage to one target after a long wind-up."},
	"crushing_blow": {"w": "hammer", "name": "Crushing Blow", "req": ["contacts", 30], "cd": 7, "kind": "chop", "dmg": 75, "reach": 2.0, "su": .62, "ac": .18, "re": .7, "a0": 28, "a1": -28, "clip": "HeavyRelease", "desc": "75 damage overhead."},
	"ground_smash": {"w": "hammer", "name": "Ground Smash", "req": ["multi3", 10], "cd": 14, "kind": "ring", "dmg": 45, "reach": 4.0, "su": .7, "ac": .15, "re": .8, "clip": "HeavyRelease", "desc": "45 damage to everything within 4 m."},
	"heavy_impact": {"w": "hammer", "name": "Heavy Impact", "req": ["damage", 1000], "cd": 10, "kind": "chop", "dmg": 80, "reach": 3.0, "su": .7, "ac": .18, "re": .75, "a0": 30, "a1": -30, "clip": "Heavy1", "desc": "80 damage at up to 3 m."},
	"unbreakable": {"w": "hammer", "name": "Unbreakable", "req": ["blocks", 25], "cd": 20, "kind": "buff", "buff": "unbreakable", "dur": 4.0, "desc": "Take half damage for 4 s."},
	"earthshaker": {"w": "hammer", "name": "Earthshaker", "req": ["boss_kills", 1], "cd": 30, "kind": "ring", "dmg": 95, "reach": 5.0, "su": .95, "ac": .2, "re": 1.0, "clip": "HeavyRelease", "slow": [.3, 3.0], "desc": "95 damage within 5 m and a 30% slow for 3 s."},
	"cleave": {"w": "axe", "name": "Cleave", "req": ["multi2", 8], "cd": 7, "kind": "arc", "dmg": 45, "reach": 2.0, "su": .35, "ac": .18, "re": .45, "a0": 100, "a1": -100, "clip": "Slash2", "max": 4, "desc": "45 damage to as many as four enemies."},
	"execution": {"w": "axe", "name": "Execution", "req": ["kills", 30], "cd": 12, "kind": "chop", "dmg": 70, "reach": 1.95, "su": .6, "ac": .18, "re": .7, "a0": 24, "a1": -24, "clip": "Slash1", "execute": true, "max": 1, "desc": "70 damage, doubled on enemies below 25% HP."},
	"blood_rush": {"w": "axe", "name": "Blood Rush", "req": ["kills_noswap", 10], "cd": 20, "kind": "buff", "buff": "blood_rush", "dur": 5.0, "desc": "+25% attack speed for 5 s."},
	"axe_counter": {"w": "axe", "name": "Axe Counter", "req": ["perfect_parry", 10], "cd": 8, "kind": "arc", "dmg": 50, "reach": 1.95, "su": .25, "ac": .18, "re": .4, "a0": -90, "a1": 90, "clip": "SlashH_L2R", "counter": true, "desc": "50 damage. Only within 2 s of a parry."},
	"reapers_swing": {"w": "axe", "name": "Reaper's Swing", "req": ["kill5", 1], "cd": 25, "kind": "arc", "dmg": 70, "reach": 2.1, "su": .55, "ac": .5, "re": .7, "a0": 180, "a1": -180, "clip": "HeavySpin", "max": 6, "desc": "70 damage in a full circle, up to six enemies."},
	"piercing_thrust": {"w": "spear", "name": "Piercing Thrust", "req": ["contacts", 40], "cd": 5, "kind": "thrust", "dmg": 35, "reach": 4.0, "su": .3, "ac": .18, "re": .4, "clip": "Stab1", "desc": "35 damage along a 4 m line."},
	"long_reach": {"w": "spear", "name": "Long Reach", "req": ["tip_hits", 25], "cd": 15, "kind": "buff", "buff": "long_reach", "dur": 5.0, "desc": "+30% reach for 5 s."},
	"impaling_rush": {"w": "spear", "name": "Impaling Rush", "req": ["after_dodge", 20], "cd": 10, "kind": "thrust", "dmg": 40, "reach": 2.7, "su": .25, "ac": .22, "re": .45, "clip": "Stab1", "dash": 4.0, "desc": "40 damage and a 4 m dash."},
	"spear_wall": {"w": "spear", "name": "Spear Wall", "req": ["blocks", 20], "cd": 18, "kind": "buff", "buff": "spear_wall", "dur": 3.0, "desc": "Take 70% less damage from the front for 3 s."},
	"dragon_pierce": {"w": "spear", "name": "Dragon Pierce", "req": ["boss_weak", 10], "cd": 25, "kind": "thrust", "dmg": 90, "reach": 3.0, "su": .8, "ac": .18, "re": .8, "clip": "Stab1", "weak_mult": 2.0, "desc": "90 damage, doubled on a weak point."},
	"power_shot": {"w": "bow", "name": "Power Shot", "req": ["contacts", 25], "cd": 6, "kind": "shot", "dmg": 40, "su": .6, "re": .4, "vel": 48.0, "range": 60.0, "desc": "40 damage at twice the range."},
	"quick_shot": {"w": "bow", "name": "Quick Shot", "req": ["moving_hits", 20], "cd": 5, "kind": "shot", "dmg": 20, "su": .05, "re": .3, "vel": 36.0, "desc": "20 damage with no draw."},
	"deadeye": {"w": "bow", "name": "Deadeye", "req": ["weak_hits", 25], "cd": 12, "kind": "shot", "dmg": 50, "su": .7, "re": .45, "vel": 44.0, "weak_mult": 2.0, "desc": "50 damage, doubled on a weak point."},
	"silent_arrow": {"w": "bow", "name": "Silent Arrow", "req": ["unseen_kills", 10], "cd": 15, "kind": "shot", "dmg": 60, "su": .6, "re": .4, "vel": 38.0, "unseen": .5, "silent": true, "desc": "60 damage, +50% when undetected. Makes no sound."},
	"hunters_mark": {"w": "bow", "name": "Hunter's Mark", "req": ["weak_streak5", 1], "cd": 20, "kind": "buff", "buff": "hunters_mark", "dur": 8.0, "desc": "+20% damage for 8 s."},
	"frost_ring": {"w": "staff", "name": "Frost Ring", "req": ["contacts", 20], "cd": 12, "kind": "ring", "mp": 18, "dmg": 14, "reach": 3.4, "su": .45, "ac": .12, "re": .45, "clip": "HeavyRelease", "slow": [.5, 3.0], "spell": "frost", "desc": "18 MP. 14 damage around you and a deep slow for 3 s."},
	"arc_chain": {"w": "staff", "name": "Arc Chain", "req": ["kills", 12], "cd": 14, "kind": "chain", "mp": 20, "dmg": 24, "su": .5, "re": .45, "reach": 14.0, "spell": "shock", "desc": "20 MP. 24 damage, leaping between three enemies in sight."},
	"blink": {"w": "staff", "name": "Blink", "req": ["perfect_dodge", 8], "cd": 9, "kind": "blink", "mp": 10, "reach": 4.5, "desc": "10 MP. Step through the air, up to 4.5 m. Not through walls."},
	"ward": {"w": "staff", "name": "Ward", "req": ["blocks", 12], "cd": 20, "kind": "buff", "buff": "ward", "dur": 6.0, "mp": 14, "desc": "14 MP. The next blow within 6 s does nothing."},
	"starfall": {"w": "staff", "name": "Starfall", "req": ["boss_kills", 1], "cd": 25, "kind": "fall", "mp": 30, "dmg": 80, "reach": 3.0, "su": .8, "re": .6, "delay": .9, "spell": "arcane", "desc": "30 MP. After a breath, 80 damage where you look, 3 m wide."},
	"evasive_step": {"w": "*", "name": "Evasive Step", "req": ["perfect_dodge_all", 25], "cd": 8, "kind": "buff", "buff": "evasive_step", "dur": 8.0, "desc": "Your next roll travels 20% farther and 15% faster."},
	"ember_lance": {"w": "*", "name": "Ember Lance", "req": ["floor1", 1], "cd": 6, "kind": "shot", "mp": 12, "dmg": 22, "su": .45, "re": .45, "vel": 22.0, "spell": "burn", "desc": "12 MP. 22 damage and a burn."},
}
const PASSIVES := {
	"combat_reflexes": {"name": "Combat Reflexes", "req": ["perfect_dodge_all", 50], "desc": "+20% movement for 2 s after a Perfect Dodge."},
	"footwork1": {"name": "Improved Footwork I", "req": ["evades", 25], "desc": "+10% combat movement."},
	"rapid_recovery": {"name": "Rapid Recovery", "req": ["evades", 25], "desc": "15% shorter attack recovery."},
	"footwork2": {"name": "Improved Footwork II", "req": ["evades", 100], "desc": "+15% combat movement, replaces Footwork I."},
	"perfect_guard": {"name": "Perfect Guard", "req": ["perfect_block_all", 15], "desc": "A Perfect Block prevents all damage. 10 s cooldown."},
	"parry_training": {"name": "Parry Training", "req": ["perfect_parry_all", 10], "desc": "+0.033 s parry window."},
	"second_wind": {"name": "Second Wind", "req": ["low_finishes", 10], "desc": "Restore 15% HP on falling below 10%. 90 s cooldown."},
}

const TITLES := {
	"easy_boss": {"name": "Goblin Conqueror", "desc": "+3% damage against goblins.", "goblin": .03, "src": "Defeat the Floor 1 boss on Easy."},
	"easy_flawless": {"name": "Flawless Beginner", "desc": "+3% movement.", "move": .03, "src": "Clear Floor 1 on Easy without taking damage."},
	"normal_boss": {"name": "Goblin Breaker", "desc": "+5% physical damage against goblins.", "goblin": .05, "src": "Defeat the Floor 1 boss on Normal."},
	"normal_flawless": {"name": "Flawless Challenger", "desc": "+3% attack speed.", "aspd": .03, "src": "Clear Floor 1 on Normal without taking damage."},
	"hard_boss": {"name": "Goblin Marksman", "desc": "+5% weak-point damage.", "weak": .05, "src": "Defeat the Floor 1 boss on Hard."},
	"hard_flawless": {"name": "Flawless Warrior", "desc": "+5% physical damage.", "dmg": .05, "src": "Clear Floor 1 on Hard without taking damage."},
	"nightmare_boss": {"name": "Nightmare Survivor", "desc": "+5% status resistance.", "res": .05, "src": "Defeat the Floor 1 boss on Nightmare."},
	"nightmare_flawless": {"name": "Nightmare Conqueror", "desc": "+5% status resistance, +5% weak-point damage.", "res": .05, "weak": .05, "src": "Clear Floor 1 on Nightmare without taking damage."},
	# earned by how you climb. Deeds.LIST says when
	"between_arrows": {"name": "Between Arrows", "desc": "Traps wound you 10% less.", "trap": .10, "src": "Cross the Arrow Walk without being hit."},
	"opener": {"name": "Opener of Doors", "desc": "+8 maximum HP.", "hp": 8, "src": "Let someone out of the cells."},
	"light_fingers": {"name": "Light Fingers", "desc": "+15% gold from the Tower. People will know.", "gold": .15, "src": "", "secret": true},
	"worthy": {"name": "The Worthy", "desc": "+3% damage.", "dmg": .03, "src": "Win a duel in the Tower."},
	"gilded": {"name": "The Gilded", "desc": "+5% gold from the Tower, +2% movement.", "gold": .05, "move": .02, "src": "Catch the golden goblin three times in one climb."},
	"thief_taker": {"name": "Thief-Taker", "desc": "+8% gold from the Tower.", "gold": .08, "src": "Catch a Cutpurse."},
	"hurried": {"name": "The Hurried", "desc": "+2% movement.", "move": .02, "src": "Clear Floor 1 in under five minutes."},
	"dry_throat": {"name": "Dry Throat", "desc": "+10 maximum HP.", "hp": 10, "src": "Clear Floor 1 without a potion or the spring."},
	"bare_skin": {"name": "Bare-Skinned", "desc": "+3% movement, +2% attack speed.", "move": .03, "aspd": .02, "src": "Clear Floor 1 without armor, on Normal or harder."},
	"four_rings": {"name": "Of the Four Rings", "desc": "+4% damage, +6 maximum HP.", "dmg": .04, "hp": 6, "src": "Defeat all four Wardens of Floor 1."},
	"answered_door": {"name": "Who Answered", "desc": "+6% damage, +5% status resistance.", "dmg": .06, "res": .05, "src": "", "secret": true},
	"frequent_faller": {"name": "Frequent Faller", "desc": "+6 maximum HP.", "hp": 6, "src": "Fall ten times."},
	"answerer": {"name": "Last Word", "desc": "+6% weak-point damage.", "weak": .06, "src": "Parry a Warden five times in one fight."},
	"ring_dancer": {"name": "Ring Dancer", "desc": "+3% attack speed.", "aspd": .03, "src": "Defeat a Warden without being touched."},
	"sender": {"name": "Return to Sender", "desc": "+3% damage against goblins, +5% status resistance.", "goblin": .03, "res": .05, "src": "Turn a firepot on the ones who threw it."},
	"merciful": {"name": "The Merciful", "desc": "+10 maximum MP.", "mp": 10, "src": "Spare something that has stopped fighting."},
	"goblin_bane": {"name": "Goblin Bane", "desc": "+4% damage against goblins.", "goblin": .04, "src": "Defeat 100 enemies."},
	"story_they_tell": {"name": "A Story They Tell", "desc": "+5% damage, +3% movement.", "dmg": .05, "move": .03, "src": "Defeat 1,000 enemies."},
	"many_hands": {"name": "Many Hands", "desc": "+3% attack speed, +3% weak-point damage.", "aspd": .03, "weak": .03, "src": "Defeat a Warden with five different weapons."},
	"student": {"name": "Good Student", "desc": "+4% weak-point damage.", "weak": .04, "src": "Learn every move of three kinds of goblin."},
	"wallwalker": {"name": "Wallwalker", "desc": "+2% movement.", "move": .02, "src": "Walk the whole of the city wall."},
	"barrels_enemy": {"name": "Enemy of Barrels", "desc": "+2% damage.", "dmg": .02, "src": "Break 25 things in town."},
	"neighbour": {"name": "Good Neighbour", "desc": "+5% gold from the Tower.", "gold": .05, "src": "Speak with 20 people."},
	"known": {"name": "Known to the Watch", "desc": "+3% status resistance.", "res": .03, "src": "Give the guards a reason five times."},
	"cellar_rat": {"name": "Cellar Rat", "desc": "Traps wound you 5% less, +3% damage.", "trap": .05, "dmg": .03, "src": "Clear Floor 2."},
	"soft_shoes": {"name": "Soft Shoes", "desc": "+2% movement, +3% weak-point damage.", "move": .02, "weak": .03, "src": "Let the Cold Store sleep."},
	"well_behaved": {"name": "Well Behaved", "desc": "+3% movement, +2% weak-point damage.", "move": .03, "weak": .02, "src": "Be quiet enough for the Quiet One."},
	"of_the_tenth": {"name": "Of the Tenth", "desc": "+4% gold, +3% weak-point damage.", "gold": .04, "weak": .03, "src": "Clear Floor 10."},
}

## Marks: what the Tower writes on you while it hurts you. Earned by living through things, kept through death.
## need: points for level 1; level n needs need * n^1.6. val: effect per level.
const MARK_MAX := 10
const MARKS := {
	"thorn": {"name": "Trapwise", "how": "Be wounded by traps", "need": 36.0, "val": .03, "desc": "Traps wound you %d%% less."},
	"blood": {"name": "Bitter Blood", "how": "Endure poison and burning", "need": 14.0, "val": .03, "desc": "Poison and burns pass %d%% sooner."},
	"hide": {"name": "Weathered", "how": "Take blows and stay standing", "need": 160.0, "val": .01, "desc": "Blows wound you %d%% less."},
	"brink": {"name": "Unfinished", "how": "Land hits while below a quarter of your health", "need": 6.0, "val": .02, "desc": "Below a quarter health, you hit %d%% harder."},
	"hush": {"name": "Softstep", "how": "Strike enemies that never saw you", "need": 2.0, "val": .03, "desc": "Your steps and swings carry %d%% less far."},
	"answer": {"name": "The Answer", "how": "Parry", "need": 8.0, "val": .10, "desc": "Perfect defenses return %d%% more MP."},
	"grave": {"name": "Acquainted", "how": "Die", "need": 1.0, "val": 2.0, "desc": "+%d maximum HP. You have met before."},
}
static func mark_level(id: String, pts: float) -> int:
	var n := 0
	while n < MARK_MAX and pts >= mark_need(id, n + 1): n += 1
	return n
static func mark_need(id: String, lv: int) -> float: return MARKS[id].need * pow(lv, 1.6)

const STATUS := {"poison": {"pct": .02, "dur": 5.0, "col": Color(.45, .8, .25)}, "burn": {"pct": .03, "dur": 4.0, "col": Color(1, .5, .15)}, "slow": {"slow": .35, "dur": 1.0, "col": Color(.5, .6, .9)}, "slow30": {"slow": .30, "dur": 3.0, "col": Color(.5, .6, .9)}}

static func xp_to_next(level: int) -> int: return 100 + 50 * (level - 1)
