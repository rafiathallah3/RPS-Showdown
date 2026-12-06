extends CanvasLayer
## Autoload "KarakterMenu".
## Menu pilih karakter di awal run: muncul otomatis di peta selama GameState.run_aktif masih false.
## Pilihan wajib (tidak bisa ditutup) dan terkunci sampai run selesai (mati / tamat).
## Interaksi klik mouse (tanpa navigasi keyboard), lengkap dengan info bar syarat buka & tombol PLAY.

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const FONT_KECIL: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")
const SCENE_PETA: String = "res://src/overworld/city_map_nodes.tscn"
const UKURAN_FRAME := Vector2(24, 32)
const SKALA_KARTU: float = 4.0
## Kartu pixel art (48x74 px, digambar x4). Posisi di bawah dalam piksel layar (sudah x4).
const DIR_KARTU: String = "res://assets/ui/character_select/"
const UI_V4: String = "res://assets/ui/combat/v4/"
const UKURAN_KARTU := Vector2(192, 296)
const POS_SPRITE := Vector2(48, 56)
const POS_GEMBOK := Vector2(80, 104)
const RECT_PLAT := Rect2(28, 200, 136, 66)
const NAIK_TERPILIH: float = -10.0
const NAIK_HOVER: float = -4.0
const GEMBOK: Texture2D = preload("res://assets/ui/character_select/padlock.png")

const W_GELAP := Color(0.051, 0.043, 0.078, 0.90)
const W_PANEL := Color(0.095, 0.082, 0.105, 0.96)
const W_TEPI := Color(0.38, 0.25, 0.21, 1.0)
const W_EMAS := Color(0.95, 0.78, 0.28, 1.0)
const W_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const W_TULANG := Color(0.91, 0.85, 0.71, 1.0)
const W_REDUP := Color(0.55, 0.50, 0.46, 1.0)
const W_DARAH := Color(0.92, 0.22, 0.22, 1.0)

var _menu: Control
var _kolom: VBoxContainer
var _judul: Label
var _panel_info: PanelContainer
var _label_info: Label
var _tombol_main: Button
var _label_catatan: Label
var _sb_info_normal: StyleBoxFlat
var _sb_info_kunci: StyleBoxFlat

var _kartu: Array[Dictionary] = []
var _pilihan: int = 0
var _hover_idx: int = -1
var _waktu_anim: float = 0.0
var _menutup: bool = false
var _tween_goyang: Tween = null
var _cache_bingkai: Dictionary = {}
var _last_kolom: Array[int] = []


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if Bahasa.has_signal("bahasa_berganti") and not Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.connect(_saat_bahasa_berganti)
	get_tree().scene_changed.connect(_saat_scene_berganti)


func _exit_tree() -> void:
	if Bahasa.has_signal("bahasa_berganti") and Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.disconnect(_saat_bahasa_berganti)
	var tree := get_tree()
	if tree != null and tree.scene_changed.is_connected(_saat_scene_berganti):
		tree.scene_changed.disconnect(_saat_scene_berganti)


func _saat_scene_berganti() -> void:
	cek_buka_jika_perlu()


func cek_buka_jika_perlu() -> void:
	if not sedang_terbuka() and _perlu_pilih_karakter():
		buka_menu()


func sedang_terbuka() -> bool:
	return _menu != null and _menu.visible


# ------------------------------------------------------------------ kapan muncul
func _perlu_pilih_karakter() -> bool:
	if GameState.run_aktif or get_tree().paused:
		return false
	var scene := get_tree().current_scene
	# boleh muncul saat transisi sedang MEMBUKA peta: kotak transisi langsung membuka ke menu ini,
	# jadi peta tidak sempat terlihat sebentar sebelum menu muncul
	return scene != null and scene.scene_file_path == SCENE_PETA \
		and (not Transisi.sedang_transisi or Transisi.scene_sudah_ditukar())


func _process(delta: float) -> void:
	if _menu == null or not _menu.visible:
		set_process(false)
		return
	_waktu_anim += delta
	_animasi_kartu()


func _input(event: InputEvent) -> void:
	if _menu == null or not _menu.visible:
		return
	# Menu ini khusus klik mouse: tahan semua input keyboard agar tidak bocor ke peta/pause di belakang.
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ helper gaya
func _gaya_panel_info(tepi: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = W_PANEL
	s.border_color = tepi
	s.set_border_width_all(3)
	s.border_width_top = 6
	s.set_corner_radius_all(0)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	s.shadow_offset = Vector2(5, 5)
	return s


func _gaya_tombol_v4(nama: String, warna: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_V4 + nama + ".png")
	sb.texture_margin_left = 9.0
	sb.texture_margin_top = 9.0
	sb.texture_margin_right = 9.0
	sb.texture_margin_bottom = 9.0
	sb.content_margin_left = 16.0
	sb.content_margin_top = 6.0
	sb.content_margin_right = 16.0
	sb.content_margin_bottom = 6.0
	sb.modulate_color = warna
	return sb


func _label(teks: String, ukuran: int, warna: Color, font_res: FontFile = FONT_KECIL) -> Label:
	var l := Label.new()
	l.text = teks
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font_res)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	return l


# ------------------------------------------------------------------ menu pilih karakter
func _buat_menu() -> void:
	_sb_info_normal = _gaya_panel_info(W_TEPI)
	_sb_info_kunci = _gaya_panel_info(W_AMBER)

	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.visible = false
	add_child(_menu)

	var gelap := ColorRect.new()
	gelap.color = W_GELAP
	gelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	gelap.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.add_child(gelap)

	var tengah := CenterContainer.new()
	tengah.set_anchors_preset(Control.PRESET_FULL_RECT)
	tengah.mouse_filter = Control.MOUSE_FILTER_PASS
	_menu.add_child(tengah)

	_kolom = VBoxContainer.new()
	_kolom.alignment = BoxContainer.ALIGNMENT_CENTER
	_kolom.add_theme_constant_override("separation", 18)
	_kolom.mouse_filter = Control.MOUSE_FILTER_PASS
	tengah.add_child(_kolom)

	_judul = _label(tr("CHOOSE YOUR FIGHTER"), 28, W_TULANG, PIXEL_FONT)
	_judul.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_judul.add_theme_constant_override("shadow_offset_x", 3)
	_judul.add_theme_constant_override("shadow_offset_y", 3)
	_kolom.add_child(_judul)

	var baris := HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 18)
	baris.mouse_filter = Control.MOUSE_FILTER_PASS
	_kolom.add_child(baris)

	var indeks: int = 0
	for id_karakter in GameState.DATA_KARAKTER:
		var data: Dictionary = GameState.DATA_KARAKTER[id_karakter]
		var panel := Control.new()
		panel.custom_minimum_size = UKURAN_KARTU
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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

		# Plat nama & status: clip_contents = true agar teks tidak pernah meluber keluar bingkai kartu.
		var plat := VBoxContainer.new()
		plat.position = RECT_PLAT.position
		plat.size = RECT_PLAT.size
		plat.clip_contents = true
		plat.alignment = BoxContainer.ALIGNMENT_CENTER
		plat.add_theme_constant_override("separation", 4)
		plat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		isi.add_child(plat)

		var nama := _label(data["nama"].to_upper(), 15, W_TULANG, PIXEL_FONT)
		nama.custom_minimum_size.x = RECT_PLAT.size.x
		plat.add_child(nama)

		var status := _label("", 12, W_REDUP, FONT_KECIL)
		status.custom_minimum_size.x = RECT_PLAT.size.x
		plat.add_child(status)

		var idx_kartu: int = indeks
		panel.mouse_entered.connect(_saat_hover_kartu.bind(idx_kartu))
		panel.mouse_exited.connect(_saat_keluar_kartu.bind(idx_kartu))
		panel.gui_input.connect(_saat_input_kartu.bind(idx_kartu))

		_kartu.append({
			"id": id_karakter,
			"panel": panel,
			"isi": isi,
			"bingkai": bingkai,
			"gembok": gembok,
			"gambar": gambar,
			"atlas": atlas,
			"nama": nama,
			"status": status,
		})
		indeks += 1

	# Wasteland info bar (menampilkan syarat unlock penuh atau status petarung terpilih/di-hover)
	_panel_info = PanelContainer.new()
	_panel_info.custom_minimum_size = Vector2(620, 52)
	_panel_info.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_info.add_theme_stylebox_override("panel", _sb_info_normal)
	_kolom.add_child(_panel_info)

	_label_info = _label("", 14, W_TULANG, FONT_KECIL)
	_label_info.custom_minimum_size = Vector2(580, 0)
	_label_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_info.add_theme_constant_override("line_spacing", 4)
	_panel_info.add_child(_label_info)

	# Tombol PLAY bergaya v4 pixel modal
	_tombol_main = Button.new()
	_tombol_main.custom_minimum_size = Vector2(360, 48)
	_tombol_main.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tombol_main.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tombol_main.focus_mode = Control.FOCUS_NONE
	_tombol_main.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tombol_main.add_theme_font_override("font", PIXEL_FONT)
	_tombol_main.add_theme_font_size_override("font_size", 18)
	_tombol_main.add_theme_color_override("font_color", W_TULANG)
	_tombol_main.add_theme_color_override("font_hover_color", W_EMAS)
	_tombol_main.add_theme_color_override("font_pressed_color", Color.WHITE)
	_tombol_main.add_theme_color_override("font_disabled_color", W_REDUP)
	_tombol_main.add_theme_stylebox_override("normal", _gaya_tombol_v4("tombol_modal_biasa_9"))
	_tombol_main.add_theme_stylebox_override("hover", _gaya_tombol_v4("tombol_modal_hover_9"))
	_tombol_main.add_theme_stylebox_override("pressed", _gaya_tombol_v4("tombol_modal_tekan_9"))
	_tombol_main.add_theme_stylebox_override("disabled", _gaya_tombol_v4("tombol_modal_biasa_9", Color(0.52, 0.48, 0.5, 0.72)))
	_tombol_main.pressed.connect(_konfirmasi)
	_kolom.add_child(_tombol_main)

	_label_catatan = _label(tr("Your choice is locked until the run ends."), 14, W_REDUP, FONT_KECIL)
	_kolom.add_child(_label_catatan)


func _saat_bahasa_berganti(_kode: String) -> void:
	if _judul != null:
		_judul.text = tr("CHOOSE YOUR FIGHTER")
	if _label_catatan != null:
		_label_catatan.text = tr("Your choice is locked until the run ends.")
	if _menu != null and _menu.visible:
		_perbarui_kartu()
		_perbarui_info_dan_tombol()


func _saat_hover_kartu(idx: int) -> void:
	if _menutup or not _menu.visible:
		return
	_hover_idx = idx
	Sfx.mainkan("ui_hover")
	_perbarui_bingkai()
	_perbarui_info_dan_tombol()


func _saat_keluar_kartu(idx: int) -> void:
	if _hover_idx == idx:
		_hover_idx = -1
		_perbarui_bingkai()
		_perbarui_info_dan_tombol()


func _saat_input_kartu(event: InputEvent, idx: int) -> void:
	if _menutup or not _menu.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		var id_kar: String = _kartu[idx]["id"]
		if idx == _pilihan:
			if GameState.apakah_karakter_terbuka(id_kar):
				_konfirmasi()
			else:
				_goyang(_kartu[idx]["isi"])
		else:
			_pilih(idx)
			Sfx.mainkan("ui_hover")


func buka_menu() -> void:
	if _menu == null:
		_buat_menu()
	_menutup = false
	_waktu_anim = 0.0
	_hover_idx = -1
	_last_kolom.resize(_kartu.size())
	_last_kolom.fill(-1)
	get_tree().paused = true
	if _judul != null:
		_judul.text = tr("CHOOSE YOUR FIGHTER")
	if _label_catatan != null:
		_label_catatan.text = tr("Your choice is locked until the run ends.")
	_perbarui_kartu()
	_pilih(maxi(0, GameState.DATA_KARAKTER.keys().find(GameState.karakter_aktif)))
	_menu.visible = true
	set_process(true)
	if Transisi.sedang_transisi:
		_menu.modulate.a = 1.0    # sudah tertutup kotak transisi, tidak perlu fade
	else:
		_menu.modulate.a = 0.0
		create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	_kolom.reset_size()
	_kolom.pivot_offset = _kolom.size * 0.5
	_kolom.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_kolom, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func tutup_menu() -> void:
	if not _menu.visible or _menutup:
		return
	_menutup = true
	var t := create_tween()
	t.tween_property(_menu, "modulate:a", 0.0, 0.15)
	t.tween_callback(func() -> void:
		_menu.visible = false
		_menutup = false
		set_process(false)
		get_tree().paused = false)


func _perbarui_kartu() -> void:
	for kartu in _kartu:
		var terbuka: bool = GameState.apakah_karakter_terbuka(kartu["id"])
		kartu["gambar"].modulate = Color.WHITE if terbuka else Color(0.05, 0.04, 0.04)
		kartu["nama"].text = GameState.DATA_KARAKTER[kartu["id"]]["nama"].to_upper() if terbuka else "???"
		kartu["gembok"].visible = not terbuka
	_perbarui_bingkai()
	_perbarui_info_dan_tombol()


## Bingkai: terkunci / terpilih / normal. Kartu terpilih naik sedikit, hover naik halus.
func _perbarui_bingkai() -> void:
	for j in _kartu.size():
		var kartu: Dictionary = _kartu[j]
		var terbuka: bool = GameState.apakah_karakter_terbuka(kartu["id"])
		var terpilih: bool = (j == _pilihan)
		var dihover: bool = (j == _hover_idx)
		var keadaan: String = "normal"
		if not terbuka:
			keadaan = "locked"
		elif terpilih:
			keadaan = "selected"
		var path_bingkai := DIR_KARTU + "card_%s_%s.png" % [kartu["id"], keadaan]
		var tex_bingkai: Texture2D = _cache_bingkai.get(path_bingkai, null)
		if tex_bingkai == null:
			tex_bingkai = load(path_bingkai) as Texture2D
			_cache_bingkai[path_bingkai] = tex_bingkai
		kartu["bingkai"].texture = tex_bingkai
		var target_y: float = NAIK_TERPILIH if terpilih else (NAIK_HOVER if dihover else 0.0)
		kartu["isi"].position = Vector2(0.0, target_y)
		kartu["bingkai"].modulate = Color(1.12, 1.10, 1.06, 1.0) if (dihover and not terpilih) else Color.WHITE

		if terbuka:
			kartu["status"].text = tr("SELECTED") if terpilih else tr("READY")
			kartu["status"].add_theme_color_override("font_color", W_EMAS if terpilih else W_TULANG)
		else:
			kartu["status"].text = tr("LOCKED")
			kartu["status"].add_theme_color_override("font_color", W_AMBER if (terpilih or dihover) else W_REDUP)


func _perbarui_info_dan_tombol() -> void:
	if _kartu.is_empty():
		return
	var idx_tampil: int = _hover_idx if (_hover_idx >= 0 and _hover_idx < _kartu.size()) else _pilihan
	var id_tampil: String = _kartu[idx_tampil]["id"]
	var terbuka_tampil: bool = GameState.apakah_karakter_terbuka(id_tampil)
	var data_tampil: Dictionary = GameState.DATA_KARAKTER[id_tampil]

	if _panel_info != null and _label_info != null:
		if terbuka_tampil:
			_panel_info.add_theme_stylebox_override("panel", _sb_info_normal)
			_label_info.text = "%s — %s" % [str(data_tampil["nama"]).to_upper(), tr("READY FOR THE WASTELAND")]
			_label_info.add_theme_color_override("font_color", W_TULANG)
		else:
			var syarat: String = str(data_tampil.get("syarat", ""))
			_panel_info.add_theme_stylebox_override("panel", _sb_info_kunci)
			_label_info.text = "%s — %s" % [tr("LOCKED"), tr(syarat)]
			_label_info.add_theme_color_override("font_color", W_EMAS)

	if _tombol_main != null:
		var id_pilih: String = _kartu[_pilihan]["id"]
		var terbuka_pilih: bool = GameState.apakah_karakter_terbuka(id_pilih)
		_tombol_main.disabled = not terbuka_pilih
		_tombol_main.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if terbuka_pilih else Control.CURSOR_ARROW
		if terbuka_pilih:
			var nama_pilih: String = str(GameState.DATA_KARAKTER[id_pilih]["nama"]).to_upper()
			_tombol_main.text = tr("PLAY AS %s") % nama_pilih
		else:
			_tombol_main.text = tr("LOCKED")


func _pilih(i: int) -> void:
	_pilihan = i
	_waktu_anim = 0.0
	_perbarui_bingkai()
	_perbarui_info_dan_tombol()


func _animasi_kartu() -> void:
	for j in _kartu.size():
		var kolom: int = 0
		if (j == _pilihan or j == _hover_idx) and GameState.apakah_karakter_terbuka(_kartu[j]["id"]):
			kolom = 4 + int(_waktu_anim / 0.13) % 4
		if _last_kolom[j] == kolom:
			continue
		_last_kolom[j] = kolom
		var atlas: AtlasTexture = _kartu[j]["atlas"]
		atlas.region = Rect2(Vector2(kolom * UKURAN_FRAME.x, 0), UKURAN_FRAME)


func _konfirmasi() -> void:
	if _menutup or not _menu.visible:
		return
	var kartu: Dictionary = _kartu[_pilihan]
	var id_karakter: String = kartu["id"]
	if not GameState.apakah_karakter_terbuka(id_karakter):
		_goyang(kartu["isi"])
		return
	_menutup = true
	var g: TextureRect = kartu["gambar"]
	var t := create_tween()
	t.tween_property(g, "self_modulate", Color(3, 3, 3), 0.08)
	t.parallel().tween_property(g, "scale", Vector2(1.2, 0.8), 0.08)
	t.tween_property(g, "scale", Vector2(1, 1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(g, "self_modulate", Color.WHITE, 0.2)
	t.tween_interval(0.1)
	# Peta dibuat ulang (miniboss tergantung karakter) dan langsung digambar ulang DI BALIK menu,
	# lalu menu memudar. Tanpa transisi kotak kedua, dan peta lama tidak sempat terlihat.
	t.tween_callback(func() -> void:
		GameState.mulai_run(id_karakter)
		var peta := get_tree().current_scene
		if peta != null and peta.has_method("gambar_peta"):
			peta.gambar_peta())
	t.tween_property(_menu, "modulate:a", 0.0, 0.25)
	t.tween_callback(func() -> void:
		_menu.visible = false
		_menutup = false
		set_process(false)
		get_tree().paused = false)


func _goyang(c: Control) -> void:
	if _tween_goyang != null and _tween_goyang.is_running():
		_tween_goyang.kill()
	c.position.x = 0.0
	_tween_goyang = create_tween()
	for dx in [-6, 6, -4, 4, 0]:
		_tween_goyang.tween_property(c, "position:x", float(dx), 0.04)
