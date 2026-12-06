class_name RoomExit
extends Interactable
## Pintu keluar ruangan eksplorasi untuk kembali ke peta kota lewat Transisi.

@export var target_scene: String = "res://src/overworld/city_map_nodes.tscn"
## Pintu pixel art (aspeirte/ruang_pixel/pintu_keluar.aseprite) menggantikan kotak hijau "EXIT".
const GAMBAR_PINTU: String = "res://assets/sprites/rooms/pintu_keluar.png"


func _ready() -> void:
	prompt_text = "Leave Area"
	super._ready()
	_pasang_gambar_pintu()
	_tambah_lampu_pintu()


func _pasang_gambar_pintu() -> void:
	if not ResourceLoader.exists(GAMBAR_PINTU):
		return
	for nama in ["Mat", "Arrow"]:
		var lama := get_node_or_null(nama)
		if lama != null:
			lama.visible = false
	var pintu := Sprite2D.new()
	pintu.name = "GambarPintu"
	pintu.texture = load(GAMBAR_PINTU)
	pintu.centered = false
	pintu.scale = Vector2(2, 2)
	pintu.position = Vector2(-40, -12)    # kusen tepat di dinding selatan, keset di lantai
	pintu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(pintu)
	move_child(pintu, 0)


func _tambah_lampu_pintu() -> void:
	var ruang := get_tree().current_scene
	if ruang == null or not bool(ruang.get("is_dark_room")):
		return
	var lampu := PointLight2D.new()
	lampu.name = "ExitBeacon"
	lampu.texture = OverworldUtil.buat_tekstur_cahaya_radial(128)
	lampu.color = Color(0.95, 0.72, 0.34, 1.0)
	lampu.energy = 0.65
	lampu.texture_scale = 0.95
	lampu.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(lampu)


func interact(_player: Node2D, _room: Node) -> void:
	if not is_interactable:
		return
	is_interactable = false
	set_highlighted(false)
	Sfx.mainkan("pintu_keluar")
	if GameState.node_saat_ini > 0 and GameState.node_saat_ini < GameState.peta_node.size():
		GameState.tandai_lawan_kalah("node_%d" % GameState.node_saat_ini)
	GameState.sedang_eksplorasi_pasca_duel = false
	GameState.bos_ruang_sudah_kalah = false
	GameState.node_bos_aktif = -1
	Transisi.pindah_ke_file(target_scene)
