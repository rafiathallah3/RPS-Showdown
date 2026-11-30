class_name RoomExit
extends Interactable

@export var target_scene: String = "res://src/overworld/city_map_nodes.tscn"

func _ready() -> void:
	prompt_text = "Leave Area"
	super._ready()

func interact(_player: Node2D, _room: Node) -> void:
	if not is_interactable:
		return
	Transisi.pindahKeFile(target_scene)
