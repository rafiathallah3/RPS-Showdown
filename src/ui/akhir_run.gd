extends Control
## Layar akhir run (GameState.tahap_akhir):
## "deus"  -> cutscene Deus kalah -> (punya kalung Malik?) pilihan hancurkan -> cutscene Malik -> duel Malik
##                                                           -> tidak / tanpa kalung -> "hasil"
## "hasil" -> judul + notifikasi karakter baru (NotifKarakter) -> tekan E -> menu utama.
## Gaya panel sama dengan cutscene pembuka: gambar 192x108 diskalakan bulat + subtitle mengetik.
## Siluet pemain ditempel dari sprite overworld karakter aktif (dinamis: Hobo, Valentine, dst).

const DIR: String = "res://assets/ui/cutscene_akhir/"
const UKURAN_GAMBAR := Vector2(192, 108)
const UKURAN_FRAME_PEMAIN := Vector2(24, 32)
const WARNA_SILUET := Color(0.07, 0.055, 0.063)
const LANTAI: float = 84.0
const DETIK_PER_HURUF: float = 0.035
const JEDA_SETELAH_TEKS: float = 2.2
const FADE: float = 0.45
const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

## [sheet, durasi frame (detik), loop, teks, posisi x kaki pemain (-1 = tanpa pemain), getar]
const DEUS: Array = [
	["deus_1", [0.7, 0.7], true, "Deus sank to one knee. His hat rolled into the dust.", 150.0, false],
	["deus_2", [0.16, 0.16, 0.16, 0.16, 0.16, 0.16], true, "...and then he laughed.", 150.0, false],
	["deus_3", [0.5, 0.35, 0.5, 0.3, 0.9], false, "He picked up his hat, brushed off the ash, and put it back on.", 150.0, false],
	["deus_4", [], false, "\"Next time, I will win.\"", 150.0, false],
]
const KALUNG: Array = ["malik_0", [0.5, 0.3, 0.16, 0.3], true, "Malik's Necklace hums in your pocket. Destroy it?", -1.0, false]
const MALIK: Array = [
	["malik_1", [0.5, 0.07, 0.25, 0.9], false, "The chain snapped. Somewhere, someone felt it.", -1.0, false],
	["malik_2", [0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.4], false, "A streak of light tore across the sky...", -1.0, false],
	["malik_3", [0.06, 0.14, 0.14, 0.16, 0.2, 1.2], false, "...and landed right in front of you.", 128.0, true],
	["malik_4", [0.09, 0.09, 0.09, 0.09, 0.09, 0.09], true, "BAPAKK DIEEE!!", 128.0, true],
]

var _gambar: TextureRect
var _atlas := AtlasTexture.new()
var _pemain: TextureRect
var _atlasPemain := AtlasTexture.new()
var _subtitle: Label
var _hint: Label
var _judul: Label
var _pilihan: HBoxContainer
var _tombolYa: Button
var _tombolTidak: Button
var _skala: float = 1.0

var _antrian: Array = []          # panel yang menunggu diputar
var _panel: Array = []
var _frame: int = 0
var _waktuFrame: float = 0.0
var _animSelesai: bool = false
var _mengetik: bool = false
var _tunggu: float = 0.0
var _berganti: bool = false
var _setelahAntrian: Callable
var _modePilih: bool = false
var _modeHasil: bool = false
var _bolehKeluar: bool = false
var _getar: float = 0.0
var _tweenKetik: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_buatUi()
	get_viewport().size_changed.connect(_aturUkuran)
	_aturUkuran()
	match GameState.tahap_akhir:
		"hasil":
			_mulaiHasil(false)
		"hasil_kalah":
			_mulaiHasil(true)
		_:
			_putar(DEUS.duplicate(), _setelahDeus)


func _buatUi() -> void:
	var latar := ColorRect.new()
	latar.color = Color(0.07, 0.055, 0.055)
	latar.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(latar)
	_gambar = TextureRect.new()
	_gambar.texture = _atlas
	_gambar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gambar.modulate.a = 0.0
	add_child(_gambar)
	_pemain = TextureRect.new()
	_pemain.texture = _atlasPemain
	_pemain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pemain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pemain.self_modulate = WARNA_SILUET
	_gambar.add_child(_pemain)
	var sheet: Texture2D = load(GameState.DATA_KARAKTER.get(GameState.karakter_aktif, {}).get("sheet", ""))
	_atlasPemain.atlas = sheet
	_atlasPemain.region = Rect2(Vector2(0, 2 * UKURAN_FRAME_PEMAIN.y), UKURAN_FRAME_PEMAIN)   # idle menghadap kiri

	_subtitle = Label.new()
	_subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_left = 40
	_subtitle.offset_right = -40
	_subtitle.offset_top = -84
	_subtitle.offset_bottom = -36
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_color_override("font_color", Color(0.91, 0.87, 0.78))
	_subtitle.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.05))
	_subtitle.add_theme_constant_override("outline_size", 6)
	_subtitle.add_theme_font_size_override("font_size", 20)
	add_child(_subtitle)

	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hint.offset_left = -300
	_hint.offset_right = -16
	_hint.offset_top = 12
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", Color(0.49, 0.41, 0.33))
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.text = "SPACE: NEXT   ESC: SKIP"
	add_child(_hint)

	_judul = Label.new()
	_judul.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_judul.offset_left = -400
	_judul.offset_right = 400
	_judul.offset_top = 300
	_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_judul.add_theme_font_override("font", PIXEL_FONT)
	_judul.add_theme_font_size_override("font_size", 42)
	_judul.add_theme_color_override("font_color", Color(0.91, 0.85, 0.71))
	_judul.visible = false
	add_child(_judul)

	_pilihan = HBoxContainer.new()
	_pilihan.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_pilihan.offset_left = -220
	_pilihan.offset_right = 220
	_pilihan.offset_top = -150
	_pilihan.offset_bottom = -100
	_pilihan.alignment = BoxContainer.ALIGNMENT_CENTER
	_pilihan.add_theme_constant_override("separation", 40)
	_pilihan.visible = false
	add_child(_pilihan)
	_tombolYa = _tombol("DESTROY IT", Color(0.65, 0.23, 0.17))
	_tombolTidak = _tombol("KEEP IT", Color(0.49, 0.41, 0.33))
	_tombolYa.pressed.connect(_pilihHancurkan)
	_tombolTidak.pressed.connect(_pilihSimpan)


func _tombol(teks: String, garis: Color) -> Button:
	var b := Button.new()
	b.text = teks
	b.custom_minimum_size = Vector2(180, 46)
	b.add_theme_font_override("font", PIXEL_FONT)
	b.add_theme_font_size_override("font_size", 21)
	for nama in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.14, 0.12, 0.11) if nama == "normal" else Color(0.22, 0.17, 0.15)
		s.border_color = garis if nama != "normal" else garis.darkened(0.4)
		s.set_border_width_all(3)
		b.add_theme_stylebox_override(nama, s)
	_pilihan.add_child(b)
	return b


func _aturUkuran() -> void:
	var layar := get_viewport_rect().size
	_skala = maxf(1.0, floorf(minf(layar.x / UKURAN_GAMBAR.x, layar.y / UKURAN_GAMBAR.y)))
	_gambar.size = UKURAN_GAMBAR * _skala
	_gambar.position = ((layar - _gambar.size) * 0.5).floor()
	_pemain.size = UKURAN_FRAME_PEMAIN * _skala


# ------------------------------------------------------------------ pemutar panel
func _putar(daftar: Array, lalu: Callable) -> void:
	_antrian = daftar
	_setelahAntrian = lalu
	_lanjut()


func _lanjut() -> void:
	if _antrian.is_empty():
		_berganti = true
		_setelahAntrian.call()
		return
	_berganti = true
	var t := create_tween()
	if _gambar.modulate.a > 0.0:
		t.tween_property(_gambar, "modulate:a", 0.0, FADE)
		t.parallel().tween_property(_subtitle, "modulate:a", 0.0, FADE)
	t.tween_callback(func() -> void: _pasangPanel(_antrian.pop_front()))
	t.tween_property(_gambar, "modulate:a", 1.0, FADE)
	t.tween_callback(_mulaiKetik)


func _pasangPanel(p: Array) -> void:
	_panel = p
	var sheet: Texture2D = load(DIR + p[0] + "_sheet.png")
	if p[1].is_empty():   # durasi seragam untuk sheet panjang (Deus berjalan pergi)
		var kolom: int = maxi(1, floori(float(sheet.get_width()) / UKURAN_GAMBAR.x))
		var baris: int = maxi(1, floori(float(sheet.get_height()) / UKURAN_GAMBAR.y))
		var n: int = 47 if p[0] == "deus_4" else (kolom * baris)
		var d: Array = []
		d.resize(n)
		d.fill(0.11)   # sama dengan durasi frame di deus_4.aseprite
		_panel = [p[0], d, p[2], p[3], p[4], p[5]]
	_atlas.atlas = sheet
	_frame = 0
	_waktuFrame = 0.0
	_animSelesai = false
	_aturFrame()
	var xKaki: float = p[4]
	_pemain.visible = xKaki >= 0.0
	if _pemain.visible:
		_pemain.position = Vector2(xKaki - UKURAN_FRAME_PEMAIN.x * 0.5, LANTAI - 31.0) * _skala
	_subtitle.text = p[3]
	_subtitle.visible_ratio = 0.0
	_subtitle.modulate.a = 1.0
	if p[3] == "BAPAKK DIEEE!!":
		_subtitle.add_theme_font_override("font", PIXEL_FONT)
		_subtitle.add_theme_font_size_override("font_size", 42)
		_subtitle.add_theme_color_override("font_color", Color(0.9, 0.3, 0.22))
	_getar = 0.5 if p[5] else 0.0


func _aturFrame() -> void:
	var kolom: int = maxi(1, floori(float(_atlas.atlas.get_width()) / UKURAN_GAMBAR.x)) if _atlas.atlas != null else 1
	var cx: int = _frame % kolom
	var cy: int = floori(float(_frame) / kolom)
	_atlas.region = Rect2(Vector2(cx * UKURAN_GAMBAR.x, cy * UKURAN_GAMBAR.y), UKURAN_GAMBAR)


func _mulaiKetik() -> void:
	_berganti = false
	_mengetik = true
	_tweenKetik = create_tween()
	_tweenKetik.tween_property(_subtitle, "visible_ratio", 1.0, maxf(0.2, String(_panel[3]).length() * DETIK_PER_HURUF))
	_tweenKetik.tween_callback(_selesaiKetik)


func _selesaiKetik() -> void:
	if _tweenKetik != null and _tweenKetik.is_valid():
		_tweenKetik.kill()
	_subtitle.visible_ratio = 1.0
	_mengetik = false
	_tunggu = JEDA_SETELAH_TEKS
	if _panel == KALUNG:
		_tampilkanPilihan()


func _process(delta: float) -> void:
	if not _panel.is_empty():
		var durasi: Array = _panel[1]
		_waktuFrame += delta
		if _waktuFrame >= durasi[_frame]:
			_waktuFrame -= durasi[_frame]
			if _frame + 1 < durasi.size():
				_frame += 1
			elif _panel[2]:
				_frame = 0
			else:
				_animSelesai = true
			_aturFrame()
	if _getar > 0.0:
		_getar -= delta
		var k := _skala * (2.0 if _getar > 0.25 else 1.0)
		_gambar.position = ((get_viewport_rect().size - _gambar.size) * 0.5).floor() + Vector2(randf_range(-k, k), randf_range(-k, k)).round()
		if _getar <= 0.0:
			_aturUkuran()
	if _berganti or _mengetik or _modePilih or _modeHasil or _panel.is_empty():
		return
	if not _panel[2] and not _animSelesai:
		return     # tunggu animasi sekali-jalan selesai dulu
	_tunggu -= delta
	if _tunggu <= 0.0:
		_lanjut()


func _unhandled_input(event: InputEvent) -> void:
	var tekan: bool = event is InputEventKey and event.pressed and not event.echo
	if not tekan and not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _modeHasil:
		if _bolehKeluar and (not tekan or event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]):
			_bolehKeluar = false
			GameState.keluar_ke_menu()
		get_viewport().set_input_as_handled()
		return
	if _modePilih:
		return     # tombol menangani sendiri (fokus + E/Enter)
	if tekan and event.keycode == KEY_ESCAPE:
		_lewatiSemua()
	elif not tekan or event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]:
		if _mengetik:
			_selesaiKetik()
		elif not _berganti:
			_lanjut()
	else:
		return
	get_viewport().set_input_as_handled()


func _lewatiSemua() -> void:
	if _berganti:
		return
	var akhir: Array = []
	if _panel == KALUNG:
		return
	# lompat ke panel terakhir antrian (pilihan / teriakan tetap ditampilkan)
	while _antrian.size() > 1:
		akhir.append(_antrian.pop_front())
	if _mengetik:
		_selesaiKetik()
	_lanjut()


# ------------------------------------------------------------------ alur
func _setelahDeus() -> void:
	if GameState.punya_kalung_malik:
		_putar([KALUNG], func() -> void: pass)
	else:
		_mulaiHasil()


func _tampilkanPilihan() -> void:
	_modePilih = true
	_pilihan.visible = true
	_hint.visible = false
	_tombolTidak.grab_focus()


func _pilihHancurkan() -> void:
	if not _modePilih:
		return
	_modePilih = false
	_pilihan.visible = false
	_hint.visible = true
	_putar(MALIK.duplicate(), func() -> void: GameState.mulai_duel_malik())


func _pilihSimpan() -> void:
	if not _modePilih:
		return
	_modePilih = false
	_pilihan.visible = false
	_mulaiHasil()


func _mulaiHasil(kalah: bool = false) -> void:
	_modeHasil = true
	_panel = []
	_hint.visible = false
	var t := create_tween()
	t.tween_property(_gambar, "modulate:a", 0.0, FADE)
	t.parallel().tween_property(_subtitle, "modulate:a", 0.0, FADE)
	await t.finished
	_subtitle.remove_theme_font_override("font")
	_subtitle.remove_theme_font_size_override("font_size")
	_subtitle.add_theme_color_override("font_color", Color(0.62, 0.56, 0.5))
	_judul.text = tr("RUN ENDED") if kalah else tr("THE END")
	_judul.visible = true
	_judul.modulate.a = 0.0
	create_tween().tween_property(_judul, "modulate:a", 1.0, 0.6)
	await get_tree().create_timer(0.8).timeout
	while not GameState.notif_karakter_baru.is_empty():
		var notif := NotifKarakter.tampilkan(self, GameState.notif_karakter_baru.pop_front())
		await notif.selesai
		await get_tree().create_timer(0.25).timeout
	_subtitle.text = "Press E to return to the main menu."
	_subtitle.visible_ratio = 1.0
	_subtitle.modulate.a = 1.0
	_bolehKeluar = true
