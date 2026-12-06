class_name KotakDialog
extends CanvasLayer
## Kotak dialog bergaya pixel: portrait pembicara, nama, teks muncul huruf demi huruf.
## Pakai: var d := KotakDialog.new(); add_child(d); d.mulai(baris); await d.selesai
## Tiap baris: {"nama": String, "portrait": Texture2D, "teks": String, "kanan": bool}
## Teks & nama otomatis diterjemahkan (key = teks Inggris di localization/teks.csv).

signal selesai

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const HURUF_PER_DETIK: float = 45.0
const UKURAN_PORTRAIT: float = 128.0  # portrait 64x64 px, skala 2
## Durasi frame animasi idle portrait (sama untuk semua sheet *_idle_sheet.png, 15 frame 64x64).
const DURASI_PORTRAIT: Array[float] = [0.5, 0.45, 0.4, 0.11, 0.35, 0.45, 0.3, 0.06, 0.06, 0.06, 0.06, 0.5, 0.11, 0.12, 0.11]

const COL_PANEL := Color(0.095, 0.082, 0.105, 0.96)
const COL_TEPI := Color(0.38, 0.25, 0.21, 1.0)
const COL_NAMA := Color(0.95, 0.72, 0.24, 1.0)
const COL_NAMA_PEMAIN := Color(0.84, 0.77, 0.61, 1.0)
const COL_TEKS := Color(0.91, 0.85, 0.71, 1.0)
const COL_REDUP := Color(0.55, 0.50, 0.46, 1.0)

var _baris: Array = []
var _indeks: int = -1
var _ketik: float = 0.0
var _aktif: bool = false

var _akar: Control
var _panel: PanelContainer
var _bingkai_portrait: PanelContainer
var _portrait: TextureRect
var _nama: Label
var _teks: Label
var _lanjut: Label
var _isi_baris: HBoxContainer
var _sheet_portrait: Texture2D
var _frame_portrait: int = 0
var _waktu_portrait: float = 0.0
var _atlas := AtlasTexture.new()


func _ready() -> void:
	layer = 80
	set_process(false)
	_akar = Control.new()
	_akar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_akar)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 32.0
	_panel.offset_right = -32.0
	_panel.offset_top = -UKURAN_PORTRAIT - 64.0
	_panel.offset_bottom = -20.0
	_panel.add_theme_stylebox_override("panel", _gaya(COL_PANEL, COL_TEPI, 4, 8, 16))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_tekan_lanjut())
	_akar.add_child(_panel)

	_isi_baris = HBoxContainer.new()
	_isi_baris.add_theme_constant_override("separation", 24)
	_isi_baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_isi_baris)

	_bingkai_portrait = PanelContainer.new()
	_bingkai_portrait.add_theme_stylebox_override("panel", _gaya(Color(0.05, 0.045, 0.06, 1), COL_TEPI, 4, 4, 0))
	_bingkai_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_isi_baris.add_child(_bingkai_portrait)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(UKURAN_PORTRAIT, UKURAN_PORTRAIT)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_portrait.add_child(_portrait)

	var kolom := VBoxContainer.new()
	kolom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kolom.add_theme_constant_override("separation", 6)
	kolom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_isi_baris.add_child(kolom)

	_nama = _label(PIXEL_FONT, 42, COL_NAMA)
	_nama.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	kolom.add_child(_nama)
	_teks = _label(PIXEL_FONT, 21, COL_TEKS)
	_teks.add_theme_constant_override("line_spacing", 6)
	_teks.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # diterjemahkan manual lewat tr()
	_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_teks.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_teks.custom_minimum_size.x = 400
	kolom.add_child(_teks)
	_lanjut = _label(PIXEL_FONT, 21, COL_REDUP)
	_lanjut.text = "SPACE / E  NEXT"
	_lanjut.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kolom.add_child(_lanjut)

	_akar.visible = false


func _gaya(isi: Color, tepi: Color, lebar: int, atas: int, margin: int) -> StyleBoxFlat:
	var g := StyleBoxFlat.new()
	g.bg_color = isi
	g.border_color = tepi
	g.set_border_width_all(lebar)
	g.border_width_top = atas
	g.set_content_margin_all(margin)
	if margin > 0:
		g.shadow_color = Color(0, 0, 0, 0.5)
		g.shadow_offset = Vector2(6, 6)
	return g


func _label(font: Font, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func mulai(baris: Array) -> void:
	if baris.is_empty():
		selesai.emit()
		return
	_baris = baris
	_aktif = true
	set_process(true)
	_akar.visible = true
	_panel.modulate.a = 0.0
	_panel.create_tween().tween_property(_panel, "modulate:a", 1.0, 0.15)
	_tampilkan(0)


func _tampilkan(i: int) -> void:
	_indeks = i
	var b: Dictionary = _baris[i]
	var kanan: bool = b.get("kanan", false)
	_pasang_portrait(b.get("portrait"))
	var flip_dasar: bool = bool(b.get("flip_dasar", false))
	_portrait.flip_h = (kanan != flip_dasar)  # pemain di kanan menghadap ke kiri
	_isi_baris.move_child(_bingkai_portrait, -1 if kanan else 0)
	_nama.text = tr(String(b.get("nama", ""))).to_upper()
	_nama.add_theme_color_override("font_color", COL_NAMA_PEMAIN if kanan else COL_NAMA)
	_nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if kanan else HORIZONTAL_ALIGNMENT_LEFT
	_teks.text = tr(String(b.get("teks", "")))
	_teks.visible_characters = 0
	_ketik = 0.0
	_lanjut.visible = false
	_portrait.pivot_offset = Vector2(UKURAN_PORTRAIT, UKURAN_PORTRAIT) / 2.0
	_portrait.scale = Vector2(1.06, 0.94)
	_portrait.create_tween().tween_property(_portrait, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Portrait bisa gambar diam 64x64 atau sheet animasi idle (frame 64x64 berjajar ke samping).
func _pasang_portrait(tex: Texture2D) -> void:
	_bingkai_portrait.visible = tex != null
	_sheet_portrait = null
	if tex == null:
		return
	if tex.get_width() > tex.get_height():
		_sheet_portrait = tex
		_atlas.atlas = tex
		_frame_portrait = 0
		_waktu_portrait = 0.0
		_atlas.region = Rect2(0, 0, tex.get_height(), tex.get_height())
		_portrait.texture = _atlas
	else:
		_portrait.texture = tex


func _animasikan_portrait(delta: float) -> void:
	if _sheet_portrait == null:
		return
	_waktu_portrait += delta
	var jumlah: int = floori(float(_sheet_portrait.get_width()) / _sheet_portrait.get_height())
	var durasi: float = DURASI_PORTRAIT[_frame_portrait % DURASI_PORTRAIT.size()]
	if _waktu_portrait >= durasi:
		_waktu_portrait -= durasi
		_frame_portrait = (_frame_portrait + 1) % jumlah
		var h := float(_sheet_portrait.get_height())
		_atlas.region = Rect2(_frame_portrait * h, 0, h, h)


func _process(delta: float) -> void:
	if not _aktif:
		set_process(false)
		return
	_animasikan_portrait(delta)
	if not _sudah_terketik():
		_ketik += delta * HURUF_PER_DETIK
		_teks.visible_characters = mini(int(_ketik), _teks.get_total_character_count())
	else:
		_lanjut.visible = true
		_lanjut.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)


func _sudah_terketik() -> bool:
	return _teks.visible_characters < 0 or _teks.visible_characters >= _teks.get_total_character_count()


func _input(event: InputEvent) -> void:
	if not _aktif or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_tekan_lanjut()
		get_viewport().set_input_as_handled()


func _tekan_lanjut() -> void:
	if not _aktif:
		return
	if not _sudah_terketik():
		_teks.visible_characters = -1  # tampilkan semua teks dulu
		return
	if _indeks + 1 < _baris.size():
		_tampilkan(_indeks + 1)
	else:
		_aktif = false
		set_process(false)
		var t := _panel.create_tween()
		t.tween_property(_panel, "modulate:a", 0.0, 0.12)
		t.tween_callback(func() -> void:
			_akar.visible = false
			selesai.emit())
