class_name Guide
extends Node
## Two short sets of lessons: finding your feet in town, and the first swings inside the Tower. Each ends the moment you move on.
var w: Floor1; var hud: Hud; var i := 0; var _p0 := Vector3.ZERO; var _y0 := 0.0; var _t := 0.0; var _ev := {}
signal done
func _ready() -> void:
	_p0 = w.player.global_position; _y0 = w.cam.yaw; w._hint = {}
	w.player.event.connect(func(_k: String, t: String) -> void: _ev[t] = true)
func _steps() -> Array:
	var bow: bool = w.player.wid() in ["bow", "staff"]; var pad: bool = Settings.using_pad; var k := func(a: String) -> String: return Settings.key(a)
	if w.hub_mode: return [
		["Move with the left stick. Look with the right." if pad else "Move with %s%s%s%s. Look with the mouse." % [k.call("forward"), k.call("left"), k.call("back"), k.call("right")], func() -> bool: return w.player.global_position.distance_to(_p0) > 3.0 and absf(wrapf(w.cam.yaw - _y0, -PI, PI)) > .15 or _t > 14],
		["%s to sprint.  %s to jump." % [k.call("sprint"), k.call("jump")], func() -> bool: return w.player.sprinting or w.player._air or _t > 9],
		["The Tower is straight ahead. Follow the blue mark.\nShops line both sides of this avenue. Every door with a sign is open, so walk in and speak to whoever is behind the counter.", func() -> bool: return _t > 11],
		["The castle stands behind the Tower, the market to the east, the temple to the west.\nFour stairs climb to the top of the city wall.", func() -> bool: return _t > 10],
		["%s opens your menu: status, gear and options." % k.call("pause"), func() -> bool: return _t > 7],
	]
	return [
		[("Hold %s to aim, then hold and release %s to shoot a straw figure." if w.player.wid() == "bow" else "Strike a straw figure.  %s light,  %s heavy.") % ([k.call("block"), k.call("light")] if w.player.wid() == "bow" else [k.call("light"), k.call("heavy")]), func() -> bool: return w._hint.get("hit", false)],
		["%s to roll. A roll carries you clear of a blow; it does not make you untouchable." % k.call("roll"), func() -> bool: return w.player.roll_start > 0],
		["Keep your distance and step aside when they swing." if bow else "Tap %s just before a blow lands to block it, or %s to parry and stun. Holding does nothing." % [k.call("block"), k.call("parry")], func() -> bool: return _t > 9 or w.player.blocking],
		["%s drinks a potion. You carry %d." % [k.call("potion"), Game.cur().potions.health], func() -> bool: return _t > 6],
	]
func _process(dt: float) -> void:
	if not is_instance_valid(w) or get_tree().paused: return
	if not w.hub_mode and w.room_i > 0: _end(); return
	_t += dt; var s := _steps()
	if i >= s.size(): _end(); return
	hud.tip("%s\n\n%s" % [s[i][0], "%d of %d.   %s to skip" % [i + 1, s.size(), Settings.key("guide_skip")]])
	if s[i][1].call(): i += 1; _t = 0; Sfx.ui("confirm", -10)
func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused: return
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_K or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_DPAD_UP: _end()
func _end() -> void: hud.tip(""); Game.profile["guide_done" if w.hub_mode else "fight_done"] = true; Game.save(); done.emit(); queue_free()
