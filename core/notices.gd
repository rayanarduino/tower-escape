class_name Notices
extends RefCounted
## What is pinned to the notice board on the plaza. Threads: a notice, then the answers that turn up on the days after. Drafted by the Nemotron worker, chosen and edited here.
const THREADS := [
	[["Lost: grey cat", "One white paw. Has not been home since market day. Likes fish heads, and sleeps on the step by the bakery. Reward of three coppers.", "Old Hem"], ["Found: grey cat", "One white paw, eating scraps behind my stall. Bring a loaf of rye and you may have her.", "The fishmonger"], ["Lost: grey cat", "Same cat. She preferred the fishmonger. I would like my loaf back.", "Old Hem"]],
	[["Boots for sale", "Sturdy, size large, mended once at the heel. Five silver. Try them on before you buy, please.", "The cobbler's wife"], ["About those boots", "The left one fits. The right one does not. They are by your door, with six coppers for the trouble.", "A tall dyer"], ["ONE boot for sale", "Right foot. Hardly worn. I do not wish to discuss it.", "The cobbler's wife"]],
	[["Sock mending taught", "Third bell, every tenth day. Bring your own needle and some thread. Two coppers a lesson.", "A quiet seamstress"], ["I will come", "I have three socks with holes and a needle that bends. I will bring the thread, and a small cake.", "A baker's boy"], ["Whoever left socks on my step", "Thank you. They keep out the cold. One of them has cake in it.", "The night porter"]],
	[["Sorry about the bread board", "I borrowed it and left it in the rain, and now it is a boat. Here is a new one, and a loaf.", "Next door"], ["Board accepted", "It is a good board. Keep the loaf. Next time, ask first.", "Next door to next door"]],
	[["GOATS", "Somebody's goats have had my lettuces and walked on the carrots. I found hoof prints and one bell. I am keeping the bell.", "A turnip grower"], ["That is my bell", "I will mend the fence and bring a sprig of mint. Please ring the bell by the wall so that they come home.", "The goat keeper"], ["The bell", "I rang it. They all came. They are in the turnips.", "A turnip grower"]],
	[["Lost near the Tower steps", "A blue scarf with red stripes. It smells of wood smoke. Will swap for a cake.", "A clerk of the Guild"], ["Blue scarf", "It is on the railing where you left it. We have all been walking round it for a week, in case you were coming back.", "The plaza guard"]],
	[["Bread taught", "Rye, in a stone oven. We start at sunrise. Bring flour and a bowl. One silver.", "A master baker"], ["Sunrise?", "I have the flour and I have the bowl. Could it be a different sunrise, nearer to noon?", "A sleepy clerk"]],
	[["Old keys bought", "Iron, any size, broken ones too. One copper each. I do not need to know what they opened.", "The lock mender"], ["Key number forty-one", "It opened my shed. I would like to buy it back.", "A man outside his shed"]],
	[["An apology for the drum", "My son practised all evening. I have taken the drum away, and he is mending socks instead.", "The drummer's father"], ["The drum", "We rather miss it.", "Number nine, upstairs"]],
	[["Three copper pots", "Dented but sound. Four silver for the three, or one and a half each. I can do sums. That is on purpose.", "The tinker"]],
	[["Cat sitter wanted", "Five days. She eats dried fish and dislikes a closed door. Four silver. She will tell you when you are doing it wrong.", "The spice seller"], ["Regarding your cat", "We get on very well. Could you stay another week?", "The linen weaver, blue door"]],
	[["BY ORDER OF THE WATCH", "Climbers' boots are to be wiped BEFORE the castle hall. We know who it is. We have the boot prints.", "Captain Holloway"]],
	[["Thank you for the water", "It put out the kitchen and saved the flour. I owe eleven people a pie. Please form a line.", "The oven keeper"]],
	[["Reader wanted", "To read letters aloud. Must not cry at page three. Pays in bread.", "A grandmother, Mill Quarter"], ["Reader still wanted", "The last one got to page two.", "A grandmother, Mill Quarter"], ["Reader found", "We cried at page three together. It took all afternoon, and he has had a whole loaf.", "A grandmother, Mill Quarter"]],
	[["Your door", "I have painted it red by mistake. It was the wrong house. I have some white left, and I am very sorry.", "The painter"], ["My door", "Leave it. Three people have stopped to say good morning to it.", "The red door"], ["To the painter", "What would it cost to have you make the same mistake at number twelve?", "Number twelve"]],
	[["Lost: my voice", "Somewhere between the well and the south gate, on market day. I sell onions. I need it by Fourthday.", "The onion seller"], ["Found: a voice", "We can hear it from here. Please come and turn it down.", "The south gate"]],
	[["The clock", "It is wrong. I have missed my supper three nights running.", "A hungry man, Clock Square"], ["The clock", "It is not THAT wrong.", "O. Thane, clock keeper"], ["Supper", "It was at six. It has always been at six. He knows where we live.", "His wife"]],
	[["Tortoise walker wanted", "Mornings. He knows the way. You are only there so that people do not pick him up.", "A lady in the Orchard"], ["The tortoise", "We went out on Firstday. I am writing this on Thirdday. We can see the house.", "The tortoise walker"]],
	[["Rocking chair for sale", "Never rocked. The owner stands now, by the Tower. Two silver, or a better reason.", "His sister"], ["Not for sale", "He came home and sat in it.", "His sister"]],
	[["Raisins", "I asked for bread with none. I have picked out eleven, and I enclose them.", "A customer"], ["Raisins", "I charged you for nine. That is two coppers.", "Pell"]],
	[["The names of clouds", "Taught on the city wall, in dry weather. The price is one cloud, properly described.", "A retired guard"], ["Payment", "It was like a sheep, and then it was like my aunt. I should like to come again.", "A pupil"]],
	[["A stone", "It is out of the Tower wall, about so big. I took it for a dare when I was nine. I am sixty. How does one give it back?", "Not signed"], ["A stone", "You put it down by the wall and you go home. There is quite a pile.", "The plaza guard"]]]
## The notices up on a given day: six threads out of all of them, each as far along as it has got.
static func up_on(day: int) -> Array:
	var o := []; var n := THREADS.size()
	for i in 6: var k := posmod(day * 2 + i, n); var t: Array = THREADS[k]; var age := int((day * 2 + i) / float(n)); var since := 5 - i; o.append(t.slice(0, clampi(1 + int(since / 2.0) + mini(age, 1), 1, t.size())))
	return o
## A line about you, when there is something to say.
static func about(p: Dictionary) -> Array:
	var o := []; var play: Dictionary = p.get("story", {}).get("play", {})
	if float(play.get("race", 0)) > 0: o.append(["Round the wall", "%s, in %s. The guards have a bet on whether it can be beaten. Please do not run on the stairs." % [p.name, Pastimes.clock_words(float(play.race))], "The wall guards"])
	if p.get("story", {}).get("keys", "") == "left": o.append(["Footprints", "Two sets, small, bare, from the Tower steps to the orchard wall. Eleven apples gone. A very old key was left on the wall for them, polished.", "The orchard keeper"])
	if int(p.get("highest", 0)) > 0: o.append(["CAME BACK", "%s. Floor %d. On foot. Hot supper on the house, once." % [p.name, int(p.highest)], "The Last Lantern"])
	if (play.get("fish", {}) as Dictionary).has("Grandfather Carp"): o.append(["Grandfather", "Somebody has caught him. He has been put back, as is right. He looked surprised, for the first time in thirty years.", "Odo Finnery"])
	return o
