extends CanvasLayer
## Autoload "KarakterMenu".
## - Notifikasi "NEW CHARACTER UNLOCKED" saat rival dikalahkan (muncul begitu pemain kembali ke peta / ruangan).
## - Menu pilih karakter: tekan C (atau Tab) di peta atau ruangan eksplorasi.

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const SCENE_PETA: String = "res://src/overworld/city_map_nodes.tscn"
const UKURAN_FRAME := Vector2(24, 32)
const SKALA_KARTU: float = 4.0
## Kartu pixel art (48x74 px, digambar x4). Posisi di bawah dalam piksel layar (sudah x4).
const DIR_KARTU: String = "res://assets/ui/character_select/"
const UKURAN_KARTU := Vector2(192, 296)
const POS_SPRITE := Vector2(48, 56)
const POS_GEMBOK := Vector2(80, 104)
const RECT_PLAT := Rect2(28, 200, 136, 66)
const NAIK_TERPILIH: float = -8.0
const GEMBOK: Texture2D = preload("res://assets/ui/character_select/padlock.png")

const W_GELAP := Color(0.06, 0.05, 0.05, 0.92)
const W_PANEL := Color(0.14, 0.12, 0.11, 1)
const W_GARIS := Color(0.27, 0.22, 0.19, 1)
const W_TULANG := Color(0.77, 0.70, 0.57, 1)
const W_PAPER := Color(0.85, 0.79, 0.66, 1)
const W_REDUP := Color(0.49, 0.41, 0.33, 1)
const W_DARAH := Color(0.65, 0.23, 0.17, 1)

var _menu: Control
var _kartu: Array[Dictionary] = []
var _pilihan: int = 0
var _waktuAnim: float = 0.0
var _hint: Label
var _banner: PanelContainer
var _bannerJalan: bool = false
var _menutup: bool = false


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buatHint()
	_buatMenu()
	_buatBanner()


# ------------------------------------------------------------------ kapan boleh
func _sceneBoleh() -> bool:
	var scene := get_tree().current_scene
	if scene == null or Transisi.sedangTransisi:
		return false
	if scene.scene_file_path == SCENE_PETA:
		return true
	return scene is SquareRoomBase


func _bolehBukaMenu() -> bool:
	if not _sceneBoleh() or get_tree().paused:
		return false
	var scene := get_tree().current_scene
	if scene is SquareRoomBase and (scene.get("_loreTerbuka") or scene.get("_sedangBicara")):
		return false   # sedang baca catatan / dialog boss
	return true


func _process(delta: float) -> void:
	_hint.visible = _bolehBukaMenu() and not _menu.visible
	if not _bannerJalan and not GameState.notifKarakterBaru.is_empty() and _sceneBoleh() and not _menu.visible:
		_tampilkanBanner(GameState.notifKarakterBaru.pop_front())
	if _menu.visible:
		_waktuAnim += delta
		_animasiKartu()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		if _menu.visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in _kartu.size():
				if _kartu[i]["panel"].get_global_rect().has_point(event.position):
					_pilih(i)
					_konfirmasi()
					get_viewport().set_input_as_handled()
					return
		return
	var k: Key = event.keycode
	if not _menu.visible:
		if k in [KEY_C, KEY_TAB] and _bolehBukaMenu():
			bukaMenu()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if _menutup:
		return
	match k:
		KEY_A, KEY_LEFT:
			_pilih(wrapi(_pilihan - 1, 0, _kartu.size()))
		KEY_D, KEY_RIGHT:
			_pilih(wrapi(_pilihan + 1, 0, _kartu.size()))
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			_konfirmasi()
		KEY_C, KEY_TAB, KEY_ESCAPE:
			tutupMenu()


# ------------------------------------------------------------------ hint kecil di pojok
func _buatHint() -> void:
	_hint = Label.new()
	_hint.text = "[C] CHARACTER"
	_hint.add_theme_color_override("font_color", W_TULANG)
	_hint.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.05))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 12
	_hint.offset_top = -28
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	add_child(_hint)


# ------------------------------------------------------------------ menu pilih karakter
func _kotak(bg: Color, garis: Color, tebal: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = garis
	s.set_border_width_all(tebal)
	s.set_content_margin_all(10)
	return s


func _label(teks: String, ukuran: int, warna: Color, pixel: bool = false) -> Label:
	var l := Label.new()
	l.text = teks
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", warna)
	l.add_theme_font_size_override("font_size", ukuran)
	if pixel:
		l.add_theme_font_override("font", PIXEL_FONT)
	return l


func _buatMenu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.visible = false
	add_child(_menu)
	var gelap := ColorRect.new()
	gelap.color = W_GELAP
	gelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(gelap)

	var kolom := VBoxContainer.new()
	kolom.set_anchors_preset(Control.PRESET_CENTER)
	kolom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kolom.grow_vertical = Control.GROW_DIRECTION_BOTH
	kolom.alignment = BoxContainer.ALIGNMENT_CENTER
	kolom.add_theme_constant_override("separation", 18)
	_menu.add_child(kolom)
	kolom.add_child(_label("CHOOSE YOUR FIGHTER", 24, W_PAPER, true))

	var baris := HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 20)
	kolom.add_child(baris)
	for idKarakter in GameState.DATA_KARAKTER:
		var data: Dictionary = GameState.DATA_KARAKTER[idKarakter]
		# "panel" = slot tetap di HBox (untuk klik), "isi" = kartu yang bisa naik / goyang
		var panel := Control.new()
		panel.custom_minimum_size = UKURAN_KARTU
		baris.add_child(panel)
		var isi := Control.new()
		isi.size = UKURAN_KARTU
		isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(isi)
		var bingkai := TextureRect.new()
		bingkai.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bingkai.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bingkai.size = UKURAN_KARTU
		bingkai.mouse_filter = Control.MOUSE_FILTER_IGNORE
		isi.add_child(bingkai)
		var gambar := TextureRect.new()
		gambar.size = UKURAN_FRAME * SKALA_KARTU
		gambar.position = POS_SPRITE
		gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gambar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gambar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gambar.pivot_offset = UKURAN_FRAME * SKALA_KARTU * Vector2(0.5, 1.0)
		gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var atlas := AtlasTexture.new()
		atlas.atlas = load(data["sheet"])
		atlas.region = Rect2(Vector2.ZERO, UKURAN_FRAME)
		gambar.texture = atlas
		isi.add_child(gambar)
		var gembok := TextureRect.new()
		gembok.texture = GEMBOK
		gembok.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gembok.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gembok.size = Vector2(32, 32)
		gembok.position = POS_GEMBOK
		gembok.mouse_filter = Control.MOUSE_FILTER_IGNORE
		isi.add_child(gembok)
		var plat := VBoxContainer.new()
		plat.position = RECT_PLAT.position
		plat.size = RECT_PLAT.size
		plat.alignment = BoxContainer.ALIGNMENT_CENTER
		plat.add_theme_constant_override("separation", 2)
		plat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		isi.add_child(plat)
		var nama := _label(data["nama"].to_upper(), 16, W_PAPER, true)
		plat.add_child(nama)
		var status := _label("", 11, W_REDUP)
		status.custom_minimum_size.x = RECT_PLAT.size.x
		plat.add_child(status)
		_kartu.append({"id": idKarakter, "panel": panel, "isi": isi, "bingkai": bingkai, "gembok": gembok, "gambar": gambar, "atlas": atlas, "nama": nama, "status": status})

	kolom.add_child(_label("A / D  SELECT     E  CONFIRM     C  CLOSE", 12, W_REDUP))


func bukaMenu() -> void:
	_menutup = false
	_waktuAnim = 0.0
	get_tree().paused = true
	_perbaruiKartu()
	_pilih(maxi(0, GameState.DATA_KARAKTER.keys().find(GameState.karakterAktif)))
	_menu.modulate.a = 0.0
	_menu.visible = true
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)


func tutupMenu() -> void:
	if not _menu.visible or _menutup:
		return
	_menutup = true
	var t := create_tween()
	t.tween_property(_menu, "modulate:a", 0.0, 0.15)
	t.tween_callback(func() -> void:
		_menu.visible = false
		_menutup = false
		get_tree().paused = false)


func _perbaruiKartu() -> void:
	for kartu in _kartu:
		var terbuka: bool = GameState.apakahKarakterTerbuka(kartu["id"])
		var aktif: bool = kartu["id"] == GameState.karakterAktif
		kartu["gambar"].modulate = Color.WHITE if terbuka else Color(0.05, 0.04, 0.04)
		kartu["nama"].text = GameState.DATA_KARAKTER[kartu["id"]]["nama"].to_upper() if terbuka else "???"
		kartu["status"].text = "PLAYING" if aktif else ("READY" if terbuka else "LOCKED\nBEAT THEM IN BATTLE")
		kartu["status"].add_theme_color_override("font_color", W_DARAH if aktif else (W_TULANG if terbuka else W_REDUP))
		kartu["status"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		kartu["gembok"].visible = not terbuka
	_perbaruiBingkai()


## Bingkai: terkunci / terpilih / normal. Kartu terpilih naik sedikit.
func _perbaruiBingkai() -> void:
	for j in _kartu.size():
		var kartu: Dictionary = _kartu[j]
		var keadaan: String = "normal"
		if not GameState.apakahKarakterTerbuka(kartu["id"]):
			keadaan = "locked"
		elif j == _pilihan:
			keadaan = "selected"
		kartu["bingkai"].texture = load(DIR_KARTU + "card_%s_%s.png" % [kartu["id"], keadaan])
		kartu["isi"].position = Vector2(0, NAIK_TERPILIH if j == _pilihan else 0.0)


func _pilih(i: int) -> void:
	_pilihan = i
	_waktuAnim = 0.0
	_perbaruiBingkai()


func _animasiKartu() -> void:
	# kartu terpilih berjalan di tempat, yang lain diam (frame idle pertama)
	for j in _kartu.size():
		var atlas: AtlasTexture = _kartu[j]["atlas"]
		var kolom: int = 0
		if j == _pilihan and GameState.apakahKarakterTerbuka(_kartu[j]["id"]):
			kolom = 4 + int(_waktuAnim / 0.13) % 4
		atlas.region = Rect2(Vector2(kolom * UKURAN_FRAME.x, 0), UKURAN_FRAME)


func _konfirmasi() -> void:
	var kartu: Dictionary = _kartu[_pilihan]
	var idKarakter: String = kartu["id"]
	if not GameState.apakahKarakterTerbuka(idKarakter):
		_goyang(kartu["isi"])
		return
	if idKarakter == GameState.karakterAktif:
		tutupMenu()
		return
	_menutup = true
	var g: TextureRect = kartu["gambar"]
	var t := create_tween()
	t.tween_property(g, "self_modulate", Color(3, 3, 3), 0.08)
	t.parallel().tween_property(g, "scale", Vector2(1.2, 0.8), 0.08)
	t.tween_property(g, "scale", Vector2(1, 1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(g, "self_modulate", Color.WHITE, 0.2)
	t.tween_interval(0.1)
	t.tween_property(_menu, "modulate:a", 0.0, 0.15)
	t.tween_callback(func() -> void:
		_menu.visible = false
		_menutup = false
		get_tree().paused = false
		GameState.gantiKarakter(idKarakter))   # pemain di ruangan memainkan animasi gantinya sendiri


func _goyang(c: Control) -> void:
	var asal := c.position
	var t := create_tween()
	for dx in [-6, 6, -4, 4, 0]:
		t.tween_property(c, "position:x", asal.x + dx, 0.04)


# ------------------------------------------------------------------ notifikasi karakter terbuka
func _buatBanner() -> void:
	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", _kotak(W_PANEL, W_DARAH, 3))
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	add_child(_banner)
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 14)
	_banner.add_child(baris)
	var gambar := TextureRect.new()
	gambar.name = "Gambar"
	gambar.custom_minimum_size = UKURAN_FRAME * 2.0
	gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gambar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gambar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	baris.add_child(gambar)
	var teks := VBoxContainer.new()
	teks.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_child(teks)
	var atas := _label("NEW CHARACTER UNLOCKED", 12, W_DARAH)
	atas.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	teks.add_child(atas)
	var nama := _label("", 20, W_PAPER, true)
	nama.name = "Nama"
	nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	teks.add_child(nama)
	var bawah := _label("Press [C] to switch character", 12, W_TULANG)
	bawah.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	teks.add_child(bawah)


func _tampilkanBanner(idKarakter: String) -> void:
	_bannerJalan = true
	var data: Dictionary = GameState.DATA_KARAKTER[idKarakter]
	var atlas := AtlasTexture.new()
	atlas.atlas = load(data["sheet"])
	atlas.region = Rect2(Vector2.ZERO, UKURAN_FRAME)
	_banner.find_child("Gambar", true, false).texture = atlas
	_banner.find_child("Nama", true, false).text = data["nama"].to_upper()
	_banner.reset_size()
	_banner.offset_left = -_banner.size.x * 0.5
	_banner.offset_right = _banner.size.x * 0.5
	var y_tampil: float = 56.0
	_banner.offset_top = -_banner.size.y - 10
	_banner.offset_bottom = -10
	_banner.visible = true
	var t := create_tween()
	t.tween_interval(0.5)   # biar transisi scene selesai dulu
	t.tween_property(_banner, "offset_top", y_tampil, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_banner, "offset_bottom", y_tampil + _banner.size.y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# kedip kecil di gambar karakter, seperti "terbuka"
	t.tween_property(_banner.find_child("Gambar", true, false), "self_modulate", Color(3, 3, 3), 0.08)
	t.tween_property(_banner.find_child("Gambar", true, false), "self_modulate", Color.WHITE, 0.3)
	t.tween_interval(3.6)
	t.tween_property(_banner, "offset_top", -_banner.size.y - 10, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_banner, "offset_bottom", -10.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_banner.visible = false
		_bannerJalan = false)
