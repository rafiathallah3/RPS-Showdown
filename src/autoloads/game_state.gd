extends Node

signal inventory_changed(item: ItemData)

const SCENE_DUNIA: String = "res://src/overworld/city_map_nodes.tscn"
const SCENE_PETA: String = "res://src/overworld/city_map_nodes.tscn"
const SCENE_BERTARUNG: String = "res://src/combat/fighting.tscn"
const SCENE_LOADING: String = "res://src/ui/loading_screen.tscn"
const SCENE_KEJADIAN: String = "res://src/overworld/rooms/chance_room.tscn"
const SCENE_MENU: String = "res://src/ui/main_menu.tscn"

const ROOM_SCENES: Array[String] = [
	"res://src/overworld/rooms/room_back_alley.tscn",
	"res://src/overworld/rooms/room_abandoned_shop.tscn",
	"res://src/overworld/rooms/room_rooftop_courtyard.tscn",
]

var posisiPemainTersimpan: Vector2 = Vector2.ZERO
var adaPosisiTersimpan: bool = false
var idLawanAktif: String = ""
var namaLawanAktif: String = ""
var daftarLawanKalah: Dictionary = {}
var sceneTujuan: String = ""  # scene the loading screen should open next

var petaNode: Array[MapNodeData] = []
var nodeSaatIni: int = 0

var inventory: Array[ItemData] = []
var opened_chests: Dictionary = {}
var collected_items: Dictionary = {}
var read_lore: Dictionary = {}

func mulaiPertarungan(idLawan: String, namaLawan: String, posisiPemain: Vector2) -> void:
	idLawanAktif = idLawan
	namaLawanAktif = namaLawan
	posisiPemainTersimpan = posisiPemain
	adaPosisiTersimpan = true
	Transisi.pindahKeFile(SCENE_BERTARUNG)

func tandaiLawanKalah(idLawan: String) -> void:
	if idLawan != "":
		daftarLawanKalah[idLawan] = true

func apakahLawanKalah(idLawan: String) -> bool:
	return daftarLawanKalah.get(idLawan, false)
	
func keluarKeMenu() -> void:
	resetSemuaData()
	Transisi.pindahKeFile(SCENE_MENU)

func kembaliKeDunia(menang: bool) -> void:
	if menang and idLawanAktif != "":
		tandaiLawanKalah(idLawanAktif)
	else:
		adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	Transisi.pindahKeFile(SCENE_PETA)

func resetSemuaData() -> void:
	posisiPemainTersimpan = Vector2.ZERO
	adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	daftarLawanKalah.clear()
	petaNode.clear()
	nodeSaatIni = 0
	inventory.clear()
	opened_chests.clear()
	collected_items.clear()
	read_lore.clear()

func kalahTotal() -> void:
	resetSemuaData()
	Transisi.pindahKeFile(SCENE_DUNIA)

func add_item(item: ItemData) -> void:
	if item == null:
		return
	inventory.append(item)
	inventory_changed.emit(item)

func mark_chest_opened(chest_key: String) -> void:
	if chest_key != "":
		opened_chests[chest_key] = true

func is_chest_opened(chest_key: String) -> bool:
	return opened_chests.get(chest_key, false)

func mark_item_collected(item_key: String) -> void:
	if item_key != "":
		collected_items[item_key] = true

func is_item_collected(item_key: String) -> bool:
	return collected_items.get(item_key, false)

func mark_lore_read(lore_key: String) -> void:
	if lore_key != "":
		read_lore[lore_key] = true

func is_lore_read(lore_key: String) -> bool:
	return read_lore.get(lore_key, false)

func enter_exploration_room(room_scene_path: String) -> void:
	Transisi.pindahKeFile(room_scene_path)

## Pindah ke scene melalui loading screen (animasi TV + background loading).
func pindahDenganLoading(pathScene: String) -> void:
	sceneTujuan = pathScene
	Transisi.pindahKeFile(SCENE_LOADING)  # transisi kotak ke loading screen

func buatPeta() -> void:
	petaNode.clear()

	# 0: Start (bottom)
	petaNode.append(MapNodeData.new(0, MapNodeData.Type.START, Vector2(380, 540)))

	# 1: Safe hub above Start
	petaNode.append(MapNodeData.new(1, MapNodeData.Type.SAFEZONE, Vector2(380, 430)))
	petaNode[0].connections = [1]

	# 2, 3, 4: Left (Battle), Center (Safe), Right (Chance)
	petaNode.append(MapNodeData.new(2, MapNodeData.Type.BATTLE, Vector2(180, 300)))
	petaNode.append(MapNodeData.new(3, MapNodeData.Type.SAFEZONE, Vector2(380, 300)))
	petaNode.append(MapNodeData.new(4, MapNodeData.Type.CHANCE, Vector2(580, 300)))
	petaNode[1].connections = [2, 3, 4]

	# 5, 6: Upper-right branch from Chance (Battle & Safe)
	petaNode.append(MapNodeData.new(5, MapNodeData.Type.BATTLE, Vector2(490, 170)))
	petaNode.append(MapNodeData.new(6, MapNodeData.Type.SAFEZONE, Vector2(670, 170)))

	petaNode[2].connections = [7]
	petaNode[3].connections = [7]
	petaNode[4].connections = [5, 6]

	# 7: Boss at top
	petaNode.append(MapNodeData.new(7, MapNodeData.Type.BOSS, Vector2(380, 60)))
	petaNode[5].connections = [7]
	petaNode[6].connections = [7]

	nodeSaatIni = 0
	bukaNodeTerhubung()

func bukaNodeTerhubung() -> void:
	petaNode[nodeSaatIni].visited = true
	petaNode[nodeSaatIni].revealed = true
	for idTerhubung in petaNode[nodeSaatIni].connections:
		petaNode[idTerhubung].revealed = true

func pindahKeNode(nodeId: int) -> void:
	nodeSaatIni = nodeId
	bukaNodeTerhubung()

func mulaiPertarunganDariPeta(nodeId: int) -> void:
	idLawanAktif = "node_%d" % nodeId
	namaLawanAktif = "Encounter"
	Transisi.pindahKeFile(SCENE_BERTARUNG)
	
func mulaiKejadianDariPeta(nodeId: int) -> void:
	idLawanAktif = "node_%d" % nodeId
	namaLawanAktif = "Chance Event"
	Transisi.pindahKeFile(SCENE_KEJADIAN)

func selesaiKejadian() -> void:
	if idLawanAktif != "":
		tandaiLawanKalah(idLawanAktif)
	idLawanAktif = ""
	namaLawanAktif = ""
	Transisi.pindahKeFile(SCENE_DUNIA)

## Shortcut global F11 / Alt+Enter buat toggle fullscreen <-> windowed.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var tekanF11: bool = event.keycode == KEY_F11
		var tekanAltEnter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if tekanF11 or tekanAltEnter:
			toggleFullscreen()
			get_viewport().set_input_as_handled()

func toggleFullscreen() -> void:
	var modeSaatIni: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if modeSaatIni == DisplayServer.WINDOW_MODE_FULLSCREEN or modeSaatIni == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
