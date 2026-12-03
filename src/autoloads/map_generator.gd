class_name MapGenerator
extends RefCounted
## Generator peta prosedural (lanskap kiri -> kanan) untuk GameState.

const PETA_PUSAT_Y: float = 320.0
const PETA_START_X: float = 110.0
const PETA_SAFE_X: float = 225.0
const PETA_BOSS_X: float = 1020.0         # posisi X ideal Boss (untuk menghitung jarak antar layer)
const PETA_BARIS: int = 5                 # jumlah slot vertikal yang bisa dipakai satu layer
const PETA_JARAK_BARIS: float = 110.0     # jarak vertikal antar slot
const PETA_LEBAR_LAYER_MAX: int = 3       # maksimal node bertumpuk vertikal dalam satu layer
const PETA_JARAK_LAYER_MIN: float = 120.0 # jarak horizontal minimal antar kolom (tombol 80px)
const PETA_JARAK_LAYER_MAX: float = 170.0 # jarak horizontal maksimal antar kolom
const PETA_GOYANG_X: float = 14.0         # variasi acak X per node
const PETA_PELUANG_CABANG: float = 0.35   # peluang node mendapat jalur cabang ke kanan

const PETA_BOBOT_TIPE: Dictionary = {
	MapNodeData.Type.BATTLE: 50,
	MapNodeData.Type.CHANCE: 25,
	MapNodeData.Type.SAFEZONE: 25,
}


static func buat_peta(jumlah_node: int, data_bos: Dictionary) -> Array[MapNodeData]:
	var peta_node: Array[MapNodeData] = []
	var total: int = jumlah_node
	if total < 3:
		push_warning("MapGenerator: jumlah_node minimal 3 (Start, Safe, Boss). Dipakai: 3")
		total = 3

	# 0: Start (kiri) dan 1: Safe (selalu tepat setelah Start)
	peta_node.append(MapNodeData.new(0, MapNodeData.Type.START, Vector2(PETA_START_X, PETA_PUSAT_Y)))
	peta_node.append(MapNodeData.new(1, MapNodeData.Type.SAFEZONE, Vector2(PETA_SAFE_X, PETA_PUSAT_Y)))
	peta_node[0].connections.append(1)

	# Bagi sisa node menjadi beberapa kolom/layer acak dari kiri ke kanan
	var layer_muat: int = maxi(1, int((PETA_BOSS_X - PETA_SAFE_X) / PETA_JARAK_LAYER_MIN) - 1)
	var sisa: int = total - 3
	var lebar_layer: Array[int] = []
	while sisa > 0:
		var layer_tersisa: int = maxi(layer_muat - lebar_layer.size(), 1)
		var lebar_min: int = clampi(ceili(float(sisa) / float(layer_tersisa)), 1, PETA_LEBAR_LAYER_MAX)
		lebar_min = maxi(lebar_min, mini(2, sisa))
		var lebar: int = randi_range(lebar_min, mini(PETA_LEBAR_LAYER_MAX, sisa))
		lebar_layer.append(lebar)
		sisa -= lebar
	lebar_layer.shuffle()

	var jumlah_layer: int = lebar_layer.size()

	# Tentukan checkpoint mini-boss di sepanjang jalur kiri -> kanan
	var id_miniboss: Array = data_bos.keys().filter(func(id: String) -> bool: return data_bos[id]["mini"])
	var checkpoints: Dictionary = {}
	# Sebar semua miniboss rata di sepanjang jalur (dulu maksimal 2; sekarang bisa 3 bila pemain
	# memakai karakter yang bukan miniboss, mis. Iman / Malik W).
	var jumlah_mini: int = mini(id_miniboss.size(), jumlah_layer)
	for k in jumlah_mini:
		var slot: int = clampi(int(jumlah_layer * float(k + 1) / float(jumlah_mini + 1)), 0, jumlah_layer - 1)
		while checkpoints.has(slot) and slot < jumlah_layer - 1:
			slot += 1
		if not checkpoints.has(slot):
			checkpoints[slot] = id_miniboss[k]

	var total_kolom: int = jumlah_layer + checkpoints.size() + 1
	var jarak_x: float = clampf(
		(PETA_BOSS_X - PETA_SAFE_X) / float(maxi(total_kolom, 1)),
		PETA_JARAK_LAYER_MIN,
		PETA_JARAK_LAYER_MAX
	)

	# Bangun layer demi layer dari kiri ke kanan
	var layer_sebelumnya: Array[int] = [1]
	var x_dipakai: float = PETA_SAFE_X
	for i in jumlah_layer:
		x_dipakai += jarak_x
		var layer_ini: Array[int] = []
		for baris in _pilih_baris(lebar_layer[i]):
			var y: float = PETA_PUSAT_Y + (float(baris) - (PETA_BARIS - 1) / 2.0) * PETA_JARAK_BARIS
			var posisi := Vector2(x_dipakai + randf_range(-PETA_GOYANG_X, PETA_GOYANG_X), y)
			var id_baru: int = peta_node.size()
			peta_node.append(MapNodeData.new(id_baru, _acak_tipe_node(), posisi))
			layer_ini.append(id_baru)
		_hubungkan_layer(peta_node, layer_sebelumnya, layer_ini)
		layer_sebelumnya = layer_ini

		if checkpoints.has(i):
			x_dipakai += jarak_x
			var bos_id: String = checkpoints[i]
			var id_bos: int = peta_node.size()
			var data_node_bos := MapNodeData.new(id_bos, MapNodeData.Type.MINIBOSS, Vector2(x_dipakai, PETA_PUSAT_Y))
			data_node_bos.bos = bos_id
			data_node_bos.revealed = true
			peta_node.append(data_node_bos)
			for id_node in layer_sebelumnya:
				_tambah_koneksi(peta_node, id_node, id_bos)
			layer_sebelumnya = [id_bos]

	# Main Boss (selalu paling kanan / terakhir)
	x_dipakai += jarak_x
	var id_boss: int = peta_node.size()
	var data_boss := MapNodeData.new(id_boss, MapNodeData.Type.BOSS, Vector2(x_dipakai, PETA_PUSAT_Y))
	var id_boss_utama: Array = data_bos.keys().filter(func(id: String) -> bool: return not data_bos[id]["mini"])
	if id_boss_utama.size() > 0:
		data_boss.bos = id_boss_utama[0]
		data_boss.revealed = true
	peta_node.append(data_boss)
	for id_node in layer_sebelumnya:
		_tambah_koneksi(peta_node, id_node, id_boss)

	return peta_node


static func _pilih_baris(lebar: int) -> Array[int]:
	var semua: Array[int] = []
	for b in PETA_BARIS:
		semua.append(b)
	semua.shuffle()
	var terpilih: Array[int] = []
	for i in mini(lebar, PETA_BARIS):
		terpilih.append(semua[i])
	terpilih.sort()
	return terpilih


static func _acak_tipe_node() -> MapNodeData.Type:
	var total_bobot: int = 0
	for bobot: int in PETA_BOBOT_TIPE.values():
		total_bobot += bobot
	var lempar: int = randi_range(1, total_bobot)
	for tipe: MapNodeData.Type in PETA_BOBOT_TIPE:
		lempar -= int(PETA_BOBOT_TIPE[tipe])
		if lempar <= 0:
			return tipe
	return MapNodeData.Type.BATTLE


static func _hubungkan_layer(peta_node: Array[MapNodeData], kiri: Array[int], kanan: Array[int]) -> void:
	for id_k in kiri:
		var tujuan: int = _terdekat_y(peta_node, id_k, kanan)
		_tambah_koneksi(peta_node, id_k, tujuan)
		if kanan.size() > 1 and randf() < PETA_PELUANG_CABANG:
			var kandidat: Array[int] = kanan.duplicate()
			kandidat.erase(tujuan)
			_tambah_koneksi(peta_node, id_k, _terdekat_y(peta_node, id_k, kandidat))

	for id_ka in kanan:
		var punya_masuk: bool = false
		for id_k in kiri:
			if id_ka in peta_node[id_k].connections:
				punya_masuk = true
				break
		if not punya_masuk:
			_tambah_koneksi(peta_node, _terdekat_y(peta_node, id_ka, kiri), id_ka)


static func _terdekat_y(peta_node: Array[MapNodeData], id_asal: int, daftar_id: Array[int]) -> int:
	var terbaik: int = daftar_id[0]
	var jarak_terbaik: float = INF
	for id_calon in daftar_id:
		var jarak: float = absf(peta_node[id_calon].position.y - peta_node[id_asal].position.y)
		if jarak < jarak_terbaik:
			jarak_terbaik = jarak
			terbaik = id_calon
	return terbaik


static func _tambah_koneksi(peta_node: Array[MapNodeData], dari: int, ke: int) -> void:
	if not ke in peta_node[dari].connections:
		peta_node[dari].connections.append(ke)
