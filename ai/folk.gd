class_name Folk
extends RefCounted
## The people of Aldermere who have a name, a place and an opinion. Shopkeepers and the castle stand where the shops and the castle are, see ai/crowd.gd.
## day and eve: [x, z, facing in degrees, pose]. eve "inn" means a stool at the Last Lantern. night "stay" means they do not go home.
const PEOPLE := [
	{"n": "Nan Arlen", "role": "elder", "f": true, "day": [28.0, 58.6, 25, "fold"], "eve": [28.0, 58.6, 25, "fold"]},
	{"n": "Ilka Thorn", "role": "elder", "f": true, "day": [21.0, 61.6, 20, "hips"], "eve": [21.0, 61.6, 20, "hips"]},
	{"n": "Joss Weir", "role": "folk", "f": false, "day": [-19.5, 61.5, -20, "hips"], "eve": "inn"},
	{"n": "Osric Thane", "role": "folk", "f": false, "day": [66.0, 66.0, 225, "gaze"], "eve": [66.0, 66.0, 225, "gaze"]},
	{"n": "Edda Lorn", "role": "folk", "f": true, "day": [92.0, 7.5, 180, "wave"], "eve": "inn"},
	{"n": "Ysmay Moon", "role": "folk", "f": true, "day": [-64.0, 4.6, 0, "fold"], "eve": "inn"},
	{"n": "Mistress Carrow", "role": "folk", "f": true, "day": [-70.5, 80.0, 160, "fold"], "eve": [-70.5, 80.0, 160, "fold"]},
	{"n": "Hesper Rook", "role": "guard", "f": true, "day": [-137.0, -3.4, 90, ""], "eve": [-137.0, -3.4, 90, ""], "night": "stay"},
	{"n": "Captain Holloway", "role": "guard", "f": false, "day": [-55.0, -96.5, 25, "hips"], "eve": [-55.0, -96.5, 25, "hips"], "night": "stay"},
	{"n": "Dunstan Pike, miller", "role": "folk", "f": false, "day": [70.0, -68.0, 220, "hips"], "eve": "inn"},
	{"n": "Bettany Crook", "role": "folk", "f": true, "day": [88.0, -6.0, 40, "talk"], "eve": "inn"},
	{"n": "Tobin Marl, cooper", "role": "folk", "f": false, "day": [-10.8, 64.6, 0, "hips"], "eve": "inn"},
	{"n": "Marigold Ash", "role": "folk", "f": true, "day": [7.0, 72.6, 270, "wave"], "eve": [7.0, 72.6, 270, "wave"]},
	{"n": "Odo Finnery, fishmonger", "role": "folk", "f": false, "day": [59.8, 14.0, 90, "talk"], "eve": "inn"}]
## What each of them says when there is nothing to settle. {name} is the climber.
const TALK := {
	"Nan Arlen": ["Hob was my youngest. He could never pass a wall without looking over it.", "They ought to put a bench by that Tower door. People wait there a long time.", "You have mud on your boots. Good. The clean ones worry me."],
	"Ilka Thorn": ["I have lived on this canal since it had fish.", "I do not look at the Tower. I looked at it once, and it did not do anything.", "Speak up or go away. Either is fine."],
	"Joss Weir": ["Boats are simple. They float, or you had a boat.", "Nobody ever fell in the canal and wished for a sword.", "I took a climber across once at night. Never said a word. Tipped well."],
	"Osric Thane": ["There are two hundred and twelve teeth in the great wheel. I have names for some of them.", "People look at a clock and see how late they are. I see how well it is made.", "The Tower has no clock on it. I have always thought that was rude."],
	"Edda Lorn": ["Blue ones for luck, white ones for sorry, yellow ones because they are yellow.", "I sell the most flowers on the day after a bad day.", "My father said never buy on an empty stomach. He said it about swords. It works for fish."],
	"Ysmay Moon": ["Everything in this city is held together by somebody's knots.", "Your cloak has been mended by a person in a hurry. Was it you?", "Blue takes two days. Nobody ever waits for the second day."],
	"Mistress Carrow": ["It is quiet in the orchard. I like to hear who is coming.", "He took the good coat with him. I was so cross about the coat.", "The apples fall by themselves if you leave them alone. Most things do."],
	"Hesper Rook": ["Nothing has come through this gate in six years, and I have stopped every bit of it.", "You learn a lot from a gate. Mostly that it is shut.", "The night shift is the good one. The city snores."],
	"Captain Holloway": ["I train them for the wall. The Tower takes the ones I train best.", "My brother climbed. Edric. A tanner, would you believe. He held a sword like a ladle.", "If you ever feel ready, sit down until it passes."],
	"Dunstan Pike, miller": ["The mill turns, and I stand near it. That is the trade.", "The wind comes round the Tower wrong. Always has. My grandfather put it down to manners.", "Pell buys my best flour and burns it. It is like watching a play."],
	"Bettany Crook": ["I do not gossip. I keep people informed.", "Wren Hale and Mara are not speaking, or they are, I would have to check.", "They say you came in by the south gate and looked straight up. Everyone looks straight up. That is how you lose a purse."],
	"Tobin Marl, cooper": ["A barrel is a promise with hoops on.", "People jump on them. I see you people jump on them.", "If it leaks, it was made by my cousin."],
	"Marigold Ash": ["My mother named four of us after flowers, and then there was Brian.", "The bees go all the way round the Tower, never past it. They know something, or they are bees.", "Take one. Go on. You will feel silly, and then you will not."],
	"Odo Finnery, fishmonger": ["Fresh this morning. This morning somewhere.", "The river comes in under the wall. So do the fish. The Watch has not noticed.", "You smell of goblin. I say it as a man who smells of herring."],
	"Guard Perrin, of the door": ["Dusk to dawn. In the day anyone may go in, and be it on their own head.", "I ask them what they had for supper. If they do not know, I send them home to have some."],
	"Guard Isolde, of the door": ["One of them bit the sergeant. We have agreed not to talk about it.", "It hums, at night. Not a tune. More like someone who has forgotten one."],
	"Sister Linnet, with the lamp": ["I do not stop anyone. I sit, and there is room on the bench.", "You would think that they would talk about the wish. Mostly it is about their mothers.", "Mind the hats. They are being called for."],
	"Clerk Rowan, who tests": ["A strap, a bandage and the stairs. The stairs are where they cry.", "You need not take it. You came out. That is a pass."],
	"Hanna, who tests": ["Tighter. No, that is his neck. Start again.", "I failed this four times. I am the best teacher they have."],
	"Mara": ["People buy rope last. They should buy it first.", "I sell you things for in there. I would rather sell you things for out here. Curtains."],
	"Odile": ["Red for blood, blue for the head, green for my own knees.", "It is the bottle that costs money. What is inside is mostly patience."],
	"Pell": ["Bread is easy. Getting up is hard.", "A climber once offered me a magic ring for a bun. It was a good bun, so I said no."],
	"Tam Orrel": ["Beds upstairs, stew down here, and nobody asks you how it went.", "The last lantern on the road up, and the first on the road down. My gran named it. She meant the second part."],
	"Wren Hale": ["Armour does not make you brave. It makes you noisy.", "My daughter wants to do the enamel. I said, on a pot first."],
	"Registrar Voss": ["Everyone who goes in is written down. It is the least we can do. It is also, I am afraid, the most.", "I do not wish climbers luck. I wish them a second line."],
	"Brannoch Vey": ["Steel is honest. It bends or it breaks, and it does not tell you afterwards that it meant to.", "Bring it back blunt. Blunt means you used it, and you brought it back."]}
static func find(who: String) -> Dictionary:
	for p in PEOPLE: if p.n == who: return p
	return {}
