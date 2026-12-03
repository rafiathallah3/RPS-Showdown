class_name Interactable
extends Area2D
## Base class untuk semua objek yang bisa diinteraksikan pemain (chest, lore, item, exit).

@export var prompt_text: String = "Interact"
@export var is_interactable: bool = true

var _sedang_disorot: bool = false
var _label_prompt: InteractPrompt = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("interactables")
	_siapkan_label_prompt()


func _siapkan_label_prompt() -> void:
	_label_prompt = InteractPrompt.new()
	_label_prompt.name = "PromptLabel"
	_label_prompt.target = self
	add_child(_label_prompt)


func ambil_id_ruang() -> String:
	var node_saat_ini: Node = get_parent()
	while node_saat_ini != null:
		if "room_id" in node_saat_ini:
			return str(node_saat_ini.room_id)
		node_saat_ini = node_saat_ini.get_parent()
	return "default_room"


func get_prompt() -> String:
	return "[E] %s" % prompt_text


func set_highlighted(highlighted: bool) -> void:
	_sedang_disorot = highlighted and is_interactable
	if _label_prompt != null:
		if _sedang_disorot:
			_label_prompt.tampilkan(prompt_text)
		else:
			_label_prompt.sembunyikan()
	modulate = Color(1.18, 1.18, 1.18, 1.0) if _sedang_disorot else Color.WHITE


func interact(_player: Node2D, _room: Node) -> void:
	pass
