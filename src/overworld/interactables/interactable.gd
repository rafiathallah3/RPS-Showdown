class_name Interactable
extends Area2D

@export var prompt_text: String = "Interact"
@export var is_interactable: bool = true

var _is_highlighted: bool = false
var _prompt_label: Label = null

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactables")
	_ensure_prompt_label()

func _ensure_prompt_label() -> void:
	if has_node("PromptLabel"):
		_prompt_label = $PromptLabel
	else:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_label.position = Vector2(-90, -48)
		_prompt_label.size = Vector2(180, 22)
		_prompt_label.z_index = 20
		_prompt_label.add_theme_font_size_override("font_size", 12)
		_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
		_prompt_label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 0.95))
		_prompt_label.add_theme_constant_override("outline_size", 3)
		add_child(_prompt_label)
	_prompt_label.visible = false

func get_prompt() -> String:
	return "[E] %s" % prompt_text

func set_highlighted(highlighted: bool) -> void:
	_is_highlighted = highlighted and is_interactable
	if _prompt_label != null:
		_prompt_label.text = get_prompt()
		_prompt_label.visible = _is_highlighted
	modulate = Color(1.18, 1.18, 1.18, 1.0) if _is_highlighted else Color.WHITE

func interact(_player: Node2D, _room: Node) -> void:
	pass
