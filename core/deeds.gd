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
	# ---- Floor 3
	"f3_in": {"g": 1, "name": "Up, Then", "how": "Set foot on Floor 3."},
	"f3_clear": {"g": 1, "name": "Every Third Step", "how": "Clear Floor 3 on any difficulty."},
	"balanced": {"g": 1, "name": "Five", "how": "Open a gate on the Long Stair by weight alone."},
	"skittles": {"g": 1, "name": "Skittles", "how": "Knock down two at once with one stone."},
	"let_sitter": {"g": 1, "name": "Only a Moment", "how": "Let somebody else hold it."},
	# ---- Floors 4 to 10
	"f4_in": {"g": 1, "name": "Mind the Ovens", "how": "Set foot on Floor 4."},
	"f4_clear": {"g": 1, "name": "Compliments to Nobody", "how": "Clear Floor 4 on any difficulty."},
	"well_done": {"g": 1, "name": "Well Done", "how": "Let an oven finish a fight for you."},
	"supper": {"g": 1, "name": "Supper Is Served", "how": "Give the Scullery what it is waiting for."},
	"let_carver": {"g": 1, "name": "Past Eight", "how": "Let the Carver finish its shift."},
	"f5_in": {"g": 1, "name": "Ears", "how": "Set foot on Floor 5."},
	"f5_clear": {"g": 1, "name": "Halfway to the Castellan", "how": "Clear Floor 5 on any difficulty."},
	"braced": {"g": 1, "name": "Still Standing", "how": "Keep your feet through five tolls on one climb."},
	"enough": {"g": 1, "name": "Enough Is Enough", "how": "Ring until nobody wants to fight."},
	"let_ringer": {"g": 1, "name": "The Kindest Thing", "how": "Give the Bell Ringer some quiet."},
	"f6_in": {"g": 1, "name": "Hands Out in Front", "how": "Set foot on Floor 6."},
	"f6_clear": {"g": 1, "name": "Seen Through", "how": "Clear Floor 6 on any difficulty."},
	"morning": {"g": 1, "name": "Good Morning", "how": "Leave a room in the Gallery with no dark in it."},
	"let_marksman": {"g": 1, "name": "Warm", "how": "Show the Blind Marksman something he can feel."},
	"f7_in": {"g": 1, "name": "Please Be Seated", "how": "Set foot on Floor 7."},
	"f7_clear": {"g": 1, "name": "Nine Hundred Candles", "how": "Clear Floor 7 on any difficulty."},
	"amen": {"g": 1, "name": "Amen", "how": "End a service properly."},
	"let_eater": {"g": 1, "name": "Lights Out", "how": "Leave the Candle Eater nothing to eat."},
	"f8_in": {"g": 1, "name": "Reporting", "how": "Set foot on Floor 8."},
	"f8_clear": {"g": 1, "name": "The Line Breaks", "how": "Clear Floor 8 on any difficulty."},
	"as_you_were": {"g": 1, "name": "As You Were", "how": "Tell the soldiers what nobody told them."},
	"let_captain": {"g": 1, "name": "You May Stop Now", "how": "Deliver an order that is very late."},
	"f9_in": {"g": 1, "name": "Slippers", "how": "Set foot on Floor 9."},
	"f9_clear": {"g": 1, "name": "Discharged", "how": "Clear Floor 9 on any difficulty."},
	"let_nurse": {"g": 1, "name": "That Is Better", "how": "Be quiet enough for the Quiet One.", "title": "well_behaved"},
	"f10_in": {"g": 1, "name": "State Your Business", "how": "Set foot on Floor 10."},
	"f10_clear": {"g": 1, "name": "The Castle Below", "how": "Clear Floor 10 on any difficulty.", "title": "of_the_tenth"},
	"next": {"g": 1, "name": "Forty-Four", "how": "Wait your turn."},
	"let_castellan": {"g": 1, "name": "Not Guilty", "how": "Have somebody to speak for you, or something to read."},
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
	"student": {"g": 2, "name": "Good Student", "how": "Know every move of the Goblin Runt, the Goblin Raider and the Shield Goblin.", "title": "student"},
	# ---- the town
	"wall": {"g": 3, "name": "The Long Way Round", "how": "Walk the whole of the city wall.", "title": "wallwalker"},
	"tour": {"g": 3, "name": "Settled In", "how": "Step inside every shop on the avenue, and the castle hall."},
	"vandal": {"g": 3, "name": "Property Damage", "how": "Break 25 things that were not yours.", "tally": ["broken", 25], "title": "barrels_enemy"},
	"meals": {"g": 3, "name": "Usual Table", "how": "Eat five meals in town.", "tally": ["meals", 5]},
	"road_tidewick": {"g": 3, "name": "Downhill All the Way", "how": "Walk the south road to Tidewick."},
	"road_highcairn": {"g": 3, "name": "You Did Not Bring a Coat", "how": "Walk the west road to Highcairn."},
	"low_tide": {"g": 3, "name": "Under the Floorboards", "how": "Reach the lighthouse on foot, across the bottom of the sea."},
	"shells": {"g": 3, "name": "Good Business", "how": "Sell thirty shells to Pim Cockle."},
	"argue": {"g": 3, "name": "Your Turn", "how": "Watch the lighthouse answer the Tower, from the gallery."},
	"ore": {"g": 3, "name": "Something You Would Kick", "how": "Bring Nella Voss a piece of star iron."},
	"stone": {"g": 3, "name": "One More Stone", "how": "Add seven stones to the cairn, on seven different days."},
	"deep": {"g": 3, "name": "The Other Direction", "how": "Ride the lift to the bottom of Highcairn, and climb back out by the stairs."},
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
const RELIC := {"warden_easy": "coat", "warden_iron": "bulwark", "warden_ash": "cinder_ring", "warden_shaman": "thread", "champion": "belt", "warden_keys": "spare_key",
	"warden_sitter": "cushion", "warden_cook": "apron", "warden_bell": "clapper", "warden_blind": "blindfold", "warden_candle": "last_wick", "warden_captain": "epaulette", "warden_quiet": "slippers", "warden_castellan": "signet"}

## Tidy counts for the page. Secrets are left out of both numbers until earned.
static func counts(have: Dictionary) -> Array:
	var n := 0; var top := 0
	for id in LIST:
		if have.has(id): n += 1; top += 1
		elif not LIST[id].get("secret", false): top += 1
	return [n, top]
