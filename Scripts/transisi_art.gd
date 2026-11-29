class_name TransisiArt
extends RefCounted
## Generator sprite pixel-art prosedural untuk transisi Roshambo: Duels!
## Semua tekstur berupa bitmap kecil untuk dirender dengan TEXTURE_FILTER_NEAREST.
## Bisa ditimpa lewat slot Texture2D @export di Transisi jika nanti pakai Aseprite.

const GARIS_TEPI := Color(0.08, 0.06, 0.12, 1.0)
const KULIT_TERANG := Color(0.98, 0.94, 0.88, 1.0)
const KULIT_SEDANG := Color(0.89, 0.82, 0.75, 1.0)
const KULIT_GELAP := Color(0.68, 0.60, 0.58, 1.0)
const LENGAN_UTAMA := Color(0.28, 0.22, 0.42, 1.0)
const LENGAN_EMAS := Color(0.95, 0.78, 0.28, 1.0)

const LOGAM_TERANG := Color(0.96, 0.98, 1.0, 1.0)
const LOGAM_SEDANG := Color(0.72, 0.77, 0.85, 1.0)
const LOGAM_GELAP := Color(0.42, 0.46, 0.56, 1.0)
const GAGANG_MERAH := Color(0.88, 0.24, 0.30, 1.0)
const GAGANG_GELAP := Color(0.56, 0.12, 0.18, 1.0)

const BATU_TERANG := Color(0.82, 0.80, 0.86, 1.0)
const BATU_SEDANG := Color(0.56, 0.54, 0.62, 1.0)
const BATU_GELAP := Color(0.34, 0.31, 0.40, 1.0)


static func _buatGambar(lebar: int, tinggi: int) -> Image:
	var gambar := Image.create(lebar, tinggi, false, Image.FORMAT_RGBA8)
	gambar.fill(Color(0, 0, 0, 0))
	return gambar


static func _isiPiksel(gambar: Image, x: int, y: int, warna: Color) -> void:
	if x >= 0 and y >= 0 and x < gambar.get_width() and y < gambar.get_height():
		gambar.set_pixel(x, y, warna)


static func _kotak(gambar: Image, x: int, y: int, lebar: int, tinggi: int, warna: Color) -> void:
	for py in range(y, y + tinggi):
		for px in range(x, x + lebar):
			_isiPiksel(gambar, px, py, warna)


static func _garis(gambar: Image, x0: int, y0: int, x1: int, y1: int, tebal: int, warna: Color) -> void:
	var jumlahLangkah: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if jumlahLangkah == 0:
		_kotak(gambar, x0, y0, tebal, tebal, warna)
		return
	var setengah: int = floori(tebal / 2.0)
	for i in range(jumlahLangkah + 1):
		var t: float = float(i) / float(jumlahLangkah)
		var px: int = int(round(lerpf(float(x0), float(x1), t)))
		var py: int = int(round(lerpf(float(y0), float(y1), t)))
		_kotak(gambar, px - setengah, py - setengah, tebal, tebal, warna)


static func _lingkaran(gambar: Image, pusatX: int, pusatY: int, jariJari: int, warna: Color) -> void:
	var rKuadrat: int = jariJari * jariJari
	for py in range(pusatY - jariJari, pusatY + jariJari + 1):
		for px in range(pusatX - jariJari, pusatX + jariJari + 1):
			var dx: int = px - pusatX
			var dy: int = py - pusatY
			if dx * dx + dy * dy <= rKuadrat:
				_isiPiksel(gambar, px, py, warna)


static func _cincin(gambar: Image, pusatX: int, pusatY: int, jariLuar: int, jariDalam: int, warna: Color) -> void:
	var rLuar2: int = jariLuar * jariLuar
	var rDalam2: int = jariDalam * jariDalam
	for py in range(pusatY - jariLuar, pusatY + jariLuar + 1):
		for px in range(pusatX - jariLuar, pusatX + jariLuar + 1):
			var dx: int = px - pusatX
			var dy: int = py - pusatY
			var d2: int = dx * dx + dy * dy
			if d2 <= rLuar2 and d2 >= rDalam2:
				_isiPiksel(gambar, px, py, warna)


static func _tambahGarisTepi(gambar: Image, warnaTepi: Color) -> void:
	var lebar: int = gambar.get_width()
	var tinggi: int = gambar.get_height()
	var daftarTepi: Array[Vector2i] = []
	for y in range(tinggi):
		for x in range(lebar):
			if gambar.get_pixel(x, y).a > 0.05:
				continue
			var adaTetangga := false
			for oy in [-1, 0, 1]:
				for ox in [-1, 0, 1]:
					if ox == 0 and oy == 0:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx >= 0 and ny >= 0 and nx < lebar and ny < tinggi:
						if gambar.get_pixel(nx, ny).a > 0.5:
							adaTetangga = true
							break
				if adaTetangga:
					break
			if adaTetangga:
				daftarTepi.append(Vector2i(x, y))
	for titik in daftarTepi:
		gambar.set_pixel(titik.x, titik.y, warnaTepi)


## 48x48 pixel-art Tangan Kertas terbuka (fingers pointing down, gripping curtain edge).
static func buatTanganKertas() -> ImageTexture:
	var gambar := _buatGambar(48, 48)

	# Pergelangan / cuff di atas
	_kotak(gambar, 14, 2, 20, 7, LENGAN_UTAMA)
	_kotak(gambar, 14, 8, 20, 2, LENGAN_EMAS)

	# Telapak tangan
	_kotak(gambar, 12, 10, 24, 17, KULIT_SEDANG)
	_kotak(gambar, 13, 11, 18, 13, KULIT_TERANG)
	_kotak(gambar, 12, 24, 24, 3, KULIT_GELAP)

	# Ibu jari di sisi kiri
	_kotak(gambar, 6, 16, 7, 5, KULIT_SEDANG)
	_kotak(gambar, 7, 17, 5, 3, KULIT_TERANG)
	_kotak(gambar, 5, 20, 5, 6, KULIT_SEDANG)
	_kotak(gambar, 6, 21, 3, 4, KULIT_TERANG)

	# 4 jari mengarah ke bawah
	var posisiJariX: Array[int] = [12, 18, 24, 30]
	var panjangJari: Array[int] = [16, 19, 18, 14]
	for i in range(4):
		var jx: int = posisiJariX[i]
		var pj: int = panjangJari[i]
		_kotak(gambar, jx, 26, 5, pj, KULIT_SEDANG)
		_kotak(gambar, jx + 1, 26, 3, pj - 2, KULIT_TERANG)
		_kotak(gambar, jx, 26 + pj - 2, 5, 2, KULIT_GELAP)
		if i < 3:
			_kotak(gambar, jx + 5, 27, 1, pj - 1, GARIS_TEPI)

	# Garis lipatan telapak
	_kotak(gambar, 15, 19, 16, 1, KULIT_GELAP)
	_kotak(gambar, 17, 22, 12, 1, KULIT_GELAP)

	_tambahGarisTepi(gambar, GARIS_TEPI)
	return ImageTexture.create_from_image(gambar)


## 48x48 pixel-art Gunting (mengarah ke kanan; diputar sesuai sudut potong).
static func buatGunting(terbuka: bool) -> ImageTexture:
	var gambar := _buatGambar(48, 48)

	# Gagang gunting di kiri
	var gagangAtasY: int = 14 if terbuka else 18
	var gagangBawahY: int = 34 if terbuka else 30
	_cincin(gambar, 10, gagangAtasY, 7, 4, GAGANG_MERAH)
	_cincin(gambar, 10, gagangBawahY, 7, 4, GAGANG_MERAH)
	_cincin(gambar, 10, gagangAtasY, 7, 6, GAGANG_GELAP)
	_cincin(gambar, 10, gagangBawahY, 7, 6, GAGANG_GELAP)

	# Batang gagang ke poros (21, 24)
	_garis(gambar, 15, gagangAtasY + 2, 21, 24, 3, GAGANG_MERAH)
	_garis(gambar, 15, gagangBawahY - 2, 21, 24, 3, GAGANG_MERAH)

	# Bilah gunting dari poros (21, 24) ke ujung kanan
	var ujungAtasY: int = 8 if terbuka else 22
	var ujungBawahY: int = 40 if terbuka else 26

	_garis(gambar, 21, 24, 44, ujungAtasY, 4, LOGAM_SEDANG)
	_garis(gambar, 22, 23, 44, ujungAtasY, 2, LOGAM_TERANG)
	_garis(gambar, 21, 24, 44, ujungBawahY, 4, LOGAM_GELAP)
	_garis(gambar, 22, 25, 44, ujungBawahY, 2, LOGAM_SEDANG)

	# Sekrup poros
	_lingkaran(gambar, 21, 24, 3, LENGAN_EMAS)
	_isiPiksel(gambar, 21, 24, GARIS_TEPI)

	_tambahGarisTepi(gambar, GARIS_TEPI)
	return ImageTexture.create_from_image(gambar)


## 48x48 pixel-art Kepalan Tangan Batu.
static func buatTanganBatu() -> ImageTexture:
	var gambar := _buatGambar(48, 48)

	# Pergelangan di bawah
	_kotak(gambar, 15, 37, 18, 8, LENGAN_UTAMA)
	_kotak(gambar, 15, 36, 18, 2, LENGAN_EMAS)

	# Badan kepalan
	_kotak(gambar, 9, 11, 30, 25, BATU_SEDANG)
	_kotak(gambar, 11, 9, 26, 27, BATU_SEDANG)

	# 4 buku jari di atas
	for i in range(4):
		var kx: int = 10 + i * 7
		_kotak(gambar, kx, 10, 6, 9, BATU_TERANG)
		_kotak(gambar, kx + 1, 9, 4, 2, LOGAM_TERANG)
		if i < 3:
			_kotak(gambar, kx + 6, 11, 1, 10, GARIS_TEPI)

	# Bayangan bawah kepalan
	_kotak(gambar, 10, 26, 28, 10, BATU_GELAP)
	_kotak(gambar, 12, 21, 24, 6, BATU_SEDANG)

	# Ibu jari melingkar di depan-kiri
	_kotak(gambar, 9, 20, 14, 8, BATU_TERANG)
	_kotak(gambar, 10, 26, 13, 2, BATU_GELAP)
	_kotak(gambar, 23, 21, 1, 7, GARIS_TEPI)
	_kotak(gambar, 10, 20, 13, 1, GARIS_TEPI)

	# Retakan / faset batu
	_kotak(gambar, 29, 23, 6, 2, BATU_GELAP)
	_kotak(gambar, 33, 25, 2, 5, BATU_GELAP)

	_tambahGarisTepi(gambar, GARIS_TEPI)
	return ImageTexture.create_from_image(gambar)


## 48x48 pixel-art ledakan dampak (impact starburst untuk Batu & Iris).
static func buatLedakanDampak() -> ImageTexture:
	var gambar := _buatGambar(48, 48)
	var pusatX: int = 24
	var pusatY: int = 24
	var jumlahSinar: int = 8
	for i in range(jumlahSinar):
		var sudut: float = float(i) * TAU / float(jumlahSinar)
		var x1: int = pusatX + int(round(cos(sudut) * 21.0))
		var y1: int = pusatY + int(round(sin(sudut) * 21.0))
		_garis(gambar, pusatX, pusatY, x1, y1, 3, LENGAN_EMAS)
		var x2: int = pusatX + int(round(cos(sudut + 0.39) * 14.0))
		var y2: int = pusatY + int(round(sin(sudut + 0.39) * 14.0))
		_garis(gambar, pusatX, pusatY, x2, y2, 2, LOGAM_TERANG)
	_lingkaran(gambar, pusatX, pusatY, 7, LOGAM_TERANG)
	_lingkaran(gambar, pusatX, pusatY, 4, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(gambar)
