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
const SCENE_RUANG_TUTORIAL: String = "res://src/overworld/rooms/room_tutorial.tscn"
const SCENE_CUTSCENE: String = "res://src/ui/opening_cutscene.tscn"
const SCENE_AKHIR: String = "res://src/ui/akhir_run.tscn"

const SCENE_RUANG_EKSPLORASI: Array[String] = [
	"res://src/overworld/rooms/room_back_alley.tscn",
	"res://src/overworld/rooms/room_abandoned_shop.tscn",
	"res://src/overworld/rooms/room_rooftop_courtyard.tscn",
	"res://src/overworld/rooms/room_store.tscn",
]

const DATA_BOS: Dictionary = {
	"valentine": {"nama": "Valentine", "mini": true, "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png"},
	"cataclysm": {"nama": "Cataclysm", "mini": true, "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png"},
	"hobo": {"nama": "Hobo", "mini": true, "sheet": "res://assets/sprites/characters/overworld/hobo_sheet.png"},
	"deus": {"nama": "Deus", "mini": false, "sheet": "res://assets/sprites/characters/overworld/deus_sheet.png"},
}
const DIR_PORTRAIT: String = "res://assets/sprites/characters/portraits/"
const PORTRAIT_DIALOGUE: Dictionary = {
	"cataclysm": DIR_PORTRAIT + "Cataclysm_Portrait_Dialogue_idle_sheet.png",
	"deus": DIR_PORTRAIT + "Deus_Portrait_Dialogue_idle_sheet.png",
	"hobo": DIR_PORTRAIT + "Hobo_Potrait_Dialogue_idle_sheet.png",
	"iman": DIR_PORTRAIT + "Iman_Portrait_Dialogue_idle_sheet.png",
	"malik": DIR_PORTRAIT + "Malik_Portrait_Dialogue_idle_sheet.png",
	"valentine": DIR_PORTRAIT + "Valentine_Potrait_Dialogue_idle_sheet.png",
}
const PORTRAIT_FIGHT: Dictionary = {
	"cataclysm": DIR_PORTRAIT + "Cataclysm_Portrait_Fight_Sheet.png",
	"iman": DIR_PORTRAIT + "Iman_Portrait_Fight_idle_sheet.png",
	"valentine": DIR_PORTRAIT + "Valentine_Portrait_Fight_idle_sheet.png",
}
const PORTRAIT_FIGHT_HADAP_KIRI: Array[String] = ["cataclysm", "valentine"]

## Urutan = urutan di menu pilih karakter. Hobo & Valentine terbuka dari awal.
## "syarat" = petunjuk cara membuka (tampil di kartu terkunci).
const DATA_KARAKTER: Dictionary = {
	"hobo": {"nama": "Hobo", "sheet": "res://assets/sprites/characters/overworld/hobo_sheet.png", "syarat": ""},
	"valentine": {"nama": "Valentine", "sheet": "res://assets/sprites/characters/overworld/valentine_sheet.png", "syarat": ""},
	"iman": {"nama": "Iman", "sheet": "res://assets/sprites/characters/overworld/iman_sheet.png", "syarat": "END A RUN WITHOUT DEALING ANY DAMAGE"},
	"cataclysm": {"nama": "Cataclysm", "sheet": "res://assets/sprites/characters/overworld/cataclysm_sheet.png", "syarat": "DEFEAT DEUS"},
	"malik": {"nama": "Malik W", "sheet": "res://assets/sprites/characters/overworld/malik_sheet.png", "syarat": "SOME THINGS ARE BETTER LEFT BROKEN..."},
}
const KARAKTER_AWAL: String = "hobo"                        # cadangan kalau data rusak (dipakai player.gd)
const KARAKTER_TERBUKA_AWAL: Array[String] = ["hobo", "valentine"]

const ID_KALUNG: String = "C06"                  # data/items/malik_necklace.tres (buatan Argya, tier Unique)
const PATH_KALUNG: String = "res://data/items/malik_necklace.tres"
const ID_DUEL_MALIK: String = "duel_malik"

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
var jumlah_node: int = 18
var node_bos_aktif: int = -1

var peti_terbuka: Dictionary = {}
var loot_peti_tergulung: Dictionary = {}
var item_terambil: Dictionary = {}
var lore_terbaca: Dictionary = {}

var karakter_lawan_aktif: String = ""   # id karakter rival yang sedang dilawan ("" = lawan biasa)
var tipe_lawan_aktif: String = "normal"  # "normal" | "miniboss" | "final_boss" | "malik"
var sedang_eksplorasi_pasca_duel: bool = false
var bos_ruang_sudah_kalah: bool = false
## Jumlah mini-boss yang sudah dikalahkan pada run ini (memicu peningkatan rarity pool normal).
var miniboss_terkalahkan: int = 0

# ---------- Status satu run ----------
## true setelah pemain memilih karakter di awal run. Selama run karakter tidak bisa diganti.
var run_aktif: bool = false
## true begitu pemain masuk minimal 1 pertarungan di run ini (syarat membuka Iman).
var run_pernah_bertarung: bool = false
## true begitu pemain memberi damage ke lawan di pertarungan mana pun (menggugurkan syarat Iman).
var run_pernah_beri_damage: bool = false
## Pengurangan Max HP permanen selama 1 run (efek The Forbidden Indomie).
var pengurangan_max_hp_run: int = 0
## HP pemain yang dibawa antar pertarungan dalam 1 run (-1 = penuh sesuai max HP).
var hp_pemain_run: int = -1
## Recon Lens gratis hanya sekali per run (lihat city_map_nodes.gd).
var lensa_awal_diberikan: bool = false
## Kalung Malik disimpan terpisah dari inventory supaya tidak muncul sebagai item duel.
var punya_kalung_malik: bool = false
## Kalung Malik sudah keluar di run ini (maks sekali).
var kalung_malik_muncul: bool = false
var peluang_kalung: float = 0.04   ## 4% per peti / event item kristal, maks sekali per run
## Tahap layar akhir run: "deus" (cutscene Deus kalah), "hasil" (notif + kembali ke menu).
var tahap_akhir: String = ""
var _cache_portrait: Dictionary = {}
var _cache_kalung: ItemData = null
var _cache_world_item_scene: PackedScene = null

var _inv := InventoryState.new()
var _karakter := SimpananKarakter.new(KARAKTER_AWAL, DATA_KARAKTER, KARAKTER_TERBUKA_AWAL)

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


## CharacterSave milik Rafi + dua tambahan: beberapa karakter terbuka dari awal, dan nomor versi
## simpanan (versi 1 = sistem lama, Iman terbuka dari awal; simpanan itu tidak dipakai lagi).
class SimpananKarakter extends CharacterSave:
	const VERSI: int = 2
	var _terbuka_awal: Array[String] = []

	func _init(karakter_awal: String, data_karakter: Dictionary, terbuka_awal: Array[String]) -> void:
		super(karakter_awal, data_karakter)
		_terbuka_awal = terbuka_awal.duplicate()
		daftar_terbuka = terbuka_awal.duplicate()

	func simpan() -> void:
		super()
		var cfg := ConfigFile.new()
		if cfg.load(FILE_SIMPAN) == OK:
			cfg.set_value("karakter", "versi", VERSI)
			cfg.save(FILE_SIMPAN)

	func muat() -> void:
		var cfg := ConfigFile.new()
		if cfg.load(FILE_SIMPAN) != OK or int(cfg.get_value("karakter", "versi", 1)) < VERSI:
			return   # simpanan sistem lama: semua mulai dari Hobo & Valentine
		super()
		for id_karakter in _terbuka_awal:
			if not id_karakter in daftar_terbuka:
				daftar_terbuka.append(id_karakter)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_inv.reset()
	tambah_item(buat_item_placeholder_reveal())
	tambah_item(load("res://data/items/mechanical_keyboard.tres") as ItemData);
	lensa_awal_diberikan = true    # peta tidak perlu menambah lensa lagi
	_karakter.muat()
	get_tree().node_added.connect(_saat_node_ditambahkan)
	_terapkan_mode_tombol_rekursif(get_tree().root)


func _saat_node_ditambahkan(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS


func _terapkan_mode_tombol_rekursif(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for child in node.get_children():
		_terapkan_mode_tombol_rekursif(child)


# ---------- Karakter playable ----------
func apakah_karakter_terbuka(id_karakter: String) -> bool:
	return _karakter.apakah_terbuka(id_karakter)


## Pilih karakter di awal run. Setelah ini karakter terkunci sampai run selesai.
func mulai_run(id_karakter: String) -> void:
	if not apakah_karakter_terbuka(id_karakter):
		return
	_karakter.karakter_aktif = id_karakter
	_karakter.simpan()
	run_aktif = true
	run_pernah_bertarung = false
	run_pernah_beri_damage = false
	hp_pemain_run = -1
	miniboss_terkalahkan = 0
	karakter_berganti.emit(id_karakter)
	peta_node.clear()          # peta dibuat ulang: miniboss tergantung karakter yang dipilih
	buat_peta()


func ganti_karakter(id_karakter: String) -> void:
	if run_aktif:
		return
	if _karakter.ganti(id_karakter):
		karakter_berganti.emit(id_karakter)


# ---------- Catat pertarungan & damage pemain ke lawan (syarat membuka Iman) ----------
func catat_pertarungan_dimulai() -> void:
	if id_lawan_aktif != "" and id_lawan_aktif != ID_DUEL_MALIK:
		run_pernah_bertarung = true


func catat_pemain_beri_damage() -> void:
	if id_lawan_aktif != "" and id_lawan_aktif != ID_DUEL_MALIK:
		run_pernah_beri_damage = true


func apakah_layak_buka_iman() -> bool:
	return run_pernah_bertarung and not run_pernah_beri_damage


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


func sudah_kalahkan_miniboss() -> bool:
	return miniboss_terkalahkan > 0


func keluar_ke_menu() -> void:
	reset_semua_data()
	Transisi.pindah_ke_file(SCENE_MENU)


func kembali_ke_dunia(menang: bool) -> void:
	# duel melawan Malik W (setelah kalung dihancurkan): menang = Malik terbuka, lalu layar akhir
	if id_lawan_aktif == ID_DUEL_MALIK:
		if menang:
			buka_karakter("malik")
		tipe_lawan_aktif = "normal"
		_ke_layar_akhir("hasil")
		return
	# Cek apakah lawan yang dikalahkan adalah boss / miniboss
	var bos_dikalahkan: String = ""
	if menang and node_bos_aktif >= 0 and id_lawan_aktif == "node_%d" % node_bos_aktif:
		bos_dikalahkan = bos_aktif()
	var dari_node_duel: bool = menang and id_lawan_aktif != ""
	if not menang:
		ada_posisi_tersimpan = false
	# karakter rival TIDAK terbuka karena dikalahkan (lihat "syarat" di DATA_KARAKTER)
	karakter_lawan_aktif = ""
	id_lawan_aktif = ""
	nama_lawan_aktif = ""
	tipe_lawan_aktif = "normal"
	# Deus dikalahkan = game tamat
	if bos_dikalahkan != "" and not DATA_BOS[bos_dikalahkan]["mini"]:
		tandai_lawan_kalah("node_%d" % node_bos_aktif)
		tamatkan_run()
		return
	# Mini-boss dikalahkan -> kembali ke ruang boss (boss hilang, peti hadiah + pintu keluar aktif)
	if bos_dikalahkan != "" and DATA_BOS[bos_dikalahkan]["mini"]:
		miniboss_terkalahkan += 1
		sedang_eksplorasi_pasca_duel = true
		bos_ruang_sudah_kalah = true
		Transisi.pindah_ke_file(SCENE_RUANG_BOS)
		return
	# Battle biasa dimenangkan -> langsung masuk ruang eksplorasi acak; node selesai saat lewat RoomExit
	if dari_node_duel and not SCENE_RUANG_EKSPLORASI.is_empty():
		sedang_eksplorasi_pasca_duel = true
		bos_ruang_sudah_kalah = false
		var ruang_acak: String = SCENE_RUANG_EKSPLORASI[randi() % SCENE_RUANG_EKSPLORASI.size()]
		Transisi.pindah_ke_file(ruang_acak)
		return
	Transisi.pindah_ke_file(SCENE_PETA)


## Deus kalah: buka Cataclysm (+ Iman kalau tidak pernah memberi damage sepanjang run), lalu cutscene akhir.
func tamatkan_run() -> void:
	buka_karakter("cataclysm")
	if apakah_layak_buka_iman():
		buka_karakter("iman")
	_ke_layar_akhir("deus")


## Pemain memilih menghancurkan kalung Malik: duel melawan Malik W.
func mulai_duel_malik() -> void:
	punya_kalung_malik = false
	id_lawan_aktif = ID_DUEL_MALIK
	nama_lawan_aktif = "Malik W"
	karakter_lawan_aktif = "malik"
	tipe_lawan_aktif = "malik"
	Transisi.pindah_ke_file(SCENE_BERTARUNG)


func _ke_layar_akhir(tahap: String) -> void:
	tahap_akhir = tahap
	Transisi.pindah_ke_file(SCENE_AKHIR)


func reset_semua_data() -> void:
	posisi_pemain_tersimpan = Vector2.ZERO
	ada_posisi_tersimpan = false
	id_lawan_aktif = ""
	nama_lawan_aktif = ""
	karakter_lawan_aktif = ""  # karakter yang sudah terbuka TIDAK direset
	tipe_lawan_aktif = "normal"
	sedang_eksplorasi_pasca_duel = false
	bos_ruang_sudah_kalah = false
	miniboss_terkalahkan = 0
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
	run_aktif = false
	run_pernah_bertarung = false
	run_pernah_beri_damage = false
	pengurangan_max_hp_run = 0
	hp_pemain_run = -1
	punya_kalung_malik = false
	kalung_malik_muncul = false
	lensa_awal_diberikan = true    # Recon Lens run ini sudah diberikan di atas, peta tidak menambah lagi
	if Tutorial != null:
		Tutorial.reset_sesi_run()


## Kalah duel = run selesai. Kembali ke menu utama (pilih karakter lagi saat main).
## Kalau ada karakter baru yang belum diumumkan (mis. Iman saat kalah tanpa beri damage, atau Malik setelah Deus), tampilkan dulu.
func kalah_total() -> void:
	var dari_malik: bool = id_lawan_aktif == ID_DUEL_MALIK
	if not dari_malik and apakah_layak_buka_iman():
		buka_karakter("iman")
	if dari_malik or not notif_karakter_baru.is_empty():
		id_lawan_aktif = ""
		_ke_layar_akhir("hasil" if dari_malik else "hasil_kalah")
		return
	keluar_ke_menu()


# ---------- Delegasi Inventory ----------
func ambil_array_slot(bagian: String) -> Array[ItemData]:
	return _inv.ambil_array_slot(bagian)


func ambil_item_slot(bagian: String, indeks: int) -> ItemData:
	return _inv.ambil_item_slot(bagian, indeks)


func boleh_taruh_di_bagian(item: ItemData, bagian: String) -> bool:
	return _inv.boleh_taruh_di_bagian(item, bagian)


func tambah_item(item: ItemData) -> bool:
	if item != null and item.id == ID_KALUNG:
		punya_kalung_malik = true          # kalung Malik disimpan khusus, tidak masuk slot tas
		inventory_berubah.emit(item)
		return true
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


func pakai_item_passive(item: ItemData) -> bool:
	if not _inv.pakai_item_passive(item):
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


func kurangi_max_hp_run(jumlah: int) -> void:
	if jumlah > 0:
		pengurangan_max_hp_run += jumlah
		if hp_pemain_run >= 0:
			hp_pemain_run = mini(hp_pemain_run, ambil_max_hp_pemain())


func ambil_max_hp_pemain(dasar: int = CombatRules.DEFAULT_MAX_HP) -> int:
	return maxi(CombatRules.MIN_MAX_HP, dasar - pengurangan_max_hp_run)


func ambil_hp_pemain_run(dasar: int = CombatRules.DEFAULT_MAX_HP) -> int:
	var hp_maks: int = ambil_max_hp_pemain(dasar)
	if hp_pemain_run < 0:
		return hp_maks
	return clampi(hp_pemain_run, 1, hp_maks)


func simpan_hp_pemain_run(hp: int, dasar: int = CombatRules.DEFAULT_MAX_HP) -> void:
	var hp_maks: int = ambil_max_hp_pemain(dasar)
	hp_pemain_run = clampi(hp, 0, hp_maks)


func punya_pasif_effect(effect_type: int) -> ItemData:
	for item: ItemData in ambil_item_passive():
		if item != null and item.get_effect_type() == effect_type:
			return item
	return null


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


## Loot acak peti TIDAK pernah berisi kalung Malik. Kalung adalah satu-satunya item tier Unique,
## jadi tanpa filter ini setiap kali tier Unique terundi kalung pasti keluar (bisa 4-5 kali per run).
## Kalung hanya keluar lewat undi_kalung_malik() (langka, maks sekali per run).
func gulung_loot_rarity(jumlah: int) -> Array[ItemData]:
	var hasil: Array[ItemData] = []
	for item in _inv.gulung_loot_rarity(jumlah):
		if item.id != ID_KALUNG:
			hasil.append(item)
	# ganti slot kalung dengan undian ulang supaya jumlah loot tetap
	var coba: int = 0
	while hasil.size() < jumlah and coba < 20:
		coba += 1
		for item in _inv.gulung_loot_rarity(1):
			if item.id != ID_KALUNG and not item in hasil:
				hasil.append(item)
	return hasil


## Mengundi loot berdasarkan ItemPoolConfig (tetap mengecualikan kalung Malik kecuali di-whitelist).
func gulung_loot_dengan_config(jumlah: int, config: ItemPoolConfig) -> Array[ItemData]:
	if config == null:
		return gulung_loot_rarity(jumlah)
	var filter_kalung := func(item: ItemData) -> bool:
		return item != null and (config.use_custom_as_whitelist or item.id != ID_KALUNG)
	var hasil: Array[ItemData] = config.roll_items(ambil_semua_item(), jumlah, filter_kalung)
	if hasil.is_empty():
		return gulung_loot_rarity(jumlah)
	return hasil


# ---------- Status Dunia (Peti, Item, Lore) ----------
func buka_satu_node(node_id: int) -> bool:
	if node_id < 0 or node_id >= peta_node.size():
		return false
	var target: MapNodeData = peta_node[node_id]
	if target.revealed:
		return false
	target.revealed = true
	return true


## Undian kalung Malik (15%, maksimal sekali per run). Dipakai ruang Chance & peti loot.
func undi_kalung_malik() -> ItemData:
	if kalung_malik_muncul or randf() >= peluang_kalung:
		return null
	if _cache_kalung == null:
		_cache_kalung = load(PATH_KALUNG) as ItemData
	if _cache_kalung != null:
		kalung_malik_muncul = true
	return _cache_kalung


## Status peti & item disimpan PER NODE peta. Ruangan Safe yang sama (mis. Abandoned Shop) bisa muncul
## di beberapa node; tanpa nomor node, isi ruangan di node berikutnya ikut "sudah dijarah".
## Keluar lalu masuk lagi ke ruangan di node yang sama tetap mengingat isinya.
func _kunci_node(kunci: String) -> String:
	return "node%d|%s" % [node_saat_ini, kunci]


func tandai_peti_terbuka(kunci_peti: String) -> void:
	if kunci_peti != "":
		peti_terbuka[_kunci_node(kunci_peti)] = true
		_kalung_dari_peti.call_deferred(kunci_peti)


func apakah_peti_terbuka(kunci_peti: String) -> bool:
	return peti_terbuka.get(_kunci_node(kunci_peti), false)


## Peti baru dibuka: kadang ikut melempar kalung Malik (tanpa mengubah loot_chest.gd).
func _kalung_dari_peti(kunci_peti: String) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var peti: Node2D = null
	for n in scene.find_children("*", "LootChest", true, false):
		if n.get("_kunci_lengkap") == kunci_peti:
			peti = n
			break
	if peti == null:
		return
	var kalung := undi_kalung_malik()
	if kalung == null:
		return
	if _cache_world_item_scene == null:
		_cache_world_item_scene = load("res://src/overworld/interactables/world_item.tscn") as PackedScene
	var item_dunia: WorldItem = _cache_world_item_scene.instantiate()
	item_dunia.item_data = kalung
	item_dunia.persistence_key = kunci_peti + ":kalung"
	peti.get_parent().add_child(item_dunia)
	var tujuan := peti.global_position + Vector2(randf_range(-60, 60), randf_range(40, 70))
	tujuan = Vector2(clampf(tujuan.x, 44.0, 436.0), clampf(tujuan.y, 44.0, 436.0))
	item_dunia.luncurkan_dari_peti(peti.global_position + Vector2(0, -6), tujuan, 50.0, 0.5)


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
		item_terambil[_kunci_node(kunci_item)] = true


func apakah_item_terambil(kunci_item: String) -> bool:
	return item_terambil.get(_kunci_node(kunci_item), false)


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
	peta_node = MapGenerator.buat_peta(jumlah_node, _bos_untuk_run_ini())
	node_saat_ini = 0
	buka_node_terhubung()


## DATA_BOS berurutan untuk run ini: miniboss = semua kecuali karakter pemain
## (Hobo / Valentine dulu dengan urutan acak, Cataclysm terakhir), lalu boss utama.
func _bos_untuk_run_ini() -> Dictionary:
	var hasil: Dictionary = {}
	for id_bos in daftar_miniboss():
		hasil[id_bos] = DATA_BOS[id_bos]
	for id_bos in DATA_BOS:
		if not DATA_BOS[id_bos]["mini"]:
			hasil[id_bos] = DATA_BOS[id_bos]
	return hasil


func daftar_miniboss() -> Array:
	var depan: Array = []
	var belakang: Array = []
	for id_bos in DATA_BOS:
		if not DATA_BOS[id_bos]["mini"] or id_bos == karakter_aktif:
			continue
		if id_bos == "cataclysm":
			belakang.append(id_bos)
		else:
			depan.append(id_bos)
	depan.shuffle()
	return depan + belakang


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
	tipe_lawan_aktif = "normal"
	if node_id >= 0 and node_id < peta_node.size() and DATA_BOS.has(peta_node[node_id].bos):
		var bos: String = peta_node[node_id].bos
		nama_lawan_aktif = DATA_BOS[bos]["nama"]
		tipe_lawan_aktif = "miniboss" if bool(DATA_BOS[bos].get("mini", false)) else "final_boss"
		if DATA_KARAKTER.has(bos):
			karakter_lawan_aktif = bos   # hanya info lawan; karakter TIDAK terbuka karena dikalahkan
	Transisi.pindah_ke_file(SCENE_BERTARUNG)


func masuk_ruang_bos(node_id: int) -> void:
	node_bos_aktif = node_id
	bos_ruang_sudah_kalah = false
	Transisi.pindah_ke_file(SCENE_RUANG_BOS)


func bos_aktif() -> String:
	if node_bos_aktif < 0 or node_bos_aktif >= peta_node.size():
		return ""
	return peta_node[node_bos_aktif].bos


func portrait_hadap_kiri(id_karakter: String, mode: String = "dialogue") -> bool:
	if mode == "fight":
		return id_karakter in PORTRAIT_FIGHT_HADAP_KIRI
	return false


func kurangi_durabilitas_item(item: ItemData, bagian: String = "equipped") -> bool:
	if item == null:
		return false
	var arr: Array[ItemData] = _inv.ambil_array_slot(bagian)
	if not (item in arr):
		return false
	var hancur: bool = item.consume_durability(1)
	if hancur:
		if bagian == "passive":
			pakai_item_passive(item)
		else:
			pakai_item_equip(item)
	else:
		inventory_berubah.emit(item)
	return hancur


func portrait_karakter(id_karakter: String, mode: String = "dialogue") -> Texture2D:
	var kunci_cache: String = "%s:%s" % [mode, id_karakter]
	if _cache_portrait.has(kunci_cache):
		return _cache_portrait[kunci_cache]
	var kandidat: Array[String] = []
	if mode == "fight" and PORTRAIT_FIGHT.has(id_karakter):
		kandidat.append(str(PORTRAIT_FIGHT[id_karakter]))
	if PORTRAIT_DIALOGUE.has(id_karakter):
		kandidat.append(str(PORTRAIT_DIALOGUE[id_karakter]))
	var nama_kap: String = id_karakter.capitalize()
	if mode == "fight":
		kandidat.append(DIR_PORTRAIT + nama_kap + "_Portrait_Fight_idle_sheet.png")
		kandidat.append(DIR_PORTRAIT + nama_kap + "_Portrait_Fight_Sheet.png")
		kandidat.append(DIR_PORTRAIT + nama_kap + "_Portrait_Fight.png")
	kandidat.append(DIR_PORTRAIT + nama_kap + "_Portrait_Dialogue_idle_sheet.png")
	kandidat.append(DIR_PORTRAIT + nama_kap + "_Potrait_Dialogue_idle_sheet.png")
	kandidat.append(DIR_PORTRAIT + nama_kap + "_Portrait_Dialogue.png")
	kandidat.append(DIR_PORTRAIT + id_karakter + "_idle_sheet.png")
	kandidat.append(DIR_PORTRAIT + id_karakter + ".png")
	for path in kandidat:
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path)
			_cache_portrait[kunci_cache] = tex
			return tex
	_cache_portrait[kunci_cache] = null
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
