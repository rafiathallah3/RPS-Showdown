extends CanvasLayer
## Global screen fade (autoload "Transisi").
## pindahKeFile / pindahKePacked: fade to dark -> change scene -> fade back in.
## While a fade runs, the overlay swallows mouse input so nothing gets clicked twice.

const WARNA := Color(0.051, 0.043, 0.078)   # same dark as the loading screen background
const DURASI_KELUAR: float = 0.35
const DURASI_MASUK: float = 0.35

var sedangTransisi: bool = false
var _tirai: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tirai = ColorRect.new()
	_tirai.color = WARNA
	_tirai.modulate.a = 0.0
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tirai.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tirai)


func pindahKeFile(pathScene: String) -> void:
	if sedangTransisi:
		return
	await _gelap()
	get_tree().change_scene_to_file(pathScene)
	await _terang()


func pindahKePacked(scene: PackedScene) -> void:
	if sedangTransisi:
		return
	await _gelap()
	get_tree().change_scene_to_packed(scene)
	await _terang()


func _gelap() -> void:
	sedangTransisi = true
	_tirai.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_tirai, "modulate:a", 1.0, DURASI_KELUAR * (1.0 - _tirai.modulate.a))
	await tw.finished


func _terang() -> void:
	# wait until the new scene is in the tree and has drawn once
	await get_tree().process_frame
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_tirai, "modulate:a", 0.0, DURASI_MASUK)
	await tw.finished
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sedangTransisi = false
