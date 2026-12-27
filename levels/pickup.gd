class_name Pickup
extends Interactable
## Dropped loot. Stays in the world until taken.
var kind := "potion"; var id := "health"; var rar := 0

static func drop(w: World, pos: Vector3, k: String, i: String, r := 0) -> Pickup:
	var p := Pickup.new(); p.kind = k; p.id = i; p.rar = r; w.add_child(p); p.global_position = pos
	p.prompt = "Take %s" % (Data.POTIONS[i].name if k == "potion" else Game.item_name({"id": i, "rar": r})); p.reach = 1.7
	var m := Kit.prop("potion" if k == "potion" else "sacks"); m.scale = Vector3.ONE * (1.4 if k == "potion" else .45); m.position.y = .05; p.add_child(m)
	var l := OmniLight3D.new(); l.light_color = Data.RARITY_COL[r] if k == "item" else Color(1, .4, .3); l.omni_range = 1.6; l.light_energy = .7; l.position.y = .5; l.shadow_enabled = false; p.add_child(l)
	p.used.connect(p._take)
	return p

func _take() -> void:
	if kind == "potion": Game.gain_potion(id); Game.notice.emit("+1 %s" % Data.POTIONS[id].name, "good")
	else: Game.notice.emit("Found: %s" % Game.item_name(Game.gain_item(id, rar)), "good")
	Sfx.ui("coin"); enabled = false; queue_free()
