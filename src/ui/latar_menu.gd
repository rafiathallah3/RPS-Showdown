extends Node
## Autoload "LatarMenu": animasi kecil di background main menu.
## - asap naik perlahan dari balik reruntuhan (+ api kecil & bara)
## - lampu jendela gedung menyala / berkedip, lampu merah di puncak menara
## - debu melayang, kabut tipis di tanah, percikan listrik di tiang, burung gagak sesekali lewat
## Lapisan ini disisipkan otomatis:
## - main menu: tepat di atas node "Backdrop"
## - intro: di atas layar intro, hanya saat judul + PRESS ANY BUTTON (fase idle).
##   Pixel judul & tulisan tidak ditimpa animasi, jadi tetap di depan.
## main_menu / intro (.tscn & .gd) tidak diubah sama sekali.

const SCENE_MENU: String = "res://src/ui/main_menu.tscn"
const SCENE_INTRO: String = "res://src/ui/intro.tscn"
const BG_KOTA: Texture2D = preload("res://assets/ui/main_menu/bg.png")

static var _cache_topeng: Dictionary = {}


func _ready() -> void:
	get_tree().scene_changed.connect(_cek_scene_sekarang)
	# scene pertama (intro) bisa sudah dimuat sebelum autoload ini siap -> cek juga scene yang sedang terbuka
	_cek_scene_sekarang.call_deferred()


func _cek_scene_sekarang() -> void:
	var s := get_tree().current_scene
	if s:
		_cek_node(s)


func _cek_node(n: Node) -> void:
	if n.scene_file_path == SCENE_MENU:
		_pasang.call_deferred(n)
	elif n.scene_file_path == SCENE_INTRO:
		_pasang_intro.call_deferred(n)


func _pasang(menu: Node) -> void:
	if not is_instance_valid(menu) or menu.has_node("LatarAnimasi"):
		return
	var backdrop := menu.get_node_or_null("Backdrop") as TextureRect
	if backdrop == null or backdrop.texture == null:
		return
	var lapisan := LapisanLatar.new()
	lapisan.name = "LatarAnimasi"
	lapisan.set_anchors_preset(Control.PRESET_FULL_RECT)
	lapisan.expand_mode = backdrop.expand_mode
	lapisan.stretch_mode = backdrop.stretch_mode
	lapisan.siapkan(backdrop.texture)
	menu.add_child(lapisan)
	menu.move_child(lapisan, backdrop.get_index() + 1)


## Intro: frame idle (judul + PRESS ANY BUTTON) memakai kota yang sama dengan bg.png.
## Lapisan ditaruh di dalam "Stage" (ikut skala intro) dan baru muncul setelah animasi intro selesai.
func _pasang_intro(intro: Node) -> void:
	if not is_instance_valid(intro) or intro.has_node("Stage/LatarAnimasi"):
		return
	var panggung := intro.get_node_or_null("Stage") as Control
	var sheet_idle: Variant = intro.get("sheetIdle")
	if panggung == null or not (sheet_idle is Texture2D):
		return
	var lapisan := LapisanLatar.new()
	lapisan.name = "LatarAnimasi"
	lapisan.size = Vector2(BG_KOTA.get_width(), BG_KOTA.get_height())
	var durasi_idle: Variant = intro.get("DURASI_IDLE")
	var jumlah_frame: int = durasi_idle.size() if durasi_idle is Array else 0
	lapisan.siapkan(BG_KOTA, _topeng_judul(sheet_idle, BG_KOTA, jumlah_frame))
	lapisan.visible = false
	lapisan.syaratTampil = func() -> bool: return is_instance_valid(intro) and intro.get("_fase") != "intro"
	panggung.add_child(lapisan)


## Pixel yang berbeda dari bg.png di salah satu frame idle = judul / tulisan -> jangan ditimpa.
func _topeng_judul(sheet: Texture2D, latar: Texture2D, jumlah_frame: int = 0) -> PackedByteArray:
	var kunci := "%s|%d" % [sheet.resource_path, jumlah_frame]
	if _cache_topeng.has(kunci):
		return _cache_topeng[kunci]
	var img := sheet.get_image()
	var bg := latar.get_image()
	if img.is_compressed(): img.decompress()
	if bg.is_compressed(): bg.decompress()
	if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
	if bg.get_format() != Image.FORMAT_RGBA8: bg.convert(Image.FORMAT_RGBA8)
	var w := bg.get_width()
	var h := bg.get_height()
	var img_w := img.get_width()
	var img_data := img.get_data()
	var bg_data := bg.get_data()
	var hasil := PackedByteArray()
	hasil.resize(w * h)
	var kolom: int = floori(float(img_w) / w)
	var maks: int = kolom * floori(float(img.get_height()) / h)
	if jumlah_frame <= 0 or jumlah_frame > maks:
		jumlah_frame = maks
	for i in jumlah_frame:                  # slot kosong di sheet (transparan) tidak ikut dihitung
		var fx: int = (i % kolom) * w
		var fy: int = floori(float(i) / kolom) * h
		if img_data[(fy * img_w + fx) * 4 + 3] < 128:
			continue
		for y in h:
			var row_bg := y * w
			var row_img := (fy + y) * img_w + fx
			for x in w:
				var idx := row_bg + x
				if hasil[idx] != 0:
					continue
				var bi := idx * 4
				var ii := (row_img + x) * 4
				if absi(img_data[ii] - bg_data[bi]) > 1 or absi(img_data[ii + 1] - bg_data[bi + 1]) > 1 or absi(img_data[ii + 2] - bg_data[bi + 2]) > 1 or absi(img_data[ii + 3] - bg_data[bi + 3]) > 1:
					hasil[idx] = 1
	_cache_topeng[kunci] = hasil
	return hasil


## Lapisan animasi: digambar per pixel di resolusi asli background (384x216),
## lalu diperbesar dengan cara yang sama persis seperti Backdrop supaya pixel-nya sejajar.
class LapisanLatar extends TextureRect:
	const FPS_ANIMASI: float = 12.0            # sengaja patah-patah ala pixel art

	# warna (palet muted, aksen merah darah)
	const C_ASAP := Color8(58, 50, 45)
	const C_ASAP_TERANG := Color8(72, 62, 54)
	const C_KABUT := Color(0.29, 0.255, 0.23, 0.35)
	const C_KABUT_TEBAL := Color(0.31, 0.27, 0.245, 0.6)
	const C_DEBU := Color8(128, 112, 96)
	const C_DEBU_REDUP := Color8(92, 80, 70)
	const C_JENDELA := Color8(118, 80, 40)
	const C_JENDELA_TERANG := Color8(156, 108, 52)
	const C_JENDELA_REDUP := Color8(78, 56, 34)
	const C_MERAH := Color8(176, 36, 32)
	const C_MERAH_HALO := Color8(84, 30, 27)
	const C_ANTENA := Color8(30, 26, 24)
	const C_API := [Color8(210, 120, 44), Color8(176, 70, 36), Color8(120, 44, 32)]
	const C_BARA := [Color8(226, 150, 70), Color8(190, 84, 40), Color8(130, 48, 34)]
	const C_PERCIK := [Color8(250, 232, 170), Color8(230, 170, 80), Color8(170, 90, 40)]
	const C_GAGAK := Color8(20, 18, 17)

	## Matriks Bayer 4x4 untuk dither (asap & kabut terlihat "digambar", bukan blur halus).
	const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

	## Jendela gedung di bg.png (x, y), semuanya 4x6 pixel.
	const JENDELA := [Vector2i(62, 110), Vector2i(72, 110), Vector2i(72, 122), Vector2i(22, 126),
		Vector2i(8, 134), Vector2i(290, 108), Vector2i(298, 120), Vector2i(290, 132),
		Vector2i(334, 130), Vector2i(334, 142), Vector2i(344, 142), Vector2i(242, 148)]
	const SUMBER_ASAP := [Vector2(160, 166), Vector2(316, 158)]
	const PUNCAK_MENARA := Vector2i(292, 92)
	const UJUNG_KABEL := [Vector2i(93, 121), Vector2i(114, 123)]

	var _w: int
	var _h: int
	var _gambar: Image
	var _tekstur: ImageTexture
	static var _cache_langit: PackedByteArray = PackedByteArray()
	var _langit: PackedByteArray        # 1 = pixel langit / latar jauh (asap & api boleh tampil)
	var _buf: PackedByteArray           # buffer RGBA8 reusable (hindari set_pixel per piksel)
	var _buf_kosong: PackedByteArray
	var _padat: PackedFloat32Array      # density buffer reusable (hindari Dictionary per tick)
	var _touched: Array[int] = []
	var _rng := RandomNumberGenerator.new()
	var _waktu: float = 0.0
	var _tik: int = 0

	var _asap: Array = []               # {pos, r, umur, hidup}
	var _bara: Array = []
	var _debu: Array = []
	var _percik: Array = []
	var _gagak: Array = []
	var _jendela: Array = []            # {pos, mode, nyala, timer}
	var _tungguPercik: int = 0
	var _tungguGagak: int = 0
	var _kabutGeser: float = 0.0
	var _kabutNoise: PackedFloat32Array
	var _tutup: PackedByteArray         # 1 = pixel judul/tulisan di depan, jangan digambar (intro)
	var syaratTampil: Callable          # opsional: lapisan hanya tampil kalau ini true


	func siapkan(latar: Texture2D, tutup: PackedByteArray = PackedByteArray()) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tutup = tutup

		var src := latar.get_image()
		if src.is_compressed():
			src.decompress()
		_w = src.get_width()
		_h = src.get_height()
		if _cache_langit.size() == _w * _h:
			_langit = _cache_langit
		else:
			if src.get_format() != Image.FORMAT_RGBA8:
				src.convert(Image.FORMAT_RGBA8)
			var src_data := src.get_data()
			_langit.resize(_w * _h)
			for idx in _w * _h:
				var bi := idx * 4
				var r := src_data[bi]
				var g := src_data[bi + 1]
				var b := src_data[bi + 2]
				_langit[idx] = 1 if ((r == 36 and g == 31 and b == 28) or (r == 42 and g == 36 and b == 32)) else 0
			_cache_langit = _langit

		_buf_kosong.resize(_w * _h * 4)
		_buf_kosong.fill(0)
		_buf = _buf_kosong.duplicate()
		_padat.resize(_w * _h)
		_padat.fill(0.0)
		_gambar = Image.create_empty(_w, _h, false, Image.FORMAT_RGBA8)
		_tekstur = ImageTexture.create_from_image(_gambar)
		texture = _tekstur

		_rng.randomize()
		_kabutNoise.resize(_w)
		var a := _rng.randf()
		var b := _rng.randf()
		for x in _w:                      # noise 1D halus, bisa diulang (wrap)
			var t := float(x) / _w * TAU
			_kabutNoise[x] = 0.5 + 0.3 * sin(t * 3.0 + a * 6.0) + 0.2 * sin(t * 7.0 + b * 6.0)
		for i in 46:
			_debu.append(_debuBaru(true))
		for j in JENDELA.size():          # sebagian jendela menyala, satu rusak (kedip cepat)
			var mode := "mati"
			if j in [0, 3, 6, 9]: mode = "nyala"
			elif j == 7: mode = "rusak"
			elif j in [2, 11]: mode = "kadang"
			_jendela.append({"pos": JENDELA[j], "mode": mode, "nyala": mode != "mati" and mode != "kadang",
				"timer": _rng.randi_range(20, 140)})
		for i in 220:                      # asap sudah setengah jalan saat menu dibuka
			_langkah()
		_tungguGagak = _rng.randi_range(40, 120)
		_tungguPercik = _rng.randi_range(60, 140)
		_gambarUlang()


	func _process(delta: float) -> void:
		if _gambar == null:
			return
		if syaratTampil.is_valid():
			var boleh: bool = syaratTampil.call()
			if boleh and not visible:          # muncul pelan saat judul intro tampil
				visible = true
				modulate.a = 0.0
				create_tween().tween_property(self, "modulate:a", 1.0, 0.6)
			elif not boleh:
				visible = false
				return
		_waktu += delta
		var langkah := 1.0 / FPS_ANIMASI
		if _waktu < langkah:
			return
		_waktu = fmod(_waktu, langkah)
		_langkah()
		_gambarUlang()


	# ------------------------------------------------------------------ simulasi
	func _langkah() -> void:
		_tik += 1
		# asap: tiap sumber mengeluarkan gumpalan baru secara berkala
		for s in SUMBER_ASAP.size():
			if (_tik + s * 7) % 8 == 0:
				var p: Vector2 = SUMBER_ASAP[s] + Vector2(_rng.randf_range(-3, 3), 0)
				_asap.append({"pos": p, "r": _rng.randf_range(2.0, 3.5), "umur": 0, "hidup": _rng.randi_range(240, 320),
					"vx": _rng.randf_range(0.10, 0.20)})
			if _rng.randf() < 0.35:
				var q: Vector2 = SUMBER_ASAP[s] + Vector2(_rng.randf_range(-3, 3), -2)
				_bara.append({"pos": q, "umur": 0, "hidup": _rng.randi_range(14, 30), "vx": _rng.randf_range(-0.2, 0.35)})
		for i in range(_asap.size() - 1, -1, -1):
			var g: Dictionary = _asap[i]
			g["umur"] += 1
			if g["umur"] >= g["hidup"]:
				_asap.remove_at(i)
				continue
			var t: float = float(g["umur"]) / g["hidup"]
			g["pos"] += Vector2(g["vx"] + 0.06 * sin(g["umur"] * 0.05), -0.42 * (1.0 - t * 0.55))
			g["r"] = minf(g["r"] + 0.045, 14.0)
		for i in range(_bara.size() - 1, -1, -1):
			var e: Dictionary = _bara[i]
			e["umur"] += 1
			if e["umur"] >= e["hidup"]:
				_bara.remove_at(i)
				continue
			e["pos"] += Vector2(e["vx"] + _rng.randf_range(-0.3, 0.3), -0.55)

		# debu melayang
		for d in _debu:
			d["pos"] += d["v"] + Vector2(0, 0.12 * sin(_tik * 0.07 + d["fase"]))
			if d["pos"].x > _w + 2 or d["pos"].x < -2 or d["pos"].y > _h + 2 or d["pos"].y < -2:
				d.merge(_debuBaru(false), true)

		# jendela
		for j in _jendela:
			j["timer"] -= 1
			match j["mode"]:
				"nyala":                   # sesekali padam sebentar (listrik tidak stabil)
					if j["timer"] <= 0:
						j["nyala"] = not j["nyala"]
						j["timer"] = _rng.randi_range(1, 3) if not j["nyala"] else _rng.randi_range(60, 220)
				"rusak":                   # kedip cepat beruntun lalu tenang
					if j["timer"] <= 0:
						j["nyala"] = not j["nyala"]
						j["timer"] = _rng.randi_range(1, 2) if _rng.randf() < 0.7 else _rng.randi_range(20, 70)
				"kadang":                  # menyala / mati pelan-pelan, ada yang tinggal di gedung itu
					if j["timer"] <= 0:
						j["nyala"] = not j["nyala"]
						j["timer"] = _rng.randi_range(120, 360)

		# percikan listrik di tiang
		_tungguPercik -= 1
		if _tungguPercik <= 0:
			var u: Vector2i = UJUNG_KABEL[_rng.randi() % UJUNG_KABEL.size()]
			for i in _rng.randi_range(4, 7):
				_percik.append({"pos": Vector2(u), "v": Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-1.0, 0.1)),
					"umur": 0, "hidup": _rng.randi_range(6, 12)})
			_tungguPercik = _rng.randi_range(70, 200) if _rng.randf() < 0.8 else 4   # kadang dua kali beruntun
		for i in range(_percik.size() - 1, -1, -1):
			var p: Dictionary = _percik[i]
			p["umur"] += 1
			if p["umur"] >= p["hidup"]:
				_percik.remove_at(i)
				continue
			p["v"].y += 0.15
			p["pos"] += p["v"]

		# gagak
		_tungguGagak -= 1
		if _tungguGagak <= 0:
			var dariKiri := _rng.randf() < 0.6
			var y0 := _rng.randf_range(24, 70)
			for i in _rng.randi_range(1, 3):
				_gagak.append({"pos": Vector2(-8 - i * 9 if dariKiri else _w + 8 + i * 9, y0 + _rng.randf_range(-5, 5)),
					"vx": (0.9 if dariKiri else -0.9) * _rng.randf_range(0.85, 1.15), "fase": _rng.randi() % 4})
			_tungguGagak = _rng.randi_range(240, 480)
		for i in range(_gagak.size() - 1, -1, -1):
			var k: Dictionary = _gagak[i]
			k["pos"].x += k["vx"]
			k["pos"].y += 0.15 * sin((_tik + k["fase"] * 5) * 0.2)
			if k["pos"].x <= -40.0 or k["pos"].x >= _w + 40.0:
				_gagak.remove_at(i)

		_kabutGeser += 0.18


	func _debuBaru(diMana: bool) -> Dictionary:
		var p := Vector2(_rng.randf_range(0, _w), _rng.randf_range(0, _h)) if diMana \
			else Vector2(-1, _rng.randf_range(0, _h))
		return {"pos": p, "v": Vector2(_rng.randf_range(0.08, 0.3), _rng.randf_range(-0.05, 0.06)),
			"fase": _rng.randf() * TAU, "terang": _rng.randf() < 0.35}


	# ------------------------------------------------------------------ gambar
	func _px(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < _w and y < _h:
			var idx := y * _w + x
			if not _tutup.is_empty() and _tutup[idx] == 1:
				return
			var bi := idx * 4
			_buf[bi] = c.r8
			_buf[bi + 1] = c.g8
			_buf[bi + 2] = c.b8
			_buf[bi + 3] = c.a8


	func _bayer(x: int, y: int) -> float:
		return (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0


	func _gambarUlang() -> void:
		_buf = _buf_kosong.duplicate()

		# api kecil di dasar asap (hanya terlihat di celah antar gedung)
		for s in SUMBER_ASAP:
			for i in 7:
				var x := int(s.x) + _rng.randi_range(-3, 3)
				var y := int(s.y) - _rng.randi_range(0, 3)
				if x >= 0 and x < _w and y >= 0 and y < _h and _langit[y * _w + x] == 1:
					_px(x, y, C_API[mini(int(s.y) - y, 2)])

		# asap: kepadatan dihitung per pixel lalu di-dither, hanya di atas langit (di balik gedung)
		_touched.clear()
		for g in _asap:
			var t: float = float(g["umur"]) / g["hidup"]
			var pudar: float = clampf(t * 8.0, 0.0, 1.0) * (1.0 - t * t)
			var r: float = g["r"]
			var r2: float = r * r
			var inv_r: float = 1.0 / maxf(r, 0.001)
			var cx: float = g["pos"].x
			var cy: float = g["pos"].y
			var y0: int = maxi(0, int(cy - r))
			var y1: int = mini(_h - 1, int(cy + r))
			var x0: int = maxi(0, int(cx - r))
			var x1: int = mini(_w - 1, int(cx + r))
			for y in range(y0, y1 + 1):
				var dy: float = (y - cy) * 1.2
				var dy2: float = dy * dy
				if dy2 >= r2:
					continue
				var row_off: int = y * _w
				for x in range(x0, x1 + 1):
					var k: int = row_off + x
					if _langit[k] == 0:
						continue
					var dx: float = x - cx
					var d2: float = dx * dx + dy2
					if d2 >= r2:
						continue
					if _padat[k] == 0.0:
						_touched.append(k)
					_padat[k] += (1.0 - sqrt(d2) * inv_r) * pudar
		for k in _touched:
			var d: float = _padat[k] * 1.5
			_padat[k] = 0.0
			var x: int = k % _w
			var y: int = k / _w
			# 3 tingkat seperti asap yang digambar tangan: inti terang, badan, tepi dither 50%
			if d > 0.95:
				_px(x, y, C_ASAP_TERANG)
			elif d > 0.45:
				_px(x, y, C_ASAP)
			elif d > 0.2 and (x + y) % 2 == 0:
				_px(x, y, C_ASAP)

		for e in _bara:
			var t: float = float(e["umur"]) / e["hidup"]
			_px(int(e["pos"].x), int(e["pos"].y), C_BARA[mini(int(t * 3.0), 2)])

		# jendela
		for j in _jendela:
			if not j["nyala"]:
				continue
			var p: Vector2i = j["pos"]
			var redup: bool = j["mode"] == "rusak" and _tik % 3 == 0
			for y in 6:
				for x in 4:
					var c := C_JENDELA_REDUP if redup else (C_JENDELA_TERANG if (y >= 3 and x <= 1) else C_JENDELA)
					if y == 0:
						c = C_JENDELA_REDUP           # bayangan kusen atas
					_px(p.x + x, p.y + y, c)

		# antena + lampu merah di puncak menara
		var a := PUNCAK_MENARA
		for y in range(1, 4):
			_px(a.x, a.y - y, C_ANTENA)
		if _tik % 24 < 6:
			_px(a.x, a.y - 4, C_MERAH)
			for o in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
				_px(a.x + o.x, a.y - 4 + o.y, C_MERAH_HALO)
		else:
			_px(a.x, a.y - 4, C_MERAH_HALO)

		# percikan listrik
		for p in _percik:
			var t: float = float(p["umur"]) / p["hidup"]
			_px(int(p["pos"].x), int(p["pos"].y), C_PERCIK[mini(int(t * 3.0), 2)])

		# gagak (2 frame kepak sayap)
		for k in _gagak:
			var x := int(k["pos"].x)
			var y := int(k["pos"].y)
			if (floori(_tik / 3.0) + int(k["fase"])) % 2 == 0:
				for o in [Vector2i(-2, -1), Vector2i(2, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
					_px(x + o.x, y + o.y, C_GAGAK)
			else:
				for o in [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(0, 1)]:
					_px(x + o.x, y + o.y, C_GAGAK)

		# kabut tipis di tanah: pita bergelombang semi-transparan, bergeser pelan ke kiri
		for y in range(170, _h):
			var tinggi: float = 1.0 - abs(float(y - 192)) / 22.0
			for x in _w:
				var n: float = _kabutNoise[int(x + _kabutGeser + floori(y / 3.0) * 5) % _w]
				var d: float = tinggi * n
				if d > 0.62:
					_px(x, y, C_KABUT_TEBAL)
				elif d > 0.42:
					_px(x, y, C_KABUT)

		# debu
		for d in _debu:
			var terang: bool = d["terang"] and sin(_tik * 0.3 + d["fase"]) > -0.3
			_px(int(d["pos"].x), int(d["pos"].y), C_DEBU if terang else C_DEBU_REDUP)

		_gambar.set_data(_w, _h, false, Image.FORMAT_RGBA8, _buf)
		_tekstur.update(_gambar)
