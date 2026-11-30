class_name LorePaper
extends Interactable

@export var lore_id: String = "note_1"
@export var lore_title: String = "Torn Note"
@export_multiline var lore_body: String = "Someone left this here in a hurry..."

var _full_key: String = ""

@onready var _unread_dot: ColorRect = $UnreadDot

func _ready() -> void:
	prompt_text = "Read Note"
	super._ready()
	_full_key = "%s:%s" % [_get_room_id(), lore_id]
	_update_unread_dot()

func _get_room_id() -> String:
	var cur: Node = get_parent()
	while cur != null:
		if "room_id" in cur:
			return str(cur.room_id)
		cur = cur.get_parent()
	return "default_room"

func _update_unread_dot() -> void:
	if _unread_dot != null:
		_unread_dot.visible = not GameState.is_lore_read(_full_key)

func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable:
		return
	GameState.mark_lore_read(_full_key)
	_update_unread_dot()
	if room != null and room.has_method("open_lore_modal"):
		room.open_lore_modal(lore_title, lore_body)
