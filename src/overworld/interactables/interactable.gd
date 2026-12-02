class_name Interactable
extends Area2D
## Base class untuk semua objek yang bisa diinteraksikan pemain (chest, lore, item, exit).

@export var prompt_text: String = "Interact"
@export var is_interactable: bool = true

var _sedangDisorot: bool = false
var _labelPrompt: InteractPrompt = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactables")
	_siapkanLabelPrompt()


func _siapkanLabelPrompt() -> void:
	_labelPrompt = InteractPrompt.new()
	_labelPrompt.name = "PromptLabel"
	_labelPrompt.target = self
	add_child(_labelPrompt)


func get_prompt() -> String:
	return "[E] %s" % prompt_text


func set_highlighted(highlighted: bool) -> void:
	_sedangDisorot = highlighted and is_interactable
	if _labelPrompt != null:
		if _sedangDisorot:
			_labelPrompt.tampilkan(prompt_text)
		else:
			_labelPrompt.sembunyikan()
	modulate = Color(1.18, 1.18, 1.18, 1.0) if _sedangDisorot else Color.WHITE


func interact(_player: Node2D, _room: Node) -> void:
	pass
