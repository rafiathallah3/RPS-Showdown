class_name LorePaper
extends Interactable
## Catatan lore di lantai ruangan; menampilkan titik unread sampai dibaca pemain.

@export var lore_id: String = "note_1"
@export var lore_title: String = "Torn Note"
@export_multiline var lore_body: String = "Someone left this here in a hurry..."

var _kunciLengkap: String = ""

@onready var _titikBelumDibaca: CanvasItem = $UnreadDot


func _ready() -> void:
	prompt_text = "Read Note"
	super._ready()
	_kunciLengkap = "%s:%s" % [_ambilIdRuang(), lore_id]
	_perbaruiTitikBelumDibaca()


func _ambilIdRuang() -> String:
	var nodeSaatIni: Node = get_parent()
	while nodeSaatIni != null:
		if "room_id" in nodeSaatIni:
			return str(nodeSaatIni.room_id)
		nodeSaatIni = nodeSaatIni.get_parent()
	return "default_room"


func _perbaruiTitikBelumDibaca() -> void:
	if _titikBelumDibaca != null:
		_titikBelumDibaca.visible = not GameState.is_lore_read(_kunciLengkap)


func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable:
		return
	GameState.mark_lore_read(_kunciLengkap)
	_perbaruiTitikBelumDibaca()
	if room != null and room.has_method("open_lore_modal"):
		room.open_lore_modal(lore_title, lore_body)
