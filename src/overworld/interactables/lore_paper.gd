class_name LorePaper
extends Interactable
## Catatan lore di lantai ruangan; menampilkan titik unread sampai dibaca pemain.

@export var lore_id: String = "note_1"
@export var lore_title: String = "Torn Note"
@export_multiline var lore_body: String = "Someone left this here in a hurry..."

var _kunci_lengkap: String = ""

@onready var _titik_belum_dibaca: CanvasItem = $UnreadDot


func _ready() -> void:
	prompt_text = "Read Note"
	super._ready()
	_kunci_lengkap = "%s:%s" % [ambil_id_ruang(), lore_id]
	_perbarui_titik_belum_dibaca()


func _perbarui_titik_belum_dibaca() -> void:
	if _titik_belum_dibaca != null:
		_titik_belum_dibaca.visible = not GameState.apakah_lore_terbaca(_kunci_lengkap)


func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable:
		return
	Sfx.mainkan("kertas_lore")
	GameState.tandai_lore_terbaca(_kunci_lengkap)
	_perbarui_titik_belum_dibaca()
	if room != null and room.has_method("buka_modal_lore"):
		room.buka_modal_lore(lore_title, lore_body)
