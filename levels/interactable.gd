class_name Interactable
extends Node3D
## Anything with a prompt. The stage picks the closest enabled one in front of the player.
signal used
var prompt := "Use"
var reach := 2.2
var enabled := true
var once := false
func _enter_tree() -> void: add_to_group("interact")
func use() -> void:
	if not enabled: return
	if once: enabled = false
	used.emit()
