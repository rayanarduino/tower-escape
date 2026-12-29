class_name StreetTalk
extends RefCounted
## What people call out and say to each other when it is dark, late or wet. Drafted by the Nemotron worker, chosen and edited here.
const HELLO := {
	"evening": ["Evening. Supper is nearly ready, somewhere.", "Evening, climber. Your boots are caked in dust.", "Evening. My feet have opinions about today.", "The Last Lantern will be full by now.", "Evening. Did you see the baker's boy?"],
	"night": ["You are up late. Or very early.", "Mind the canal. It is the dark part.", "The streets are quiet now. Keep them so.", "Night, climber. Did you leave a light on for somebody?", "The Tower is louder at night. You will notice it now I have said it."],
	"rain": ["Do you keep dry socks? Keep dry socks.", "It drips in every hall but the castle's. In the castle it trickles.", "Lovely weather for the canal.", "Rain on the wall, rain on the street, rain down my neck.", "Under the eaves, quick!"],
	"mist": ["Can you see the wall? No. Nor can I.", "The bells sound a long way off today.", "You cannot see the Tower at all. It is rather nice.", "Your shadow has gone home without you."],
	"snow": ["Your boots leave a trail. Everyone will know where you went for bread.", "The children are eating it again.", "Cold hands, warm oven, says Pell. He is not out here.", "It never lies on the Tower. Have you noticed that?"]}
const CHATS := {
	"evening": [["Did the baker save you a loaf?", "He gave it to the dog.", "The dog has better taste."], ["Your feet look tired.", "The stairs do not end.", "Then sit here and rest them."], ["Did you mend my stockings?", "I ran out of wool.", "Then I will go barefoot."], ["Did you see a climber come down?", "I saw a boot.", "One boot is not a man."], ["The candle is almost gone.", "I have another in the drawer.", "Then the dark can wait."]],
	"night": [["Did you lock the back door?", "I locked it twice.", "Then the night can come in and try."], ["The streets are dark tonight.", "I left my lantern at home.", "Then walk with the cat."], ["Did the bread burn again?", "It smells of smoke.", "Then it is a new flavour."]],
	"rain": [["The roof drips into the pans.", "I empty them every hour.", "Then you have a bath indoors."], ["Your coat is soaked through.", "I stood under the eaves.", "The eaves leaked first."], ["The flour is damp in the sack.", "I spread it by the fire.", "Then the bread will taste of rain."]],
	"snow": [["The gate is blocked with snow.", "I have a shovel and a son.", "Then the wall will open."], ["Did you feed the birds?", "They ate from my hand.", "Then they are tame now."], ["The children made a snowman.", "It has a stick for an arm.", "Then it can point the way home."]]}
## Weather comes before the hour: people talk about whatever is falling on them.
static func key(part: String, weather: String) -> String: return weather if HELLO.has(weather) else (part if HELLO.has(part) else "")
