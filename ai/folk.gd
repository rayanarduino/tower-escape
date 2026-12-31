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
	{"n": "Odo Finnery, fishmonger", "role": "folk", "f": false, "day": [59.8, 14.0, 90, "talk"], "eve": "inn"},
	{"n": "Widow Tarrant, of the ropewalk", "role": "folk", "f": true, "day": [-38.0, -52.0, 140, "hips"], "eve": [-38.0, -52.0, 140, "hips"]},
	{"n": "Gerd Hollis, stable master", "role": "folk", "f": false, "day": [45.3, -82.2, -2, "hips"], "eve": "inn"},
	{"n": "Nib, chestnut seller", "role": "folk", "f": false, "day": [8.4, 60.0, 270, "wave"], "eve": [8.4, 60.0, 270, "wave"]},
	{"n": "Brother Ansel, bell ringer", "role": "priest", "f": false, "day": [-88.0, -9.0, 90, "fold"], "eve": [-88.0, -9.0, 90, "fold"], "night": "stay"},
	{"n": "Mortimer Leek, gravedigger", "role": "folk", "f": false, "day": [-89.3, 67.9, -47, "hips"], "eve": "inn"},
	{"n": "Sabine Wort, letter writer", "role": "folk", "f": true, "day": [10.6, 24.5, -152, "fold"], "eve": [10.6, 24.5, -152, "fold"]},
	{"n": "Greta Vane, of the night watch", "role": "guard", "f": true, "day": [108.0, -84.0, 300, "fold"], "eve": [108.0, -84.0, 300, "fold"], "night": "stay"},
	{"n": "Halvard Stone, who climbed", "role": "elder", "f": false, "day": [-4.3, 33.0, 103, "fold"], "eve": "inn"},
	{"n": "Isolde Gray, glass blower", "role": "folk", "f": true, "day": [64.0, -24.0, 250, "hips"], "eve": [64.0, -24.0, 250, "hips"]},
	{"n": "Dorcas Lye, laundress", "role": "folk", "f": true, "day": [-58.0, 28.0, 60, "hips"], "eve": [-58.0, 28.0, 60, "hips"]},
	{"n": "Percival Inkle, map seller", "role": "folk", "f": false, "day": [7.4, 124.0, 270, "wave"], "eve": [7.4, 124.0, 270, "wave"]},
	{"n": "Mistress Yarrow, schoolteacher", "role": "folk", "f": true, "day": [75.5, 58.5, -132, "fold"], "eve": [75.5, 58.5, -132, "fold"]},
	{"n": "Sooty Jem, chimney sweep", "role": "folk", "f": false, "day": [43.3, -55.0, -47, "hips"], "eve": "inn"},
	{"n": "Old Berta, midwife", "role": "elder", "f": true, "day": [-28.0, 64.0, 20, "fold"], "eve": [-28.0, 64.0, 20, "fold"]},
	{"n": "Finch Marlow, and the dog Admiral", "role": "folk", "f": false, "day": [-58.0, 15.0, 270, "hips"], "eve": [-58.0, 15.0, 270, "hips"]},
	{"n": "Crispin Ledger, tax clerk", "role": "folk", "f": false, "day": [8.0, -90.0, 340, "fold"], "eve": "inn"}]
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
	"Widow Tarrant, of the ropewalk": ["Forty paces back, twisting all the way, and forty paces up again. I have walked to the coast and home in that shed.", "My husband went up the high line for the castle flags, with nothing under him but air. It was a cold that took him.", "Climbers buy ten feet of rope. Always ten. I do not know who told them ten."],
	"Gerd Hollis, stable master": ["Twelve stalls before sunrise. The horses say thank you. The riders say, \"Is he ready?\"", "No horse has ever gone into the Tower. People call them stupid animals.", "The captain's black mare bites. She has never bitten the captain. I consider that her one fault."],
	"Nib, chestnut seller": ["The first chestnut grew on the fiftieth floor! It was carried down by a queen! In a sock! Two coppers.", "These ones are lucky. Those ones are only hot. They are the same price, because I am honest.", "My mother says not to shout. My mother has never sold a chestnut."],
	"Brother Ansel, bell ringer": ["Say again? No, the other side. ...Say again?", "I ring at noon by feel. When the pigeons leave, I have started.", "The Sister tells me that I ring late. I tell her I did not hear any complaints."],
	"Mortimer Leek, gravedigger": ["First prize for leeks, five years running. Nobody asks what the soil is like, and I do not say.", "I keep one dug. For whoever. It fills up with rain, and I bail it out, and I am glad of the work.", "When a child is born I send leeks. It seems only fair to turn up at both ends."],
	"Sabine Wort, letter writer": ["Two coppers a page. Love letters are three, because of the crossing out.", "A climber had me write to his father, and never came back for the reply. It is in my drawer. It is a nice reply.", "People never know how to end. I put \"yours, still\". Nobody has ever asked me to change it."],
	"Greta Vane, of the night watch": ["Two rows for each time round the wall. This scarf is a month of quiet nights.", "From up here the lamps go out one by one, and there is always one that does not. I have never asked whose it is.", "If you must be out late, be out late with a hat on."],
	"Halvard Stone, who climbed": ["I saw the second floor. I saw it for about as long as it takes to say so.", "The knee tells me when it will rain. It also tells me when it will not. It is a talkative knee.", "You carry your weight well forward. Good. I leaned back. It was a very old staircase."],
	"Isolde Gray, glass blower": ["Odile sends back any bottle with a bubble in it. I keep them. I have a whole window of bubbles.", "Breathe out slowly, and do not stop half way. That is glass. I dare say it is most things.", "I make forty a week, and I never see one again. I try to take it as a good sign."],
	"Dorcas Lye, laundress": ["Soup, soup, ink, tears, soup. That was the steward's week. I say nothing.", "A climber's shirt comes back with a hole in it, or it does not come back. I keep the ones nobody fetched. Ironed.", "You have been leaning on wet stone. Left shoulder. Turn round. Yes."],
	"Percival Inkle, map seller": ["There is one mistake in each map, so that I know if it is copied. In that one it is the canal.", "This one puts the Tower by the wall. It sold very well, to people who would like it to be further off.", "A map of the Tower? I have a blank sheet, very fine paper, nine silver. You fill it in, and I buy it back."],
	"Mistress Yarrow, schoolteacher": ["I ask them what they will be when they grow up. Nineteen climbers and one duck.", "I teach them to count to a hundred. I used to think nothing of it.", "If you come and speak to the class, tell them about the stairs. How many there were. How dull they were. Please."],
	"Sooty Jem, chimney sweep": ["You can tell who is not speaking from up there. Two fires in one house.", "Every roof in this city has a ball on it. I do not throw them down. They would only do it again.", "I have looked at the Tower for a chimney. There is not one. So what do they do for heat? That is what I would ask."],
	"Old Berta, midwife": ["I have met nearly everybody in Aldermere, and most of them were shouting.", "A girl of mine had her boy while his father was in the Tower. He came down on the fourth day. He asked what he had missed.", "You were a big one, I should think. All shoulders. Your poor mother."],
	"Finch Marlow, and the dog Admiral": ["You have only just missed Admiral. He is on the boat. He is in charge of the boat.", "He barks at the Tower every morning, at the same window. There is not a window there. I have looked.", "I only row it. Ask anybody whose ferry it is. They will tell you the dog's name."],
	"Crispin Ledger, tax clerk": ["You spoke to me. On purpose? One moment, I should like to write down the time.", "What comes out of the Tower is not taxed. There is no box for it on the form. I asked for a box. That was nine years ago.", "People cross the road. I do not mind. It has made me very good at waving."],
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
## People who come to Aldermere because somebody is getting somewhere. from: the floor that has to be cleared first.
const ARRIVED := [
	{"n": "Wat Sorrel, mason", "role": "folk", "f": false, "from": 1, "day": [8.0, 28.6, 280, "hips"], "eve": "inn"},
	{"n": "Perpetua Dunn, wine merchant", "role": "folk", "f": true, "from": 2, "day": [-6.2, 109.4, 70, "wave"], "eve": [-6.2, 109.4, 70, "wave"]}]
## Where somebody stands once that many floors are done.
const MOVED := {"Halvard Stone, who climbed": [2, [-8.8, 27.4, 160, "gaze"]]}
static func here(floors: int) -> Array:
	var o := PEOPLE.duplicate(); o.append_array(ARRIVED.filter(func(p: Dictionary) -> bool: return floors >= int(p.from)))
	return o.map(func(p: Dictionary) -> Dictionary:
		if not MOVED.has(p.n) or floors < int(MOVED[p.n][0]): return p
		var q := p.duplicate(true); q.day = MOVED[p.n][1]; return q)
## Stories that go on as floors fall, one step for each of the first five, and what the newcomers say. Steps three to five began as Nemotron drafts, rewritten here. The last step reached is what they tell you first.
const LATER := {
	"Wat Sorrel, mason": ["They pay me by the floor. So it is boots. They are good boots. I would like you to look at the laces.", "Up to the knee! My wife has bought a hat. Please do not stop.", "Knees! I have never been paid for knees before. People have started leaving coins on the bench. I have not told the guild.", "Up to the belt. I have to ask about the belt. Is it always that one?", "I put a button on the coat, and chipped it, and then I looked, and yours is chipped too. So I have left it."],
	"Perpetua Dunn, wine merchant": ["", "It came down the Tower steps by itself, about a bucket an hour. I put a barrel under it. That is the whole of my business.", "The barrel under the steps has gone darker. I had a small cup, and then I sat down for a while.", "I keep two sorts now. One is for customers. The other is for people who say that they are not afraid of anything.", "This last one tastes of cold stone and, very slightly, of apples. I have written \"apples\" on the label. I am in trade."],
	"Halvard Stone, who climbed": ["You have seen the first floor, then. You did not say it was easy. Thank you. People say that.", "I thought I would stand a little closer. That is all. I am only standing.", "Ten steps to the door, from here. I counted them with my eyes. The knee was not consulted.", "I went up four of the ten yesterday. Then I came down again. It is a perfectly good way to spend a morning.", "I put my hand on the door. It is only a door. All these years, I had made it so much bigger."],
	"Nan Arlen": ["I went and sat by the Tower door while you were in there. On the step. A girl sat down next to me. We did not say anything, and it was a very good talk.", "I have started leaving Hob's lamp unlit. I did not decide to. I just noticed, on the Thursday.", "I took Hob's coat out to air it. It is so small. In my head he had grown.", "There is a boy on Baker's Row with no coat. You see where this is going. I did not, until I was half way there.", "I bring bread to the Tower door now, for whoever is waiting. There ought to be a bench. I have told them so. Twice."],
	"Captain Holloway": ["So it can be done. I stood at the window after they told me, and I thought about Edric until the tea was cold.", "I looked him up in the Registrar's book. Edric Holloway, tanner. The spelling is his own. I have asked them to leave it as it is.", "One of the recruits asked if he was ready. I always say no. I said, \"Show me.\"", "I have taught them all to hold a sword like a ladle. Edric's way. You cannot be knocked off balance. Nobody had asked him why he did it.", "There was a post I kept open for him on the east wall. I gave it to a girl who hums. He would have hated that. He would have hummed louder."],
	"Mistress Yarrow, schoolteacher": ["I asked them again. Twenty-two climbers now. I hold you responsible. The duck has not changed its mind.", "We did sums. If one person clears two floors, how many are left? Somebody cried. It was me, a little.", "The duck drew a picture of itself on top of the Tower. I asked how it got there. It looked at me as if I were simple.", "I have stopped asking what they will be. I ask what they will do when they come down again. The answers are much longer.", "Two of them have changed to ducks. I have put all three by the window."],
	"Percival Inkle, map seller": ["Somebody bought the blank sheet. They drew one room on it, and a door. I have put it in the window. It is not for sale.", "Two floors on the blank sheet now. I have been out to look at the Tower twice. I had never noticed that it was tall.", "I have pinned a second sheet above the first. The shop has a very low ceiling. I had not thought this through.", "I drew the canal right. On purpose. The one with no mistakes in it is for you, and if you copy it I shall never know.", "I have asked the inn upstairs if I may cut a hole in their floor. It is for the map. They are thinking about it."],
	"Crispin Ledger, tax clerk": ["They have sent me a box! For the form! It says \"Other\". I have been at it all morning.", "There is a second box. I think I may be in charge of something.", "Somebody crossed the road TOWARDS me. They wanted a form. I had one!", "I made a box myself, with a ruler. It says \"Came back\". It is not for tax. I only like to fill it in.", "They have offered me an assistant. I said that I would need to see him wave."],
	"Old Berta, midwife": ["Two babies since you came down, and both of them named after you. One is a girl. She will manage.", "They ask me if it is a good time to have a child. I say it has never been a good time. I say that you should see their faces.", "Three this week with your name. I have started calling them by their weight.", "A mother asked me what you were like, for when the child is older. I said, \"Tired. Polite. Mud to the knee.\" She wrote it down.", "I caught one this morning on the steps of the Tower. She could not wait, and it was the nearest place to sit. First thing that door ever let out that was not sorry."],
	"Brother Ansel, bell ringer": ["I rang it once for the first floor. The Sister says it was eleven times. I was happy.", "Two! I rang two. I counted on my fingers. There is a pigeon that will not forgive me.", "Three. The Sister stood beside me and held up her fingers. I think that she enjoyed it.", "It was four, was it not? I rang four, and then one for the pigeon. We have made peace.", "I felt them all through the rope this time. Five. I did not hear one of them, and I would not have missed it."],
	"Mortimer Leek, gravedigger": ["I filled in the one I keep dug. I was going to dig it again after. Then I planted leeks in it.", "It is a very good leek, that one. I do not think I shall enter it for a prize. I go and look at it.", "Three rows now, where the hole was. I have had to buy string.", "I went a whole month without the spade. The one spade, I mean. The other spade is for leeks.", "Somebody asked what I do. I said, \"Leeks.\" It was out before I had thought. I walked home the long way."]}
## What somebody has to say today: the step their story has reached, then what they always say.
## What the seven keepers of the south avenue say about the sky: rain, snow, night. From drafts by the Nemotron worker, rewritten here.
const SKY := {
	"Mara": ["Rope swells in the wet. So do climbers, but they complain more.", "Snow. That is the boots gone by noon, then. I had better find the other boots.", "I only light the one lamp. You can see the prices, or you can see me."],
	"Odile": ["Leave the drips on the mat, please. Some of these bottles mind.", "My knees knew about the snow on Tuesday. Nobody asks my knees.", "The blue ones glow a little after dark. It saves on candles."],
	"Pell": ["Wet people buy more bread. I do not know why. I do not argue with it.", "Come in and stand by the oven. You need not buy anything. You will, though.", "I start again at three. This is not staying up late. This is getting up very, very early."],
	"Tam Orrel": ["Everybody discovers they like my stew when it rains.", "The road is white, so the lantern burns all day. That is a rule of the house.", "Lamp is lit, door is open. The two things I am good at."],
	"Brannoch Vey": ["Dry your blade before you sleep. Then dry yourself.", "Best weather there is, for a man who stands next to a fire.", "At night you can see the true colour of the steel. That is why I do the hard ones now."],
	"Wren Hale": ["Oil the straps when you get in. Wet leather sulks for a week.", "Wear wool under it, or the plate will find out where you are warm.", "Hold still. I measure by lamplight, and I have been wrong before."],
	"Registrar Voss": ["Fewer go in when it rains. I have the figures. The Tower is perfectly dry inside.", "I have swept the step twice, so that nobody falls before they have signed.", "I read the day's names over once, before I close the book. It seems only polite."]}
static func sky(who: String, h: Hours) -> Array:
	if h == null or not SKY.has(who): return []
	return [SKY[who][1]] if h.weather == "snow" else ([SKY[who][0]] if h.weather == "rain" else ([SKY[who][2]] if h.part() == "night" else []))
static func lines(who: String, floors: int) -> Array:
	var o := []; var l: Array = LATER.get(who, [])
	for i in range(mini(floors, l.size()) - 1, -1, -1): if l[i] != "": o.append(l[i])
	o.append_array(TALK.get(who, [])); o.append_array(FarFolk.lines(who)); return o
static func find(who: String) -> Dictionary:
	for p in PEOPLE + ARRIVED: if p.n == who: return p
	return {}
