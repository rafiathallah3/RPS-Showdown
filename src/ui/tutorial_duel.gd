extends Node
## Autoload "Tutorial": panduan singkat untuk Duel dan Peta.
## Mendeteksi scene lewat node_added, menjeda game (timer ronde ikut berhenti),
## lalu menyorot bagian layar satu per satu dengan checklist "Jangan tampilkan lagi".
## Status disimpan di user://pengaturan.cfg [umum] jangan_tampil_tutorial_duel & jangan_tampil_tutorial_peta.

const SCENE_DUEL: String = "res://src/combat/fighting.tscn"
const SCENE_PETA: String = "res://src/overworld/city_map_nodes.tscn"
const FILE_PENGATURAN: String = "user://pengaturan.cfg"
const FONT_KECIL: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")

const COL_GELAP := Color(0.03, 0.025, 0.03, 0.78)
const COL_SOROT := Color(0.86, 0.60, 0.16, 1.0)
const COL_EMAS := Color(0.95, 0.78, 0.28, 1.0)
const COL_PANEL := Color(0.095, 0.082, 0.105, 0.97)
const COL_TEPI := Color(0.38, 0.25, 0.21, 1.0)
const COL_TEKS := Color(0.91, 0.85, 0.71, 1.0)
const COL_REDUP := Color(0.55, 0.50, 0.46, 1.0)
const COL_DARAH := Color(0.92, 0.22, 0.22, 1.0)

## [path node yang disorot, judul, isi, (opsional) aksi_interaktif]. Teks = key terjemahan (localization/teks.csv).
const LANGKAH_DUEL: Array = [
	["MainLayout/BottomDock/DockMargin/DockHBox/MovesSection", "CHOOSE YOUR HAND",
		"Press 1-5 for ROCK, PAPER, SCISSORS, GUN, or BEAST.\nEach move beats two others—pick wisely to deal 15 DMG."],
	["MainLayout/TopBar/TopMargin/TopHBox/PlayerPanel/CheatSheetButtonRow/CheatSheetButton", "CHECK MATCHUPS",
		"Press M or click MATCHUPS to see what beats what.\nOpen it now to check the matchup chart!", "cheatsheet"],
	["MainLayout/TopBar", "BEAT THE CLOCK",
		"Pick before the timer runs out, or you lose 15 HP.\nEmpty the enemy's HP bar to win the duel."],
	["MainLayout/BottomDock/DockMargin/DockHBox/InventorySection", "SCAVENGED GEAR",
		"Click an item to use it. Items recharge on cooldown between rounds\nand are consumed once the duel ends."],
]

const LANGKAH_PETA: Array = [
	["nodeContainer", "EXPLORE THE MAP",
		"Drag left/right or use the arrows to scroll the map.\nClick a glowing node to travel, and open your bag pouch (TAB / I) to use map items."],
]

var jangan_tampil_duel: bool = false
var jangan_tampil_peta: bool = false
var _sudah_tampil_duel_sesi: bool = false
var _sudah_tampil_peta_sesi: bool = false

var _lapisan: CanvasLayer = null
var _sorot: Control = null
var _panel: PanelContainer = null
var _judul: Label = null
var _isi: Label = null
var _nomor: Label = null
var _petunjuk: Label = null
var _tombol_cek: Button = null
var _kotak_cek: PanelContainer = null
var _tanda_cek: Label = null
var _label_cek: Label = null
var _sb_cek_kosong: StyleBoxFlat = null
var _sb_cek_isi: StyleBoxFlat = null

var _scene_target: Node = null
var _mode_aktif: String = ""
var _daftar_langkah: Array = []
var _langkah: int = 0
var _rect := Rect2()
var _waktu: float = 0.0
var _menunggu_cheatsheet: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_muat_pengaturan()
	_sinkronkan_listener()


func _muat_pengaturan() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PENGATURAN) == OK:
		jangan_tampil_duel = bool(cfg.get_value("umum", "jangan_tampil_tutorial_duel", false))
		jangan_tampil_peta = bool(cfg.get_value("umum", "jangan_tampil_tutorial_peta", false))


func _simpan_pengaturan() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE_PENGATURAN)
	cfg.set_value("umum", "jangan_tampil_tutorial_duel", jangan_tampil_duel)
	cfg.set_value("umum", "jangan_tampil_tutorial_peta", jangan_tampil_peta)
	cfg.set_value("umum", "tutorial_duel", jangan_tampil_duel)
	cfg.save(FILE_PENGATURAN)


func apakah_tutorial_aktif() -> bool:
	return not jangan_tampil_duel or not jangan_tampil_peta


func atur_semua_tutorial_aktif(aktif: bool) -> void:
	jangan_tampil_duel = not aktif
	jangan_tampil_peta = not aktif
	if aktif:
		_sudah_tampil_duel_sesi = false
		_sudah_tampil_peta_sesi = false
	_simpan_pengaturan()
	_sinkronkan_listener()


func reset_sesi_run() -> void:
	_sudah_tampil_duel_sesi = false
	_sudah_tampil_peta_sesi = false
	_sinkronkan_listener()


func _sinkronkan_listener() -> void:
	var perlu_dengar: bool = apakah_tutorial_aktif()
	var terhubung: bool = get_tree().node_added.is_connected(_saat_node_masuk)
	if perlu_dengar and not terhubung:
		get_tree().node_added.connect(_saat_node_masuk)
	elif not perlu_dengar and terhubung:
		get_tree().node_added.disconnect(_saat_node_masuk)


func _saat_node_masuk(node: Node) -> void:
	if _lapisan != null:
		return
	if node.scene_file_path == SCENE_DUEL and not jangan_tampil_duel and not _sudah_tampil_duel_sesi:
		_scene_target = node
		_mode_aktif = "duel"
		_daftar_langkah = LANGKAH_DUEL
		_mulai.call_deferred()
	elif node.scene_file_path == SCENE_PETA and not jangan_tampil_peta and not _sudah_tampil_peta_sesi:
		_scene_target = node
		_mode_aktif = "peta"
		_daftar_langkah = LANGKAH_PETA
		_mulai.call_deferred()


func _mulai() -> void:
	if not is_instance_valid(_scene_target):
		return
	if _mode_aktif == "peta":
		while is_instance_valid(_scene_target) and (
			Transisi.sedang_transisi
			or not GameState.run_aktif
			or KarakterMenu.sedang_terbuka()
		):
			await get_tree().process_frame
		if not is_instance_valid(_scene_target):
			_scene_target = null
			return
		await get_tree().process_frame
		get_tree().paused = true
	else:
		get_tree().paused = true  # timer ronde berhenti selama tutorial
		while Transisi.sedang_transisi:  # tunggu layar transisi selesai terbuka
			await get_tree().process_frame
		await get_tree().process_frame
	if not is_instance_valid(_scene_target):
		get_tree().paused = false
		_scene_target = null
		return
	_buat_overlay()
	_tampilkan(0)


func _buat_overlay() -> void:
	_lapisan = CanvasLayer.new()
	_lapisan.layer = 95  # di atas pause menu (90), di bawah Transisi (100)
	_lapisan.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(_lapisan)

	_sorot = Control.new()
	_sorot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sorot.mouse_filter = Control.MOUSE_FILTER_STOP
	_sorot.draw.connect(_gambar_sorot)
	_sorot.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if _adalah_langkah_cheatsheet():
				if _rect.has_point(e.position):
					_buka_cheatsheet_tutorial()
			else:
				_lanjut())
	_lapisan.add_child(_sorot)
	set_process(true)

	_panel = PanelContainer.new()
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = COL_PANEL
	gaya.border_color = COL_TEPI
	gaya.set_border_width_all(3)
	gaya.border_width_top = 6
	gaya.content_margin_left = 16
	gaya.content_margin_right = 16
	gaya.content_margin_top = 12
	gaya.content_margin_bottom = 12
	gaya.shadow_color = Color(0, 0, 0, 0.5)
	gaya.shadow_offset = Vector2(5, 5)
	_panel.add_theme_stylebox_override("panel", gaya)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_lapisan.add_child(_panel)

	var kotak := VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 8)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(kotak)

	var atas := HBoxContainer.new()
	atas.add_theme_constant_override("separation", 12)
	atas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(atas)
	_judul = _label(FONT_KECIL, 21, COL_SOROT)
	_judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atas.add_child(_judul)
	_nomor = _label(FONT_KECIL, 14, COL_REDUP)
	_nomor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nomor.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	atas.add_child(_nomor)

	_isi = _label(FONT_KECIL, 14, COL_TEKS)
	_isi.add_theme_constant_override("line_spacing", 5)
	_isi.custom_minimum_size.x = 420
	_isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kotak.add_child(_isi)

	var pembatas := ColorRect.new()
	pembatas.color = Color(COL_TEPI.r, COL_TEPI.g, COL_TEPI.b, 0.75)
	pembatas.custom_minimum_size = Vector2(0.0, 2.0)
	pembatas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(pembatas)

	var bawah := VBoxContainer.new()
	bawah.add_theme_constant_override("separation", 6)
	bawah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(bawah)

	_buat_checklist(bawah)

	_petunjuk = _label(FONT_KECIL, 14, COL_REDUP)
	_petunjuk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_petunjuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_petunjuk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bawah.add_child(_petunjuk)


func _buat_checklist(induk: BoxContainer) -> void:
	_sb_cek_kosong = StyleBoxFlat.new()
	_sb_cek_kosong.bg_color = Color(0.06, 0.05, 0.07, 1.0)
	_sb_cek_kosong.border_color = COL_TEPI
	_sb_cek_kosong.set_border_width_all(2)
	_sb_cek_kosong.set_corner_radius_all(0)

	_sb_cek_isi = StyleBoxFlat.new()
	_sb_cek_isi.bg_color = COL_SOROT
	_sb_cek_isi.border_color = COL_EMAS
	_sb_cek_isi.set_border_width_all(2)
	_sb_cek_isi.set_corner_radius_all(0)

	var pembungkus := MarginContainer.new()
	pembungkus.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pembungkus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(pembungkus)

	var baris_cek := HBoxContainer.new()
	baris_cek.add_theme_constant_override("separation", 8)
	baris_cek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pembungkus.add_child(baris_cek)

	_kotak_cek = PanelContainer.new()
	_kotak_cek.custom_minimum_size = Vector2(16, 16)
	_kotak_cek.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kotak_cek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kotak_cek.add_theme_stylebox_override("panel", _sb_cek_kosong)
	baris_cek.add_child(_kotak_cek)

	_tanda_cek = _label(FONT_KECIL, 14, Color(0.08, 0.06, 0.05, 1.0))
	_tanda_cek.text = "X"
	_tanda_cek.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tanda_cek.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tanda_cek.visible = false
	_kotak_cek.add_child(_tanda_cek)

	_label_cek = _label(FONT_KECIL, 14, COL_REDUP)
	_label_cek.text = tr("Don't show this again")
	_label_cek.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	baris_cek.add_child(_label_cek)

	_tombol_cek = Button.new()
	_tombol_cek.name = "DontShowAgainCheck"
	_tombol_cek.toggle_mode = true
	_tombol_cek.button_pressed = false
	_tombol_cek.flat = true
	_tombol_cek.focus_mode = Control.FOCUS_ALL
	_tombol_cek.mouse_filter = Control.MOUSE_FILTER_STOP
	_tombol_cek.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tombol_cek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tombol_cek.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var kosong := StyleBoxEmpty.new()
	for gaya in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		_tombol_cek.add_theme_stylebox_override(gaya, kosong)
	_tombol_cek.toggled.connect(_perbarui_tampilan_cek)
	_tombol_cek.mouse_entered.connect(func() -> void:
		if _label_cek != null:
			_label_cek.add_theme_color_override("font_color", COL_TEKS))
	_tombol_cek.mouse_exited.connect(func() -> void:
		if _label_cek != null and _tombol_cek != null:
			_label_cek.add_theme_color_override("font_color", COL_EMAS if _tombol_cek.button_pressed else COL_REDUP))
	pembungkus.add_child(_tombol_cek)


func _perbarui_tampilan_cek(dicentang: bool) -> void:
	if _kotak_cek != null:
		_kotak_cek.add_theme_stylebox_override("panel", _sb_cek_isi if dicentang else _sb_cek_kosong)
	if _tanda_cek != null:
		_tanda_cek.visible = dicentang
	if _label_cek != null:
		_label_cek.add_theme_color_override("font_color", COL_EMAS if dicentang else COL_REDUP)


func _label(font: Font, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _tampilkan(i: int) -> void:
	_langkah = i
	var data: Array = _daftar_langkah[i]
	var target := _scene_target.get_node_or_null(data[0]) as Control
	_rect = target.get_global_rect().grow(10) if target else Rect2()
	_rect = _rect.intersection(_sorot.get_viewport_rect().grow(-6.0))
	_judul.text = data[1]
	_isi.text = data[2]
	_nomor.text = "%d/%d" % [i + 1, _daftar_langkah.size()]
	var akhir := i == _daftar_langkah.size() - 1
	if _adalah_langkah_cheatsheet():
		_petunjuk.text = "M / CLICK MATCHUPS      ESC  SKIP"
	elif akhir:
		_petunjuk.text = "SPACE / CLICK  FIGHT!" if _mode_aktif == "duel" else "SPACE / CLICK  GOT IT!"
	else:
		_petunjuk.text = "SPACE / CLICK  NEXT      ESC  SKIP"
	_atur_posisi_panel.call_deferred()
	_sorot.queue_redraw()
	_panel.modulate.a = 0.0
	var t := _panel.create_tween()
	t.tween_property(_panel, "modulate:a", 1.0, 0.15)


## Panel diletakkan di sisi layar yang tidak tertutup sorotan.
func _atur_posisi_panel() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_sorot):
		return
	_panel.reset_size()
	var layar := _sorot.get_viewport_rect().size
	var ukuran := _panel.get_combined_minimum_size()
	var x := clampf(_rect.get_center().x - ukuran.x / 2.0, 24.0, layar.x - ukuran.x - 24.0)
	var y: float
	if _rect.get_center().y > layar.y / 2.0:
		y = _rect.position.y - ukuran.y - 28.0
	else:
		y = _rect.end.y + 28.0
	_panel.position = Vector2(x, clampf(y, 24.0, layar.y - ukuran.y - 24.0))


func _gambar_sorot() -> void:
	if _sorot == null:
		return
	var layar := _sorot.get_viewport_rect().size
	var r := _rect
	_sorot.draw_rect(Rect2(0, 0, layar.x, r.position.y), COL_GELAP)
	_sorot.draw_rect(Rect2(0, r.end.y, layar.x, layar.y - r.end.y), COL_GELAP)
	_sorot.draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), COL_GELAP)
	_sorot.draw_rect(Rect2(r.end.x, r.position.y, layar.x - r.end.x, r.size.y), COL_GELAP)
	var a := 0.6 + 0.4 * sin(_waktu * 5.0)
	var c := Color(COL_SOROT, a)
	_sorot.draw_rect(r, c, false, 4.0)
	for sudut in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var kiri: bool = sudut.x == r.position.x
		var atas: bool = sudut.y == r.position.y
		var x0: float = sudut.x - 3.0 if kiri else sudut.x - 19.0
		var y0: float = sudut.y - 3.0 if atas else sudut.y - 19.0
		_sorot.draw_rect(Rect2(x0, sudut.y - 3.0, 22, 6), COL_DARAH)
		_sorot.draw_rect(Rect2(sudut.x - 3.0, y0, 6, 22), COL_DARAH)


func _adalah_langkah_cheatsheet() -> bool:
	if _langkah < 0 or _langkah >= _daftar_langkah.size():
		return false
	var data: Array = _daftar_langkah[_langkah]
	return data.size() >= 4 and str(data[3]) == "cheatsheet"


func _buka_cheatsheet_tutorial() -> void:
	if not is_instance_valid(_scene_target) or not _scene_target.has_method("_buka_cheatsheet"):
		_lanjut()
		return
	_scene_target.call("_buka_cheatsheet")
	var ov: CanvasItem = _scene_target.get("_overlay_cheatsheet") as CanvasItem
	if ov == null or not ov.visible:
		_lanjut()
		return
	_menunggu_cheatsheet = true
	if _lapisan != null:
		_lapisan.visible = false


func _process(delta: float) -> void:
	if _menunggu_cheatsheet:
		if not is_instance_valid(_scene_target):
			_selesai()
			return
		var ov: CanvasItem = _scene_target.get("_overlay_cheatsheet") as CanvasItem
		if ov == null or not ov.visible:
			_menunggu_cheatsheet = false
			if _lapisan != null:
				_lapisan.visible = true
			_lanjut()
		return
	if _sorot:
		_waktu += delta
		_sorot.queue_redraw()
	else:
		set_process(false)


func _input(event: InputEvent) -> void:
	if _lapisan == null or not event.is_pressed() or event.is_echo():
		return
	if _menunggu_cheatsheet:
		if event is InputEventKey and event.keycode in [KEY_M, KEY_ESCAPE]:
			if is_instance_valid(_scene_target) and _scene_target.has_method("_tutup_cheatsheet"):
				_scene_target.call("_tutup_cheatsheet")
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if _adalah_langkah_cheatsheet():
			if event.keycode == KEY_M:
				_buka_cheatsheet_tutorial()
			elif event.keycode == KEY_ESCAPE:
				_selesai()
		else:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
				_lanjut()
			elif event.keycode == KEY_ESCAPE:
				_selesai()
		get_viewport().set_input_as_handled()


func _lanjut() -> void:
	if _langkah + 1 < _daftar_langkah.size():
		_tampilkan(_langkah + 1)
	else:
		_selesai()


func _selesai() -> void:
	var jangan_tampil_lagi: bool = _tombol_cek != null and _tombol_cek.button_pressed
	if _mode_aktif == "duel":
		_sudah_tampil_duel_sesi = true
		if jangan_tampil_lagi:
			jangan_tampil_duel = true
			_simpan_pengaturan()
	elif _mode_aktif == "peta":
		_sudah_tampil_peta_sesi = true
		if jangan_tampil_lagi:
			jangan_tampil_peta = true
			_simpan_pengaturan()

	_sinkronkan_listener()
	if _lapisan != null:
		_lapisan.queue_free()
	_lapisan = null
	_sorot = null
	_panel = null
	_tombol_cek = null
	_kotak_cek = null
	_tanda_cek = null
	_label_cek = null
	_scene_target = null
	_mode_aktif = ""
	_menunggu_cheatsheet = false
	set_process(false)
	get_tree().paused = false
