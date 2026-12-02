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

# ---------- Map generator settings ----------
## Total nodes on the map, INCLUDING Start, the first Safe node and the Boss (minimum 3).
var jumlahNode: int = 8

const PETA_PUSAT_X: float = 380.0
const PETA_START_Y: float = 540.0
const PETA_SAFE_Y: float = 430.0
const PETA_BOSS_Y: float = 60.0           # ideal Boss height (used to space the layers)
const PETA_KOLOM: int = 5                 # how many horizontal slots a layer can use
const PETA_JARAK_KOLOM: float = 150.0     # horizontal distance between slots
const PETA_LEBAR_LAYER_MAX: int = 3       # max nodes side by side in one layer
const PETA_JARAK_LAYER_MIN: float = 110.0 # min vertical gap between rows (buttons are 80px)
const PETA_JARAK_LAYER_MAX: float = 130.0 # max vertical gap between rows
const PETA_GOYANG_Y: float = 12.0         # random vertical wobble per node
const PETA_PELUANG_CABANG: float = 0.35   # chance a node gets a 2nd path upward

## Random weights for the nodes between Safe and Boss.
const PETA_BOBOT_TIPE: Dictionary = {
	MapNodeData.Type.BATTLE: 50,
	MapNodeData.Type.CHANCE: 25,
	MapNodeData.Type.SAFEZONE: 25,
}

## Change these two paths to where you put your files.
const PATH_SUARA_JUMPSCARE: String = "res://Assets/ui/placeHolder.ogg"
const PATH_GAMBAR_JUMPSCARE: String = "res://Assets/PRABOWO.jpg"
const DURASI_JUMPSCARE: float = 0.5  # seconds the face stays on screen

## true = play the jumpscare on the next real scene (set from the main menu, cleared by Transisi).
var jumpscareTertunda: bool = false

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

## Jumpscare: sound + fullscreen face (zoom, shake, fade out). Called by Transisi.cekJumpscare().
## Files are loaded at runtime, so a wrong path only prints a warning instead of crashing the game.
func mainkanJumpscare(tunda: float = 0.0) -> void:
	if tunda > 0.0:
		await get_tree().create_timer(tunda).timeout

	# --- Sound (child of this autoload, so it survives scene changes) ---
	if ResourceLoader.exists(PATH_SUARA_JUMPSCARE):
		var pemutar := AudioStreamPlayer.new()
		pemutar.stream = load(PATH_SUARA_JUMPSCARE)
		add_child(pemutar)
		pemutar.finished.connect(pemutar.queue_free)
		pemutar.play()
	else:
		push_warning("Jumpscare: file suara tidak ditemukan: " + PATH_SUARA_JUMPSCARE)

	# --- Face (own layer above the transition, which is layer 100) ---
	if not ResourceLoader.exists(PATH_GAMBAR_JUMPSCARE):
		push_warning("Jumpscare: gambar tidak ditemukan: " + PATH_GAMBAR_JUMPSCARE)
		return

	var lapisan := CanvasLayer.new()
	lapisan.layer = 101
	add_child(lapisan)

	var wajah := TextureRect.new()
	wajah.texture = load(PATH_GAMBAR_JUMPSCARE)
	wajah.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wajah.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED  # fills the whole screen
	wajah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wajah.set_anchors_preset(Control.PRESET_FULL_RECT)
	wajah.pivot_offset = get_viewport().get_visible_rect().size / 2.0  # zoom from the center
	lapisan.add_child(wajah)

	# Zoom + shake at the same time, then fade out, then clean up
	var goyang := func(_t: float) -> void: wajah.position = Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(wajah, "scale", Vector2(1.3, 1.3), DURASI_JUMPSCARE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_method(goyang, 0.0, 1.0, DURASI_JUMPSCARE)
	tween.chain().tween_property(wajah, "modulate:a", 0.0, 0.2)
	tween.finished.connect(lapisan.queue_free)

func buatPeta() -> void:
	petaNode.clear()

	var total: int = jumlahNode
	if total < 3:
		push_warning("jumlahNode minimal 3 (Start, Safe, Boss). Dipakai: 3")
		total = 3

	# 0: Start (fixed) and 1: Safe (fixed, always right after Start)
	petaNode.append(MapNodeData.new(0, MapNodeData.Type.START, Vector2(PETA_PUSAT_X, PETA_START_Y)))
	petaNode.append(MapNodeData.new(1, MapNodeData.Type.SAFEZONE, Vector2(PETA_PUSAT_X, PETA_SAFE_Y)))
	petaNode[0].connections.append(1)

	# Split the remaining nodes (everything except Start, Safe, Boss) into random layers.
	# The number of layers is capped to what fits on screen (as long as the node count allows it).
	var layerMuat: int = maxi(1, int((PETA_SAFE_Y - PETA_BOSS_Y) / PETA_JARAK_LAYER_MIN) - 1)
	var sisa: int = total - 3
	var lebarLayer: Array[int] = []
	while sisa > 0:
		var layerTersisa: int = maxi(layerMuat - lebarLayer.size(), 1)
		var lebarMin: int = clampi(ceili(float(sisa) / float(layerTersisa)), 1, PETA_LEBAR_LAYER_MAX)
		lebarMin = maxi(lebarMin, mini(2, sisa))  # prefer 2-3 wide layers
		var lebar: int = randi_range(lebarMin, mini(PETA_LEBAR_LAYER_MAX, sisa))
		lebarLayer.append(lebar)
		sisa -= lebar
	lebarLayer.shuffle()  # so the wide layer isn't always at the bottom

	var jumlahLayer: int = lebarLayer.size()
	var jarakY: float = clampf(
		(PETA_SAFE_Y - PETA_BOSS_Y) / float(jumlahLayer + 1),
		PETA_JARAK_LAYER_MIN,
		PETA_JARAK_LAYER_MAX
	)

	# Build layer by layer, bottom -> top
	var layerSebelumnya: Array[int] = [1]
	for i in jumlahLayer:
		var y: float = PETA_SAFE_Y - jarakY * float(i + 1)
		var layerIni: Array[int] = []
		for kolom in _pilihKolom(lebarLayer[i]):
			var x: float = PETA_PUSAT_X + (float(kolom) - (PETA_KOLOM - 1) / 2.0) * PETA_JARAK_KOLOM
			var posisi := Vector2(x, y + randf_range(-PETA_GOYANG_Y, PETA_GOYANG_Y))
			var idBaru: int = petaNode.size()
			petaNode.append(MapNodeData.new(idBaru, _acakTipeNode(), posisi))
			layerIni.append(idBaru)
		_hubungkanLayer(layerSebelumnya, layerIni)
		layerSebelumnya = layerIni

	# Boss (fixed, always last)
	var idBoss: int = petaNode.size()
	var posisiBoss := Vector2(PETA_PUSAT_X, PETA_SAFE_Y - jarakY * float(jumlahLayer + 1))
	petaNode.append(MapNodeData.new(idBoss, MapNodeData.Type.BOSS, posisiBoss))
	for idNode in layerSebelumnya:
		_tambahKoneksi(idNode, idBoss)

	nodeSaatIni = 0
	bukaNodeTerhubung()

## Picks `lebar` different horizontal slots, sorted left -> right.
func _pilihKolom(lebar: int) -> Array[int]:
	var semua: Array[int] = []
	for k in PETA_KOLOM:
		semua.append(k)
	semua.shuffle()
	var terpilih: Array[int] = []
	for i in mini(lebar, PETA_KOLOM):
		terpilih.append(semua[i])
	terpilih.sort()
	return terpilih

## Weighted random type (Battle / Chance / Safe).
func _acakTipeNode() -> MapNodeData.Type:
	var totalBobot: int = 0
	for bobot in PETA_BOBOT_TIPE.values():
		totalBobot += bobot
	var lempar: int = randi_range(1, totalBobot)
	for tipe in PETA_BOBOT_TIPE:
		lempar -= PETA_BOBOT_TIPE[tipe]
		if lempar <= 0:
			return tipe
	return MapNodeData.Type.BATTLE

## Connects two neighbouring layers so that:
## - every node below has at least one path up
## - every node above can be reached from below (no orphans / dead ends)
func _hubungkanLayer(bawah: Array, atas: Array) -> void:
	for idB in bawah:
		var tujuan: int = _terdekatX(idB, atas)
		_tambahKoneksi(idB, tujuan)
		# Sometimes add a second path to the next-closest node for branching
		if atas.size() > 1 and randf() < PETA_PELUANG_CABANG:
			var kandidat: Array = atas.duplicate()
			kandidat.erase(tujuan)
			_tambahKoneksi(idB, _terdekatX(idB, kandidat))

	for idA in atas:
		var punyaMasuk: bool = false
		for idB in bawah:
			if idA in petaNode[idB].connections:
				punyaMasuk = true
				break
		if not punyaMasuk:
			_tambahKoneksi(_terdekatX(idA, bawah), idA)

func _terdekatX(idAsal: int, daftarId: Array) -> int:
	var terbaik: int = daftarId[0]
	var jarakTerbaik: float = INF
	for idCalon in daftarId:
		var jarak: float = absf(petaNode[idCalon].position.x - petaNode[idAsal].position.x)
		if jarak < jarakTerbaik:
			jarakTerbaik = jarak
			terbaik = idCalon
	return terbaik

func _tambahKoneksi(dari: int, ke: int) -> void:
	if not ke in petaNode[dari].connections:
		petaNode[dari].connections.append(ke)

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
