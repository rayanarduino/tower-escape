class_name Mummers
extends Node3D
## The travelling players on the stage in the Mill Quarter. They act out your climbs, and get them wrong. By day and in the evening, when it is dry.
const AT := Vector3(41, 0, -101)
const YAW := 5.5
## cast: 0 the climber, 1 the Tower and anybody important, 2 every goblin. 3 is the woman who takes the money, off to the side.
const CAST := ["Bertrand, as the Climber", "Dame Osgood, as the Tower", "Little Wim, as a Goblin", "Old Tansy, who takes the money"]
## A beat: [who, what they say, what they do]. do: a pose, a "clip:" to play, or a "to:" place across the stage.
const PLAYS := {
	"door": {"name": "The Climber at the Door", "beats": [
		[3, "The Climber at the Door! A new piece. It is short, because nothing has happened yet.", ""],
		[0, "I am {name}! I have come to climb the Tower! In a moment!", "hips"],
		[1, "I am the Tower. I am very tall. I have been standing here for some time.", "gaze"],
		[0, "First I shall buy some rope. And some bread. And I shall look at the ducks.", "to:-2.8"],
		[2, "I am a goblin. I have been waiting since Thirdday. My foot has gone to sleep.", "clip:Hurt2"],
		[1, "Will the climber come in?", "fold"],
		[0, "Is it always that high?", "gaze"],
		[3, "That is all we have. If {name} goes in, there will be a second act. If {name} comes out, there will be a third.", "wave"]]},
	"fall": {"name": "The Sad Fall of {name}", "beats": [
		[3, "The Sad Fall of {name}! It is sad, so please do not bring your own food.", ""],
		[0, "I fear nothing! I have fallen {falls} already, and each time I have been heard to say something noble!", "hips"],
		[2, "Grr. I am a hundred goblins.", "clip:Slash1"],
		[0, "A hundred! Then I shall need both hands!", "clip:Slash2"],
		[2, "Bertrand. You are standing on my line.", "fold"],
		[0, "Alas! I am struck! Here! And here! And, in a manner of speaking, here!", "clip:Hurt2"],
		[0, "Tell the baker... that I still owe him... for the bun...", "clip:Die1"],
		[1, "And the Tower was very sorry, and gave the climber back, on account of the noise.", "pray"],
		[3, "It was not like that? They never are. Mind the step.", "wave"]]},
	"warden": {"name": "{name} and the Dragon", "beats": [
		[3, "{name} and the Dragon! We know that it was a Warden. We already had the dragon.", ""],
		[1, "I am the dragon. The wings are at the mender's.", "gaze"],
		[0, "Foul beast! I am {name}, {cls} of Aldermere, and I have eaten a proper breakfast!", "hips"],
		[2, "I am the one with the shield. I hold the shield. That is my whole part.", "clip:ShieldBash"],
		[0, "Have at you! And at you! And now let us pause, for my back!", "clip:HeavyRelease"],
		[1, "Roar. I am defeated. I leave the climber all my gold, which is behind the curtain, and is not real.", "clip:Die1"],
		[0, "I ask for no reward! Though if somebody has a bun!", "wave"],
		[2, "In truth it was over in a minute, and the climber was sick in a bucket.", "fold"],
		[3, "We asked a man who was there. He was not there, but he had met one.", "wave"]]},
	"higher": {"name": "Up, and Then Further Up", "beats": [
		[3, "Up, and Then Further Up! With a real ladder!", ""],
		[0, "One floor was not enough for {name}! {name} wanted another one, that was the same, but with worse stairs!", "hips"],
		[1, "I am the second floor. I am damp.", "gaze"],
		[2, "I am a lady of that floor. Do not ask me anything, I only have the hat.", "clip:Hurt2"],
		[0, "Madam! Your ceiling leaks!", "to:1.2"],
		[2, "It is not a ceiling. It is somebody else's floor.", "fold"],
		[0, "Then I shall go up and speak to them!", "clip:Heavy1"],
		[1, "And up went {name}. And there are ninety-eight more of these, and we only have the one ladder.", "gaze"],
		[3, "Come back when you have done another. We have to eat too.", "wave"]]}}
var town: Town; var cast: Array[Rig] = []; var _home := [-1.9, .5, 2.7, 0.0]; var _x := [0.0, 0.0, 0.0, 0.0]; var _to := [0.0, 0.0, 0.0, 0.0]; var _tags: Array[Label3D] = []; var use: Interactable
var _play := ""; var _beat := -1; var _t := 0.0; var _think := 0.0
static func book() -> Dictionary: return Pastimes.book()
## What they could put on, given how things have gone for you. The newest comes first.
static func bill(p: Dictionary) -> Array:
	var o := []; if int(p.get("highest", 0)) >= 2: o.append("higher")
	if int(p.get("highest", 0)) >= 1: o.append("warden")
	if int(p.get("deaths", 0)) > 0: o.append("fall")
	if o.is_empty(): o.append("door")
	return o
static func next(p: Dictionary) -> String:
	var b := bill(p); var seen: Array = p.get("story", {}).get("play", {}).get("shows", [])
	for k in b: if k not in seen: return k
	return b[seen.size() % b.size()]
static func words(s: String, p: Dictionary) -> String:
	var d := int(p.get("deaths", 0)); return s.format({"name": p.get("name", ""), "cls": String(p.get("cls", "")).to_lower(), "falls": "once" if d == 1 else ("twice" if d == 2 else "%d times" % d)})
func setup(t: Town) -> void:
	town = t; position = AT; rotation.y = YAW
	for i in 4:
		var r: Rig = Looks.make("weak") if i == 2 else Outfit.person(["folk", "lady", "", "elder"][i], [4, 0, 0, 3][i], i != 0); add_child(r); r.set_process(false); cast.append(r); _x[i] = _home[i]; _to[i] = _home[i]
		if i == 2: r.set_weapon("")
		var g := Label3D.new(); g.font = preload("res://assets/fonts/ui_bold.ttf"); g.font_size = 44; g.pixel_size = .0045; g.outline_size = 12; g.modulate = Color(1, .97, .88); g.outline_modulate = Color(.05, .045, .04, .9); g.billboard = BaseMaterial3D.BILLBOARD_ENABLED; g.no_depth_test = true; g.width = 640; g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(g); _tags.append(g)
	cast[0].set_weapon("w_club")
	use = town._use(global_position + global_basis * Vector3(1.5, 0, 5.0), "Watch the players", start, 2.6, town)
	for r in cast: r.advance(0.0)
	_place()
func _spot(i: int) -> Vector3: return Vector3(_x[i], 1.16, .35 + .35 * (i % 2)) if i < 3 else Vector3(5.5, 0, 3.4)
func _place() -> void:
	for i in 4: cast[i].position = _spot(i); _tags[i].position = _spot(i) + Vector3(0, 2.25 if i != 2 else 1.9, 0)
func out() -> bool: return town.hours.part() in ["day", "evening"] and town.hours.weather in ["clear", "mist"]
func start() -> void:
	if _play != "": return
	_play = next(Game.profile); _beat = -1; _t = 0; use.enabled = false; for i in 3: _to[i] = _home[i]
	Sfx.at("coin", town.player.global_position, -4); Game.notice.emit(words(PLAYS[_play].name, Game.profile), "gold")
func stop(finished: bool) -> void:
	if finished:
		var seen: Array = book().get_or_add("shows", []); var fresh: bool = _play not in seen; if fresh: seen.append(_play); Game.save()
		Pastimes.prize("show_" + _play, 12, "Old Tansy gives you your money back, and a little over. It is good for trade when you are in the audience.")
	_play = ""; use.enabled = true
	for i in 4: _tags[i].text = ""; cast[i].posture = ""; _to[i] = _home[i]
func _process(dt: float) -> void:
	if town == null or town.player == null: return
	var d := town.player.global_position.distance_to(global_position); _think -= dt
	if _think <= 0: _think = .5; var on := out() and d < 95.0; visible = on; use.enabled = on and _play == ""; if not on and _play != "": stop(false)
	if visible: var near := town.cam.cam.global_position.distance_to(global_position); for r in cast: r.detail(0 if near < 16 else (1 if near < 32 else 2))
	if not visible or d > 45.0: return
	if _play != "":
		_t -= dt; if d > 20.0: stop(false); return
		if _t <= 0:
			_beat += 1; var b: Array = PLAYS[_play].beats; if _beat >= b.size(): stop(true); return
			var q: Array = b[_beat]; var i: int = q[0]; var s := words(q[1], Game.profile); for g in _tags: g.text = ""
			_tags[i].text = s; _t = 1.9 + s.length() * .052; town.line.emit(CAST[i], s); var act: String = q[2]
			for k in 3: if k != i and _beat > 0 and cast[k].action() == "": cast[k].posture = ""
			if act.begins_with("clip:"): cast[i].play(act.substr(5), 1.0, true, 0, act == "clip:Die1")
			elif act.begins_with("to:"): _to[i] = act.substr(3).to_float()
			else: cast[i].posture = act
	for i in 4:
		var v := 0.0; var face := 0.0
		if absf(_to[i] - _x[i]) > .04: v = 1.5 * signf(_to[i] - _x[i]); _x[i] += v * dt; face = PI / 2 * signf(v)
		cast[i].position = _spot(i); cast[i].rotation.y = lerp_angle(cast[i].rotation.y, face if i < 3 else -.5, 1.0 - exp(-7.0 * dt)); cast[i].motion(Vector2(0, absf(v))); cast[i].advance(dt)
