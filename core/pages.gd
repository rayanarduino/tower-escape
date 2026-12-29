class_name Pages
extends RefCounted
## Scraps of paper: what earlier climbers left lying about, a different one each climb, and the letters nobody fetched from Sabine Wort's drawer.
## Drafted by the Nemotron worker, chosen and rewritten here.
const LEFT := {
	1: [["Loose page", "Stores, ninth bell. Forty coats handed in. Thirty-one handed out again, cut small. Nobody has asked who for."],
		["A baker's list", "Flour. Salt. Two goblins outside, arguing about a loaf. Ten minutes now. It is my loaf. I am beginning to take sides."],
		["A clerk's note", "The doors open when the fight is over, and not before. I have tried asking. I have tried asking politely, in writing. This is the writing."],
		["In a neat, sloping hand", "Three brass buttons, left on a step. They stopped to look at them. I walked past. I would like it known that they were my good buttons."],
		["A grandmother's note", "To the young person behind me: there is a dry pair of socks in the store room, on the shelf. They are for you. I have never met you. Put them on."],
		["Part of a letter", "A shield stops the arrows. My brother said it would, and I said it would not, and I should like somebody to go and tell him."],
		["Chalked on the back of a bill", "I came in to get out of the rain."],
		["A child's page, very old", "I am NOT lost. I am waiting here until the others are finished being lost."]],
	2: [["A cooper's note", "Do not lean on the barrels. I leaned on one. It said so, loudly, and a man in the corner turned over and called me Margaret."],
		["A clerk's count", "Asleep: forty-two. Counted twice, as the first time I dropped off at nineteen."],
		["Pinned with a hatpin", "To whoever has been putting blankets on them. You missed the tall one's feet. I have seen to it."],
		["A cook's note", "Wooden spoon. WOODEN. I will not say how I know."],
		["A thief's note", "Best cellar I was ever in. Nobody awake, everything unlocked. I took one spoon. I got as far as the stairs, and I went back, and I put it where it was."],
		["Folded very small", "It is so quiet. I was only going to sit down for a minute. I am writing this standing up, and I advise you to read it the same way."],
		["A watchman's page", "Second night. All well. Third night. All well. Nobody asked me to do this. It seemed that somebody should."],
		["On the back of a label", "One of them talks. I answered. We had quite a nice conversation about his roof."]]}
static func left(floor_n: int, seed_n: int) -> Array: var l: Array = LEFT[floor_n]; return l[absi(hash("page%d" % seed_n)) % l.size()]
## Letters that were never fetched, or never sent. You may read one at a time, and you put it back.
const DRAWER := [
	["To a neighbour", "Your goat has eaten my washing again. She has had the blue shirt and one red sock. I found the other sock in the hay. I have hung it on your gate, as a reproach."],
	["To Eli", "Your coat is on the hook. I brush it on Firstdays. There are three buttons in the pocket and a piece of string. I have not moved the string. You will have had a reason."],
	["To my wife, at her sister's", "The clock has stopped at three. The bread goes up, the kettle boils, and it is three. I am not saying that anybody ought to come home. I am only telling you the time."],
	["To the lady with the yellow shutters", "The turnips are small this year. I left one on your wall in case you were passing. That was on Secondday. I see that it is still there. So is the wall. Good evening."],
	["To Tove", "I put the salt in twice. The dog would not have it. I ate it all, since you had written the recipe out for me, and I did not want you to hear that it had gone wrong."],
	["To Dain", "I found your ladder against the Tower, with nobody on it. I have brought it home. It is in my hall. I walk round it. You may have it back when you promise to climb something smaller."],
	["To the owner of the pig", "My hat is on your pig. I do not know how she came by it. I will say this: it suits her. Please keep it out of the rain."],
	["To Bess", "Your dog follows me home. He brings a stick, and he loses it on the way, and he looks at me. I have started carrying a spare. Do you want him back? Take your time."],
	["To whoever lives above the dyer", "I mended your window while you were out. It opens now. It only opens half way, but it is the half with the view."],
	["To my son", "The cow is well. The roof is well. I am told that you have gone up. I am not cross. I have put your supper under a plate. I will put another one there tomorrow."],
	["No name on it", "I had a great deal to say to you, and I walked here saying it, and then the woman asked me how to spell your name, and I found that I had never seen it written down."]]
