class_name Interactable
extends Area2D
## Base class untuk semua objek yang bisa diinteraksikan pemain (chest, lore, item, exit).

@export var prompt_text: String = "Interact"
@export var is_interactable: bool = true

var _sedangDisorot: bool = false
var _labelPrompt: Label = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactables")
	_siapkanLabelPrompt()


func _siapkanLabelPrompt() -> void:
	if has_node("PromptLabel"):
		_labelPrompt = $PromptLabel
	else:
		_labelPrompt = Label.new()
		_labelPrompt.name = "PromptLabel"
		_labelPrompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_labelPrompt.position = Vector2(-90, -48)
		_labelPrompt.size = Vector2(180, 22)
		_labelPrompt.z_index = 20
		_labelPrompt.add_theme_font_size_override("font_size", 12)
		_labelPrompt.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
		_labelPrompt.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 0.95))
		_labelPrompt.add_theme_constant_override("outline_size", 3)
		add_child(_labelPrompt)
	_labelPrompt.visible = false


func get_prompt() -> String:
	return "[E] %s" % prompt_text


func set_highlighted(highlighted: bool) -> void:
	_sedangDisorot = highlighted and is_interactable
	if _labelPrompt != null:
		_labelPrompt.text = get_prompt()
		_labelPrompt.visible = _sedangDisorot
	modulate = Color(1.18, 1.18, 1.18, 1.0) if _sedangDisorot else Color.WHITE


func interact(_player: Node2D, _room: Node) -> void:
	pass
