class_name NotifKarakter
extends CanvasLayer
## Notifikasi pixel art "karakter baru didapat": panel turun dari atas, portrait masih siluet dengan gembok,
## gembok goyang lalu pecah, kilat putih, portrait berwarna + sinar berputar + kilau.
## Pakai: NotifKarakter.tampilkan(get_tree().root, "cataclysm")  -> await notif.selesai bila perlu.

signal selesai

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const PANEL: Texture2D = preload("res://assets/ui/notif_karakter/panel_unlock.png")
const SINAR: Texture2D = preload("res://assets/ui/notif_karakter/sinar_sheet.png")
const GEMBOK: Texture2D = preload("res://assets/ui/notif_karakter/gembok_sheet.png")
const KILAU: Texture2D = preload("res://assets/ui/notif_karakter/kilau_sheet.png")
const SKALA: float = 3.0
const DURASI_GEMBOK: Array[float] = [0.35, 0.09, 0.09, 0.09, 0.16, 0.12, 0.1]
## Durasi frame portrait idle (sama dengan kotak_dialog: sheet 15 frame 64x64).
const DURASI_PORTRAIT: Array[float] = [0.5, 0.45, 0.4, 0.11, 0.35, 0.45, 0.3, 0.06, 0.06, 0.06, 0.06, 0.5, 0.11, 0.12, 0.11]
const LAMA_TAMPIL: float = 3.4

const C_AMBER := Color(0.95, 0.72, 0.24)
const C_TULANG := Color(0.91, 0.85, 0.71)
const C_REDUP := Color(0.62, 0.56, 0.5)

var _akar: Control
var _sinar: TextureRect
var _sinarAtlas := AtlasTexture.new()
var _portrait: TextureRect
var _portraitAtlas := AtlasTexture.new()
var _gembok: TextureRect
var _gembokAtlas := AtlasTexture.new()
var _kilau: Array[TextureRect] = []
var _kilat: ColorRect
var _waktu: float = 0.0
var _sheetPortrait: Texture2D
var _framePortrait: int = 0
var _waktuPortrait: float = 0.0
var _terbuka: bool = false


static func tampilkan(induk: Node, idKarakter: String) -> NotifKarakter:
	var n := NotifKarakter.new()
	induk.add_child(n)
	n._mulai(idKarakter)
	return n


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS


func _mulai(idKarakter: String) -> void:
	var lebar := PANEL.get_width() * SKALA
	var tinggi := PANEL.get_height() * SKALA
	_akar = Control.new()
	_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_akar.offset_left = -lebar / 2.0
	_akar.offset_right = lebar / 2.0
	_akar.offset_top = -tinggi - 20
	_akar.offset_bottom = -20
	add_child(_akar)

	# jendela portrait: sinar di belakang, portrait (dipotong ke wajah 48x48), gembok di depan
	var posJendela := Vector2(8, 8) * SKALA
	_sinar = _gambar(_sinarAtlas, posJendela)
	_sinarAtlas.atlas = SINAR
	_sinarAtlas.region = Rect2(0, 0, 48, 48)
	_sinar.modulate.a = 0.0
	_sheetPortrait = GameState.portrait_karakter(idKarakter)
	_portrait = _gambar(_portraitAtlas, posJendela)
	_portrait.flip_h = GameState.portrait_hadap_kiri(idKarakter)
	_portraitAtlas.atlas = _sheetPortrait
	_portraitAtlas.region = Rect2(8, 6, 48, 48)
	_portrait.self_modulate = Color(0.05, 0.04, 0.05)          # siluet dulu
	var panel := _gambar(PANEL, Vector2.ZERO)
	_akar.move_child(panel, 0)
	_akar.move_child(_sinar, 0)
	_akar.move_child(panel, 1)
	_gembok = _gambar(_gembokAtlas, posJendela + Vector2(12, 10) * SKALA)
	_gembokAtlas.atlas = GEMBOK
	_gembokAtlas.region = Rect2(0, 0, 24, 28)
	_kilat = ColorRect.new()
	_kilat.color = Color(1, 0.97, 0.9, 0)
	_kilat.position = posJendela
	_kilat.size = Vector2(48, 48) * SKALA
	_kilat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(_kilat)
	for p in [Vector2(4, 2), Vector2(50, 4), Vector2(2, 50), Vector2(52, 46)]:
		var k := TextureRect.new()
		k.texture = AtlasTexture.new()
		k.texture.atlas = KILAU
		k.texture.region = Rect2(0, 0, 9, 9)
		k.position = p * SKALA
		k.scale = Vector2(SKALA, SKALA)
		k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		k.visible = false
		_akar.add_child(k)
		_kilau.append(k)

	# teks (di luar skala supaya font pixel tetap tajam)
	_label("NEW CHARACTER", 21, C_AMBER, Vector2(66, 4.5) * SKALA)
	var nama: String = GameState.DATA_KARAKTER.get(idKarakter, {}).get("nama", idKarakter.capitalize())
	var labelNama := _label(nama.to_upper(), 42, C_TULANG, Vector2(66, 20) * SKALA)
	labelNama.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label("NOW PLAYABLE", 21, C_REDUP, Vector2(66, 43) * SKALA)

	var t := create_tween()
	t.tween_property(_akar, "position:y", 36.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(_bukaGembok)


func _gambar(tex: Texture2D, pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.position = pos
	r.scale = Vector2(SKALA, SKALA)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(r)
	return r


func _label(teks: String, ukuran: int, warna: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_override("font", PIXEL_FONT)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_akar.add_child(l)
	return l


func _bukaGembok() -> void:
	var t := create_tween()
	for i in DURASI_GEMBOK.size():
		t.tween_callback(func() -> void: _gembokAtlas.region = Rect2(i * 24, 0, 24, 28))
		t.tween_interval(DURASI_GEMBOK[i])
	t.tween_callback(func() -> void:
		_terbuka = true
		_gembok.visible = false
		_portrait.self_modulate = Color.WHITE
		_kilat.color.a = 1.0
		for k in _kilau: k.visible = true)
	t.tween_property(_kilat, "color:a", 0.0, 0.35)
	t.parallel().tween_property(_sinar, "modulate:a", 1.0, 0.35)
	t.tween_interval(LAMA_TAMPIL)
	t.tween_property(_akar, "position:y", -_akar.size.y - 20, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		selesai.emit()
		queue_free())


func _process(delta: float) -> void:
	if _akar == null:
		return
	_waktu += delta
	if _terbuka:
		_sinarAtlas.region = Rect2((int(_waktu * 10.0) % 6) * 48, 0, 48, 48)
		for i in _kilau.size():
			_kilau[i].texture.region = Rect2(((int(_waktu * 8.0) + i * 2) % 4) * 9, 0, 9, 9)
	if _sheetPortrait and _sheetPortrait.get_width() > _sheetPortrait.get_height():
		_waktuPortrait += delta
		var durasi: float = DURASI_PORTRAIT[_framePortrait % DURASI_PORTRAIT.size()]
		if _waktuPortrait >= durasi:
			_waktuPortrait -= durasi
			_framePortrait = (_framePortrait + 1) % floori(float(_sheetPortrait.get_width()) / _sheetPortrait.get_height())
		_portraitAtlas.region = Rect2(_framePortrait * 64 + 8, 6, 48, 48)
