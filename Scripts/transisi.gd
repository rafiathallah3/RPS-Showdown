extends CanvasLayer
## Global themed scene transitions (autoload "Transisi") untuk Roshambo: Duels!
## Mendukung 5 transisi bergaya arcade + preview cepat F1-F5 + panel penguji F9.
##
## API publik:
##   Transisi.pindahKeFile("res://Scenes/overworld.tscn")
##   Transisi.pindahKeFile("res://Scenes/fighting.tscn", Transisi.Tipe.GUNTING)
##   Transisi.pindahKePacked(scenePacked)
##   Transisi.putarkanDemo(Transisi.Tipe.BATU)

enum Tipe {
	ACAK = -1,
	KOTAK = 0,      # 1. Kotak 1:1 membesar dari atas ke bawah tiap kolom
	KERTAS = 1,     # 2. Tangan kertas menarik tirai gelap
	GUNTING = 2,    # 3. Gunting memotong 75° lalu jatuh, lalu potong balik
	BATU = 3,       # 4. Kepalan batu menghancurkan layar jadi pecahan tajam
	ITEM_IRIS = 4,  # 5. Iris emblem item buff & RPS
}

const WARNA := Color(0.051, 0.043, 0.078, 1.0)
const WARNA_EMAS := Color(0.95, 0.78, 0.28, 1.0)
const WARNA_TEPI := Color(0.18, 0.14, 0.28, 1.0)

const NAMA_TIPE: Array[String] = [
	"1. Squares",
	"2. Paper Hand",
	"3. 75° Scissors",
	"4. Rock Smash",
	"5. Item Iris",
]

const PATH_SHADER_KOTAK := "res://shaders/transisi_kotak.gdshader"
const PATH_SHADER_IRIS := "res://shaders/transisi_iris.gdshader"
const PATH_FONT_PIKSEL := "res://assets/ui/main_menu/pixel_font_x3.fnt"

const DAFTAR_PATH_ITEM: Array[String] = [
	"res://assets/sprites/es_teh_manis.png",
	"res://assets/sprites/baseball_bat.png",
	"res://assets/sprites/broken_hourglass.png",
	"res://assets/sprites/expired_love_letter.png",
	"res://assets/sprites/Rusted_Knife.png",
]

# Slot Texture2D yang bisa diganti (biarkan null untuk pakai pixel art dari TransisiArt).
@export var teksturTanganKertas: Texture2D
@export var teksturGuntingBuka: Texture2D
@export var teksturGuntingTutup: Texture2D
@export var teksturTanganBatu: Texture2D
@export var teksturDampak: Texture2D

var sedangTransisi: bool = false
var tipeTerkunci: int = Tipe.ACAK  # Tipe.ACAK = acak, atau 0..4 untuk mengunci gaya

var _panggung: Control
var _penghalangKlik: ColorRect
var _panelPenguji: PanelContainer
var _labelMode: Label
var _shaderKotak: Shader
var _shaderIris: Shader
var _daftarTeksturItem: Array[Texture2D] = []
var _acak := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_acak.randomize()

	_muatAset()

	_penghalangKlik = ColorRect.new()
	_penghalangKlik.color = Color(0, 0, 0, 0)
	_penghalangKlik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_penghalangKlik.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_penghalangKlik)

	_panggung = Control.new()
	_panggung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panggung.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panggung)

	_bangunPanelPenguji()


func _muatAset() -> void:
	if ResourceLoader.exists(PATH_SHADER_KOTAK):
		_shaderKotak = load(PATH_SHADER_KOTAK)
	if ResourceLoader.exists(PATH_SHADER_IRIS):
		_shaderIris = load(PATH_SHADER_IRIS)

	if teksturTanganKertas == null:
		teksturTanganKertas = TransisiArt.buatTanganKertas()
	if teksturGuntingBuka == null:
		teksturGuntingBuka = TransisiArt.buatGunting(true)
	if teksturGuntingTutup == null:
		teksturGuntingTutup = TransisiArt.buatGunting(false)
	if teksturTanganBatu == null:
		teksturTanganBatu = TransisiArt.buatTanganBatu()
	if teksturDampak == null:
		teksturDampak = TransisiArt.buatLedakanDampak()

	_daftarTeksturItem.clear()
	for pathItem in DAFTAR_PATH_ITEM:
		if ResourceLoader.exists(pathItem):
			var tekstur: Texture2D = load(pathItem)
			if tekstur != null:
				_daftarTeksturItem.append(tekstur)
	# Cadangan pakai ikon RPS jika sprite item tidak ditemukan
	if _daftarTeksturItem.is_empty():
		_daftarTeksturItem = [teksturTanganBatu, teksturTanganKertas, teksturGuntingBuka]


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var tombol := event as InputEventKey
	if not tombol.pressed or tombol.echo:
		return

	match tombol.keycode:
		KEY_F9:
			if _panelPenguji != null:
				_panelPenguji.visible = not _panelPenguji.visible
			get_viewport().set_input_as_handled()
		KEY_F1:
			putarkanDemo(Tipe.KOTAK)
			get_viewport().set_input_as_handled()
		KEY_F2:
			putarkanDemo(Tipe.KERTAS)
			get_viewport().set_input_as_handled()
		KEY_F3:
			putarkanDemo(Tipe.GUNTING)
			get_viewport().set_input_as_handled()
		KEY_F4:
			putarkanDemo(Tipe.BATU)
			get_viewport().set_input_as_handled()
		KEY_F5:
			putarkanDemo(Tipe.ITEM_IRIS)
			get_viewport().set_input_as_handled()
		KEY_F6:
			_gantiModeKunci()
			get_viewport().set_input_as_handled()


# =============================================================================
# API PUBLIK
# =============================================================================

func pindahKeFile(pathScene: String, tipe: int = Tipe.ACAK) -> void:
	if sedangTransisi:
		return
	var tipeTerpilih: int = _pilihTipe(tipe)
	await _jalankanTransisi(tipeTerpilih, func() -> void:
		get_tree().change_scene_to_file(pathScene)
	)


func pindahKePacked(scene: PackedScene, tipe: int = Tipe.ACAK) -> void:
	if sedangTransisi:
		return
	var tipeTerpilih: int = _pilihTipe(tipe)
	await _jalankanTransisi(tipeTerpilih, func() -> void:
		get_tree().change_scene_to_packed(scene)
	)


func putarkanDemo(tipe: int = Tipe.ACAK) -> void:
	if sedangTransisi:
		return
	var tipeTerpilih: int = _pilihTipe(tipe)
	await _jalankanTransisi(tipeTerpilih, func() -> void:
		pass
	)


func _pilihTipe(diminta: int) -> int:
	if diminta >= 0 and diminta < NAMA_TIPE.size():
		return diminta
	if tipeTerkunci >= 0 and tipeTerkunci < NAMA_TIPE.size():
		return tipeTerkunci
	return _acak.randi_range(0, NAMA_TIPE.size() - 1)


func _jalankanTransisi(tipe: int, tukarScene: Callable) -> void:
	sedangTransisi = true
	_penghalangKlik.mouse_filter = Control.MOUSE_FILTER_STOP
	_bersihkanPanggung()

	match tipe:
		Tipe.KOTAK:
			await _transisiKotak(tukarScene)
		Tipe.KERTAS:
			await _transisiKertas(tukarScene)
		Tipe.GUNTING:
			await _transisiGunting(tukarScene)
		Tipe.BATU:
			await _transisiBatu(tukarScene)
		Tipe.ITEM_IRIS:
			await _transisiItemIris(tukarScene)
		_:
			await _transisiKotak(tukarScene)

	_bersihkanPanggung()
	_penghalangKlik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sedangTransisi = false


func _bersihkanPanggung() -> void:
	_panggung.position = Vector2.ZERO
	for anak in _panggung.get_children():
		anak.queue_free()


func _tungguSceneSiap() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _tangkapLayar() -> ImageTexture:
	var panelSebelumnyaTerlihat: bool = _panelPenguji != null and _panelPenguji.visible
	if panelSebelumnyaTerlihat:
		_panelPenguji.visible = false
	await get_tree().process_frame
	var gambar: Image = get_viewport().get_texture().get_image()
	if panelSebelumnyaTerlihat:
		_panelPenguji.visible = true
	return ImageTexture.create_from_image(gambar)


func _getarPanggung(intensitas: float = 10.0, jumlahLangkah: int = 5, jeda: float = 0.025) -> void:
	for i in range(jumlahLangkah):
		var redaman: float = 1.0 - (float(i) / float(jumlahLangkah))
		_panggung.position = Vector2(
			_acak.randf_range(-intensitas, intensitas) * redaman,
			_acak.randf_range(-intensitas, intensitas) * redaman
		)
		await get_tree().create_timer(jeda, true).timeout
	_panggung.position = Vector2.ZERO


# =============================================================================
# 1. KOTAK — Column-Cascade 1:1 Squares (Atas ke Bawah)
# =============================================================================

func _transisiKotak(tukarScene: Callable) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size
	var bidang := ColorRect.new()
	bidang.set_anchors_preset(Control.PRESET_FULL_RECT)
	bidang.color = WARNA

	var bahan := ShaderMaterial.new()
	bahan.shader = _shaderKotak
	var jumlahKolom: float = 16.0
	var jumlahBaris: float = maxf(1.0, round(jumlahKolom * ukuranLayar.y / maxf(ukuranLayar.x, 1.0)))
	bahan.set_shader_parameter("warna", WARNA)
	bahan.set_shader_parameter("warna_tepi", WARNA_TEPI)
	bahan.set_shader_parameter("cols", jumlahKolom)
	bahan.set_shader_parameter("rows", jumlahBaris)
	bahan.set_shader_parameter("membalik", false)
	bahan.set_shader_parameter("progress", 0.0)
	bidang.material = bahan
	_panggung.add_child(bidang)

	var tweenTutup := create_tween()
	tweenTutup.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tweenTutup.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("progress", nilai), 0.0, 1.0, 0.50)
	await tweenTutup.finished

	tukarScene.call()
	await _tungguSceneSiap()

	bahan.set_shader_parameter("membalik", true)
	bahan.set_shader_parameter("progress", 0.0)
	var tweenBuka := create_tween()
	tweenBuka.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tweenBuka.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("progress", nilai), 0.0, 1.0, 0.48)
	await tweenBuka.finished


# =============================================================================
# 2. KERTAS — Tangan Kertas Menarik Tirai Gelap
# =============================================================================

func _transisiKertas(tukarScene: Callable) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size

	var wadah := Control.new()
	wadah.size = ukuranLayar
	wadah.position = Vector2(0.0, -ukuranLayar.y - 60.0)
	_panggung.add_child(wadah)

	var tirai := ColorRect.new()
	tirai.color = WARNA
	tirai.position = Vector2(0.0, -80.0)
	tirai.size = Vector2(ukuranLayar.x, ukuranLayar.y + 80.0)
	wadah.add_child(tirai)

	var garisBawah := ColorRect.new()
	garisBawah.color = WARNA_EMAS
	garisBawah.position = Vector2(0.0, ukuranLayar.y - 4.0)
	garisBawah.size = Vector2(ukuranLayar.x, 6.0)
	wadah.add_child(garisBawah)

	var tangan := TextureRect.new()
	tangan.texture = teksturTanganKertas
	tangan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tangan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tangan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ukuranTangan: float = minf(ukuranLayar.x, ukuranLayar.y) * 0.36
	tangan.size = Vector2(ukuranTangan, ukuranTangan)
	tangan.pivot_offset = tangan.size * 0.5
	tangan.position = Vector2((ukuranLayar.x - ukuranTangan) * 0.5, ukuranLayar.y - ukuranTangan * 0.46)
	tangan.rotation_degrees = -5.0
	wadah.add_child(tangan)

	# Tutup: Tangan kertas menyapu tirai gelap ke bawah
	var tweenTutup := create_tween().set_parallel(true)
	tweenTutup.tween_property(wadah, "position:y", 0.0, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tweenTutup.tween_property(tangan, "rotation_degrees", 0.0, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tweenTutup.finished

	tukarScene.call()
	await _tungguSceneSiap()
	await get_tree().create_timer(0.08, true).timeout

	# Buka: Tarikan singkat lalu angkat tirai ke atas
	var tweenTarik := create_tween()
	tweenTarik.tween_property(wadah, "position:y", 16.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tweenTarik.finished

	var tweenBuka := create_tween().set_parallel(true)
	tweenBuka.tween_property(wadah, "position:y", -ukuranLayar.y - ukuranTangan, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tweenBuka.tween_property(tangan, "rotation_degrees", 6.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tweenBuka.finished


# =============================================================================
# 3. GUNTING — Potong 75° & Jatuh Penuh ke Bawah, lalu Potong Balik 105°
# =============================================================================

func _transisiGunting(tukarScene: Callable) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size
	var tangkapan: ImageTexture = await _tangkapLayar()

	# Latar gelap di belakang scene yang dibekukan
	var layarGelap := ColorRect.new()
	layarGelap.color = WARNA
	layarGelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panggung.add_child(layarGelap)

	# Tahap 1: Potong 75° pada scene lama
	var belahanKeluar: Array[Node2D] = _buatBelahanLayar(ukuranLayar, 75.0, tangkapan, Color.WHITE, Color(1.0, 1.0, 1.0, 0.85))
	for belahan in belahanKeluar:
		_panggung.add_child(belahan)

	await _animasiPotongGunting(ukuranLayar, 75.0, Color.WHITE)
	await _getarPanggung(6.0, 3, 0.02)
	await _jatuhkanBelahan(belahanKeluar, ukuranLayar, 75.0)
	for belahan in belahanKeluar:
		belahan.queue_free()

	# Tukar scene saat layar gelap penuh terlihat
	tukarScene.call()
	await _tungguSceneSiap()

	# Tahap 2: Ganti layar gelap dengan 2 belahan gelap sudut balik (105° / -75°)
	layarGelap.queue_free()
	var belahanGelap: Array[Node2D] = _buatBelahanLayar(ukuranLayar, 105.0, null, WARNA, WARNA_EMAS)
	for belahan in belahanGelap:
		_panggung.add_child(belahan)

	await _animasiPotongGunting(ukuranLayar, 105.0, WARNA_EMAS)
	await _getarPanggung(5.0, 3, 0.02)
	await _jatuhkanBelahan(belahanGelap, ukuranLayar, 105.0)


func _buatBelahanLayar(ukuranLayar: Vector2, sudutDerajat: float, tekstur: Texture2D, warnaPolos: Color, warnaTepiPotong: Color) -> Array[Node2D]:
	var pusat: Vector2 = ukuranLayar * 0.5
	var radian: float = deg_to_rad(sudutDerajat)
	var arah: Vector2 = Vector2(cos(radian), sin(radian))
	var normal: Vector2 = Vector2(-arah.y, arah.x)

	var kotakLayar: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(ukuranLayar.x, 0.0),
		Vector2(ukuranLayar.x, ukuranLayar.y),
		Vector2(0.0, ukuranLayar.y),
	]

	var poligonA: PackedVector2Array = _potongPoligonSetengahBidang(kotakLayar, pusat, normal)
	var poligonB: PackedVector2Array = _potongPoligonSetengahBidang(kotakLayar, pusat, -normal)
	var titikPotong: Array[Vector2] = _cariTitikPotongLayar(ukuranLayar, pusat, arah)

	var hasil: Array[Node2D] = []
	var daftarPoligon: Array[PackedVector2Array] = [poligonA, poligonB]
	for i in range(2):
		var titikDunia: PackedVector2Array = daftarPoligon[i]
		var poros := Vector2.ZERO
		for pt in titikDunia:
			poros += pt
		if titikDunia.size() > 0:
			poros /= float(titikDunia.size())

		var wadah := Node2D.new()
		wadah.position = poros

		var titikLokal := PackedVector2Array()
		for pt in titikDunia:
			titikLokal.append(pt - poros)

		var poligon := Polygon2D.new()
		poligon.polygon = titikLokal
		if tekstur != null:
			poligon.texture = tekstur
			var ukuranTekstur: Vector2 = tekstur.get_size()
			var skalaX: float = ukuranTekstur.x / maxf(ukuranLayar.x, 1.0)
			var skalaY: float = ukuranTekstur.y / maxf(ukuranLayar.y, 1.0)
			var daftarUv := PackedVector2Array()
			for pt in titikDunia:
				daftarUv.append(Vector2(pt.x * skalaX, pt.y * skalaY))
			poligon.uv = daftarUv
		else:
			poligon.color = warnaPolos
		wadah.add_child(poligon)

		# Garis tepi potongan tepat di dalam batas layar
		if titikPotong.size() == 2:
			var garisTepi := Line2D.new()
			garisTepi.width = 3.0
			garisTepi.default_color = warnaTepiPotong
			garisTepi.points = PackedVector2Array([titikPotong[0] - poros, titikPotong[1] - poros])
			wadah.add_child(garisTepi)

		hasil.append(wadah)
	return hasil


## Sutherland-Hodgman clip: keep points on the (pt - asal).dot(normal) >= 0 side.
func _potongPoligonSetengahBidang(daftarTitik: Array[Vector2], asal: Vector2, normal: Vector2) -> PackedVector2Array:
	var hasil := PackedVector2Array()
	var jumlah: int = daftarTitik.size()
	for i in range(jumlah):
		var a: Vector2 = daftarTitik[i]
		var b: Vector2 = daftarTitik[(i + 1) % jumlah]
		var da: float = (a - asal).dot(normal)
		var db: float = (b - asal).dot(normal)
		if da >= 0.0:
			hasil.append(a)
		if (da >= 0.0 and db < 0.0) or (da < 0.0 and db >= 0.0):
			var t: float = da / (da - db)
			hasil.append(a.lerp(b, t))
	return hasil


## Cari 2 titik perpotongan garis potong dengan batas kotak layar.
func _cariTitikPotongLayar(ukuranLayar: Vector2, pusat: Vector2, arah: Vector2) -> Array[Vector2]:
	var daftarT: Array[float] = []
	if absf(arah.x) > 0.0001:
		for batasX in [0.0, ukuranLayar.x]:
			var t: float = (batasX - pusat.x) / arah.x
			var y: float = pusat.y + arah.y * t
			if y >= -0.5 and y <= ukuranLayar.y + 0.5:
				daftarT.append(t)
	if absf(arah.y) > 0.0001:
		for batasY in [0.0, ukuranLayar.y]:
			var t: float = (batasY - pusat.y) / arah.y
			var x: float = pusat.x + arah.x * t
			if x >= -0.5 and x <= ukuranLayar.x + 0.5:
				daftarT.append(t)
	if daftarT.size() < 2:
		return []
	daftarT.sort()
	return [pusat + arah * daftarT[0], pusat + arah * daftarT[daftarT.size() - 1]]


func _animasiPotongGunting(ukuranLayar: Vector2, sudutDerajat: float, warnaGaris: Color) -> void:
	var pusat: Vector2 = ukuranLayar * 0.5
	var radian: float = deg_to_rad(sudutDerajat)
	var arah: Vector2 = Vector2(cos(radian), sin(radian))
	var rentang: float = ukuranLayar.length() * 0.62
	var titikMulai: Vector2 = pusat - arah * rentang
	var titikAkhir: Vector2 = pusat + arah * rentang

	var kilatan := Line2D.new()
	kilatan.width = 7.0
	kilatan.default_color = warnaGaris
	kilatan.points = PackedVector2Array([titikMulai, titikMulai])
	_panggung.add_child(kilatan)

	var gunting := Sprite2D.new()
	gunting.texture = teksturGuntingBuka
	gunting.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gunting.scale = Vector2(3.5, 3.5)
	gunting.position = titikMulai
	gunting.rotation = radian
	_panggung.add_child(gunting)

	var durasi: float = 0.24
	var tweenPotong := create_tween()
	tweenPotong.tween_method(func(t: float) -> void:
		var posisi: Vector2 = titikMulai.lerp(titikAkhir, t)
		gunting.position = posisi
		kilatan.points = PackedVector2Array([titikMulai, posisi])
		var indeksJepit: int = int(floor(t * 7.0))
		gunting.texture = teksturGuntingBuka if (indeksJepit % 2 == 0) else teksturGuntingTutup
	, 0.0, 1.0, durasi).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tweenPotong.finished

	var tweenPudar := create_tween().set_parallel(true)
	tweenPudar.tween_property(kilatan, "modulate:a", 0.0, 0.14)
	tweenPudar.tween_property(gunting, "modulate:a", 0.0, 0.09)
	await tweenPudar.finished
	kilatan.queue_free()
	gunting.queue_free()


func _jatuhkanBelahan(daftarBelahan: Array[Node2D], ukuranLayar: Vector2, sudutDerajat: float) -> void:
	var radian: float = deg_to_rad(sudutDerajat)
	var arah: Vector2 = Vector2(cos(radian), sin(radian))
	var normal: Vector2 = Vector2(-arah.y, arah.x)

	# 1. Jeda anime-slice: celah potong sedikit bergeser sebelum jatuh
	var tweenGeser := create_tween().set_parallel(true)
	tweenGeser.tween_property(daftarBelahan[0], "position", daftarBelahan[0].position + normal * 14.0 + arah * 10.0, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tweenGeser.tween_property(daftarBelahan[1], "position", daftarBelahan[1].position - normal * 14.0 - arah * 10.0, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tweenGeser.finished

	# 2. Jatuh dengan gravitasi penuh sampai kedua belahan benar-benar keluar batas bawah layar
	var kecepatan: Array[Vector2] = [
		normal * 175.0 + arah * 45.0 + Vector2(0.0, -70.0),
		-normal * 155.0 - arah * 35.0 + Vector2(0.0, -45.0),
	]
	var kecepatanSudut: Array[float] = [deg_to_rad(46.0), deg_to_rad(-52.0)]
	var jedaMulai: Array[float] = [0.0, 0.06]
	var gravitasi: float = 4800.0
	var batasBawah: float = ukuranLayar.y * 1.65
	var waktuBerjalan: float = 0.0
	var batasWaktu: float = 0.90

	while waktuBerjalan < batasWaktu:
		await get_tree().process_frame
		var dt: float = minf(get_process_delta_time(), 0.05)
		waktuBerjalan += dt
		var semuaLewat: bool = true
		for i in range(2):
			if waktuBerjalan < jedaMulai[i]:
				semuaLewat = false
				continue
			kecepatan[i].y += gravitasi * dt
			daftarBelahan[i].position += kecepatan[i] * dt
			daftarBelahan[i].rotation += kecepatanSudut[i] * dt
			if daftarBelahan[i].position.y < batasBawah:
				semuaLewat = false
		if semuaLewat:
			break


# =============================================================================
# 4. BATU — Hantaman Kepalan Batu, Jaring Retak & Pecahan Tajam Radial
# =============================================================================

func _transisiBatu(tukarScene: Callable) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size
	var tangkapan: ImageTexture = await _tangkapLayar()

	# Latar gelap di belakang pecahan
	var layarGelap := ColorRect.new()
	layarGelap.color = WARNA
	layarGelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panggung.add_child(layarGelap)

	# Buat pecahan tajam radial + konsentris dari tangkapan layar
	var dataPecahan: Dictionary = _buatPecahanBatu(ukuranLayar, tangkapan)
	var daftarPecahan: Array = dataPecahan["pecahan"]
	var daftarRetak: Array = dataPecahan["retak"]

	for item in daftarPecahan:
		_panggung.add_child(item["node"])

	var lapisanRetak := Node2D.new()
	lapisanRetak.visible = false
	for garis in daftarRetak:
		lapisanRetak.add_child(garis)
	_panggung.add_child(lapisanRetak)

	# Kepalan Batu: ancang-ancang -> hantam keras -> gepeng saat membentur
	var kepalan := Sprite2D.new()
	kepalan.texture = teksturTanganBatu
	kepalan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kepalan.position = ukuranLayar * 0.5 + Vector2(0.0, -32.0)
	kepalan.scale = Vector2(9.0, 9.0)
	kepalan.modulate.a = 0.0
	_panggung.add_child(kepalan)

	var tweenAncang := create_tween().set_parallel(true)
	tweenAncang.tween_property(kepalan, "scale", Vector2(10.8, 10.8), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tweenAncang.tween_property(kepalan, "modulate:a", 0.9, 0.07)
	await tweenAncang.finished

	var tweenHantam := create_tween().set_parallel(true)
	tweenHantam.tween_property(kepalan, "position", ukuranLayar * 0.5, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tweenHantam.tween_property(kepalan, "scale", Vector2(5.6, 3.8), 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tweenHantam.tween_property(kepalan, "modulate:a", 1.0, 0.05)
	await tweenHantam.finished

	# Dampak: munculkan jaring retak + ledakan + pantulan skala + getar layar
	lapisanRetak.visible = true

	var ledakan := Sprite2D.new()
	ledakan.texture = teksturDampak
	ledakan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ledakan.position = ukuranLayar * 0.5
	ledakan.scale = Vector2(1.8, 1.8)
	_panggung.add_child(ledakan)

	var tweenDampak := create_tween().set_parallel(true)
	tweenDampak.tween_property(kepalan, "scale", Vector2(4.6, 4.6), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tweenDampak.tween_property(ledakan, "scale", Vector2(7.5, 7.5), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tweenDampak.tween_property(ledakan, "modulate:a", 0.0, 0.22)

	await _getarPanggung(15.0, 5, 0.02)

	# Pudarkan retak & tarik kepalan saat pecahan meledak keluar dengan gravitasi
	var tweenTarik := create_tween().set_parallel(true)
	tweenTarik.tween_property(lapisanRetak, "modulate:a", 0.0, 0.12)
	tweenTarik.tween_property(kepalan, "scale", Vector2(2.2, 2.2), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tweenTarik.tween_property(kepalan, "modulate:a", 0.0, 0.18)

	var gravitasi: float = 2900.0
	var waktuBerjalan: float = 0.0
	var durasiTotal: float = 0.44
	while waktuBerjalan < durasiTotal:
		await get_tree().process_frame
		var dt: float = minf(get_process_delta_time(), 0.05)
		waktuBerjalan += dt
		for item in daftarPecahan:
			if waktuBerjalan < item["jeda"]:
				continue
			var simpul: Node2D = item["node"]
			var kec: Vector2 = item["kecepatan"]
			kec.y += gravitasi * dt
			item["kecepatan"] = kec
			simpul.position += kec * dt
			simpul.rotation += item["kecepatanSudut"] * dt
			if waktuBerjalan > 0.28:
				simpul.modulate.a = clampf(1.0 - (waktuBerjalan - 0.28) / 0.16, 0.0, 1.0)

	for item in daftarPecahan:
		item["node"].queue_free()
	lapisanRetak.queue_free()
	kepalan.queue_free()
	ledakan.queue_free()

	# Tukar scene saat layar gelap
	tukarScene.call()
	await _tungguSceneSiap()

	# Buka: iris gelombang kejut
	layarGelap.queue_free()
	var iris := ColorRect.new()
	iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bahan := ShaderMaterial.new()
	bahan.shader = _shaderIris
	bahan.set_shader_parameter("warna", WARNA)
	bahan.set_shader_parameter("warna_ring", WARNA_EMAS)
	bahan.set_shader_parameter("aspect", ukuranLayar.x / maxf(ukuranLayar.y, 1.0))
	bahan.set_shader_parameter("radius", 0.0)
	iris.material = bahan
	_panggung.add_child(iris)

	var tweenBuka := create_tween()
	tweenBuka.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("radius", nilai), 0.0, 1.35, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tweenBuka.finished


func _buatPecahanBatu(ukuranLayar: Vector2, tangkapan: ImageTexture) -> Dictionary:
	var pusat: Vector2 = ukuranLayar * 0.5
	var ukuranTekstur: Vector2 = tangkapan.get_size()
	var skalaX: float = ukuranTekstur.x / maxf(ukuranLayar.x, 1.0)
	var skalaY: float = ukuranTekstur.y / maxf(ukuranLayar.y, 1.0)

	var jumlahSinar: int = 10
	var titikDalam: Array[Vector2] = []
	var titikLuar: Array[Vector2] = []
	var jariDalamDasar: float = minf(ukuranLayar.x, ukuranLayar.y) * 0.30
	var jariLuar: float = ukuranLayar.length() * 0.78

	for i in range(jumlahSinar):
		var sudut: float = (float(i) / float(jumlahSinar)) * TAU + _acak.randf_range(-0.14, 0.14)
		var arah := Vector2(cos(sudut), sin(sudut))
		titikDalam.append(pusat + arah * (jariDalamDasar * _acak.randf_range(0.75, 1.25)))
		titikLuar.append(pusat + arah * jariLuar)

	var daftarPecahan: Array = []
	var daftarRetak: Array = []

	# Garis retak radial & melingkar
	for i in range(jumlahSinar):
		var berikut: int = (i + 1) % jumlahSinar
		var garisSinar := Line2D.new()
		garisSinar.width = 4.0
		garisSinar.default_color = Color(1.0, 0.96, 0.82, 0.95)
		garisSinar.points = PackedVector2Array([pusat, titikDalam[i], titikLuar[i]])
		daftarRetak.append(garisSinar)

		var garisCincin := Line2D.new()
		garisCincin.width = 3.0
		garisCincin.default_color = WARNA_EMAS
		garisCincin.points = PackedVector2Array([titikDalam[i], titikDalam[berikut]])
		daftarRetak.append(garisCincin)

	# 10 pecahan dalam (cincin 0) + 10 pecahan luar (cincin 1)
	for i in range(jumlahSinar):
		var berikut: int = (i + 1) % jumlahSinar
		var poligonDalam := PackedVector2Array([pusat, titikDalam[i], titikDalam[berikut]])
		var poligonLuar := PackedVector2Array([titikDalam[i], titikLuar[i], titikLuar[berikut], titikDalam[berikut]])

		daftarPecahan.append(_bungkusPecahan(poligonDalam, pusat, ukuranLayar, tangkapan, skalaX, skalaY, 0))
		daftarPecahan.append(_bungkusPecahan(poligonLuar, pusat, ukuranLayar, tangkapan, skalaX, skalaY, 1))

	return {"pecahan": daftarPecahan, "retak": daftarRetak}


func _bungkusPecahan(titikDunia: PackedVector2Array, pusat: Vector2, ukuranLayar: Vector2, tangkapan: ImageTexture, skalaX: float, skalaY: float, cincin: int) -> Dictionary:
	var titikTengah := Vector2.ZERO
	for pt in titikDunia:
		titikTengah += pt
	titikTengah /= float(titikDunia.size())
	titikTengah.x = clampf(titikTengah.x, 0.0, ukuranLayar.x)
	titikTengah.y = clampf(titikTengah.y, 0.0, ukuranLayar.y)

	var wadah := Node2D.new()
	wadah.position = titikTengah

	var titikLokal := PackedVector2Array()
	var daftarUv := PackedVector2Array()
	for pt in titikDunia:
		titikLokal.append(pt - titikTengah)
		daftarUv.append(Vector2(pt.x * skalaX, pt.y * skalaY))

	var poligon := Polygon2D.new()
	poligon.polygon = titikLokal
	poligon.uv = daftarUv
	poligon.texture = tangkapan
	wadah.add_child(poligon)

	var arahDorong: Vector2 = (titikTengah - pusat).normalized()
	if arahDorong.length_squared() < 0.01:
		arahDorong = Vector2(0.0, -1.0)

	var laju: float = _acak.randf_range(440.0, 700.0) if cincin == 0 else _acak.randf_range(220.0, 420.0)
	var dorongAtas: float = _acak.randf_range(-240.0, -70.0) if cincin == 0 else _acak.randf_range(-110.0, 30.0)
	var kecSudut: float = deg_to_rad(_acak.randf_range(-260.0, 260.0) if cincin == 0 else _acak.randf_range(-140.0, 140.0))

	return {
		"node": wadah,
		"kecepatan": arahDorong * laju + Vector2(0.0, dorongAtas),
		"kecepatanSudut": kecSudut,
		"jeda": 0.0 if cincin == 0 else 0.055,
	}


# =============================================================================
# 5. ITEM_IRIS — Iris Emblem Item Buff & RPS
# =============================================================================

func _transisiItemIris(tukarScene: Callable) -> void:
	var ukuranLayar: Vector2 = get_viewport().get_visible_rect().size

	var iris := ColorRect.new()
	iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bahan := ShaderMaterial.new()
	bahan.shader = _shaderIris
	bahan.set_shader_parameter("warna", WARNA)
	bahan.set_shader_parameter("warna_ring", WARNA_EMAS)
	bahan.set_shader_parameter("aspect", ukuranLayar.x / maxf(ukuranLayar.y, 1.0))
	bahan.set_shader_parameter("radius", 1.35)
	iris.material = bahan
	_panggung.add_child(iris)

	var lencana := TextureRect.new()
	lencana.texture = _daftarTeksturItem[_acak.randi() % _daftarTeksturItem.size()]
	lencana.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lencana.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lencana.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ukuranLencana: float = minf(ukuranLayar.x, ukuranLayar.y) * 0.24
	lencana.size = Vector2(ukuranLencana, ukuranLencana)
	lencana.pivot_offset = lencana.size * 0.5
	lencana.position = (ukuranLayar - lencana.size) * 0.5
	lencana.scale = Vector2.ZERO
	_panggung.add_child(lencana)

	# Tutup iris sambil lencana muncul & berputar
	var tweenTutup := create_tween().set_parallel(true)
	tweenTutup.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("radius", nilai), 1.35, 0.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tweenTutup.tween_property(lencana, "scale", Vector2.ONE, 0.32).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tweenTutup.tween_property(lencana, "rotation_degrees", 360.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tweenTutup.finished

	# Kilas cepat 2 item buff lain di tengah
	for _i in range(2):
		lencana.texture = _daftarTeksturItem[_acak.randi() % _daftarTeksturItem.size()]
		await get_tree().create_timer(0.07, true).timeout

	tukarScene.call()
	await _tungguSceneSiap()

	# Buka iris & ledakkan lencana keluar
	var tweenBuka := create_tween().set_parallel(true)
	tweenBuka.tween_method(func(nilai: float) -> void: bahan.set_shader_parameter("radius", nilai), 0.0, 1.35, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tweenBuka.tween_property(lencana, "scale", Vector2(1.6, 1.6), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tweenBuka.tween_property(lencana, "modulate:a", 0.0, 0.20)
	await tweenBuka.finished


# =============================================================================
# PANEL PENGUJI / RATING BAR (Tekan F9 untuk buka/tutup, F1-F5 untuk preview)
# =============================================================================

func _bangunPanelPenguji() -> void:
	var fontPiksel: Font = null
	if ResourceLoader.exists(PATH_FONT_PIKSEL):
		fontPiksel = load(PATH_FONT_PIKSEL)

	_panelPenguji = PanelContainer.new()
	_panelPenguji.visible = false
	_panelPenguji.anchor_left = 0.0
	_panelPenguji.anchor_right = 1.0
	_panelPenguji.anchor_top = 1.0
	_panelPenguji.anchor_bottom = 1.0
	_panelPenguji.offset_top = -54.0
	_panelPenguji.offset_bottom = -6.0
	_panelPenguji.offset_left = 10.0
	_panelPenguji.offset_right = -10.0

	var gayaKotak := StyleBoxFlat.new()
	gayaKotak.bg_color = Color(0.08, 0.06, 0.14, 0.92)
	gayaKotak.border_color = WARNA_EMAS
	gayaKotak.set_border_width_all(2)
	gayaKotak.set_corner_radius_all(4)
	gayaKotak.content_margin_left = 8
	gayaKotak.content_margin_right = 8
	gayaKotak.content_margin_top = 4
	gayaKotak.content_margin_bottom = 4
	_panelPenguji.add_theme_stylebox_override("panel", gayaKotak)

	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 6)
	_panelPenguji.add_child(baris)

	_labelMode = Label.new()
	_labelMode.text = "TRANSISI [F9] | Mode: RANDOM"
	_labelMode.add_theme_color_override("font_color", WARNA_EMAS)
	if fontPiksel != null:
		_labelMode.add_theme_font_override("font", fontPiksel)
		_labelMode.add_theme_font_size_override("font_size", 14)
	baris.add_child(_labelMode)

	for i in range(NAMA_TIPE.size()):
		var tombol := Button.new()
		tombol.text = NAMA_TIPE[i]
		tombol.focus_mode = Control.FOCUS_NONE
		if fontPiksel != null:
			tombol.add_theme_font_override("font", fontPiksel)
			tombol.add_theme_font_size_override("font_size", 13)
		var indeks: int = i
		tombol.pressed.connect(func() -> void: putarkanDemo(indeks))
		baris.add_child(tombol)

	var tombolKunci := Button.new()
	tombolKunci.text = "Lock/Rand [F6]"
	tombolKunci.focus_mode = Control.FOCUS_NONE
	if fontPiksel != null:
		tombolKunci.add_theme_font_override("font", fontPiksel)
		tombolKunci.add_theme_font_size_override("font_size", 13)
	tombolKunci.pressed.connect(_gantiModeKunci)
	baris.add_child(tombolKunci)

	# Tombol lompat cepat antar scene untuk menguji transisi secara nyata
	var tujuanScene := {
		"Menu": "res://Scenes/main_menu.tscn",
		"World": "res://Scenes/overworld.tscn",
		"Fight": "res://Scenes/fighting.tscn",
	}
	for labelTujuan in tujuanScene.keys():
		var tombolLompat := Button.new()
		tombolLompat.text = "->" + labelTujuan
		tombolLompat.focus_mode = Control.FOCUS_NONE
		if fontPiksel != null:
			tombolLompat.add_theme_font_override("font", fontPiksel)
			tombolLompat.add_theme_font_size_override("font_size", 13)
		var pathTujuan: String = tujuanScene[labelTujuan]
		tombolLompat.pressed.connect(func() -> void: pindahKeFile(pathTujuan))
		baris.add_child(tombolLompat)

	add_child(_panelPenguji)


func _gantiModeKunci() -> void:
	if tipeTerkunci == Tipe.ACAK:
		tipeTerkunci = 0
	elif tipeTerkunci < NAMA_TIPE.size() - 1:
		tipeTerkunci += 1
	else:
		tipeTerkunci = Tipe.ACAK

	if _labelMode != null:
		if tipeTerkunci == Tipe.ACAK:
			_labelMode.text = "TRANSISI [F9] | Mode: RANDOM"
		else:
			_labelMode.text = "TRANSISI [F9] | Lock: " + NAMA_TIPE[tipeTerkunci]
