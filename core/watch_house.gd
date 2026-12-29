class_name WatchHouse
extends RefCounted
## What the Watch does about people who swing swords in the street: a word, a fine, a night in the cells. Nobody in Aldermere can be hurt, only alarmed.
const WARN := 3                      ## frights within a minute before a guard speaks up
const FINE := 5
const COST := 20
## Who is in the next cell: [name, what they say, [[what you say, what they answer], ...]]. They take turns.
const CELLS := [
	["Rusk, in the next cell", "Pies. I am in for pies. I did not steal them. I judged them. Out loud, one after the other, the whole length of the market. What did you do?", [["\"I swung a sword at nobody.\"", "Good for you. Nobody has had it coming for years. If you go by the bakery, his crust is honest and his filling is a coward. You did not hear it from me. Everybody else did."], ["\"Which pie was the best?\"", "...Nobody has ever asked me that. The mushroom one, by the well, on a cold day. I cried. I told her it was adequate. I should go back and tell her."]]],
	["Marta Quill, sign painter", "I paint signs. \"Bakery.\" \"Mind the step.\" Last week I went two rooms into the Tower and painted THIS WAY OUT, with an arrow, in good red, so that people would know. The castle says that it is not mine to paint on. I say, who else was going to?", [["\"Which way did you point it?\"", "That is what the captain asked! Out! I pointed it out! ...I am nearly sure. I was facing the wall, and then I turned round. Oh, no."], ["\"I would have been glad of it.\"", "Would you? Then that is worth two nights. It wants a second coat. Do not tell them I said so."]]],
	["Someone on the far bunk", "I am not in trouble. I come here on my own. I did a floor, once, and since then I cannot sleep unless I know that the door is locked, and that somebody else has the key. The captain lets me. He writes me down as drunk.", [["Say nothing. Sit where they can see you.", "It is a while before either of you speaks. \"You as well?\" they say at last. In the morning the bunk is made, very neatly, and there is half a loaf on yours."], ["\"Does it get better?\"", "Yes. It was every night, and now it is Tenthdays. I have a window I can nearly leave open. Ask me again in spring."]]]]
static func cell(n: int) -> Array: return CELLS[n % CELLS.size()]
