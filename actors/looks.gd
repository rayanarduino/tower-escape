class_name Looks
extends RefCounted
## Appearance presets. Gameplay never reads from here.

const GOB := {"goblin": true, "bald": true, "eye": Color(1, .72, .15), "eye_glow": 1.4}

const PRESETS := {
	"weak": {"scale": .80, "skin": Color(0.60, 0.68, 0.35), "hunch": .34, "tunic_mat": "sack", "tunic": Color(0.58, 0.46, 0.31), "pants": Color(0.34, 0.27, 0.20), "hide": ["Boots"], "weapon": "w_club"},
	"goblin": {"scale": .88, "skin": Color(0.52, 0.65, 0.31), "hunch": .28, "tunic_mat": "leather_brown", "tunic": Color(0.51, 0.32, 0.20), "mantle": true, "hood_mat": "cloth_green", "hood_col": Color(0.29, 0.32, 0.19), "weapon": "w_cleaver"},
	"warrior": {"scale": .97, "skin": Color(0.47, 0.57, 0.29), "hunch": .16, "tunic_mat": "cloth_black", "tunic": Color(0.22, 0.20, 0.22), "armor": true, "helm": true, "armor_mat": "iron", "armor_tint": Color(.9, .82, .76), "weapon": "w_cleaver", "shield": true},
	"archer": {"scale": .88, "skin": Color(0.59, 0.61, 0.42), "hunch": .12, "tunic_mat": "cloth_green", "tunic": Color(0.26, 0.32, 0.17), "hood": true, "hood_mat": "cloth_green", "hood_col": Color(0.22, 0.27, 0.15), "weapon": "w_bow"},
	"shaman": {"scale": .85, "skin": Color(0.65, 0.65, 0.52), "hunch": .38, "tunic_mat": "cloth_bone", "tunic": Color(0.61, 0.51, 0.34), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(0.24, 0.17, 0.24), "eye": Color(.3, 1, .5), "eye_glow": 3.0, "weapon": "w_staff"},
	"warden_easy": {"scale": 1.02, "skin": Color(0.55, 0.60, 0.26), "hunch": .2, "tunic_mat": "cloth_red", "tunic": Color(0.58, 0.10, 0.09), "mantle": true, "hood_mat": "sack", "hood_col": Color(0.34, 0.26, 0.17), "armor": true, "armor_mat": "iron", "armor_tint": Color(1.1, .95, .85), "weapon": "w_cleaver", "weapon_scale": 1.35},
	"warden_iron": {"scale": 1.10, "skin": Color(0.44, 0.52, 0.26), "hunch": .10, "tunic_mat": "cloth_red", "tunic": Color(0.48, 0.09, 0.09), "armor": true, "helm": true, "armor_mat": "dark_steel", "armor_tint": Color(.5, .5, .56), "weapon": "w_cleaver", "weapon_scale": 1.35, "shield": true},
	"warden_ash": {"scale": 1.0, "skin": Color(0.65, 0.65, 0.55), "hunch": .06, "tunic_mat": "cloth_black", "tunic": Color(0.20, 0.19, 0.20), "hood": true, "hood_mat": "cloth_bone", "hood_col": Color(0.68, 0.63, 0.56), "weapon": "w_bow"},
	"warden_shaman": {"scale": 1.0, "skin": Color(0.68, 0.65, 0.57), "hunch": .32, "tunic_mat": "cloth_black", "tunic": Color(0.29, 0.14, 0.29), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(0.31, 0.12, 0.27), "eye": Color(.3, 1, .5), "eye_glow": 4.0, "weapon": "w_staff"},
	"bomber": {"scale": .86, "skin": Color(.62, .60, .30), "hunch": .32, "tunic_mat": "leather_dark", "tunic": Color(.30, .20, .14), "mantle": true, "hood_mat": "cloth_red", "hood_col": Color(.62, .24, .08), "eye": Color(1, .5, .1), "eye_glow": 2.6, "weapon": "", "extra": "pots"},
	"horn": {"scale": .88, "skin": Color(.50, .64, .36), "hunch": .18, "tunic_mat": "cloth_red", "tunic": Color(.60, .14, .10), "mantle": true, "hood_mat": "cloth_bone", "hood_col": Color(.80, .72, .54), "weapon": "", "extra": "horn"},
	"thief": {"scale": .78, "skin": Color(.58, .66, .44), "hunch": .40, "tunic_mat": "cloth_black", "tunic": Color(.16, .15, .20), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(.18, .14, .24), "eye": Color(1, .9, .4), "eye_glow": 2.4, "hide": ["Boots"], "weapon": "", "extra": "sack"},
	"golden": {"scale": .74, "skin": Color(1.0, .80, .26), "hunch": .22, "tunic_mat": "gold", "tunic": Color(1.0, .84, .36), "pants": Color(.80, .56, .14), "eye": Color(1, 1, .85), "eye_glow": 2.6, "hide": ["Boots"], "weapon": "", "extra": "sack"},
	"jailer": {"scale": 1.12, "skin": Color(.52, .54, .34), "hunch": .22, "tunic_mat": "leather_dark", "tunic": Color(.24, .18, .16), "armor": true, "armor_mat": "iron", "armor_tint": Color(.7, .66, .60), "hood": true, "hood_mat": "sack", "hood_col": Color(.46, .38, .28), "weapon": "w_club", "weapon_scale": 1.6, "heavy": true, "extra": "keys"},
	"duelist": {"scale": 1.02, "skin": Color(.56, .60, .50), "hunch": .02, "tunic_mat": "cloth_bone", "tunic": Color(.76, .72, .64), "mantle": true, "hood_mat": "cloth_blue", "hood_col": Color(.20, .28, .50), "eye": Color(.7, .9, 1), "eye_glow": 2.0, "weapon": "w_sword", "weapon_scale": 1.12},
	"brute": {"scale": 1.10, "skin": Color(.60, .55, .36), "hunch": .24, "tunic_mat": "sack", "tunic": Color(.60, .50, .40), "mantle": true, "hood_mat": "leather_dark", "hood_col": Color(.30, .18, .13), "weapon": "w_hammer", "heavy": true},
	"cooper": {"scale": 1.12, "skin": Color(.56, .60, .34), "hunch": .22, "tunic_mat": "leather_brown", "tunic": Color(.46, .30, .18), "weapon": "w_hammer", "weapon_scale": 1.1, "heavy": true, "extra": "cask"},
	"stalker": {"scale": .90, "skin": Color(.52, .58, .55), "hunch": .20, "tunic_mat": "cloth_grey", "tunic": Color(.26, .29, .34), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(.15, .16, .20), "eye": Color(.6, .85, 1), "eye_glow": 2.2, "weapon": "w_spear"},
	"warden_keys": {"scale": 1.08, "skin": Color(.50, .58, .34), "hunch": .18, "tunic_mat": "cloth_green", "tunic": Color(.20, .30, .18), "armor": true, "armor_mat": "iron", "armor_tint": Color(1.1, .9, .6), "helm": true, "weapon": "w_cleaver", "weapon_scale": 1.35, "shield": true},
	"warden_sitter": {"scale": 1.22, "skin": Color(.58, .62, .66), "hunch": .30, "tunic_mat": "cloth_blue", "tunic": Color(.34, .40, .52), "mantle": true, "hood_mat": "cloth_bone", "hood_col": Color(.56, .58, .62), "weapon": "w_hammer", "weapon_scale": 1.25, "heavy": true},
	"warden_sister": {"scale": 1.04, "skin": Color(.60, .64, .66), "hunch": .06, "tunic_mat": "cloth_blue", "tunic": Color(.16, .22, .40), "hood": true, "hood_mat": "cloth_bone", "hood_col": Color(.70, .68, .64), "eye": Color(.6, .85, 1), "eye_glow": 3.0, "weapon": "w_spear", "weapon_scale": 1.15},
	"warden_cook": {"scale": 1.20, "skin": Color(.68, .48, .36), "hunch": .22, "tunic_mat": "cloth_bone", "tunic": Color(.74, .60, .50), "mantle": true, "hood_mat": "cloth_red", "hood_col": Color(.42, .10, .08), "weapon": "w_axe", "weapon_scale": 1.5, "heavy": true},
	"warden_bell": {"scale": 1.18, "skin": Color(.58, .56, .40), "hunch": .30, "tunic_mat": "leather_brown", "tunic": Color(.48, .36, .18), "armor": true, "armor_mat": "gold", "armor_tint": Color(.8, .7, .5), "weapon": "w_hammer", "weapon_scale": 1.25, "heavy": true},
	"warden_blind": {"scale": 1.02, "skin": Color(.56, .56, .66), "hunch": .08, "tunic_mat": "cloth_black", "tunic": Color(.14, .15, .24), "hood": true, "hood_mat": "cloth_black", "hood_col": Color(.12, .12, .20), "eye": Color(.1, .1, .12), "eye_glow": 0.0, "weapon": "w_bow"},
	"warden_candle": {"scale": 1.04, "skin": Color(.74, .68, .60), "hunch": .34, "tunic_mat": "cloth_red", "tunic": Color(.36, .10, .34), "hood": true, "hood_mat": "cloth_bone", "hood_col": Color(.74, .66, .54), "eye": Color(1, .5, 1), "eye_glow": 4.0, "weapon": "w_staff"},
	"warden_captain": {"scale": 1.14, "skin": Color(.50, .50, .32), "hunch": .04, "tunic_mat": "cloth_red", "tunic": Color(.50, .14, .10), "mantle": true, "hood_mat": "cloth_red", "hood_col": Color(.40, .08, .07), "armor": true, "helm": true, "armor_mat": "steel", "armor_tint": Color(.6, .56, .56), "weapon": "w_sword", "weapon_scale": 1.2, "shield": true},
	"warden_quiet": {"scale": 1.04, "skin": Color(.62, .72, .70), "hunch": .14, "tunic_mat": "cloth_bone", "tunic": Color(.66, .72, .70), "hood": true, "hood_mat": "cloth_bone", "hood_col": Color(.62, .70, .68), "eye": Color(.4, 1, .75), "eye_glow": 3.5, "weapon": "w_spear", "weapon_scale": 1.1},
	"castellan": {"scale": 1.18, "skin": Color(.62, .60, .46), "hunch": .0, "tunic_mat": "cloth_black", "tunic": Color(.18, .12, .14), "mantle": true, "hood_mat": "cloth_red", "hood_col": Color(.46, .07, .07), "armor": true, "helm": true, "armor_mat": "gold", "armor_tint": Color(.75, .66, .50), "weapon": "w_greatsword", "weapon_scale": 1.0, "heavy": true},
	"warden_castellan": {"scale": 1.18, "skin": Color(.62, .60, .46), "hunch": .0, "tunic_mat": "cloth_black", "tunic": Color(.18, .12, .14), "mantle": true, "hood_mat": "cloth_red", "hood_col": Color(.46, .07, .07), "armor": true, "helm": true, "armor_mat": "gold", "armor_tint": Color(.75, .66, .50), "weapon": "w_greatsword", "weapon_scale": 1.0, "heavy": true},
	"champion": {"scale": 1.18, "skin": Color(0.44, 0.47, 0.31), "hunch": .05, "tunic_mat": "cloth_red", "tunic": Color(0.54, 0.09, 0.07), "mantle": true, "hood_mat": "cloth_black", "hood_col": Color(0.24, 0.22, 0.24), "armor": true, "helm": true, "armor_mat": "steel", "armor_tint": Color(.7, .62, .5), "weapon": "w_greatsword", "weapon_scale": 1.0, "heavy": true},
}

## `floor_` decides which creature holds the post: goblins low in the Tower, hobgoblins, orcs, trolls and ogres further up.
static func make(id: String, floor_ := 1) -> Rig:
	var c := People.creature(id, floor_); var d: Dictionary = GOB.duplicate(); d.merge(PRESETS[id], true)
	if not RealLook.on and People.has("gob_lean"): d.scale = People.CREATURES[c][3]; d.hunch = People.CREATURES[c][4]; d.merge(People.HOLDS.get(c, {}), true)
	var r := Rig.new(); r.build(false, d)
	r.scale = Vector3.ONE * float(d.scale)
	r.hunch = d.hunch
	if not RealLook.on and People.has("gob_lean"): # the new bodies
		if d.weapon != "": r.set_weapon(d.weapon, d.get("shield", false))
		r.scale_bone("Head", Vector3.ONE * float(People.HEADS[People.CREATURES[c][0]])); for s in ["Left", "Right"]: r.scale_bone(s + "Hand", Vector3.ONE * 1.12)
		if d.get("extra", "") == "horn": _extra(r, "horn")
		if People.goblin(r, c, d): return r
	var skin := Kit.variant("hide", "gob_" + id, func(m: StandardMaterial3D) -> void: m.albedo_color = d.skin; m.uv1_scale = Vector3.ONE * 3.0)
	for p in ["gob_ears", "gob_face"]:
		if p == "gob_ears" and (d.get("helm", false) or d.get("hood", false)): continue
		var m := Kit.prop(p)
		m.set_surface_override_material(0, skin)
		if p == "gob_face": m.position = Vector3(0, .0, .0)
		m.scale = Vector3.ONE * (1.0 if p == "gob_ears" else .95)
		r.attach("Head", m)
	if not d.get("helm", false): r.scale_bone("Head", Vector3.ONE * 1.2)
	for s in ["Left", "Right"]: r.scale_bone(s + "Hand", Vector3.ONE * 1.22)
	if d.weapon != "": r.set_weapon(d.weapon, d.get("shield", false))
	_extra(r, d.get("extra", "")); RealLook.apply(r, id)
	return r

## What a kind of goblin carries that tells you, from across a room, which kind it is.
static func _extra(r: Rig, k: String) -> void:
	if k == "": return
	var t := TownMesh.new(); var m := MeshInstance3D.new()
	match k:
		"pots": # two full of fire on the back, one in the hand
			for x in [-.15, .15]: t.cone(Vector3(x, 1.10, -.30), .07, .13, .15, Color("b85c34"), 10); t.cone(Vector3(x, 1.25, -.30), .13, .07, .10, Color("c46a44"), 10); t.blob(Vector3(x, 1.38, -.30), .05, Color("ffb040"), 6)
			t.box(Vector3(0, 1.06, -.24), Vector3(.44, .05, .10), Color("4a3426"))
		"horn":
			for i in 7: t.cone(Vector3(0, -.16 + i * .055, .02 + pow(i, 1.7) * .008), .020 + i * .010, .030 + i * .010, .065, Color("e8d8b0") if i % 2 else Color("cbb27c"), 9)
			t.cone(Vector3(0, .22, .24), .095, .115, .03, Color("d9b24a"), 10)
		"cask": t.cone(Vector3(0, .98, -.36), .15, .21, .22, Color("8a5a38"), 11); t.cone(Vector3(0, 1.20, -.36), .21, .15, .22, Color("946342"), 11); t.cone(Vector3(0, 1.05, -.36), .20, .205, .035, Color("4a4e58"), 11); t.cone(Vector3(0, 1.31, -.36), .205, .20, .035, Color("4a4e58"), 11)
		"sack": t.blob(Vector3(0, 1.16, -.30), .22, Color("9c8258"), 9); t.cone(Vector3(0, 1.34, -.28), .08, .13, .10, Color("7e6844"), 9); t.box(Vector3(0, 1.33, -.28), Vector3(.17, .03, .17), Color("d9b24a"))
		"keys":
			for i in 4: t.box(Vector3(-.24 - i * .02, .86 - i * .03, .12 - i * .05), Vector3(.03, .20, .015), Color("d9b24a")); t.cone(Vector3(-.24 - i * .02, .95 - i * .03, .12 - i * .05), .045, .045, .015, Color("d9b24a"), 8)
	m.mesh = t.done()
	if k == "horn": r.sock_r.add_child(m); m.position = Vector3(0, .085, .025); r.tag(m); return
	var bone := "Hips" if k == "keys" else "UpperChest"; m.transform = r.skel.get_bone_global_rest(r.skel.find_bone(bone)).affine_inverse(); r.attach(bone, m)

static func player(p: Dictionary) -> Rig:
	var r := Rig.new(); var cls: String = p.get("cls", "Knight"); var fem: bool = p.get("female", false)
	r.build(fem, Outfit.look(cls, fem)); Outfit.dress(r, cls, fem); r.swings = true
	if RealLook.on and cls == "Knight" and not fem: RealLook.apply(r, cls)
	elif People.hero(r, cls, fem): r.scale_bone("Head", Vector3.ONE * 1.06)      # a touch larger, so a face still reads from the camera behind
	return r
