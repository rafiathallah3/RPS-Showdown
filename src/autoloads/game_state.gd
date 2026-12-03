extends Node
## Koordinator state global (autoload "GameState").
## Logika berat dipisah ke MapGenerator, InventoryState, dan CharacterSave.

signal inventory_berubah(item: ItemData)
signal karakter_berganti(id_karakter: String)
signal karakter_terbuka(id_karakter: String)

const SCENE_PETA: String = "res://src/overworld/city_map_nodes.tscn"
const SCENE_BERTARUNG: String = "res://src/combat/fighting.tscn"
const SCENE_LOADING: String = "res://src/ui/loading_screen.tscn"
const SCENE_KEJADIAN: String = "res://src/overworld/rooms/chance_room.tscn"
const SCENE_MENU: String = "res://src/ui/main_menu.tscn"
const SCENE_RUANG_BOS: String = "res://src/overworld/rooms/room_boss.tscn"
const SCENE_CUTSCENE: String = "res://src/ui/opening_cutscene.tscn"

const SCENE_RUANG_EKSPLORASI: Array[String] = [
	"res://src/overworld/rooms/room_back_alley.tscn",
	"res://src/overworld/rooms/room_abandoned_shop.tscn",
	"res://src/overworld/rooms/room_rooftop_courtyard.tscn",
]

const DATA_BOS: Dictionary = {
	"valentine": {"nama": "Valentine", "mini": true, "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png"},
	"cataclysm": {"nama": "Cataclysm", "mini": true, "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png"},
	"deus": {"nama": "Deus", "mini": false, "sheet": "res://assets/sprites/characters/overworld/deus_sheet.png"},
}
const DIR_PORTRAIT: String = "res://assets/sprites/characters/portraits/"

const DATA_KARAKTER: Dictionary = {
	"iman": {"nama": "Iman", "sheet": "res://assets/sprites/characters/overworld/iman_sheet.png"},
	"valentine": {"nama": "Valentine", "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png"},
	"cataclysm": {"nama": "Cataclysm", "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png"},
}
const KARAKTER_AWAL: String = "iman"

const REVEAL_ITEM_ID: String = InventoryState.REVEAL_ITEM_ID
const STASH_SIZE: int = InventoryState.STASH_SIZE
const EQUIPPED_SIZE: int = InventoryState.EQUIPPED_SIZE
const PASSIVE_SIZE: int = InventoryState.PASSIVE_SIZE

var posisi_pemain_tersimpan: Vector2 = Vector2.ZERO
var ada_posisi_tersimpan: bool = false
var id_lawan_aktif: String = ""
var nama_lawan_aktif: String = ""
var daftar_lawan_kalah: Dictionary = {}
var scene_tujuan: String = ""

var peta_node: Array[MapNodeData] = []
var node_saat_ini: int = 0
var jumlah_node: int = 10
var node_bos_aktif: int = -1

var peti_terbuka: Dictionary = {}
var loot_peti_tergulung: Dictionary = {}
var item_terambil: Dictionary = {}
var lore_terbaca: Dictionary = {}

var karakter_lawan_aktif: String = ""

var _inv := InventoryState.new()
var _karakter := CharacterSave.new(KARAKTER_AWAL, DATA_KARAKTER)

# Akses langsung yang tetap kompatibel dengan seluruh scene
var inventory: Array[ItemData]:
	get: return _inv.inventory
var stash_slots: Array[ItemData]:
	get: return _inv.stash_slots
var equipped_slots: Array[ItemData]:
	get: return _inv.equipped_slots
var passive_slots: Array[ItemData]:
	get: return _inv.passive_slots
var daftar_karakter_terbuka: Array[String]:
	get: return _karakter.daftar_terbuka
var karakter_aktif: String:
	get: return _karakter.karakter_aktif
var notif_karakter_baru: Array[String]:
	get: return _karakter.notif_baru


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inv.reset()
	tambah_item(buat_item_placeholder_reveal())
	_karakter.muat()


# ---------- Karakter playable ----------
func apakah_karakter_terbuka(id_karakter: String) -> bool:
	return _karakter.apakah_terbuka(id_karakter)


func ganti_karakter(id_karakter: String) -> void:
	if _karakter.ganti(id_karakter):
		karakter_berganti.emit(id_karakter)


func buka_karakter(id_karakter: String) -> bool:
	if _karakter.buka(id_karakter):
		karakter_terbuka.emit(id_karakter)
		return true
	return false


# ---------- Alur scene & pertarungan ----------
func mulai_pertarungan(id_lawan: String, nama_lawan: String, posisi_pemain: Vector2) -> void:
	id_lawan_aktif = id_lawan
	nama_lawan_aktif = nama_lawan
	posisi_pemain_tersimpan = posisi_pemain
	ada_posisi_tersimpan = true
	Transisi.pindah_ke_file(SCENE_BERTARUNG)


func tandai_lawan_kalah(id_lawan: String) -> void:
	if id_lawan != "":
		daftar_lawan_kalah[id_lawan] = true


func apakah_lawan_kalah(id_lawan: String) -> bool:
	return daftar_lawan_kalah.get(id_lawan, false)


func keluar_ke_menu() -> void:
	reset_semua_data()
	Transisi.pindah_ke_file(SCENE_MENU)


func kembali_ke_dunia(menang: bool) -> void:
	if menang and id_lawan_aktif != "":
		tandai_lawan_kalah(id_lawan_aktif)
	else:
		ada_posisi_tersimpan = false
	if menang and karakter_lawan_aktif != "":
		buka_karakter(karakter_lawan_aktif)
	karakter_lawan_aktif = ""
	id_lawan_aktif = ""
	nama_lawan_aktif = ""
	Transisi.pindah_ke_file(SCENE_PETA)


func reset_semua_data() -> void:
	posisi_pemain_tersimpan = Vector2.ZERO
	ada_posisi_tersimpan = false
	id_lawan_aktif = ""
	nama_lawan_aktif = ""
	karakter_lawan_aktif = ""  # karakter yang sudah terbuka TIDAK direset
	node_bos_aktif = -1
	scene_tujuan = ""
	daftar_lawan_kalah.clear()
	peta_node.clear()
	node_saat_ini = 0
	_inv.reset()
	tambah_item(buat_item_placeholder_reveal())
	peti_terbuka.clear()
	loot_peti_tergulung.clear()
	item_terambil.clear()
	lore_terbaca.clear()


func kalah_total() -> void:
	reset_semua_data()
	Transisi.pindah_ke_file(SCENE_PETA)


# ---------- Delegasi Inventory ----------
func ambil_array_slot(bagian: String) -> Array[ItemData]:
	return _inv.ambil_array_slot(bagian)


func ambil_item_slot(bagian: String, indeks: int) -> ItemData:
	return _inv.ambil_item_slot(bagian, indeks)


func boleh_taruh_di_bagian(item: ItemData, bagian: String) -> bool:
	return _inv.boleh_taruh_di_bagian(item, bagian)


func tambah_item(item: ItemData) -> bool:
	if not _inv.tambah_item(item):
		return false
	inventory_berubah.emit(item)
	return true


func tukar_slot(dari_bagian: String, dari_idx: int, ke_bagian: String, ke_idx: int) -> bool:
	var res := _inv.tukar_slot(dari_bagian, dari_idx, ke_bagian, ke_idx)
	if not res["ok"]:
		return false
	inventory_berubah.emit(res["item"])
	return true


func cepat_toggle_equip(bagian: String, indeks: int) -> bool:
	var item := ambil_item_slot(bagian, indeks)
	if item == null or item.is_map_only() or adalah_item_reveal(item):
		return false
	if item.is_passive():
		if bagian == "stash":
			var p_idx := _inv.passive_slots.find(null)
			return false if p_idx == -1 else tukar_slot("stash", indeks, "passive", p_idx)
		elif bagian == "passive":
			var st_idx := _inv.stash_slots.find(null)
			return false if st_idx == -1 else tukar_slot("passive", indeks, "stash", st_idx)
		return false
	if bagian == "stash":
		var eq_idx := _inv.equipped_slots.find(null)
		return false if eq_idx == -1 else tukar_slot("stash", indeks, "equipped", eq_idx)
	elif bagian == "equipped":
		var st_idx := _inv.stash_slots.find(null)
		return false if st_idx == -1 else tukar_slot("equipped", indeks, "stash", st_idx)
	return false


func hapus_item_slot(bagian: String, indeks: int) -> ItemData:
	var terhapus := _inv.hapus_item_slot(bagian, indeks)
	if terhapus != null:
		inventory_berubah.emit(terhapus)
	return terhapus


func pakai_item_equip(item: ItemData) -> bool:
	if not _inv.pakai_item_equip(item):
		return false
	inventory_berubah.emit(item)
	return true


func hapus_item_di(indeks: int) -> ItemData:
	var terhapus := _inv.hapus_item_di(indeks)
	if terhapus != null:
		inventory_berubah.emit(terhapus)
	return terhapus


func ambil_item_equip() -> Array[ItemData]:
	return _inv.ambil_item_equip()


func ambil_item_passive() -> Array[ItemData]:
	return _inv.ambil_item_passive()


func ambil_jumlah_total_item() -> int:
	return _inv.inventory.size()


func buat_item_placeholder_reveal() -> ItemData:
	return _inv.buat_item_placeholder_reveal()


func adalah_item_reveal(item: ItemData) -> bool:
	return InventoryState.adalah_item_reveal(item)


func ambil_nama_item(item: ItemData) -> String:
	return InventoryState.ambil_nama_item(item)


func ambil_deskripsi_item(item: ItemData) -> String:
	return InventoryState.ambil_deskripsi_item(item)


func ambil_semua_item() -> Array[ItemData]:
	return _inv.ambil_semua_item()


func gulung_loot_rarity(jumlah: int) -> Array[ItemData]:
	return _inv.gulung_loot_rarity(jumlah)


# ---------- Status Dunia (Peti, Item, Lore) ----------
func buka_satu_node(node_id: int) -> bool:
	if node_id < 0 or node_id >= peta_node.size():
		return false
	var target: MapNodeData = peta_node[node_id]
	if target.revealed:
		return false
	target.revealed = true
	return true


func tandai_peti_terbuka(kunci_peti: String) -> void:
	if kunci_peti != "":
		peti_terbuka[kunci_peti] = true


func apakah_peti_terbuka(kunci_peti: String) -> bool:
	return peti_terbuka.get(kunci_peti, false)


func atur_loot_peti(kunci_peti: String, daftar_item: Array[ItemData]) -> void:
	if kunci_peti != "":
		loot_peti_tergulung[kunci_peti] = daftar_item.duplicate()


func ambil_loot_peti(kunci_peti: String) -> Array[ItemData]:
	var hasil: Array[ItemData] = []
	if loot_peti_tergulung.has(kunci_peti):
		for item in loot_peti_tergulung[kunci_peti]:
			if item is ItemData:
				hasil.append(item)
	return hasil


func tandai_item_terambil(kunci_item: String) -> void:
	if kunci_item != "":
		item_terambil[kunci_item] = true


func apakah_item_terambil(kunci_item: String) -> bool:
	return item_terambil.get(kunci_item, false)


func tandai_lore_terbaca(kunci_lore: String) -> void:
	if kunci_lore != "":
		lore_terbaca[kunci_lore] = true


func apakah_lore_terbaca(kunci_lore: String) -> bool:
	return lore_terbaca.get(kunci_lore, false)


# ---------- Peta & Navigasi ----------
func masuk_ruang_eksplorasi(path_scene_ruang: String) -> void:
	Transisi.pindah_ke_file(path_scene_ruang)


func pindah_dengan_loading(path_scene: String) -> void:
	scene_tujuan = path_scene
	Transisi.pindah_ke_file(SCENE_LOADING)


func buat_peta() -> void:
	peta_node = MapGenerator.buat_peta(jumlah_node, DATA_BOS)
	node_saat_ini = 0
	buka_node_terhubung()


func buka_node_terhubung() -> void:
	if node_saat_ini < 0 or node_saat_ini >= peta_node.size():
		return
	peta_node[node_saat_ini].visited = true
	peta_node[node_saat_ini].revealed = true
	for id_terhubung in peta_node[node_saat_ini].connections:
		if id_terhubung >= 0 and id_terhubung < peta_node.size():
			peta_node[id_terhubung].revealed = true


func pindah_ke_node(node_id: int) -> void:
	if node_id < 0 or node_id >= peta_node.size():
		return
	node_saat_ini = node_id
	buka_node_terhubung()


func mulai_pertarungan_dari_peta(node_id: int) -> void:
	id_lawan_aktif = "node_%d" % node_id
	nama_lawan_aktif = tr("Encounter")
	karakter_lawan_aktif = ""
	if node_id >= 0 and node_id < peta_node.size() and DATA_BOS.has(peta_node[node_id].bos):
		var bos: String = peta_node[node_id].bos
		nama_lawan_aktif = DATA_BOS[bos]["nama"]
		if DATA_BOS[bos]["mini"] and DATA_KARAKTER.has(bos):
			karakter_lawan_aktif = bos
	Transisi.pindah_ke_file(SCENE_BERTARUNG)


func masuk_ruang_bos(node_id: int) -> void:
	node_bos_aktif = node_id
	Transisi.pindah_ke_file(SCENE_RUANG_BOS)


func bos_aktif() -> String:
	if node_bos_aktif < 0 or node_bos_aktif >= peta_node.size():
		return ""
	return peta_node[node_bos_aktif].bos


func portrait_karakter(id_karakter: String) -> Texture2D:
	for path in [DIR_PORTRAIT + id_karakter + "_idle_sheet.png", DIR_PORTRAIT + id_karakter + ".png"]:
		if ResourceLoader.exists(path):
			return load(path)
	return null


func mulai_kejadian_dari_peta(node_id: int) -> void:
	id_lawan_aktif = "node_%d" % node_id
	nama_lawan_aktif = tr("Chance Event")
	Transisi.pindah_ke_file(SCENE_KEJADIAN)


func selesai_kejadian() -> void:
	if id_lawan_aktif != "":
		tandai_lawan_kalah(id_lawan_aktif)
	id_lawan_aktif = ""
	nama_lawan_aktif = ""
	Transisi.pindah_ke_file(SCENE_PETA)


# ---------- Shortcut Global ----------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var tekan_f11: bool = event.keycode == KEY_F11
		var tekan_alt_enter: bool = (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.alt_pressed
		if tekan_f11 or tekan_alt_enter:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	var mode_saat_ini: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if mode_saat_ini == DisplayServer.WINDOW_MODE_FULLSCREEN or mode_saat_ini == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
