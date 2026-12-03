class_name CombatItemCatalog
extends RefCounted
## Katalog definisi item duel (Active & Passive) berbasis ItemData + ItemEffect untuk fighting.gd.

const TEX_CADANGAN: Texture2D = preload("res://assets/sprites/items/baseball_bat.png")
const PATH_STANDALONE_ACTIVE: Array[String] = [
	"res://data/items/baseball_bat.tres",
	"res://data/items/broken_hourglass.tres",
	"res://data/items/es_teh_manis.tres",
	"res://data/items/dice.tres",
]
const PATH_STANDALONE_PASSIVE: Array[String] = [
	"res://data/items/crown.tres",
	"res://data/items/mirror_thorns.tres",
	"res://data/items/ordal.tres",
]


static func ambil_definisi_item_duel(terpasang: Array[ItemData], adalah_standalone: bool, _bonus_jam_pasir: int = 3) -> Array[Dictionary]:
	var daftar_def: Array[Dictionary] = []
	for item: ItemData in terpasang:
		if item == null:
			continue
		daftar_def.append(konversi_item_ke_def(item))

	# Loadout cadangan HANYA untuk pengujian scene standalone (bukan duel kampanye)
	if daftar_def.is_empty() and adalah_standalone:
		for path: String in PATH_STANDALONE_ACTIVE:
			if ResourceLoader.exists(path):
				var res: Resource = load(path)
				if res is ItemData:
					daftar_def.append(konversi_item_ke_def(res as ItemData))
	return daftar_def


static func ambil_daftar_pasif_duel(terpasang_pasif: Array[ItemData], punya_kalung_malik: bool, adalah_standalone: bool) -> Array[ItemData]:
	var hasil: Array[ItemData] = []
	var ada_kalung: bool = false
	for item: ItemData in terpasang_pasif:
		if item == null:
			continue
		hasil.append(item)
		if item.id.strip_edges() == GameState.ID_KALUNG:
			ada_kalung = true

	if punya_kalung_malik and not ada_kalung and ResourceLoader.exists(GameState.PATH_KALUNG):
		var kalung: Resource = load(GameState.PATH_KALUNG)
		if kalung is ItemData:
			hasil.append(kalung as ItemData)

	if hasil.is_empty() and adalah_standalone:
		for path: String in PATH_STANDALONE_PASSIVE:
			if ResourceLoader.exists(path):
				var res: Resource = load(path)
				if res is ItemData:
					hasil.append(res as ItemData)
	return hasil


static func konversi_item_ke_def(item: ItemData) -> Dictionary:
	var nama: String = item.display_name.strip_edges()
	if nama == "":
		nama = "RELIC"
	var label_singkat: String = item.get_short_label()
	return {
		"id": item.id.strip_edges(),
		"effect_type": item.get_effect_type(),
		"name": nama.to_upper(),
		"short": label_singkat,
		"tooltip": item.description.strip_edges(),
		"icon": item.icon if item.icon != null else TEX_CADANGAN,
		"sheet": item.idle_sheet,
		"frames": maxi(1, item.idle_frames),
		"fps": item.idle_fps,
		"item_data": item,
	}
