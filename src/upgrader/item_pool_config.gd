@tool
class_name ItemPoolConfig
extends Resource
## Konfigurasi pool item & peluang drop/spawn berbobot yang dapat diedit tim di Inspector.
## Mode default (use_custom_as_whitelist = false):
##   Otomatis menarik semua item valid dari tier di `allowed_tiers` menggunakan bobot `tier_weights`.
##   Jika `custom_item_entries` diisi, entri yang cocok menimpa bobot/status enabled item tersebut.
## Mode whitelist (use_custom_as_whitelist = true):
##   Hanya mengundi dari item yang diaktifkan di `custom_item_entries` sesuai `weight` masing-masing.

@export var allowed_tiers: Array[String] = ["common", "rare", "epic", "legendary"]
@export var tier_weights: Dictionary = {
	"common": 55.0,
	"rare": 30.0,
	"epic": 12.0,
	"legendary": 3.0,
}
@export var use_custom_as_whitelist: bool = false
@export var custom_item_entries: Array[WeightedItemEntry] = []
## Daftar item yang dilarang keluar dari pool ini (berlaku untuk mode default maupun whitelist).
@export var blacklisted_items: Array[ItemData] = []


func _buat_peta_blacklist() -> Dictionary:
	var peta: Dictionary = {}
	for it: ItemData in blacklisted_items:
		if it != null:
			peta[_kunci_item(it)] = true
	return peta


## Mengundi hingga `count` item unik (tanpa duplikat) dari `all_items` sesuai konfigurasi.
func roll_items(all_items: Array[ItemData], count: int, filter_fn: Callable = Callable()) -> Array[ItemData]:
	var terpilih: Array[ItemData] = []
	if count <= 0:
		return terpilih

	if use_custom_as_whitelist:
		return _roll_from_whitelist(count, filter_fn)

	var peta_blacklist: Dictionary = _buat_peta_blacklist()

	# Bangun peta override dari custom_item_entries berdasarkan item.id / resource_path
	var custom_override: Dictionary = {}
	for entry: WeightedItemEntry in custom_item_entries:
		if entry == null or entry.item == null:
			continue
		var kunci: String = _kunci_item(entry.item)
		custom_override[kunci] = entry

	# Kumpulkan kandidat yang lolos filter & allowed_tiers
	var kandidat_pool: Array[ItemData] = []
	var sudah_ada: Dictionary = {}
	for item: ItemData in all_items:
		if item == null:
			continue
		var kunci: String = _kunci_item(item)
		if sudah_ada.has(kunci) or peta_blacklist.has(kunci):
			continue
		if filter_fn.is_valid() and not bool(filter_fn.call(item)):
			continue
		if custom_override.has(kunci):
			var ov: WeightedItemEntry = custom_override[kunci]
			if not ov.enabled or ov.weight <= 0.0:
				continue
			sudah_ada[kunci] = true
			kandidat_pool.append(item)
			continue
		var tid: String = _tier_id(item)
		if not allowed_tiers.is_empty() and not (tid in allowed_tiers):
			continue
		if _bobot_tier(item, tid) <= 0.0:
			continue
		sudah_ada[kunci] = true
		kandidat_pool.append(item)

	# Sertakan juga item dari custom_item_entries yang mungkin di luar allowed_tiers jika enabled
	for entry: WeightedItemEntry in custom_item_entries:
		if entry == null or entry.item == null or not entry.enabled or entry.weight <= 0.0:
			continue
		var kunci: String = _kunci_item(entry.item)
		if sudah_ada.has(kunci) or peta_blacklist.has(kunci):
			continue
		if filter_fn.is_valid() and not bool(filter_fn.call(entry.item)):
			continue
		sudah_ada[kunci] = true
		kandidat_pool.append(entry.item)

	if kandidat_pool.is_empty():
		return terpilih

	for _i in range(mini(count, kandidat_pool.size())):
		# Hitung bobot efektif per item:
		# - Item dengan override memakai entry.weight langsung
		# - Item biasa membagi rata bobot tier-nya terhadap jumlah item tersisa di tier tersebut
		var jumlah_per_tier: Dictionary = {}
		for it: ItemData in kandidat_pool:
			var k: String = _kunci_item(it)
			if custom_override.has(k):
				continue
			var tid: String = _tier_id(it)
			jumlah_per_tier[tid] = int(jumlah_per_tier.get(tid, 0)) + 1

		var bobot_item: Array[float] = []
		var total_bobot: float = 0.0
		for it: ItemData in kandidat_pool:
			var k: String = _kunci_item(it)
			var w: float = 0.0
			if custom_override.has(k):
				w = maxf(0.0, (custom_override[k] as WeightedItemEntry).weight)
			else:
				var tid: String = _tier_id(it)
				var n_tier: int = maxi(1, int(jumlah_per_tier.get(tid, 1)))
				w = _bobot_tier(it, tid) / float(n_tier)
			bobot_item.append(w)
			total_bobot += w

		if total_bobot <= 0.0:
			break

		var lempar: float = randf() * total_bobot
		var idx_terpilih: int = 0
		for idx in range(kandidat_pool.size()):
			lempar -= bobot_item[idx]
			if lempar <= 0.0:
				idx_terpilih = idx
				break

		var dipilih: ItemData = kandidat_pool[idx_terpilih]
		terpilih.append(dipilih)
		kandidat_pool.remove_at(idx_terpilih)

	return terpilih


func _roll_from_whitelist(count: int, filter_fn: Callable) -> Array[ItemData]:
	var peta_blacklist: Dictionary = _buat_peta_blacklist()
	var kandidat: Array[WeightedItemEntry] = []
	var sudah_ada: Dictionary = {}
	for entry: WeightedItemEntry in custom_item_entries:
		if entry == null or entry.item == null or not entry.enabled or entry.weight <= 0.0:
			continue
		var k: String = _kunci_item(entry.item)
		if sudah_ada.has(k) or peta_blacklist.has(k):
			continue
		if filter_fn.is_valid() and not bool(filter_fn.call(entry.item)):
			continue
		sudah_ada[k] = true
		kandidat.append(entry)

	var terpilih: Array[ItemData] = []
	for _i in range(mini(count, kandidat.size())):
		var total: float = 0.0
		for e: WeightedItemEntry in kandidat:
			total += e.weight
		if total <= 0.0:
			break
		var lempar: float = randf() * total
		var idx_pilih: int = 0
		for idx in range(kandidat.size()):
			lempar -= kandidat[idx].weight
			if lempar <= 0.0:
				idx_pilih = idx
				break
		terpilih.append(kandidat[idx_pilih].item)
		kandidat.remove_at(idx_pilih)
	return terpilih


func _tier_id(item: ItemData) -> String:
	if item != null and item.tier != null and item.tier.id != "":
		return item.tier.id.to_lower()
	return "common"


func _bobot_tier(item: ItemData, tid: String) -> float:
	if tier_weights.has(tid):
		return maxf(0.0, float(tier_weights[tid]))
	if item != null and item.tier != null:
		return maxf(0.0, float(item.tier.drop_weight))
	return 55.0


func _kunci_item(item: ItemData) -> String:
	if item == null:
		return ""
	if item.id != "":
		return item.id
	return item.resource_path
