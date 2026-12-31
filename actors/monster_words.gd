class_name MonsterWords
extends RefCounted
## What a climber writes down about each creature, and what the creatures shout. First drafts by the Nemotron worker, checked against the moves in core/data.gd, chosen and edited here.
const NOTES := {
	"runt": "Up to your ribs, and mostly ears. You cannot parry the stab it runs in with, so step aside.",
	"raider": "The common sort, with a cleaver and opinions. Wait out the slow overhead chop, then answer it.",
	"shield": "It lives behind that round shield. It turns slowly, so go round, and do not try to parry the shield itself.",
	"archer": "It would rather you stayed over there. Get close, and all it has left is a small knife.",
	"shaman": "It mends its friends and poisons the floor. Interrupt the long chant, and nobody is mended.",
	"bomber": "It carries fire in a pot, and is not careful. Hit the pot before the fuse ends, and it is yours.",
	"horn": "It fights with other people. Any wound stops the horn, so reach it before the call is done.",
	"thief": "All pockets. It wants your gold and then the way out, so be standing in the way out.",
	"gloom": "Pale, quick, and longer in the arm than you think. Let the lunge go past, then step in.",
	"hob_raider": "It has been taught, and it practises. It cuts on the run: hold your ground and parry.",
	"hob_soldier": "Drilled, plumed, and patient. When the shield comes forward, give ground. When the sword does, parry.",
	"hob_archer": "Calm hands. The slow, aimed shot needs room, so never give it any.",
	"bugbear": "So much fur, and no sound at all. Step back from the long lunge. It leans too far, every time.",
	"orc_raider": "It does not circle and it does not sulk. Parry the quick cut, and it looks truly surprised.",
	"orc_guard": "A wall that walks. It holds the big chop back to catch you early, so watch the arm, not the clock.",
	"orc_shaman": "The same tricks, from somebody who means them. Do not crowd it for long: the burst cannot be parried.",
	"butcher": "It came up from the kitchens with its tools. The big chop is slow. The ground slam is not for parrying.",
	"cooper": "It makes barrels, and rolls them. Stand so that a friend of its is behind you when it does.",
	"jailer": "It keeps the keys and has forgotten what for. It is slow to turn, but the chain is not. Do not stand at the end of it.",
	"troll": "Slow, sad, and heavier than the stairs. The crushing blow leaves it bent over for a good while.",
	"ogre": "It is always hungry. You cannot parry the charge or the ground slam. Be somewhere else, then come back."}
## see: it has noticed you. fall: a friend went down beside it. lose: it is nearly beaten.
const CALLS := {
	"goblin": {"see": ["There! That one!", "Half the coins are mine!", "You go first!"], "fall": ["Not my fault!", "He owed me money!", "I saw nothing!"], "lose": ["We can talk!", "I was only visiting!", "Ow! Ow! Unfair!"]},
	"hob": {"see": ["Climber. Form up.", "Hold the line."], "fall": ["Close the gap.", "Cover the flank."], "lose": ["The line holds!", "Still standing."]},
	"orc": {"see": ["Good steel. Come.", "At last, a fight."], "fall": ["He fought well.", "Take his post."], "lose": ["Good blow. Again!", "No excuses."]},
	"troll": {"see": ["Go away now.", "Leave this stone."], "fall": ["We remember him.", "Rest now, brother."], "lose": ["Let me rest.", "Enough noise."]},
	"ogre": {"see": ["Meat, or nap?", "You look tasty."], "fall": ["Who gets his dinner?", "More for me, then."], "lose": ["Not hungry now.", "My dinner hits back!"]}}
const KIN := {"runt": "goblin", "lean": "goblin", "old": "goblin", "fat": "goblin", "hob": "hob", "orc": "orc", "troll": "troll", "ogre": "ogre"}      ## the bugbear and the gloom goblin keep quiet; that is the point of them
const EVERY := 5.0                     ## seconds of quiet between two shouts, whoever shouts

## Who has held this post so far, as [name, note], from the ground up. The first sentence says what it is like; the rest, how to beat it.
static func notes(role: String, floor_: int, all := true) -> Array:
	var o := []; var from := 1
	for q: Array in People.RANGE.get(role, []):
		if from <= maxi(floor_, 1) and NOTES.has(q[1]): var s: String = NOTES[q[1]]; o.append([People.CREATURES[q[1]][2], s if all else s.left(s.find(".") + 1)])
		from = q[0] + 1
	return o
static func kin(role: String, floor_: int) -> String: return KIN.get(People.CREATURES[People.creature(role, floor_)][0], "") if People.RANGE.has(role) and role not in ["duelist", "golden"] else ""

static var _next := 0.0; static var _said := ""
## A short shout above somebody's head. It never says anything about what comes next, so it is flavour and not a warning.
static func call_out(e: Enemy, why: String, odds := 1.0) -> void:
	if e.boss or e.world == null or not e.is_inside_tree(): return
	if _next - e.world.now > EVERY: _next = 0.0      # another place, another clock
	if e.world.now < _next or randf() > odds or e.world.player == null or e.global_position.distance_to(e.world.player.global_position) > 18.0: return
	var k := kin(e.id, Game.trial_floor()); if k == "": return
	var ls: Array = CALLS[k][why].filter(func(s: String) -> bool: return s != _said); _said = ls[randi() % ls.size()]; _next = e.world.now + EVERY
	Gossip.float_over(e, _said, 1.5, .62); Sfx.at("gob_hurt", e.eye(), -16, {"goblin": 1.25, "hob": .95, "orc": .78, "troll": .6, "ogre": .55}[k])
