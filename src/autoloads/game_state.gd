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

# ---------- Map generator settings (Landscape: Left -> Right) ----------
## Total nodes on the map, INCLUDING Start, the first Safe node and the Boss (minimum 3).
var jumlahNode: int = 10

const PETA_PUSAT_Y: float = 320.0
const PETA_START_X: float = 110.0
const PETA_SAFE_X: float = 225.0
const PETA_BOSS_X: float = 1020.0         # ideal Boss X position (used to space the layers)
const PETA_BARIS: int = 5                 # how many vertical slots a layer can use
const PETA_JARAK_BARIS: float = 110.0     # vertical distance between slots
const PETA_LEBAR_LAYER_MAX: int = 3       # max nodes stacked vertically in one layer
const PETA_JARAK_LAYER_MIN: float = 120.0 # min horizontal gap between columns (buttons are 80px)
const PETA_JARAK_LAYER_MAX: float = 170.0 # max horizontal gap between columns
const PETA_GOYANG_X: float = 14.0         # random horizontal wobble per node
const PETA_PELUANG_CABANG: float = 0.35   # chance a node gets a 2nd path rightward


## [posisi, koneksi ke kanan, isi (opsional)] per node. 0 = Start, 1 = Safe.
## Isi: "safe" = Safe zone, id di DATA_BOS = node boss. Tanpa isi = node acak (Battle / Chance / Safe).
const PETA_TETAP: Array = [
	[Vector2(110, 320), [1]],                     # 0 Start (kiri)
	[Vector2(225, 320), [2]],                     # 1 Safe
	[Vector2(345, 220), [3, 4, 5], "valentine"],  # 2 Mini-boss: Valentine
	[Vector2(485, 130), [6]],                     # 3
	[Vector2(485, 320), [7]],                     # 4
	[Vector2(485, 500), [8]],                     # 5
	[Vector2(635, 130), [9]],                     # 6
	[Vector2(635, 320), [9]],                     # 7
	[Vector2(635, 500), [9]],                     # 8
	[Vector2(785, 320), [10], "cataclysm"],       # 9 Mini-boss: Cataclysm
	[Vector2(905, 320), [11], "safe"],            # 10 Safe sebelum boss
	[Vector2(1025, 320), [], "deus"],             # 11 Boss: Deus (kanan)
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

# ---------- Inventory & Reveal Item ----------
const REVEAL_ITEM_ID: String = "recon_lens"
const STASH_SIZE: int = 16
const EQUIPPED_SIZE: int = 4
const PASSIVE_SIZE: int = 4

var inventory: Array[ItemData] = []
var stash_slots: Array[ItemData] = []
var equipped_slots: Array[ItemData] = []
var passive_slots: Array[ItemData] = []
var opened_chests: Dictionary = {}
var chest_rolled_loot: Dictionary = {}
var collected_items: Dictionary = {}
var read_lore: Dictionary = {}
var _all_items_cache: Array[ItemData] = []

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
	randomize()
	_init_inventory_slots()
	add_item(buatItemPlaceholderReveal())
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
	_init_inventory_slots()
	add_item(buatItemPlaceholderReveal())
	opened_chests.clear()
	chest_rolled_loot.clear()
	collected_items.clear()
	read_lore.clear()

func kalahTotal() -> void:
	resetSemuaData()
	Transisi.pindahKeFile(SCENE_DUNIA)

func _init_inventory_slots() -> void:
	stash_slots.resize(STASH_SIZE)
	stash_slots.fill(null)
	equipped_slots.resize(EQUIPPED_SIZE)
	equipped_slots.fill(null)
	passive_slots.resize(PASSIVE_SIZE)
	passive_slots.fill(null)
	inventory.clear()


func _sync_inventory_list() -> void:
	inventory.clear()
	for item in equipped_slots:
		if item != null:
			inventory.append(item)
	for item in stash_slots:
		if item != null:
			inventory.append(item)
	for item in passive_slots:
		if item != null:
			inventory.append(item)


func get_slot_array(section: String) -> Array[ItemData]:
	match section:
		"stash":
			return stash_slots
		"equipped":
			return equipped_slots
		"passive":
			return passive_slots
	return []


func get_slot_item(section: String, index: int) -> ItemData:
	var arr := get_slot_array(section)
	if index < 0 or index >= arr.size():
		return null
	return arr[index]


func can_place_in_section(item: ItemData, section: String) -> bool:
	if item == null:
		return true
	if item.is_map_only() or is_reveal_item(item):
		return section == "stash"
	if item.is_passive():
		return section == "passive" or section == "stash"
	return section == "stash" or section == "equipped"


func add_item(item: ItemData) -> bool:
	if item == null:
		return false
	if item.is_map_only() or is_reveal_item(item):
		var st_idx := stash_slots.find(null)
		if st_idx == -1:
			return false
		stash_slots[st_idx] = item
	elif item.is_passive():
		var p_idx := passive_slots.find(null)
		if p_idx != -1:
			passive_slots[p_idx] = item
		else:
			var st_idx := stash_slots.find(null)
			if st_idx == -1:
				return false
			stash_slots[st_idx] = item
	else:
		var eq_idx := equipped_slots.find(null)
		if eq_idx != -1:
			equipped_slots[eq_idx] = item
		else:
			var st_idx := stash_slots.find(null)
			if st_idx == -1:
				return false
			stash_slots[st_idx] = item
	_sync_inventory_list()
	inventory_changed.emit(item)
	return true


func swap_slots(from_sec: String, from_idx: int, to_sec: String, to_idx: int) -> bool:
	var from_arr := get_slot_array(from_sec)
	var to_arr := get_slot_array(to_sec)
	if from_idx < 0 or from_idx >= from_arr.size() or to_idx < 0 or to_idx >= to_arr.size():
		return false
	if from_sec == to_sec and from_idx == to_idx:
		return true
	var from_item: ItemData = from_arr[from_idx]
	var to_item: ItemData = to_arr[to_idx]
	if not can_place_in_section(from_item, to_sec) or not can_place_in_section(to_item, from_sec):
		return false
	from_arr[from_idx] = to_item
	to_arr[to_idx] = from_item
	_sync_inventory_list()
	inventory_changed.emit(from_item)
	return true


func quick_toggle_equip(section: String, index: int) -> bool:
	var item := get_slot_item(section, index)
	if item == null:
		return false
	if item.is_map_only() or is_reveal_item(item):
		return false
	if item.is_passive():
		if section == "stash":
			var p_idx := passive_slots.find(null)
			if p_idx == -1:
				return false
			return swap_slots("stash", index, "passive", p_idx)
		elif section == "passive":
			var st_idx := stash_slots.find(null)
			if st_idx == -1:
				return false
			return swap_slots("passive", index, "stash", st_idx)
		return false
	if section == "stash":
		var eq_idx := equipped_slots.find(null)
		if eq_idx == -1:
			return false
		return swap_slots("stash", index, "equipped", eq_idx)
	elif section == "equipped":
		var st_idx := stash_slots.find(null)
		if st_idx == -1:
			return false
		return swap_slots("equipped", index, "stash", st_idx)
	return false


func remove_slot_item(section: String, index: int) -> ItemData:
	var arr := get_slot_array(section)
	if index < 0 or index >= arr.size():
		return null
	var removed: ItemData = arr[index]
	if removed == null:
		return null
	arr[index] = null
	_sync_inventory_list()
	inventory_changed.emit(removed)
	return removed


func consume_equipped_item(item: ItemData) -> bool:
	if item == null:
		return false
	var idx := equipped_slots.find(item)
	if idx == -1:
		return false
	equipped_slots[idx] = null
	_sync_inventory_list()
	inventory_changed.emit(item)
	return true


func get_equipped_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in equipped_slots:
		if item != null:
			result.append(item)
	return result


func get_passive_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in passive_slots:
		if item != null:
			result.append(item)
	return result


func get_total_item_count() -> int:
	return inventory.size()

func buatItemPlaceholderReveal() -> ItemData:
	var item := ItemData.new()
	item.id = REVEAL_ITEM_ID
	item.display_name = "Recon Lens"
	item.description = "Use from Inventory on the map to pick one '?' node and reveal only that node."
	item.item_type = ItemData.ItemType.MAP
	item.icon = _buatIkonPlaceholderReveal()
	return item

func _buatIkonPlaceholderReveal() -> ImageTexture:
	const PATTERN: Array[String] = [
		"................",
		"....OOOOOO......",
		"...OLLLLLLO.....",
		"..OLGGGGGGLO....",
		"..OLGWWGGGLO....",
		"..OLGWGGGGLO....",
		"..OLGGGGGGLO....",
		"...OLLLLLLO.....",
		"....OOOOOOHO....",
		"........OHHHO...",
		".........OHHHO..",
		"..........OHHHO.",
		"...........OHHO.",
		"............OO..",
		"................",
		"................",
	]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(16):
		var row: String = PATTERN[y]
		for x in range(16):
			match row[x]:
				"O": img.set_pixel(x, y, Color("#0f0d0c"))
				"L": img.set_pixel(x, y, Color("#c4b392"))
				"G": img.set_pixel(x, y, Color("#4ea8de"))
				"W": img.set_pixel(x, y, Color("#e0f4ff"))
				"H": img.set_pixel(x, y, Color("#8b5a2b"))
	return ImageTexture.create_from_image(img)

func is_reveal_item(item: ItemData) -> bool:
	if item == null:
		return false
	if "id" in item and str(item.id) == REVEAL_ITEM_ID:
		return true
	if "effect_type" in item and str(item.effect_type) == "reveal_node":
		return true
	var label: String = get_item_name(item).to_lower()
	return label.contains("recon") or label.contains("reveal") or label.contains("lens")

func get_item_name(item: ItemData) -> String:
	if item == null:
		return ""
	if item.display_name != "":
		return item.display_name
	return "Placeholder Item"

func get_item_desc(item: ItemData) -> String:
	if item == null:
		return ""
	if "deskripsi" in item and str(item.deskripsi) != "":
		return str(item.deskripsi)
	if "description" in item and str(item.description) != "":
		return str(item.description)
	return "Right-click to use."

func remove_item_at(index: int) -> ItemData:
	if index < 0 or index >= inventory.size():
		return null
	var removed: ItemData = inventory[index]
	var eq_idx := equipped_slots.find(removed)
	if eq_idx != -1:
		equipped_slots[eq_idx] = null
	else:
		var st_idx := stash_slots.find(removed)
		if st_idx != -1:
			stash_slots[st_idx] = null
		else:
			var p_idx := passive_slots.find(removed)
			if p_idx != -1:
				passive_slots[p_idx] = null
	_sync_inventory_list()
	inventory_changed.emit(removed)
	return removed

## Reveals ONLY `nodeId` without changing nodeSaatIni or starting an encounter.
func reveal_single_node(nodeId: int) -> bool:
	if nodeId < 0 or nodeId >= petaNode.size():
		return false
	var target: MapNodeData = petaNode[nodeId]
	if target.revealed:
		return false
	target.revealed = true
	return true

func mark_chest_opened(chest_key: String) -> void:
	if chest_key != "":
		opened_chests[chest_key] = true

func is_chest_opened(chest_key: String) -> bool:
	return opened_chests.get(chest_key, false)


func set_chest_rolled_loot(chest_key: String, items: Array[ItemData]) -> void:
	if chest_key != "":
		chest_rolled_loot[chest_key] = items.duplicate()


func get_chest_rolled_loot(chest_key: String) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if chest_rolled_loot.has(chest_key):
		for item in chest_rolled_loot[chest_key]:
			if item is ItemData:
				result.append(item)
	return result


func get_all_items() -> Array[ItemData]:
	if not _all_items_cache.is_empty():
		return _all_items_cache
	var dir := DirAccess.open("res://data/items")
	if dir == null:
		return _all_items_cache
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var clean := fname.trim_suffix(".remap")
			if clean.ends_with(".tres"):
				var res := load("res://data/items/" + clean)
				if res is ItemData:
					_all_items_cache.append(res)
		fname = dir.get_next()
	dir.list_dir_end()
	return _all_items_cache


func roll_rarity_loot(count: int) -> Array[ItemData]:
	var pool := get_all_items().duplicate()
	var picked: Array[ItemData] = []
	if pool.is_empty() or count <= 0:
		return picked

	for _i in range(mini(count, pool.size())):
		# Group remaining items by tier so each tier's drop_weight is respected cleanly
		var by_tier: Dictionary = {}
		var tier_weights: Dictionary = {}
		for item in pool:
			var tid: String = item.tier.id if item.tier != null else "common"
			var w: float = item.tier.drop_weight if item.tier != null else 55.0
			if not by_tier.has(tid):
				by_tier[tid] = []
				tier_weights[tid] = maxf(w, 0.1)
			by_tier[tid].append(item)

		var total_w: float = 0.0
		for w in tier_weights.values():
			total_w += w

		var roll := randf() * total_w
		var chosen_tid: String = by_tier.keys()[0]
		for tid in tier_weights.keys():
			roll -= tier_weights[tid]
			if roll <= 0.0:
				chosen_tid = tid
				break

		var candidates: Array = by_tier[chosen_tid]
		var chosen: ItemData = candidates[randi() % candidates.size()]
		picked.append(chosen)
		pool.erase(chosen)

	return picked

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

	var total: int = jumlahNode
	if total < 3:
		push_warning("jumlahNode minimal 3 (Start, Safe, Boss). Dipakai: 3")
		total = 3

	# 0: Start (kiri) and 1: Safe (selalu tepat setelah Start)
	petaNode.append(MapNodeData.new(0, MapNodeData.Type.START, Vector2(PETA_START_X, PETA_PUSAT_Y)))
	petaNode.append(MapNodeData.new(1, MapNodeData.Type.SAFEZONE, Vector2(PETA_SAFE_X, PETA_PUSAT_Y)))
	petaNode[0].connections.append(1)

	# Bagi sisa node menjadi beberapa kolom/layer acak dari kiri ke kanan
	var layerMuat: int = maxi(1, int((PETA_BOSS_X - PETA_SAFE_X) / PETA_JARAK_LAYER_MIN) - 1)
	var sisa: int = total - 3
	var lebarLayer: Array[int] = []
	while sisa > 0:
		var layerTersisa: int = maxi(layerMuat - lebarLayer.size(), 1)
		var lebarMin: int = clampi(ceili(float(sisa) / float(layerTersisa)), 1, PETA_LEBAR_LAYER_MAX)
		lebarMin = maxi(lebarMin, mini(2, sisa))
		var lebar: int = randi_range(lebarMin, mini(PETA_LEBAR_LAYER_MAX, sisa))
		lebarLayer.append(lebar)
		sisa -= lebar
	lebarLayer.shuffle()

	var jumlahLayer: int = lebarLayer.size()
	var jarakX: float = clampf(
		(PETA_BOSS_X - PETA_SAFE_X) / float(jumlahLayer + 1),
		PETA_JARAK_LAYER_MIN,
		PETA_JARAK_LAYER_MAX
	)

	# Tentukan checkpoint mini-boss di sepanjang jalur kiri -> kanan
	var idMiniboss: Array = DATA_BOS.keys().filter(func(id): return DATA_BOS[id]["mini"])
	var checkpoints: Dictionary = {}  # layer index -> miniboss id
	if idMiniboss.size() > 0 and jumlahLayer >= 2:
		var slot1: int = int(jumlahLayer / 3.0)
		var slot2: int = int(jumlahLayer * 2.0 / 3.0)
		if slot2 <= slot1:
			slot2 = slot1 + 1
		checkpoints[slot1] = idMiniboss[0]
		if idMiniboss.size() > 1 and slot2 < jumlahLayer:
			checkpoints[slot2] = idMiniboss[1]

	# Bangun layer demi layer dari kiri ke kanan
	var layerSebelumnya: Array[int] = [1]
	var xDipakai: float = PETA_SAFE_X
	for i in jumlahLayer:
		xDipakai += jarakX
		var layerIni: Array[int] = []
		for baris in _pilihBaris(lebarLayer[i]):
			var y: float = PETA_PUSAT_Y + (float(baris) - (PETA_BARIS - 1) / 2.0) * PETA_JARAK_BARIS
			var posisi := Vector2(xDipakai + randf_range(-PETA_GOYANG_X, PETA_GOYANG_X), y)
			var idBaru: int = petaNode.size()
			petaNode.append(MapNodeData.new(idBaru, _acakTipeNode(), posisi))
			layerIni.append(idBaru)
		_hubungkanLayer(layerSebelumnya, layerIni)
		layerSebelumnya = layerIni

		if checkpoints.has(i):
			xDipakai += jarakX
			var bosId: String = checkpoints[i]
			var idBos: int = petaNode.size()
			var dataBos := MapNodeData.new(idBos, MapNodeData.Type.MINIBOSS, Vector2(xDipakai, PETA_PUSAT_Y))
			dataBos.bos = bosId
			dataBos.revealed = true
			petaNode.append(dataBos)
			for idNode in layerSebelumnya:
				_tambahKoneksi(idNode, idBos)
			layerSebelumnya = [idBos]

	# Main Boss (selalu paling kanan / terakhir)
	xDipakai += jarakX
	var idBoss: int = petaNode.size()
	var dataBoss := MapNodeData.new(idBoss, MapNodeData.Type.BOSS, Vector2(xDipakai, PETA_PUSAT_Y))
	var idBossUtama: Array = DATA_BOS.keys().filter(func(id): return not DATA_BOS[id]["mini"])
	if idBossUtama.size() > 0:
		dataBoss.bos = idBossUtama[0]
		dataBoss.revealed = true
	petaNode.append(dataBoss)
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
			data.revealed = true
		for ke in PETA_TETAP[i][1]:
			data.connections.append(ke)
		petaNode.append(data)
	nodeSaatIni = 0
	bukaNodeTerhubung()

## Picks `lebar` different vertical slots, sorted top -> bottom.
func _pilihBaris(lebar: int) -> Array[int]:
	var semua: Array[int] = []
	for b in PETA_BARIS:
		semua.append(b)
	semua.shuffle()
	var terpilih: Array[int] = []
	for i in mini(lebar, PETA_BARIS):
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

## Connects two neighbouring columns so every node on the left has a path right,
## and every node on the right is reachable from the left.
func _hubungkanLayer(kiri: Array, kanan: Array) -> void:
	for idK in kiri:
		var tujuan: int = _terdekatY(idK, kanan)
		_tambahKoneksi(idK, tujuan)
		if kanan.size() > 1 and randf() < PETA_PELUANG_CABANG:
			var kandidat: Array = kanan.duplicate()
			kandidat.erase(tujuan)
			_tambahKoneksi(idK, _terdekatY(idK, kandidat))

	for idKa in kanan:
		var punyaMasuk: bool = false
		for idK in kiri:
			if idKa in petaNode[idK].connections:
				punyaMasuk = true
				break
		if not punyaMasuk:
			_tambahKoneksi(_terdekatY(idKa, kiri), idKa)

func _terdekatY(idAsal: int, daftarId: Array) -> int:
	var terbaik: int = daftarId[0]
	var jarakTerbaik: float = INF
	for idCalon in daftarId:
		var jarak: float = absf(petaNode[idCalon].position.y - petaNode[idAsal].position.y)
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
