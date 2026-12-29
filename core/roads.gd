class_name Roads
extends RefCounted
## The two cities outside, and the roads to them. The save keeps story.city: "" is Aldermere. The Tower's door is in Aldermere, so every climb starts and ends there.
const CITY := {
	"tidewick": {"name": "Tidewick", "need": 3, "hours": 4.0, "gate": 0.0, "road": "The South Road", "closed": "The south road is shut until somebody has three floors behind them. The captain says it is not a punishment. It is arithmetic.",
		"say": "Four hours on foot, downhill, and then there is no more hill. Tidewick stands on its legs in the sea. Twice in the morning and twice at night the sea goes away, and people walk about underneath their own houses.\n\nThey have boats, a lighthouse, and a very long argument."},
	"highcairn": {"name": "Highcairn", "need": 6, "hours": 6.0, "gate": PI * 1.5, "road": "The West Road", "closed": "The west road climbs into the snow, and nobody opens it for a climber with fewer than six floors. The guard has lent out too many coats.",
		"say": "Six hours on foot, all of them uphill, and the last two in snow. Highcairn is cut into the side of a mountain. They dig there. Everybody else looks up at the Tower and climbs. Highcairn looked down at its feet and got a shovel.\n\nTake a coat. They will tell you so again when you arrive."}}
static func here() -> String:
	var c := String(Game.profile.story.get("city", "")) if Game.has_profile() else ""; return c if CITY.has(c) and open_to(c) else ""
static func open_to(id: String) -> bool: return Game.has_profile() and int(Game.profile.get("highest", 0)) >= int(CITY[id].need)
static func name_of(id: String) -> String: return CITY[id].name if CITY.has(id) else "Aldermere"
## Sets out. The hours on the road are real: the sun has moved when you arrive.
static func go(id: String) -> void:
	var far := id if id != "" else here(); if far == "": return
	Hours.fresh(Game.profile.story); var h := float(Game.profile.story.hour) + float(CITY[far].hours)
	if h >= 24.0: h -= 24.0; Game.profile.story["day"] = int(Game.profile.story.day) + 1
	Game.profile.story["hour"] = h; Game.profile.story["city"] = id; if id != "": Game.feat("road_" + id)
	Game.save()
static func make() -> Floor1:
	match here():
		"tidewick": return Tidewick.new()
		"highcairn": return Highcairn.new()
	return Town.new()
