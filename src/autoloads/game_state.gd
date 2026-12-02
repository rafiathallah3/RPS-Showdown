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
var jumlahNode: int = 10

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

## Peta tetap (bentuk dari screenshot versi teman). true = selalu pakai susunan ini,
## false = pakai generator acak di bawah (buatPeta) seperti biasa. Tipe node tetap diacak.
var pakaiPetaTetap: bool = true
## [posisi, koneksi ke atas, isi (opsional)] per node. 0 = Start, 1 = Safe.
## Isi: "safe" = Safe zone, id di DATA_BOS = node boss. Tanpa isi = node acak (Battle / Chance / Safe).
## Alur: Start -> Safe -> Valentine (mini-boss) -> 2 baris cabang -> Cataclysm (mini-boss)
##       -> Safe (istirahat) -> Deus (boss). Final boss Malik W menyusul setelah Deus.
const PETA_TETAP: Array = [
	[Vector2(380, 540), [1]],                     # 0 Start
	[Vector2(380, 430), [2]],                     # 1 Safe
	[Vector2(530, 320), [3, 4, 5], "valentine"],  # 2 Mini-boss: Valentine (wajib)
	[Vector2(230, 199), [6]],                     # 3
	[Vector2(380, 215), [7]],                     # 4
	[Vector2(680, 220), [8]],                     # 5
	[Vector2(80, 99), [9]],                       # 6
	[Vector2(380, 93), [9]],                      # 7
	[Vector2(530, 95), [9]],                      # 8
	[Vector2(380, -10), [10], "cataclysm"],       # 9 Mini-boss: Cataclysm (semua cabang bertemu di sini)
	[Vector2(380, -120), [11], "safe"],           # 10 Safe sebelum boss
	[Vector2(380, -235), [], "deus"],             # 11 Boss: Deus
]
## Boss di peta. "mini" = mini-boss yang jadi karakter playable setelah dikalahkan.
const DATA_BOS: Dictionary = {
	"valentine": {"nama": "Valentine", "mini": true, "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png"},
	"cataclysm": {"nama": "Cataclysm", "mini": true, "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png"},
	"deus": {"nama": "Deus", "mini": false, "sheet": "res://assets/sprites/characters/overworld/deus_sheet.png"},
}
## Ruangan boss: node boss di peta membuka ruangan ini dulu (dialog), baru duel.
const SCENE_RUANG_BOS: String = "res://src/overworld/rooms/room_boss.tscn"
const DIR_PORTRAIT: String = "res://assets/sprites/characters/portraits/"
var nodeBosAktif: int = -1

## Random weights for the nodes between Safe and Boss.
const PETA_BOBOT_TIPE: Dictionary = {
	MapNodeData.Type.BATTLE: 50,
	MapNodeData.Type.CHANCE: 25,
	MapNodeData.Type.SAFEZONE: 25,
}

var inventory: Array[ItemData] = []
var opened_chests: Dictionary = {}
var collected_items: Dictionary = {}
var read_lore: Dictionary = {}

# ---------- Karakter playable ----------
signal karakter_berganti(idKarakter: String)
signal karakter_terbuka(idKarakter: String)

const SCENE_CUTSCENE: String = "res://src/ui/opening_cutscene.tscn"
const FILE_SIMPAN_KARAKTER: String = "user://karakter.cfg"
## Urutan = urutan di menu pilih karakter. Iman terbuka dari awal, sisanya dibuka dengan mengalahkan mereka.
const DATA_KARAKTER: Dictionary = {
	"iman": {"nama": "Iman", "sheet": "res://assets/sprites/characters/overworld/iman_sheet.png"},
	"valentine": {"nama": "Valentine", "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png"},
	"cataclysm": {"nama": "Cataclysm", "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png"},
}
const KARAKTER_AWAL: String = "iman"

var karakterTerbuka: Array[String] = [KARAKTER_AWAL]
var karakterAktif: String = KARAKTER_AWAL
var karakterLawanAktif: String = ""   # id karakter rival yang sedang dilawan ("" = lawan biasa)
var notifKarakterBaru: Array[String] = []  # karakter yang baru terbuka, menunggu ditampilkan


func _ready() -> void:
	_muatKarakter()


func apakahKarakterTerbuka(idKarakter: String) -> bool:
	return idKarakter in karakterTerbuka


func gantiKarakter(idKarakter: String) -> void:
	if not apakahKarakterTerbuka(idKarakter) or idKarakter == karakterAktif:
		return
	karakterAktif = idKarakter
	_simpanKarakter()
	karakter_berganti.emit(idKarakter)


## Membuka karakter. Mengembalikan true kalau karakter itu baru terbuka sekarang.
func bukaKarakter(idKarakter: String) -> bool:
	if not DATA_KARAKTER.has(idKarakter) or apakahKarakterTerbuka(idKarakter):
		return false
	karakterTerbuka.append(idKarakter)
	notifKarakterBaru.append(idKarakter)
	_simpanKarakter()
	karakter_terbuka.emit(idKarakter)
	return true


func _simpanKarakter() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("karakter", "terbuka", karakterTerbuka)
	cfg.set_value("karakter", "aktif", karakterAktif)
	cfg.save(FILE_SIMPAN_KARAKTER)


func _muatKarakter() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_SIMPAN_KARAKTER) != OK:
		return
	karakterTerbuka.clear()
	for idKarakter in cfg.get_value("karakter", "terbuka", [KARAKTER_AWAL]):
		if DATA_KARAKTER.has(idKarakter) and not idKarakter in karakterTerbuka:
			karakterTerbuka.append(idKarakter)
	if not KARAKTER_AWAL in karakterTerbuka:
		karakterTerbuka.push_front(KARAKTER_AWAL)
	var aktif: String = cfg.get_value("karakter", "aktif", KARAKTER_AWAL)
	karakterAktif = aktif if aktif in karakterTerbuka else KARAKTER_AWAL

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
	if menang and karakterLawanAktif != "":
		bukaKarakter(karakterLawanAktif)
	karakterLawanAktif = ""
	idLawanAktif = ""
	namaLawanAktif = ""
	Transisi.pindahKeFile(SCENE_PETA)

func resetSemuaData() -> void:
	posisiPemainTersimpan = Vector2.ZERO
	adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	karakterLawanAktif = ""  # karakter yang sudah terbuka TIDAK direset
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
	if pakaiPetaTetap:
		_buatPetaTetap()
		return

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

func _buatPetaTetap() -> void:
	for i in PETA_TETAP.size():
		var isi: String = PETA_TETAP[i][2] if PETA_TETAP[i].size() > 2 else ""
		var tipe: MapNodeData.Type = _acakTipeNode()
		if i == 0:
			tipe = MapNodeData.Type.START
		elif i == 1 or isi == "safe":
			tipe = MapNodeData.Type.SAFEZONE
		elif DATA_BOS.has(isi):
			tipe = MapNodeData.Type.MINIBOSS if DATA_BOS[isi]["mini"] else MapNodeData.Type.BOSS
		var data := MapNodeData.new(i, tipe, PETA_TETAP[i][0])
		if DATA_BOS.has(isi):
			data.bos = isi
			data.revealed = true   # boss selalu terlihat di peta supaya pemain tahu tujuannya
		for ke in PETA_TETAP[i][1]:
			data.connections.append(ke)
		petaNode.append(data)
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
	karakterLawanAktif = ""
	# Node boss: lawan sesuai boss-nya. Mini-boss yang dikalahkan jadi karakter playable.
	if petaNode.size() > nodeId and DATA_BOS.has(petaNode[nodeId].bos):
		var bos: String = petaNode[nodeId].bos
		namaLawanAktif = DATA_BOS[bos]["nama"]
		if DATA_BOS[bos]["mini"] and DATA_KARAKTER.has(bos):
			karakterLawanAktif = bos
	Transisi.pindahKeFile(SCENE_BERTARUNG)
	
## Node boss / mini-boss: masuk ruangan boss dulu (bicara), duel dimulai dari sana.
func masukRuangBos(nodeId: int) -> void:
	nodeBosAktif = nodeId
	Transisi.pindahKeFile(SCENE_RUANG_BOS)


## Id boss di node ruangan boss yang sedang aktif ("" kalau bukan node boss).
func bosAktif() -> String:
	if nodeBosAktif < 0 or nodeBosAktif >= petaNode.size():
		return ""
	return petaNode[nodeBosAktif].bos


## Portrait karakter untuk dialog: sheet animasi idle kalau ada, kalau tidak gambar diam.
func portraitKarakter(idKarakter: String) -> Texture2D:
	for path in [DIR_PORTRAIT + idKarakter + "_idle_sheet.png", DIR_PORTRAIT + idKarakter + ".png"]:
		if ResourceLoader.exists(path):
			return load(path)
	return null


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
