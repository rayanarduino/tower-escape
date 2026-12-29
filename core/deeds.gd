class_name Deeds
extends RefCounted
## Achievements, and the titles that come from how someone climbs. Kept on the profile itself, so a lost climb still counts.
##
## tally: [key, amount] is checked whenever that key grows. Entries without a tally are awarded by name.
## secret: never listed, counted or hinted at until it has been earned.

const GROUPS := ["Floor 1", "Floor 2", "The fight", "The town"]
const LIST := {
	# ---- Floor 1
	"f1_easy": {"g": 0, "name": "One Step Up", "how": "Clear Floor 1 on Easy."},
	"f1_normal": {"g": 0, "name": "Past the Shield", "how": "Clear Floor 1 on Normal."},
	"f1_hard": {"g": 0, "name": "Out of Arrows", "how": "Clear Floor 1 on Hard."},
	"f1_nightmare": {"g": 0, "name": "The Voice Stops", "how": "Clear Floor 1 on Nightmare."},
	"f1_four": {"g": 0, "name": "Four Rings", "how": "Defeat all four Wardens of Floor 1.", "title": "four_rings"},
	"f1_hell": {"g": 0, "name": "What Was Knocking", "how": "Clear Floor 1 on Hell.", "secret": true, "title": "answered_door"},
	"f1_clean": {"g": 0, "name": "Not a Mark", "how": "Clear Floor 1 without taking any damage."},
	"walk": {"g": 0, "name": "Between the Lines", "how": "Cross the Arrow Walk without being hit.", "title": "between_arrows"},
	"cells": {"g": 0, "name": "Behind the Barrels", "how": "Find the hidden cells."},
	"star": {"g": 0, "name": "Three Askings", "how": "Find what the star is guarding."},
	"freed": {"g": 0, "name": "The Open Door", "how": "Let someone out of the cells.", "title": "opener"},
	"robbed": {"g": 0, "name": "She Was Not Using It", "how": "Take what belongs to someone who cannot stop you.", "secret": true, "title": "light_fingers"},
	"jailer": {"g": 0, "name": "Keys, Please", "how": "Defeat the Jailer."},
	"duel": {"g": 0, "name": "A Proper Fight", "how": "Accept a duel in the Tower, and win it.", "title": "worthy"},
	"thief": {"g": 0, "name": "Finders, Keepers", "how": "Catch a Cutpurse before it gets away.", "title": "thief_taker"},
	"golden": {"g": 0, "name": "All That Glitters", "how": "Catch the golden goblin three times in one climb.", "title": "gilded"},
	"horn": {"g": 0, "name": "Held Breath", "how": "Stop a Hornblower before the horn sounds."},
	"bell_wave": {"g": 0, "name": "Nobody Told Them", "how": "Clear the Hall without anyone seeing you first."},
	"swift": {"g": 0, "name": "In a Hurry", "how": "Clear Floor 1 in under five minutes.", "title": "hurried"},
	"dry": {"g": 0, "name": "Dry Throat", "how": "Clear Floor 1 without a potion or the spring.", "title": "dry_throat"},
	"bare": {"g": 0, "name": "Bare Skin", "how": "Clear Floor 1 on Normal or harder with no armor and no shield.", "title": "bare_skin"},
	"thorough": {"g": 0, "name": "Nothing Left Behind", "how": "Find every secret on Floor 1."},
	# ---- Floor 2
	"f2_in": {"g": 1, "name": "Down Before Up", "how": "Set foot on Floor 2."},
	"f2_clear": {"g": 1, "name": "Every Lock", "how": "Clear Floor 2 on any difficulty.", "title": "cellar_rat"},
	"round": {"g": 1, "name": "This Round Is Yours", "how": "Open the Cooperage without a fight."},
	"keys_left": {"g": 1, "name": "Within Reach", "how": "Leave the Keeper's keys where they can be found."},
	"lullaby": {"g": 1, "name": "Let Them Sleep", "how": "Leave the Cold Store without waking anyone.", "title": "soft_shoes"},
	"casks": {"g": 1, "name": "Last Orders", "how": "Cross the Cask Run without being hit."},
	# ---- the fight
	"first_fall": {"g": 2, "name": "Everyone's First", "how": "Fall in the Tower.", "tally": ["falls", 1]},
	"ten_falls": {"g": 2, "name": "Regular Customer", "how": "Fall ten times, and go back.", "tally": ["falls", 10], "title": "frequent_faller"},
	"answers": {"g": 2, "name": "Five Answers", "how": "Parry a Warden five times in one fight.", "title": "answerer"},
	"ring_clean": {"g": 2, "name": "Dancer", "how": "Defeat a Warden without being touched in its ring.", "title": "ring_dancer"},
	"short": {"g": 2, "name": "A Short Audience", "how": "Defeat a Warden within forty-five seconds."},
	"sender": {"g": 2, "name": "Return to Sender", "how": "Kill an enemy with a firepot it did not throw at itself.", "title": "sender"},
	"stance": {"g": 2, "name": "Patience", "how": "Wait out a raised blade, then land the blow."},
	"three": {"g": 2, "name": "Three With One", "how": "Hit three enemies with a single swing."},
	"mercy": {"g": 2, "name": "Let It Go", "how": "Spare something that has stopped fighting.", "title": "merciful"},
	"hundred": {"g": 2, "name": "A Hundred Fewer", "how": "Defeat 100 enemies.", "tally": ["kills", 100], "title": "goblin_bane"},
	"thousand": {"g": 2, "name": "They Tell Stories", "how": "Defeat 1,000 enemies.", "tally": ["kills", 1000], "title": "story_they_tell"},
	"trades": {"g": 2, "name": "Five Trades", "how": "Defeat a Warden with five different weapons.", "title": "many_hands"},
	"student": {"g": 2, "name": "Good Student", "how": "Know every move of the Watchman, the Goblin and the Warrior.", "title": "student"},
	# ---- the town
	"wall": {"g": 3, "name": "The Long Way Round", "how": "Walk the whole of the city wall.", "title": "wallwalker"},
	"tour": {"g": 3, "name": "Settled In", "how": "Step inside every shop on the avenue, and the castle hall."},
	"vandal": {"g": 3, "name": "Property Damage", "how": "Break 25 things that were not yours.", "tally": ["broken", 25], "title": "barrels_enemy"},
	"meals": {"g": 3, "name": "Usual Table", "how": "Eat five meals in town.", "tally": ["meals", 5]},
	"talk": {"g": 3, "name": "Good Neighbour", "how": "Speak with 20 different people.", "title": "neighbour"},
	"watched": {"g": 3, "name": "Known to the Watch", "how": "Give the guards a reason five times.", "tally": ["warned", 5], "title": "known"},
}
const XP := 25

## What the town calls someone wearing a title. Plain names are used where there is no line.
const CALLED := {
	"between_arrows": ["They say the arrows missed you. All of them?", "You walk like someone counting."],
	"opener": ["You got Tamsin out. Drinks are on somebody else tonight.", "You opened the door. Most people walk past it."],
	"light_fingers": ["Keep your hands where I can see them.", "My purse is counted, just so you know."],
	"worthy": ["You asked it to fight fair, and it did?", "I heard you bowed first."],
	"gilded": ["You have a little gold on your chin. No. Other side."],
	"thief_taker": ["If you see my ladle in there, bring that back too."],
	"hurried": ["Slow down. The Tower is not going anywhere.", "You were gone for one kettle."],
	"dry_throat": ["Odile says you are bad for business."],
	"bare_skin": ["Hale's daughter cried, you know. With no armor at all!"],
	"four_rings": ["Four Wardens. I would have stopped at none."],
	"frequent_faller": ["Back again? You look well, considering.", "I saved your bed. I have started leaving it made."],
	"answerer": ["Is it true you hit its sword on purpose?"],
	"ring_dancer": ["Not one scratch. Turn around, let me look."],
	"sender": ["Do not catch that. Oh. It is only an apple."],
	"merciful": ["You let one live. I have been thinking about that.", "Some here will not like it. I do."],
	"goblin_bane": ["A hundred. I would not have counted.", "Do they know your name in there yet?"],
	"story_they_tell": ["I think they are more afraid of you than of the Tower."],
	"many_hands": ["Sword, axe, bow. Is there anything you cannot carry?"],
	"student": ["You study them. I suppose somebody ought to."],
	"wallwalker": ["I saw you up on the wall. All the way round!"],
	"barrels_enemy": ["Step away from the barrels.", "That pot has done nothing to you."],
	"neighbour": ["Oh, it is you! Mind the step."],
	"known": ["The Watch has a drawing of you. It is quite good."],
	"cellar_rat": ["You smell of cellars. I mean it kindly."],
	"soft_shoes": ["You startled me. Again."],
}

## Items that only a Warden drops, once each. The rule is what makes them worth wearing.
const RELIC := {"warden_easy": "coat", "warden_iron": "bulwark", "warden_ash": "cinder_ring", "warden_shaman": "thread", "champion": "belt", "warden_keys": "spare_key"}

## Tidy counts for the page. Secrets are left out of both numbers until earned.
static func counts(have: Dictionary) -> Array:
	var n := 0; var top := 0
	for id in LIST:
		if have.has(id): n += 1; top += 1
		elif not LIST[id].get("secret", false): top += 1
	return [n, top]
