class_name RoomExit
extends Interactable
## Pintu keluar ruangan eksplorasi untuk kembali ke peta kota lewat Transisi.

@export var target_scene: String = "res://src/overworld/city_map_nodes.tscn"


func _ready() -> void:
	prompt_text = "Leave Area"
	super._ready()
	_tambahLampuPintu()


func _tambahLampuPintu() -> void:
	var lampu := PointLight2D.new()
	lampu.name = "ExitBeacon"
	lampu.texture = SquareRoomBase._buatTeksturCahayaRadial(128)
	lampu.color = Color(0.95, 0.72, 0.34, 1.0)
	lampu.energy = 0.65
	lampu.texture_scale = 0.95
	lampu.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(lampu)


func interact(_player: Node2D, _room: Node) -> void:
	if not is_interactable:
		return
	Transisi.pindahKeFile(target_scene)
