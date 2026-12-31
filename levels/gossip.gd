class_name Gossip
extends RefCounted
## Goblins who think that nobody is there argue instead of guarding. It changes nothing about what they see, hear or do, and it stops the moment one of them notices you.
## Drafted by the Nemotron worker, chosen and edited here.
const TALK := [
	["It is your turn to watch.", "I watched while you slept.", "Fine. You rest. I will watch."], ["That hat is too big for you.", "It fits my head and my pride.", "It is MY hat."], ["Did you hear that?", "It was only a cat.", "Then you go and look at it."],
	["That shiny stone is mine.", "I found it first.", "We will hang it on the gate."], ["I am in charge of this wall.", "The wall does not listen to you.", "Then I am in charge of you."], ["Stand up. You are on guard.", "I am guarding from down here.", "Guard the ceiling, then."],
	["My ear is the pointiest.", "Mine is pointier. And cleaner.", "...It is quite clean."], ["I would fight for you.", "I would bring you a mushroom.", "That is better."], ["We saw three shadows.", "I saw two, and a dog.", "Then the third one was you."],
	["That is my soup spoon.", "I am digging for worms with it.", "Did you find any?"], ["Your hat has a hole in it.", "It lets the wind in.", "Keep it for the summer."], ["You are not the boss.", "Nobody is the boss.", "Then who do I ask about lunch?"],
	["Point the spear at the door.", "The door has not done anything.", "Not YET."], ["I have stood here an hour.", "I stood here two, yesterday.", "Sit down, then. I will watch."], ["I am not leaving this wall.", "I am not leaving you.", "Then we will both be cold."],
	["Look at my new cloak.", "It is covered in mud.", "It came with the mud."], ["I heard a voice in the hall.", "That was your stomach.", "What did it want?"], ["I found an egg.", "Give it here.", "We will ask it who it wants."]]
var talk: Array = TALK            ## a floor may bring its own
var _t := 3.0; var _pair := []; var _last := -1
static func idle(e: Variant) -> bool: return is_instance_valid(e) and not e.dead and not e.asleep and e.ai == Enemy.A.IDLE and e.def.get("body", "goblin") == "goblin"
func tick(w: World, dt: float) -> void:
	_t -= dt; if _t > 0 and _pair.is_empty(): return
	if _pair.is_empty():
		_t = 1.0; if w.in_combat(): return
		var near := w.enemies.filter(func(e: Variant) -> bool: return idle(e) and e.global_position.distance_to(w.player.global_position) < 20.0)
		for i in near.size(): for j in range(i + 1, near.size()): if _pair.is_empty() and near[i].global_position.distance_to(near[j].global_position) < 7.0: _pair = [near[i], near[j], 0]
		if not _pair.is_empty(): _last = (_last + 1 + randi() % 6) % talk.size() if _last >= 0 else randi() % talk.size()
		return
	if not (idle(_pair[0]) and idle(_pair[1])) or _pair[2] >= 3: _t = randf_range(6.0, 11.0) if _pair[2] >= 3 else 4.0; _pair = []; return
	if _t > 0: return
	var s: String = talk[_last][_pair[2]]; _t = 1.7 + s.length() * .035; float_over(_pair[_pair[2] % 2], s, _t + .3); Sfx.at("gob_hurt", _pair[_pair[2] % 2].eye(), -22, 1.1 + .15 * (_pair[2] % 2)); _pair[2] += 1
## Words that drift up from somebody's head and fade.
static func float_over(who: Enemy, text: String, secs: float, up := .25) -> Label3D:
	var l := Label3D.new(); l.text = text; l.font = preload("res://assets/fonts/sys.ttf"); l.font_size = 44; l.pixel_size = .0042; l.outline_size = 12; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color(.86, .90, .80, 0); l.outline_modulate = Color(.05, .07, .06, 0)
	who.add_child(l); l.position.y = who.height + up; var t := l.create_tween(); t.tween_property(l, "modulate:a", .95, .25); t.parallel().tween_property(l, "outline_modulate:a", .9, .25); t.parallel().tween_property(l, "position:y", l.position.y + .15, secs)
	t.tween_property(l, "modulate:a", 0.0, .4); t.parallel().tween_property(l, "outline_modulate:a", 0.0, .4); t.tween_callback(l.queue_free); return l
