class_name InventoryState
extends RefCounted
## Manajemen slot inventory (stash, equipped, passive), katalog item, dan RNG loot.

const REVEAL_ITEM_ID: String = "recon_lens"
const STASH_SIZE: int = 16
const EQUIPPED_SIZE: int = 4
const PASSIVE_SIZE: int = 3

var inventory: Array[ItemData] = []
var stash_slots: Array[ItemData] = []
var equipped_slots: Array[ItemData] = []
var passive_slots: Array[ItemData] = []

var _cache_semua_item: Array[ItemData] = []
var _ikon_placeholder_reveal: ImageTexture = null


func _init() -> void:
	reset()


func reset() -> void:
	stash_slots.resize(STASH_SIZE)
	stash_slots.fill(null)
	equipped_slots.resize(EQUIPPED_SIZE)
	equipped_slots.fill(null)
	passive_slots.resize(PASSIVE_SIZE)
	passive_slots.fill(null)
	inventory.clear()


func sinkronkan_daftar() -> void:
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


func ambil_array_slot(bagian: String) -> Array[ItemData]:
	match bagian:
		"stash":
			return stash_slots
		"equipped":
			return equipped_slots
		"passive":
			return passive_slots
	return []


func ambil_item_slot(bagian: String, indeks: int) -> ItemData:
	var arr := ambil_array_slot(bagian)
	if indeks < 0 or indeks >= arr.size():
		return null
	return arr[indeks]


func boleh_taruh_di_bagian(item: ItemData, bagian: String) -> bool:
	if item == null:
		return true
	if item.is_map_only() or adalah_item_reveal(item):
		return bagian == "stash"
	if item.is_passive():
		return bagian == "passive" or bagian == "stash"
	return bagian == "stash" or bagian == "equipped"


func tambah_item(item: ItemData) -> bool:
	if item == null:
		return false
	var inst: ItemData = item.duplicate() as ItemData
	if inst == null:
		inst = item
	inst.get_durability()
	if inst.is_map_only() or adalah_item_reveal(inst):
		var st_idx := stash_slots.find(null)
		if st_idx == -1:
			return false
		stash_slots[st_idx] = inst
	elif inst.is_passive():
		var p_idx := passive_slots.find(null)
		if p_idx != -1:
			passive_slots[p_idx] = inst
		else:
			var st_idx := stash_slots.find(null)
			if st_idx == -1:
				return false
			stash_slots[st_idx] = inst
	else:
		var eq_idx := equipped_slots.find(null)
		if eq_idx != -1:
			equipped_slots[eq_idx] = inst
		else:
			var st_idx := stash_slots.find(null)
			if st_idx == -1:
				return false
			stash_slots[st_idx] = inst
	sinkronkan_daftar()
	return true


func tukar_slot(dari_bagian: String, dari_idx: int, ke_bagian: String, ke_idx: int) -> Dictionary:
	var dari_arr := ambil_array_slot(dari_bagian)
	var ke_arr := ambil_array_slot(ke_bagian)
	if dari_idx < 0 or dari_idx >= dari_arr.size() or ke_idx < 0 or ke_idx >= ke_arr.size():
		return {"ok": false, "item": null}
	if dari_bagian == ke_bagian and dari_idx == ke_idx:
		return {"ok": true, "item": dari_arr[dari_idx]}
	var item_asal: ItemData = dari_arr[dari_idx]
	var item_tujuan: ItemData = ke_arr[ke_idx]
	if not boleh_taruh_di_bagian(item_asal, ke_bagian) or not boleh_taruh_di_bagian(item_tujuan, dari_bagian):
		return {"ok": false, "item": null}
	dari_arr[dari_idx] = item_tujuan
	ke_arr[ke_idx] = item_asal
	sinkronkan_daftar()
	return {"ok": true, "item": item_asal if item_asal != null else item_tujuan}


func hapus_item_slot(bagian: String, indeks: int) -> ItemData:
	var arr := ambil_array_slot(bagian)
	if indeks < 0 or indeks >= arr.size():
		return null
	var terhapus: ItemData = arr[indeks]
	if terhapus == null:
		return null
	arr[indeks] = null
	sinkronkan_daftar()
	return terhapus


func pakai_item_equip(item: ItemData) -> bool:
	if item == null:
		return false
	var idx := equipped_slots.find(item)
	if idx == -1:
		return false
	equipped_slots[idx] = null
	sinkronkan_daftar()
	return true


func pakai_item_passive(item: ItemData) -> bool:
	if item == null:
		return false
	var idx := passive_slots.find(item)
	if idx == -1:
		return false
	passive_slots[idx] = null
	sinkronkan_daftar()
	return true


func hapus_item_di(indeks: int) -> ItemData:
	if indeks < 0 or indeks >= inventory.size():
		return null
	var urutan_slot: Array[Array] = [equipped_slots, stash_slots, passive_slots]
	var hitung := 0
	for arr in urutan_slot:
		for i in range(arr.size()):
			if arr[i] != null:
				if hitung == indeks:
					var terhapus: ItemData = arr[i]
					arr[i] = null
					sinkronkan_daftar()
					return terhapus
				hitung += 1
	return null


func ambil_item_equip() -> Array[ItemData]:
	var hasil: Array[ItemData] = []
	for item in equipped_slots:
		if item != null:
			hasil.append(item)
	return hasil


func ambil_item_passive() -> Array[ItemData]:
	var hasil: Array[ItemData] = []
	for item in passive_slots:
		if item != null:
			hasil.append(item)
	return hasil


func buat_item_placeholder_reveal() -> ItemData:
	var item := ItemData.new()
	item.id = REVEAL_ITEM_ID
	item.display_name = "Recon Lens"
	item.description = "Use from Inventory on the map to pick one '?' node and reveal only that node."
	item.item_type = ItemData.ItemType.MAP
	item.icon = _buat_ikon_placeholder_reveal()
	return item


func _buat_ikon_placeholder_reveal() -> ImageTexture:
	if _ikon_placeholder_reveal != null:
		return _ikon_placeholder_reveal
	const POLA: Array[String] = [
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
		var baris: String = POLA[y]
		for x in range(16):
			match baris[x]:
				"O": img.set_pixel(x, y, Color("#0f0d0c"))
				"L": img.set_pixel(x, y, Color("#c4b392"))
				"G": img.set_pixel(x, y, Color("#4ea8de"))
				"W": img.set_pixel(x, y, Color("#e0f4ff"))
				"H": img.set_pixel(x, y, Color("#8b5a2b"))
	_ikon_placeholder_reveal = ImageTexture.create_from_image(img)
	return _ikon_placeholder_reveal


static func adalah_item_reveal(item: ItemData) -> bool:
	if item == null:
		return false
	if item.id == REVEAL_ITEM_ID:
		return true
	var label: String = ambil_nama_item(item).to_lower()
	return label.contains("recon") or label.contains("reveal") or label.contains("lens")


static func ambil_nama_item(item: ItemData) -> String:
	if item == null:
		return ""
	if item.display_name != "":
		return item.display_name
	return TranslationServer.translate("Placeholder Item")


static func ambil_deskripsi_item(item: ItemData) -> String:
	if item == null:
		return ""
	if item.description != "":
		return item.description
	return TranslationServer.translate("Right-click to use.")


func ambil_semua_item() -> Array[ItemData]:
	if not _cache_semua_item.is_empty():
		return _cache_semua_item.duplicate()
	var dir := DirAccess.open("res://data/items")
	if dir == null:
		return []
	dir.list_dir_begin()
	var nama_file := dir.get_next()
	while nama_file != "":
		if not dir.current_is_dir():
			var bersih := nama_file.trim_suffix(".remap")
			if bersih.ends_with(".tres"):
				var res := load("res://data/items/" + bersih)
				if res is ItemData:
					_cache_semua_item.append(res)
		nama_file = dir.get_next()
	dir.list_dir_end()
	return _cache_semua_item.duplicate()


func gulung_loot_rarity(jumlah: int) -> Array[ItemData]:
	var pool := ambil_semua_item()
	var terpilih: Array[ItemData] = []
	if pool.is_empty() or jumlah <= 0:
		return terpilih

	for _i in range(mini(jumlah, pool.size())):
		var per_tier: Dictionary = {}
		var bobot_tier: Dictionary = {}
		for item in pool:
			var tid: String = item.tier.id if item.tier != null else "common"
			var w: float = item.tier.drop_weight if item.tier != null else 55.0
			if not per_tier.has(tid):
				per_tier[tid] = []
				bobot_tier[tid] = maxf(w, 0.1)
			per_tier[tid].append(item)

		var total_bobot: float = 0.0
		for w: float in bobot_tier.values():
			total_bobot += w

		var lempar := randf() * total_bobot
		var tid_terpilih: String = per_tier.keys()[0]
		for tid: String in bobot_tier.keys():
			lempar -= float(bobot_tier[tid])
			if lempar <= 0.0:
				tid_terpilih = tid
				break

		var kandidat: Array = per_tier[tid_terpilih]
		var dipilih: ItemData = kandidat[randi() % kandidat.size()]
		terpilih.append(dipilih)
		pool.erase(dipilih)

	return terpilih
