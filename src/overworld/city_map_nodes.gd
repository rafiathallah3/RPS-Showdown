extends Control

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const FONT_KECIL: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")
const FOLDER_PETA: String = "res://assets/ui/map/"

@onready var wadah_node: Control = $nodeContainer
@onready var wadah_garis: Node2D = get_node_or_null("LineClipArea/lineContainer")
@onready var tombol_keluar: AnimatedMenuButton = $quit

@onready var lapisan_ui: Control = get_node_or_null("uiLayer")
@onready var label_status: Label = get_node_or_null("uiLayer/MapGuidePanel/GuideVBox/StatusBox/StatusLabel")

## Ruang kosong di tepi layar agar node tidak menempel ke pinggir.
const MARGIN_PETA: Vector2 = Vector2(30, 30)
const UKURAN_NODE: float = 80.0
const SKALA_NODE_BOS: float = 1.4

# ---------- Tampilan peta pixel (kertas peta kota, tile node, jalur putus-putus) ----------
const SKALA_LATAR: int = 3                                   ## map_bg 384x216 -> 1152x648
const SKALA_LEGENDA: int = 2                                 ## map_legend 104x152 -> 208x304 (muat rapi di atas kartu panduan)
const AREA_NODE_LATAR: Rect2 = Rect2(24, 44, 208, 152)      ## tempat pusat node di kertas (piksel map_bg)
const AREA_MEJA_KANAN_X: float = 252.0                       ## batas kiri meja kanan (piksel map_bg)
const SKALA_TILE: int = 1                                    ## tile 46x40, sama untuk semua node
const SKALA_TAS: int = 3                                     ## sama dengan SKALA_LATAR peta

## Skala tetap yang aman agar muat tinggi area peta (tanpa terpotong atas/bawah); geser ke kanan untuk peta lebar.
const SKALA_PETA_MAKS: float = 1.0
const JARAK_GESER_KLIK_MIN: float = 6.0
const LANGKAH_GESER_PANAH: float = 220.0
const LANGKAH_GESER_RODA: float = 56.0
const KECEPATAN_GESER_KEY: float = 420.0
const LEBAR_FADE_TEPI: float = 26.0
const DURASI_FADE_TEPI: float = 0.22
const TINGGI_BILAH_GESER: float = 26.0
const TINGGI_REL_GESER: float = 14.0
const MARGIN_BILAH_X: float = 16.0
const DURASI_PESAN_STATUS: float = 4.0

var skala_peta: float = SKALA_PETA_MAKS
var jangkar_peta: Vector2 = Vector2.ZERO
var _geser_x: float = 0.0
var _geser_min_x: float = 0.0
var _geser_max_x: float = 0.0
var _lebar_peta_terukur: float = 0.0
var _lebar_area_tersedia: float = 1.0

var _sedang_geser: bool = false
var _sudah_geser_cukup: bool = false
var _titik_awal_geser: Vector2 = Vector2.ZERO
var _geser_awal_x: float = 0.0
var _sedang_seret_rel: bool = false
var _hover_rel: bool = false
var _sedang_berpindah: bool = false

var _latar: TextureRect
var _legenda: TextureRect
var _area_peta: Rect2 = Rect2(0, 0, 1152, 648)
var _clip_garis: Control = null
var _konten_node: Control = null

# Indikator & bilah geser horizontal peta
var _fade_kiri: TextureRect = null
var _fade_kanan: TextureRect = null
var _bilah_geser: HBoxContainer = null
var _tombol_geser_kiri: Button = null
var _tombol_geser_kanan: Button = null
var _tombol_pusat_pemain: Button = null
var _wadah_rel: CenterContainer = null
var _rel_geser: Panel = null
var _jempol_geser: Panel = null
var _pin_rel_pemain: ColorRect = null
var _pin_rel_bos: ColorRect = null
var _gaya_jempol_normal: StyleBoxFlat = null
var _gaya_jempol_aktif: StyleBoxFlat = null
var _tween_geser: Tween = null
var _tween_fade_kiri: Tween = null
var _tween_fade_kanan: Tween = null
var _target_fade_kiri: float = -1.0
var _target_fade_kanan: float = -1.0

# Referensi node aktif untuk animasi pindah node
var _tombol_node_map: Dictionary = {}
var _penanda_aktif: TextureRect = null

# UI Inventory bersama & kartu panduan/status di meja kanan
var lapisan_inventory: CanvasLayer = null
var _tombol_tas: BagPouchButton = null
var inventory_ui: InventoryUI = null
var _panel_panduan: PanelContainer = null
var _gaya_panduan_default: StyleBoxFlat = null
var _gaya_panduan_alert: StyleBoxFlat = null
var _label_judul_panduan: Label = null
var _garis_judul_panduan: ColorRect = null
var _wadah_panduan_default: VBoxContainer = null
var _wadah_status_aktif: VBoxContainer = null
var _wadah_inspeksi: VBoxContainer = null
var _ikon_inspeksi: TextureRect = null
var _label_tipe_inspeksi: Label = null
var _label_desk_inspeksi: Label = null
var _label_status_inspeksi: Label = null
var _node_diinspeksi: MapNodeData = null
var _sb_hp_run: StyleBoxTexture = null
var _tween_hp_run: Tween = null
var _hp_run_terakhir: int = -1
var _baris_panduan: Array[Dictionary] = []

# Run Status HUD (atas kertas peta)
var _panel_run_hud: PanelContainer = null
var _portrait_run: TextureRect = null
var _label_nama_run: Label = null
var _badge_nohit: PanelContainer = null
var _bar_hp_run: ProgressBar = null
var _label_hp_run: Label = null
var _label_progres_bos: Label = null
var _sheet_portrait_run: Texture2D = null
var _atlas_portrait_run := AtlasTexture.new()
var _frame_portrait_run: int = 0
var _waktu_portrait_run: float = 0.0
var _status_alert_aktif: bool = false
var _timer_status: SceneTreeTimer = null
var _id_pesan_status: int = 0
var bagian_siap: String = ""
var indeks_siap: int = -1
var sedang_pilih_node_tersembunyi: bool = false


func _ready() -> void:
	tombol_keluar.activated.connect(_saat_tombol_keluar_ditekan)

	_siapkan_inventory_ui()
	_atur_tombol_inventory()
	_siapkan_run_hud()
	_siapkan_indikator_geser()
	_siapkan_panel_panduan()

	if Bahasa.has_signal("bahasa_berganti") and not Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.connect(_saat_bahasa_berganti)

	# Recon Lens gratis: sekali per run (dulu setiap kali tas kosong, jadi tak terbatas)
	if not GameState.lensa_awal_diberikan:
		GameState.lensa_awal_diberikan = true
		GameState.tambah_item(GameState.buat_item_placeholder_reveal())

	if GameState.peta_node.is_empty():
		GameState.buat_peta()

	_pasang_latar_peta()
	_siapkan_wadah_terpotong()
	_atur_latar_peta(true)
	_perbarui_run_hud()
	_perbarui_label_tombol_inventory()
	_tampilkan_panduan_default()
	set_process(true)


func _exit_tree() -> void:
	if _tween_geser != null and _tween_geser.is_valid():
		_tween_geser.kill()
	_tween_geser = null
	if _tween_fade_kiri != null and _tween_fade_kiri.is_valid():
		_tween_fade_kiri.kill()
	_tween_fade_kiri = null
	if _tween_fade_kanan != null and _tween_fade_kanan.is_valid():
		_tween_fade_kanan.kill()
	_tween_fade_kanan = null
	if Bahasa.has_signal("bahasa_berganti") and Bahasa.bahasa_berganti.is_connected(_saat_bahasa_berganti):
		Bahasa.bahasa_berganti.disconnect(_saat_bahasa_berganti)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_atur_latar_peta):
		vp.size_changed.disconnect(_atur_latar_peta)


func _process(delta: float) -> void:
	_perbarui_animasi_portrait_run(delta)
	if _sedang_berpindah or (inventory_ui != null and inventory_ui.is_open):
		return
	var rentang: float = _geser_max_x - _geser_min_x
	if rentang <= 1.0:
		return
	var arah_kiri: bool = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var arah_kanan: bool = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var arah: float = float(arah_kiri) - float(arah_kanan)
	if not is_zero_approx(arah):
		_henti_tween_geser()
		_terapkan_geser_x(_geser_x + arah * KECEPATAN_GESER_KEY * delta)


func _reset_status_geser() -> void:
	_sudah_geser_cukup = false


func _input(event: InputEvent) -> void:
	if _sedang_berpindah or (inventory_ui != null and inventory_ui.is_open):
		_sedang_geser = false
		_sedang_seret_rel = false
		_sudah_geser_cukup = false
		return

	if event is InputEventMouseButton:
		var pos_lokal: Vector2 = make_input_local(event).position
		var di_bilah: bool = _bilah_geser != null and _bilah_geser.visible and _bilah_geser.get_rect().has_point(pos_lokal)
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed:
				_sudah_geser_cukup = false
				if _area_peta.has_point(pos_lokal) and not di_bilah:
					_henti_tween_geser()
					_sedang_geser = true
					_titik_awal_geser = pos_lokal
					_geser_awal_x = _geser_x
			else:
				_sedang_geser = false
				_sedang_seret_rel = false
				_perbarui_gaya_jempol()
				if _sudah_geser_cukup:
					call_deferred("_reset_status_geser")
		elif event.pressed and _area_peta.has_point(pos_lokal):
			if event.button_index in [MOUSE_BUTTON_WHEEL_RIGHT, MOUSE_BUTTON_WHEEL_DOWN]:
				_henti_tween_geser()
				_terapkan_geser_x(_geser_x - LANGKAH_GESER_RODA)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_UP]:
				_henti_tween_geser()
				_terapkan_geser_x(_geser_x + LANGKAH_GESER_RODA)
	elif event is InputEventMouseMotion and _sedang_geser:
		var pos_lokal: Vector2 = make_input_local(event).position
		var delta_x: float = pos_lokal.x - _titik_awal_geser.x
		if absf(delta_x) >= JARAK_GESER_KLIK_MIN:
			_sudah_geser_cukup = true
		if _sudah_geser_cukup:
			_terapkan_geser_x(_geser_awal_x + delta_x)


func _unhandled_input(event: InputEvent) -> void:
	if _sedang_berpindah:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_TAB, KEY_I]:
			if inventory_ui != null and not inventory_ui.is_open:
				_saat_toggle_inventory_ditekan()
				get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_C, KEY_HOME]:
			if inventory_ui == null or not inventory_ui.is_open:
				_pusatkan_ke_pemain(false)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and sedang_pilih_node_tersembunyi:
			_batalkan_pilih_node()
			get_viewport().set_input_as_handled()


func _henti_tween_geser() -> void:
	if _tween_geser != null and _tween_geser.is_valid():
		_tween_geser.kill()
	_tween_geser = null


func _geser_halus_ke(target_x: float) -> void:
	if _sedang_berpindah:
		return
	var clamped_x: float = clampf(target_x, _geser_min_x, _geser_max_x)
	if is_equal_approx(clamped_x, _geser_x):
		return
	_henti_tween_geser()
	_tween_geser = create_tween()
	_tween_geser.tween_method(_terapkan_geser_x, _geser_x, clamped_x, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _terapkan_geser_x(geser_baru_x: float) -> void:
	var clamped_x: float = clampf(geser_baru_x, _geser_min_x, _geser_max_x)
	if is_equal_approx(clamped_x, _geser_x):
		return
	_geser_x = clamped_x
	_sinkronkan_offset_geser()
	_perbarui_indikator_geser(false)


func _sinkronkan_offset_geser() -> void:
	var offset_x: float = floorf(_geser_x)
	if wadah_garis != null:
		wadah_garis.position.x = offset_x
	if _konten_node != null:
		_konten_node.position.x = offset_x


func _siapkan_wadah_terpotong() -> void:
	# Garis selalu di belakang node, keduanya terpotong rapi di dalam _area_peta.
	_clip_garis = get_node_or_null("LineClipArea")
	if _clip_garis == null:
		_clip_garis = Control.new()
		_clip_garis.name = "LineClipArea"
		_clip_garis.clip_contents = true
		_clip_garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clip_garis)
	if wadah_garis == null:
		wadah_garis = get_node_or_null("lineContainer")
	if wadah_garis != null and wadah_garis.get_parent() != _clip_garis:
		if wadah_garis.get_parent() != null:
			wadah_garis.get_parent().remove_child(wadah_garis)
		wadah_garis.position = Vector2.ZERO
		_clip_garis.add_child(wadah_garis)

	if wadah_node != null:
		wadah_node.clip_contents = true
		wadah_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_konten_node = wadah_node.get_node_or_null("NodeScrollContent")
		if _konten_node == null:
			_konten_node = Control.new()
			_konten_node.name = "NodeScrollContent"
			_konten_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wadah_node.add_child(_konten_node)

	_sinkronkan_wadah_ke_area_peta()


func _sinkronkan_wadah_ke_area_peta() -> void:
	if _clip_garis != null:
		_clip_garis.position = _area_peta.position
		_clip_garis.size = _area_peta.size
	if wadah_node != null:
		wadah_node.position = _area_peta.position
		wadah_node.size = _area_peta.size
	# Pastikan urutan z-order: _clip_garis di bawah wadah_node, di atas _legenda.
	var indeks_dasar: int = 4
	if _clip_garis != null:
		move_child(_clip_garis, mini(indeks_dasar, get_child_count() - 1))
		indeks_dasar += 1
	if wadah_node != null:
		move_child(wadah_node, mini(indeks_dasar, get_child_count() - 1))


func _siapkan_inventory_ui() -> void:
	lapisan_inventory = CanvasLayer.new()
	lapisan_inventory.name = "InventoryLayer"
	lapisan_inventory.layer = 30
	add_child(lapisan_inventory)

	inventory_ui = InventoryUI.new()
	inventory_ui.allow_drop = false
	inventory_ui.map_mode = true
	inventory_ui.use_item_requested.connect(_saat_pakai_item_diminta)
	inventory_ui.status_message.connect(_atur_status)
	inventory_ui.visibility_changed.connect(func() -> void:
		if inventory_ui != null and not inventory_ui.visible:
			_fokuskan_node_tersedia.call_deferred())
	lapisan_inventory.add_child(inventory_ui)


func _siapkan_run_hud() -> void:
	if lapisan_ui == null:
		return
	_panel_run_hud = lapisan_ui.get_node_or_null("RunStatusHud") as PanelContainer
	if _panel_run_hud == null:
		return
	_portrait_run = _panel_run_hud.get_node_or_null("RunHBox/PortraitFrame/PortraitRect") as TextureRect
	_label_nama_run = _panel_run_hud.get_node_or_null("RunHBox/StatsVBox/NameRow/CharNameLabel") as Label
	_badge_nohit = _panel_run_hud.get_node_or_null("RunHBox/StatsVBox/NameRow/NoHitBadge") as PanelContainer
	_bar_hp_run = _panel_run_hud.get_node_or_null("RunHBox/StatsVBox/HpRow/RunHPBar") as ProgressBar
	if _bar_hp_run != null:
		_sb_hp_run = StyleBoxTexture.new()
		_sb_hp_run.texture = _buat_tekstur_hp_grayscale()
		_sb_hp_run.texture_margin_left = 6.0
		_sb_hp_run.texture_margin_right = 6.0
		_bar_hp_run.add_theme_stylebox_override("fill", _sb_hp_run)
	_label_hp_run = _panel_run_hud.get_node_or_null("RunHBox/StatsVBox/HpRow/HpValueLabel") as Label
	_label_progres_bos = _panel_run_hud.get_node_or_null("RunHBox/ProgressVBox/BossProgressLabel") as Label


func _buat_tekstur_hp_grayscale() -> ImageTexture:
	var tex_asal: Texture2D = load("res://assets/ui/combat/v4/hp_isi.png")
	if tex_asal == null:
		return null
	var img: Image = tex_asal.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var maks_r: float = 194.0 / 255.0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0:
				var v: float = clampf(c.r / maks_r, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, c.a))
	return ImageTexture.create_from_image(img)


func _warna_bar_hp_run(rasio: float) -> Color:
	if rasio >= 0.80:
		return Color(0.36, 0.78, 0.38, 1.0)
	if rasio >= 0.35:
		return Color(0.92, 0.56, 0.16, 1.0)
	return Color(0.761, 0.231, 0.200, 1.0)


func _warna_teks_hp_run(rasio: float) -> Color:
	if rasio >= 0.80:
		return Color(0.45, 0.84, 0.48, 1.0)
	if rasio >= 0.35:
		return Color(0.95, 0.72, 0.24, 1.0)
	return Color(0.92, 0.22, 0.22, 1.0)


func _perbarui_run_hud() -> void:
	if _panel_run_hud == null:
		return
	var id_kar: String = GameState.karakter_aktif if GameState.karakter_aktif != "" else GameState.KARAKTER_AWAL
	var info_kar: Dictionary = GameState.DATA_KARAKTER.get(id_kar, {})
	if _label_nama_run != null:
		_label_nama_run.text = str(info_kar.get("nama", id_kar)).to_upper()

	if _portrait_run != null:
		var tex: Texture2D = GameState.portrait_karakter(id_kar)
		_sheet_portrait_run = null
		_frame_portrait_run = 0
		_waktu_portrait_run = 0.0
		if tex != null and tex.get_width() > tex.get_height():
			var h: float = float(tex.get_height())
			_sheet_portrait_run = tex
			_atlas_portrait_run.atlas = tex
			_atlas_portrait_run.region = Rect2(0.0, 0.0, h, h)
			_portrait_run.texture = _atlas_portrait_run
		else:
			_portrait_run.texture = tex

	var hp_maks: int = GameState.ambil_max_hp_pemain()
	var hp_skrg: int = GameState.ambil_hp_pemain_run()
	var rasio_hp: float = float(hp_skrg) / maxf(float(hp_maks), 1.0)
	var warna_bar: Color = _warna_bar_hp_run(rasio_hp)
	var warna_teks: Color = _warna_teks_hp_run(rasio_hp)
	if _bar_hp_run != null:
		_bar_hp_run.min_value = 0.0
		_bar_hp_run.max_value = float(hp_maks)
		var perlu_tween: bool = _hp_run_terakhir >= 0 and _hp_run_terakhir != hp_skrg and is_inside_tree()
		if perlu_tween:
			if _tween_hp_run != null and _tween_hp_run.is_running():
				_tween_hp_run.kill()
			_tween_hp_run = create_tween().set_parallel(true)
			_tween_hp_run.tween_property(_bar_hp_run, "value", float(hp_skrg), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			if _sb_hp_run != null:
				_tween_hp_run.tween_property(_sb_hp_run, "modulate_color", warna_bar, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_bar_hp_run.value = float(hp_skrg)
			if _sb_hp_run != null:
				_sb_hp_run.modulate_color = warna_bar
		_hp_run_terakhir = hp_skrg
	if _label_hp_run != null:
		_label_hp_run.text = "%d/%d" % [hp_skrg, hp_maks]
		_label_hp_run.add_theme_color_override("font_color", warna_teks)

	var total_miniboss: int = 0
	for n: MapNodeData in GameState.peta_node:
		if n.type == MapNodeData.Type.MINIBOSS:
			total_miniboss += 1

	if _badge_nohit != null:
		_badge_nohit.visible = GameState.run_tanpa_luka and not GameState.daftar_lawan_kalah.is_empty()
		var lbl_nh := _badge_nohit.get_node_or_null("NoHitLabel") as Label
		if lbl_nh != null:
			lbl_nh.text = tr("NO-HIT")

	if _label_progres_bos != null:
		if total_miniboss > 0 and GameState.miniboss_terkalahkan < total_miniboss:
			_label_progres_bos.text = "%s %d/%d" % [tr("MINIBOSS"), GameState.miniboss_terkalahkan, total_miniboss]
		else:
			_label_progres_bos.text = "%s: DEUS" % tr("TARGET")


func _perbarui_animasi_portrait_run(delta: float) -> void:
	if _sheet_portrait_run == null:
		return
	_waktu_portrait_run += delta
	var jumlah: int = floori(float(_sheet_portrait_run.get_width()) / _sheet_portrait_run.get_height())
	var durasi: float = KotakDialog.DURASI_PORTRAIT[_frame_portrait_run % KotakDialog.DURASI_PORTRAIT.size()]
	if _waktu_portrait_run >= durasi and jumlah > 0:
		_waktu_portrait_run -= durasi
		_frame_portrait_run = (_frame_portrait_run + 1) % jumlah
		var h: float = float(_sheet_portrait_run.get_height())
		_atlas_portrait_run.region = Rect2(_frame_portrait_run * h, 0.0, h, h)


func _buat_gaya_panel_panduan(isi: Color, tepi: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = isi
	sb.border_color = tepi
	sb.set_border_width_all(3)
	sb.border_width_top = 6
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_offset = Vector2(5, 5)
	return sb


func _siapkan_panel_panduan() -> void:
	if lapisan_ui == null:
		return
	_gaya_panduan_default = _buat_gaya_panel_panduan(
		Color(0.095, 0.082, 0.105, 0.96),
		Color(0.38, 0.25, 0.21, 1.0)
	)
	_gaya_panduan_alert = _buat_gaya_panel_panduan(
		Color(0.14, 0.11, 0.09, 0.98),
		Color(0.95, 0.78, 0.28, 1.0)
	)

	var panel_ada := lapisan_ui.get_node_or_null("MapGuidePanel") as PanelContainer
	if panel_ada != null:
		_panel_panduan = panel_ada
		_panel_panduan.add_theme_stylebox_override("panel", _gaya_panduan_default)
		_label_judul_panduan = _panel_panduan.get_node_or_null("GuideVBox/GuideTitle") as Label
		_garis_judul_panduan = _panel_panduan.get_node_or_null("GuideVBox/GuideDivider") as ColorRect
		_wadah_panduan_default = _panel_panduan.get_node_or_null("GuideVBox/DefaultGuideBox") as VBoxContainer
		_wadah_status_aktif = _panel_panduan.get_node_or_null("GuideVBox/StatusBox") as VBoxContainer
		label_status = _panel_panduan.get_node_or_null("GuideVBox/StatusBox/StatusLabel") as Label
		_wadah_inspeksi = _panel_panduan.get_node_or_null("GuideVBox/InspectBox") as VBoxContainer
		if _wadah_inspeksi != null:
			_ikon_inspeksi = _wadah_inspeksi.get_node_or_null("InspectHeader/InspectIcon") as TextureRect
			_label_tipe_inspeksi = _wadah_inspeksi.get_node_or_null("InspectHeader/InspectTypeLabel") as Label
			_label_desk_inspeksi = _wadah_inspeksi.get_node_or_null("InspectDescLabel") as Label
			_label_status_inspeksi = _wadah_inspeksi.get_node_or_null("InspectStateLabel") as Label
		_baris_panduan.clear()
		var peta_baris: Array = [
			["RowDrag", "DRAG / A-D", "Scroll the map"],
			["RowClick", "CLICK", "Travel to glowing node"],
			["RowBag", "TAB / I", "Open bag pouch"],
		]
		for info in peta_baris:
			var r := _wadah_panduan_default.get_node_or_null(info[0]) if _wadah_panduan_default != null else null
			if r != null:
				var lbl_t := r.get_node_or_null("KeyBadge/KeyLabel") as Label
				var lbl_a := r.get_node_or_null("ActionLabel") as Label
				if lbl_t != null and lbl_a != null:
					_baris_panduan.append({"kunci_tombol": info[1], "kunci_aksi": info[2], "lbl_tombol": lbl_t, "lbl_aksi": lbl_a})
		_perbarui_teks_panduan()
		return

	_panel_panduan = PanelContainer.new()
	_panel_panduan.name = "MapGuidePanel"
	_panel_panduan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_panduan.add_theme_stylebox_override("panel", _gaya_panduan_default)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_panduan.add_child(vbox)

	_label_judul_panduan = Label.new()
	_label_judul_panduan.add_theme_font_override("font", FONT_KECIL)
	_label_judul_panduan.add_theme_font_size_override("font_size", 14)
	_label_judul_panduan.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	_label_judul_panduan.add_theme_color_override("font_shadow_color", Color(0.051, 0.043, 0.078, 1.0))
	_label_judul_panduan.add_theme_constant_override("shadow_offset_x", 2)
	_label_judul_panduan.add_theme_constant_override("shadow_offset_y", 2)
	_label_judul_panduan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_judul_panduan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_label_judul_panduan)

	_garis_judul_panduan = ColorRect.new()
	_garis_judul_panduan.color = Color(0.38, 0.25, 0.21, 1.0)
	_garis_judul_panduan.custom_minimum_size = Vector2(0.0, 2.0)
	_garis_judul_panduan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_garis_judul_panduan)

	_wadah_panduan_default = VBoxContainer.new()
	_wadah_panduan_default.add_theme_constant_override("separation", 8)
	_wadah_panduan_default.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_wadah_panduan_default)

	_baris_panduan.clear()
	_baris_panduan.append(_buat_baris_panduan("DRAG / A-D", "Scroll the map"))
	_baris_panduan.append(_buat_baris_panduan("CLICK", "Travel to glowing node"))
	_baris_panduan.append(_buat_baris_panduan("TAB / I", "Open bag pouch"))

	_wadah_status_aktif = VBoxContainer.new()
	_wadah_status_aktif.add_theme_constant_override("separation", 6)
	_wadah_status_aktif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wadah_status_aktif.visible = false
	vbox.add_child(_wadah_status_aktif)

	label_status = Label.new()
	label_status.add_theme_font_override("font", FONT_KECIL)
	label_status.add_theme_font_size_override("font_size", 14)
	label_status.add_theme_color_override("font_color", Color(0.91, 0.85, 0.71, 1.0))
	label_status.add_theme_color_override("font_shadow_color", Color(0.051, 0.043, 0.078, 1.0))
	label_status.add_theme_constant_override("shadow_offset_x", 2)
	label_status.add_theme_constant_override("shadow_offset_y", 2)
	label_status.add_theme_constant_override("line_spacing", 6)
	label_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_status.custom_minimum_size = Vector2(220.0, 0.0)
	label_status.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wadah_status_aktif.add_child(label_status)

	lapisan_ui.add_child(_panel_panduan)
	_perbarui_teks_panduan()


func _buat_baris_panduan(kunci_tombol: String, kunci_aksi: String) -> Dictionary:
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 10)
	baris.alignment = BoxContainer.ALIGNMENT_BEGIN
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lencana := PanelContainer.new()
	lencana.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lencana.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_lencana := StyleBoxFlat.new()
	sb_lencana.bg_color = Color(0.16, 0.13, 0.12, 1.0)
	sb_lencana.border_color = Color(0.48, 0.36, 0.26, 1.0)
	sb_lencana.set_border_width_all(2)
	sb_lencana.border_width_bottom = 3
	sb_lencana.set_corner_radius_all(0)
	sb_lencana.content_margin_left = 7
	sb_lencana.content_margin_right = 7
	sb_lencana.content_margin_top = 4
	sb_lencana.content_margin_bottom = 3
	lencana.add_theme_stylebox_override("panel", sb_lencana)

	var lbl_tombol := Label.new()
	lbl_tombol.add_theme_font_override("font", FONT_KECIL)
	lbl_tombol.add_theme_font_size_override("font_size", 14)
	lbl_tombol.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	lbl_tombol.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl_tombol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lencana.add_child(lbl_tombol)
	baris.add_child(lencana)

	var lbl_aksi := Label.new()
	lbl_aksi.add_theme_font_override("font", FONT_KECIL)
	lbl_aksi.add_theme_font_size_override("font_size", 14)
	lbl_aksi.add_theme_color_override("font_color", Color(0.91, 0.85, 0.71, 1.0))
	lbl_aksi.add_theme_constant_override("line_spacing", 4)
	lbl_aksi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_aksi.custom_minimum_size = Vector2(140.0, 0.0)
	lbl_aksi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_aksi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_aksi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl_aksi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris.add_child(lbl_aksi)

	_wadah_panduan_default.add_child(baris)
	return {
		"kunci_tombol": kunci_tombol,
		"kunci_aksi": kunci_aksi,
		"lbl_tombol": lbl_tombol,
		"lbl_aksi": lbl_aksi,
	}


func _perbarui_teks_panduan() -> void:
	for item in _baris_panduan:
		var lbl_tombol: Label = item["lbl_tombol"]
		var lbl_aksi: Label = item["lbl_aksi"]
		lbl_tombol.text = tr(item["kunci_tombol"]).to_upper()
		lbl_aksi.text = tr(item["kunci_aksi"])
	if _tombol_geser_kiri != null:
		_tombol_geser_kiri.tooltip_text = tr("Scroll left")
	if _tombol_geser_kanan != null:
		_tombol_geser_kanan.tooltip_text = tr("Scroll right")
	if _tombol_pusat_pemain != null:
		_tombol_pusat_pemain.tooltip_text = tr("Center on player (C)")
	if _wadah_panduan_default != null and _wadah_panduan_default.visible and _label_judul_panduan != null:
		_label_judul_panduan.text = tr("MAP GUIDE").to_upper()
	_perbarui_run_hud()
	if _node_diinspeksi != null:
		_tampilkan_inspeksi_node(_node_diinspeksi)


func _tampilkan_panduan_default() -> void:
	if _panel_panduan == null:
		return
	_status_alert_aktif = false
	_panel_panduan.add_theme_stylebox_override("panel", _gaya_panduan_default)
	if _label_judul_panduan != null:
		_label_judul_panduan.text = tr("MAP GUIDE").to_upper()
		_label_judul_panduan.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	if _garis_judul_panduan != null:
		_garis_judul_panduan.color = Color(0.38, 0.25, 0.21, 1.0)
	if _wadah_panduan_default != null:
		_wadah_panduan_default.visible = true
	if _wadah_status_aktif != null:
		_wadah_status_aktif.visible = false
	if _wadah_inspeksi != null:
		_wadah_inspeksi.visible = false


func _tampilkan_inspeksi_node(data_node: MapNodeData, dari_hover: bool = true) -> void:
	if _panel_panduan == null or _wadah_inspeksi == null or data_node == null:
		return
	if _status_alert_aktif and not sedang_pilih_node_tersembunyi:
		if not dari_hover:
			return
		_status_alert_aktif = false
		_id_pesan_status += 1
	_node_diinspeksi = data_node
	_panel_panduan.add_theme_stylebox_override("panel", _gaya_panduan_default)
	if _label_judul_panduan != null:
		_label_judul_panduan.text = tr("NODE INSPECTOR").to_upper()
		_label_judul_panduan.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	if _garis_judul_panduan != null:
		_garis_judul_panduan.color = Color(0.38, 0.25, 0.21, 1.0)
	if _wadah_panduan_default != null:
		_wadah_panduan_default.visible = false
	if _wadah_status_aktif != null:
		_wadah_status_aktif.visible = false
	_wadah_inspeksi.visible = true

	var sudah_selesai: bool = GameState.apakah_lawan_kalah("node_%d" % data_node.id)
	var ada_bos: bool = GameState.DATA_BOS.has(data_node.bos)
	var judul: String = tr("UNKNOWN NODE")
	var desk: String = tr("Hidden encounter. Use Recon Lens to scout ahead.")
	var nama_ikon: String = "hidden"

	if data_node.revealed:
		nama_ikon = _gambar_untuk_node(data_node)
		if data_node.id == 1 and data_node.type == MapNodeData.Type.SAFEZONE:
			judul = tr("TUTORIAL ROOM")
			desk = tr("Practice the basics and grab starter gear.")
		elif ada_bos:
			var nama_bos: String = str(GameState.DATA_BOS[data_node.bos]["nama"]).to_upper()
			var tipe_bos: String = tr("FINAL BOSS") if data_node.type == MapNodeData.Type.BOSS else tr("MINI-BOSS")
			judul = "%s (%s)" % [nama_bos, tipe_bos]
			desk = tr("High-stakes boss room. Prepare your best relics.")
		else:
			match data_node.type:
				MapNodeData.Type.START:
					judul = tr("START NODE")
					desk = tr("Where your wasteland run begins.")
				MapNodeData.Type.BATTLE:
					judul = tr("BATTLE NODE")
					desk = tr("Duel a wasteland rival to advance and loot.")
				MapNodeData.Type.SAFEZONE:
					judul = tr("SAFE ZONE")
					desk = tr("Quiet room to scavenge crates and lore.")
				MapNodeData.Type.CHANCE:
					judul = tr("CHANCE NODE")
					desk = tr("Unpredictable crystal event. High risk, high reward.")
				MapNodeData.Type.BOSS:
					judul = tr("FINAL BOSS")
					desk = tr("The final duel of the run.")
				MapNodeData.Type.MINIBOSS:
					judul = tr("MINI-BOSS")
					desk = tr("Tough rival guarding rarer wasteland loot.")

	if _ikon_inspeksi != null:
		_ikon_inspeksi.texture = load(FOLDER_PETA + "node_%s.png" % nama_ikon)
	if _label_tipe_inspeksi != null:
		_label_tipe_inspeksi.text = judul.to_upper()
	if _label_desk_inspeksi != null:
		_label_desk_inspeksi.text = desk

	var teks_status: String = tr("LOCKED")
	var warna_status := Color(0.55, 0.50, 0.46, 1.0)
	var node_aktif_valid := GameState.node_saat_ini >= 0 and GameState.node_saat_ini < GameState.peta_node.size()
	if sedang_pilih_node_tersembunyi and not data_node.revealed:
		teks_status = tr("CLICK TO REVEAL")
		warna_status = Color(0.95, 0.78, 0.28, 1.0)
	elif data_node.id == GameState.node_saat_ini:
		teks_status = tr("CURRENT LOCATION")
		warna_status = Color(0.91, 0.85, 0.71, 1.0)
	elif sudah_selesai:
		teks_status = tr("CLEARED")
		warna_status = Color(0.45, 0.84, 0.48, 1.0)
	elif node_aktif_valid and data_node.id in GameState.peta_node[GameState.node_saat_ini].connections:
		teks_status = tr("REACHABLE — CLICK TO TRAVEL")
		warna_status = Color(0.95, 0.78, 0.28, 1.0)

	if _label_status_inspeksi != null:
		_label_status_inspeksi.text = teks_status
		_label_status_inspeksi.add_theme_color_override("font_color", warna_status)


func _tutup_inspeksi_node(data_node: MapNodeData) -> void:
	if _node_diinspeksi != data_node:
		return
	_node_diinspeksi = null
	if sedang_pilih_node_tersembunyi:
		_atur_status(tr("Click a '?' node to reveal it. Press ESC to cancel."))
	elif not _status_alert_aktif:
		_tampilkan_panduan_default()


func _saat_bahasa_berganti(_kode: String) -> void:
	_perbarui_teks_panduan()
	if sedang_pilih_node_tersembunyi:
		_atur_status(tr("Click a '?' node to reveal it. Press ESC to cancel."))


func _atur_tombol_inventory() -> void:
	if lapisan_ui == null:
		return
	var tas_ada := lapisan_ui.get_node_or_null("BagPouchButton") as BagPouchButton
	if tas_ada != null:
		_tombol_tas = tas_ada
		_tombol_tas.skala_piksel = SKALA_TAS
		if not _tombol_tas.pressed.is_connected(_saat_toggle_inventory_ditekan):
			_tombol_tas.pressed.connect(_saat_toggle_inventory_ditekan)
		return
	_tombol_tas = BagPouchButton.new()
	_tombol_tas.name = "BagPouchButton"
	_tombol_tas.skala_piksel = SKALA_TAS
	_tombol_tas.position = Vector2(24.0, 22.0)
	_tombol_tas.pressed.connect(_saat_toggle_inventory_ditekan)
	lapisan_ui.add_child(_tombol_tas)


func _perbarui_label_tombol_inventory() -> void:
	if _tombol_tas != null:
		_tombol_tas.perbarui_tampilan(false)


func _siapkan_indikator_geser() -> void:
	if lapisan_ui == null:
		return

	_fade_kiri = _buat_fade_tepi(true)
	_fade_kiri.name = "ScrollFadeLeft"
	lapisan_ui.add_child(_fade_kiri)

	_fade_kanan = _buat_fade_tepi(false)
	_fade_kanan.name = "ScrollFadeRight"
	lapisan_ui.add_child(_fade_kanan)

	_bilah_geser = HBoxContainer.new()
	_bilah_geser.name = "ScrollBarDock"
	_bilah_geser.add_theme_constant_override("separation", 8)
	_bilah_geser.mouse_filter = Control.MOUSE_FILTER_PASS
	_bilah_geser.visible = false
	lapisan_ui.add_child(_bilah_geser)

	_tombol_geser_kiri = _buat_tombol_geser(true, tr("Scroll left"))
	_tombol_geser_kiri.name = "ScrollLeftButton"
	_tombol_geser_kiri.pressed.connect(func() -> void: _geser_halus_ke(_geser_x + LANGKAH_GESER_PANAH))
	_bilah_geser.add_child(_tombol_geser_kiri)

	_wadah_rel = CenterContainer.new()
	_wadah_rel.name = "ScrollTrackHolder"
	_wadah_rel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wadah_rel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wadah_rel.mouse_filter = Control.MOUSE_FILTER_PASS
	_bilah_geser.add_child(_wadah_rel)

	_rel_geser = Panel.new()
	_rel_geser.name = "ScrollTrack"
	_rel_geser.custom_minimum_size = Vector2(48.0, TINGGI_REL_GESER)
	_rel_geser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rel_geser.mouse_filter = Control.MOUSE_FILTER_STOP
	_rel_geser.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb_rel := StyleBoxFlat.new()
	sb_rel.bg_color = Color(0.08, 0.068, 0.075, 0.92)
	sb_rel.border_color = Color(0.38, 0.25, 0.21, 1.0)
	sb_rel.set_border_width_all(2)
	sb_rel.set_corner_radius_all(0)
	sb_rel.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb_rel.shadow_offset = Vector2(2, 2)
	_rel_geser.add_theme_stylebox_override("panel", sb_rel)
	_rel_geser.gui_input.connect(_saat_input_rel_geser)
	_rel_geser.mouse_entered.connect(func() -> void:
		_hover_rel = true
		_perbarui_gaya_jempol())
	_rel_geser.mouse_exited.connect(func() -> void:
		_hover_rel = false
		_perbarui_gaya_jempol())
	_wadah_rel.add_child(_rel_geser)

	_gaya_jempol_normal = StyleBoxFlat.new()
	_gaya_jempol_normal.bg_color = Color(0.86, 0.60, 0.16, 1.0)
	_gaya_jempol_normal.border_color = Color(0.95, 0.78, 0.28, 1.0)
	_gaya_jempol_normal.set_border_width_all(1)
	_gaya_jempol_normal.border_width_top = 2
	_gaya_jempol_normal.set_corner_radius_all(0)

	_gaya_jempol_aktif = _gaya_jempol_normal.duplicate() as StyleBoxFlat
	_gaya_jempol_aktif.bg_color = Color(0.95, 0.74, 0.24, 1.0)
	_gaya_jempol_aktif.border_color = Color(1.0, 0.90, 0.56, 1.0)

	_jempol_geser = Panel.new()
	_jempol_geser.name = "ScrollThumb"
	_jempol_geser.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jempol_geser.add_theme_stylebox_override("panel", _gaya_jempol_normal)
	_rel_geser.add_child(_jempol_geser)

	_pin_rel_bos = ColorRect.new()
	_pin_rel_bos.name = "BossTrackPin"
	_pin_rel_bos.color = Color(0.86, 0.20, 0.22, 1.0)
	_pin_rel_bos.size = Vector2(4.0, TINGGI_REL_GESER - 2.0)
	_pin_rel_bos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_rel_bos.visible = false
	_rel_geser.add_child(_pin_rel_bos)

	_pin_rel_pemain = ColorRect.new()
	_pin_rel_pemain.name = "PlayerTrackPin"
	_pin_rel_pemain.color = Color(1.0, 0.92, 0.60, 1.0)
	_pin_rel_pemain.size = Vector2(4.0, TINGGI_REL_GESER - 2.0)
	_pin_rel_pemain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_rel_pemain.visible = false
	_rel_geser.add_child(_pin_rel_pemain)

	_tombol_geser_kanan = _buat_tombol_geser(false, tr("Scroll right"))
	_tombol_geser_kanan.name = "ScrollRightButton"
	_tombol_geser_kanan.pressed.connect(func() -> void: _geser_halus_ke(_geser_x - LANGKAH_GESER_PANAH))
	_bilah_geser.add_child(_tombol_geser_kanan)

	_tombol_pusat_pemain = _buat_tombol_geser(false, tr("Center on player (C)"))
	_tombol_pusat_pemain.name = "LocatePlayerButton"
	_tombol_pusat_pemain.icon = _buat_ikon_pusat_piksel()
	_tombol_pusat_pemain.pressed.connect(func() -> void: _pusatkan_ke_pemain(false))
	_bilah_geser.add_child(_tombol_pusat_pemain)


func _perbarui_gaya_jempol() -> void:
	if _jempol_geser == null:
		return
	var gaya: StyleBoxFlat = _gaya_jempol_aktif if (_hover_rel or _sedang_seret_rel) else _gaya_jempol_normal
	_jempol_geser.add_theme_stylebox_override("panel", gaya)


func _buat_fade_tepi(dari_kiri: bool) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	# Bayangan sepia hangat menyatu dengan kertas peta (bukan ungu gelap)
	grad.colors = PackedColorArray([
		Color(0.16, 0.12, 0.09, 0.58),
		Color(0.16, 0.12, 0.09, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = int(LEBAR_FADE_TEPI)
	tex.height = 8
	tex.fill_from = Vector2(0.0, 0.5) if dari_kiri else Vector2(1.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5) if dari_kiri else Vector2(0.0, 0.5)
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate.a = 0.0
	rect.visible = false
	return rect


## Ikon panah piksel 5x7 diskala bulat 2x (tidak tergantung glyph font).
func _buat_ikon_panah_piksel(arah_kiri: bool) -> ImageTexture:
	var pola_kanan: Array[String] = [
		"11...",
		".11..",
		"..11.",
		"...11",
		"..11.",
		".11..",
		"11...",
	]
	var skala: int = 2
	var lebar: int = 5 * skala
	var tinggi: int = 7 * skala
	var img := Image.create(lebar, tinggi, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(7):
		var baris: String = pola_kanan[y]
		for x in range(5):
			var idx: int = (4 - x) if arah_kiri else x
			if baris[idx] == "1":
				for dy in range(skala):
					for dx in range(skala):
						img.set_pixel(x * skala + dx, y * skala + dy, Color.WHITE)
	return ImageTexture.create_from_image(img)


## Ikon bidik/lokasi piksel 7x7 diskala bulat 2x untuk tombol Locate Me.
func _buat_ikon_pusat_piksel() -> ImageTexture:
	var pola: Array[String] = [
		"...1...",
		".11111.",
		".1...1.",
		"11.1.11",
		".1...1.",
		".11111.",
		"...1...",
	]
	var skala: int = 2
	var img := Image.create(7 * skala, 7 * skala, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(7):
		for x in range(7):
			if pola[y][x] == "1":
				for dy in range(skala):
					for dx in range(skala):
						img.set_pixel(x * skala + dx, y * skala + dy, Color.WHITE)
	return ImageTexture.create_from_image(img)


func _pusatkan_ke_pemain(instan: bool = false) -> void:
	if GameState.peta_node.is_empty():
		return
	if GameState.node_saat_ini < 0 or GameState.node_saat_ini >= GameState.peta_node.size():
		return
	var x_node_aktif: float = jangkar_peta.x + GameState.peta_node[GameState.node_saat_ini].position.x * skala_peta
	var target_x: float = _area_peta.size.x * 0.35 - x_node_aktif
	if instan:
		_terapkan_geser_x(target_x)
	else:
		_geser_halus_ke(target_x)


func _pastikan_node_terlihat(data_node: MapNodeData) -> void:
	if data_node == null or (_geser_max_x - _geser_min_x) <= 1.0:
		return
	var x_lokal: float = posisi_layar(data_node.position).x
	var margin: float = 72.0
	if x_lokal < margin:
		_geser_halus_ke(_geser_x + (margin - x_lokal))
	elif x_lokal > _area_peta.size.x - margin:
		_geser_halus_ke(_geser_x - (x_lokal - (_area_peta.size.x - margin)))


func _fokuskan_node_tersedia() -> void:
	if _sedang_berpindah or (inventory_ui != null and inventory_ui.is_open):
		return
	for id_node in _tombol_node_map:
		var btn: Button = _tombol_node_map[id_node]
		if is_instance_valid(btn) and not btn.disabled and btn.focus_mode == Control.FOCUS_ALL:
			btn.grab_focus()
			return


func _buat_tombol_geser(arah_kiri: bool, tip: String) -> Button:
	var btn := Button.new()
	btn.icon = _buat_ikon_panah_piksel(arah_kiri)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = false
	btn.tooltip_text = tip
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.custom_minimum_size = Vector2(28.0, TINGGI_BILAH_GESER)
	btn.add_theme_color_override("icon_normal_color", Color(0.91, 0.85, 0.71, 1.0))
	btn.add_theme_color_override("icon_hover_color", Color(0.95, 0.78, 0.28, 1.0))
	btn.add_theme_color_override("icon_pressed_color", Color(0.86, 0.60, 0.16, 1.0))
	btn.add_theme_color_override("icon_disabled_color", Color(0.45, 0.40, 0.36, 0.42))

	var sb_normal := StyleBoxFlat.new()
	sb_normal.bg_color = Color(0.095, 0.082, 0.105, 0.94)
	sb_normal.border_color = Color(0.38, 0.25, 0.21, 1.0)
	sb_normal.set_border_width_all(2)
	sb_normal.border_width_top = 3
	sb_normal.set_corner_radius_all(0)
	sb_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	sb_normal.shadow_offset = Vector2(2, 2)

	var sb_hover := sb_normal.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.15, 0.12, 0.14, 0.98)
	sb_hover.border_color = Color(0.95, 0.78, 0.28, 1.0)

	var sb_disabled := sb_normal.duplicate() as StyleBoxFlat
	sb_disabled.bg_color = Color(0.095, 0.082, 0.105, 0.55)
	sb_disabled.border_color = Color(0.27, 0.22, 0.19, 0.65)
	sb_disabled.shadow_color = Color(0.0, 0.0, 0.0, 0.0)

	btn.add_theme_stylebox_override("normal", sb_normal)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_disabled)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn


func _saat_input_rel_geser(event: InputEvent) -> void:
	if _sedang_berpindah or _rel_geser == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_sedang_seret_rel = event.pressed
		_perbarui_gaya_jempol()
		if event.pressed:
			_henti_tween_geser()
			_geser_dari_posisi_rel(event.position.x)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _sedang_seret_rel:
		_geser_dari_posisi_rel(event.position.x)
		get_viewport().set_input_as_handled()


func _geser_dari_posisi_rel(lokal_x: float) -> void:
	var rentang: float = _geser_max_x - _geser_min_x
	if rentang <= 1.0 or _rel_geser == null:
		return
	var lebar_dalam: float = maxf(_rel_geser.size.x - 4.0, 1.0)
	var rasio: float = clampf((lokal_x - 2.0) / lebar_dalam, 0.0, 1.0)
	_terapkan_geser_x(_geser_max_x - rasio * rentang)


func _posisikan_indikator_geser() -> void:
	if _fade_kiri == null:
		return
	var tinggi_fade: float = maxf(_area_peta.size.y - TINGGI_BILAH_GESER - 10.0, 32.0)
	_fade_kiri.position = _area_peta.position
	_fade_kiri.size = Vector2(LEBAR_FADE_TEPI, tinggi_fade)
	_fade_kanan.position = Vector2(_area_peta.end.x - LEBAR_FADE_TEPI, _area_peta.position.y)
	_fade_kanan.size = Vector2(LEBAR_FADE_TEPI, tinggi_fade)

	if _bilah_geser != null:
		var lebar_bilah: float = maxf(_area_peta.size.x - MARGIN_BILAH_X * 2.0, 120.0)
		_bilah_geser.position = Vector2(
			floorf(_area_peta.position.x + MARGIN_BILAH_X),
			floorf(_area_peta.end.y - TINGGI_BILAH_GESER - 4.0)
		)
		_bilah_geser.size = Vector2(lebar_bilah, TINGGI_BILAH_GESER)
		if _rel_geser != null:
			var lebar_rel_target: float = maxf(lebar_bilah - 28.0 * 3.0 - 24.0, 48.0)
			_rel_geser.custom_minimum_size = Vector2(lebar_rel_target, TINGGI_REL_GESER)


func _animasikan_fade_tepi(kiri: bool, tampil: bool, instan: bool = false) -> void:
	var rect: TextureRect = _fade_kiri if kiri else _fade_kanan
	if rect == null:
		return
	var target_alpha: float = 1.0 if tampil else 0.0
	var target_lama: float = _target_fade_kiri if kiri else _target_fade_kanan
	if not instan and is_equal_approx(target_alpha, target_lama):
		return

	if kiri:
		_target_fade_kiri = target_alpha
		if _tween_fade_kiri != null and _tween_fade_kiri.is_valid():
			_tween_fade_kiri.kill()
		_tween_fade_kiri = null
	else:
		_target_fade_kanan = target_alpha
		if _tween_fade_kanan != null and _tween_fade_kanan.is_valid():
			_tween_fade_kanan.kill()
		_tween_fade_kanan = null

	if instan or not is_inside_tree():
		rect.modulate.a = target_alpha
		rect.visible = tampil
		return

	if tampil:
		rect.visible = true
	var durasi: float = maxf(DURASI_FADE_TEPI * absf(target_alpha - rect.modulate.a), 0.06)
	var tw: Tween = create_tween()
	tw.tween_property(rect, "modulate:a", target_alpha, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not tampil:
		tw.tween_callback(func() -> void:
			if is_instance_valid(rect):
				rect.visible = false)
	if kiri:
		_tween_fade_kiri = tw
	else:
		_tween_fade_kanan = tw


func _perbarui_indikator_geser(instan: bool = false) -> void:
	if _fade_kiri == null:
		return
	var rentang: float = _geser_max_x - _geser_min_x
	var bisa_geser: bool = rentang > 1.0
	var bisa_kiri: bool = bisa_geser and (_geser_x < _geser_max_x - 1.0)
	var bisa_kanan: bool = bisa_geser and (_geser_x > _geser_min_x + 1.0)

	_animasikan_fade_tepi(true, bisa_kiri, instan)
	_animasikan_fade_tepi(false, bisa_kanan, instan)
	if _bilah_geser != null:
		_bilah_geser.visible = bisa_geser
	if _tombol_geser_kiri != null:
		_tombol_geser_kiri.disabled = not bisa_kiri
		_tombol_geser_kiri.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if bisa_kiri else Control.CURSOR_ARROW
	if _tombol_geser_kanan != null:
		_tombol_geser_kanan.disabled = not bisa_kanan
		_tombol_geser_kanan.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if bisa_kanan else Control.CURSOR_ARROW

	if bisa_geser and _jempol_geser != null and _rel_geser != null:
		var lebar_rel_aktual: float = maxf(_rel_geser.size.x, _rel_geser.custom_minimum_size.x)
		var lebar_rel_dalam: float = maxf(lebar_rel_aktual - 4.0, 12.0)
		var proporsi: float = clampf(_lebar_area_tersedia / maxf(_lebar_peta_terukur, 1.0), 0.14, 1.0)
		var lebar_jempol: float = clampf(floorf(lebar_rel_dalam * proporsi), 32.0, lebar_rel_dalam)
		var rasio_pos: float = clampf((_geser_max_x - _geser_x) / rentang, 0.0, 1.0)
		var x_jempol: float = 2.0 + floorf((lebar_rel_dalam - lebar_jempol) * rasio_pos)
		_jempol_geser.position = Vector2(x_jempol, 2.0)
		_jempol_geser.size = Vector2(lebar_jempol, maxf(TINGGI_REL_GESER - 4.0, 6.0))
		_perbarui_pin_rel(lebar_rel_dalam)
	else:
		if _pin_rel_pemain != null:
			_pin_rel_pemain.visible = false
		if _pin_rel_bos != null:
			_pin_rel_bos.visible = false


func _perbarui_pin_rel(lebar_rel_dalam: float) -> void:
	if GameState.peta_node.is_empty():
		return
	var min_x: float = GameState.peta_node[0].position.x
	var max_x: float = min_x
	var bos_x: float = -1.0
	var ada_bos: bool = false
	for n: MapNodeData in GameState.peta_node:
		min_x = minf(min_x, n.position.x)
		max_x = maxf(max_x, n.position.x)
		if n.type == MapNodeData.Type.BOSS:
			bos_x = n.position.x
			ada_bos = true
	var span: float = maxf(max_x - min_x, 1.0)
	if _pin_rel_pemain != null and GameState.node_saat_ini >= 0 and GameState.node_saat_ini < GameState.peta_node.size():
		var rasio_p: float = clampf((GameState.peta_node[GameState.node_saat_ini].position.x - min_x) / span, 0.0, 1.0)
		_pin_rel_pemain.position = Vector2(2.0 + floorf((lebar_rel_dalam - 4.0) * rasio_p), 1.0)
		_pin_rel_pemain.visible = true
	if _pin_rel_bos != null:
		if ada_bos:
			var rasio_b: float = clampf((bos_x - min_x) / span, 0.0, 1.0)
			_pin_rel_bos.position = Vector2(2.0 + floorf((lebar_rel_dalam - 4.0) * rasio_b), 1.0)
			_pin_rel_bos.visible = true
		else:
			_pin_rel_bos.visible = false


func _saat_tombol_keluar_ditekan() -> void:
	GameState.keluar_ke_menu()


func _saat_toggle_inventory_ditekan() -> void:
	if _sedang_berpindah or inventory_ui == null:
		return
	if inventory_ui.is_open:
		inventory_ui.close_inventory()
	else:
		if sedang_pilih_node_tersembunyi:
			_batalkan_pilih_node()
		inventory_ui.open_inventory()


func _atur_status(teks: String) -> void:
	if _panel_panduan == null or label_status == null:
		return
	_id_pesan_status += 1
	var id_saat_ini: int = _id_pesan_status
	var teks_bersih: String = teks.strip_edges()
	if teks_bersih.is_empty():
		_tampilkan_panduan_default()
		return

	_status_alert_aktif = true
	_panel_panduan.add_theme_stylebox_override("panel", _gaya_panduan_alert)
	if _label_judul_panduan != null:
		var judul: String = tr("RECON LENS") if sedang_pilih_node_tersembunyi else tr("MAP NOTICE")
		_label_judul_panduan.text = judul.to_upper()
		_label_judul_panduan.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	if _garis_judul_panduan != null:
		_garis_judul_panduan.color = Color(0.95, 0.78, 0.28, 0.85)
	if _wadah_panduan_default != null:
		_wadah_panduan_default.visible = false
	if _wadah_inspeksi != null:
		_wadah_inspeksi.visible = false
	if _wadah_status_aktif != null:
		_wadah_status_aktif.visible = true

	label_status.text = teks_bersih
	if sedang_pilih_node_tersembunyi:
		label_status.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	else:
		label_status.add_theme_color_override("font_color", Color(0.91, 0.85, 0.71, 1.0))
		_timer_status = get_tree().create_timer(DURASI_PESAN_STATUS, false)
		_timer_status.timeout.connect(func() -> void:
			if is_inside_tree() and id_saat_ini == _id_pesan_status and not sedang_pilih_node_tersembunyi:
				_tampilkan_panduan_default())


func _batalkan_pilih_node() -> void:
	sedang_pilih_node_tersembunyi = false
	bagian_siap = ""
	indeks_siap = -1
	_atur_status(tr("Cancelled node reveal."))
	gambar_peta(false)


func _saat_pakai_item_diminta(bagian: String, indeks: int, item: ItemData) -> void:
	if item == null:
		return
	if GameState.adalah_item_reveal(item):
		bagian_siap = bagian
		indeks_siap = indeks
		sedang_pilih_node_tersembunyi = true
		_atur_status(tr("Click a '?' node to reveal it. Press ESC to cancel."))
		gambar_peta(false)


## Kertas peta (map_bg) di tengah layar dengan skala bulat supaya pikselnya tajam.
func _pasang_latar_peta() -> void:
	var meja := get_node_or_null("TableBackdrop") as ColorRect
	if meja == null:
		meja = ColorRect.new()
		meja.name = "TableBackdrop"
		meja.color = Color(0.098, 0.086, 0.078)
		meja.set_anchors_preset(Control.PRESET_FULL_RECT)
		meja.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(meja)
		move_child(meja, 0)
	_latar = get_node_or_null("MapPaper") as TextureRect
	if _latar == null:
		_latar = _tekstur_peta("map_bg")
		_latar.name = "MapPaper"
		add_child(_latar)
		move_child(_latar, 1)
	_legenda = get_node_or_null("MapLegend") as TextureRect
	if _legenda == null:
		_legenda = _tekstur_peta("map_legend")
		_legenda.name = "MapLegend"
		add_child(_legenda)
		move_child(_legenda, 2)
	if not get_viewport().size_changed.is_connected(_atur_latar_peta):
		get_viewport().size_changed.connect(_atur_latar_peta)
	_atur_latar_peta(false)


func _tekstur_peta(nama: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(FOLDER_PETA + nama + ".png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _atur_latar_peta(gambar_ulang: bool = true) -> void:
	var layar := get_viewport_rect().size
	var ukuran := _latar.texture.get_size() * SKALA_LATAR
	var asal := ((layar - ukuran) * 0.5).floor()
	_latar.position = asal
	_latar.size = ukuran

	# Meja kanan (sebelah kertas peta): tombol LEAVE di atas, legenda 2x di tengah, kartu panduan di bawahnya
	var meja_x: float = asal.x + AREA_MEJA_KANAN_X * SKALA_LATAR
	var lebar_meja: float = maxf(asal.x + ukuran.x - meja_x, 220.0)
	if tombol_keluar != null:
		var lebar_keluar: float = maxf(tombol_keluar.size.x, 208.0)
		tombol_keluar.anchor_left = 0.0
		tombol_keluar.anchor_right = 0.0
		tombol_keluar.position = Vector2(floorf(meja_x + lebar_meja - lebar_keluar - 16.0), floorf(asal.y + 14.0))

	if _tombol_tas != null:
		_tombol_tas.position = (asal + Vector2(24.0, 22.0)).floor()

	if _panel_run_hud != null:
		var lebar_tas: float = maxf(_tombol_tas.size.x, _tombol_tas.custom_minimum_size.x) if _tombol_tas != null else 160.0
		var x_hud: float = floorf(asal.x + 24.0 + lebar_tas + 14.0)
		var batas_kanan_hud: float = floorf(meja_x - 16.0)
		var lebar_hud: float = clampf(batas_kanan_hud - x_hud, 300.0, 560.0)
		_panel_run_hud.position = Vector2(x_hud, floorf(asal.y + 24.0))
		_panel_run_hud.custom_minimum_size = Vector2(lebar_hud, 82.0)
		_panel_run_hud.size = Vector2(lebar_hud, 82.0)

	var ukuran_legenda: Vector2 = _legenda.texture.get_size() * SKALA_LEGENDA
	var y_legenda: float = floorf(asal.y + 102.0)
	_legenda.position = Vector2(floorf(meja_x + (lebar_meja - ukuran_legenda.x) * 0.5), y_legenda)
	_legenda.size = ukuran_legenda

	if _panel_panduan != null:
		var lebar_panduan: float = clampf(floorf(lebar_meja - 44.0), 220.0, 336.0)
		var x_panduan: float = floorf(meja_x + (lebar_meja - lebar_panduan) * 0.5)
		var y_panduan: float = floorf(_legenda.position.y + _legenda.size.y + 16.0)
		_panel_panduan.position = Vector2(x_panduan, y_panduan)
		_panel_panduan.custom_minimum_size = Vector2(lebar_panduan, 174.0)
		_panel_panduan.size = Vector2(lebar_panduan, 174.0)

	_area_peta = Rect2(asal + AREA_NODE_LATAR.position * SKALA_LATAR, AREA_NODE_LATAR.size * SKALA_LATAR)
	_sinkronkan_wadah_ke_area_peta()
	_posisikan_indikator_geser()
	if gambar_ulang:
		gambar_peta(true)


## Menjaga node tidak terpotong atas/bawah/kiri/kanan di dalam _area_peta, dan hanya bergeser horizontal.
func hitung_skala_peta(reset_geser: bool = false) -> void:
	skala_peta = SKALA_PETA_MAKS
	_geser_min_x = 0.0
	_geser_max_x = 0.0

	if GameState.peta_node.is_empty():
		_geser_x = 0.0
		jangkar_peta = (_area_peta.size * 0.5).floor()
		return

	var kotak := Rect2(GameState.peta_node[0].position, Vector2.ZERO)
	for data_node in GameState.peta_node:
		kotak = kotak.expand(data_node.position)

	var contoh_tex: Texture2D = load(FOLDER_PETA + "node_hidden.png")
	var ukuran_tile: Vector2 = contoh_tex.get_size() * SKALA_TILE if contoh_tex != null else Vector2(46, 40)
	# Margin aman agar tile, penanda atas, label bos, dan bilah geser bawah tidak pernah saling tumpuk.
	var margin_atas: float = ukuran_tile.y * 0.5 + 28.0
	var margin_bawah: float = ukuran_tile.y * 0.5 + TINGGI_BILAH_GESER + 18.0
	var margin_samping: float = ukuran_tile.x * 0.5 + 14.0

	var tinggi_tersedia: float = maxf(_area_peta.size.y - (margin_atas + margin_bawah), 1.0)
	if kotak.size.y > 1.0:
		skala_peta = minf(SKALA_PETA_MAKS, tinggi_tersedia / kotak.size.y)
	else:
		skala_peta = SKALA_PETA_MAKS

	# Pusat vertikal di tengah ruang aman agar tidak ada node yang terpotong atas/bawah.
	jangkar_peta.y = floor(margin_atas + tinggi_tersedia * 0.5 - kotak.get_center().y * skala_peta)

	var lebar_terukur: float = kotak.size.x * skala_peta
	var lebar_tersedia_x: float = maxf(_area_peta.size.x - margin_samping * 2.0, 1.0)
	_lebar_peta_terukur = lebar_terukur
	_lebar_area_tersedia = lebar_tersedia_x

	if lebar_terukur > lebar_tersedia_x:
		# Posisi awal: ujung kiri peta menempel pada margin_samping.
		jangkar_peta.x = floor(margin_samping - kotak.position.x * skala_peta)
		var rentang_geser: float = lebar_terukur - lebar_tersedia_x
		# Geser ke kiri (nilai negatif) untuk melihat sisi kanan peta sampai node paling kanan muat penuh.
		_geser_min_x = -rentang_geser
		_geser_max_x = 0.0
	else:
		jangkar_peta.x = floor(_area_peta.size.x * 0.5 - kotak.get_center().x * skala_peta)
		_geser_min_x = 0.0
		_geser_max_x = 0.0

	if reset_geser:
		if lebar_terukur > lebar_tersedia_x and GameState.node_saat_ini >= 0 and GameState.node_saat_ini < GameState.peta_node.size():
			var x_node_aktif: float = jangkar_peta.x + GameState.peta_node[GameState.node_saat_ini].position.x * skala_peta
			var target_x: float = _area_peta.size.x * 0.35 - x_node_aktif
			_geser_x = clampf(target_x, _geser_min_x, _geser_max_x)
		else:
			_geser_x = 0.0
	else:
		_geser_x = clampf(_geser_x, _geser_min_x, _geser_max_x)


## Koordinat dasar di dalam konten tergeser (_konten_node / wadah_garis) tanpa offset _geser_x.
func posisi_layar_dasar(posisi_asli: Vector2) -> Vector2:
	return (jangkar_peta + posisi_asli * skala_peta).floor()


## Koordinat lokal di dalam _area_peta (termasuk offset _geser_x saat ini).
func posisi_layar(posisi_asli: Vector2) -> Vector2:
	return (jangkar_peta + posisi_asli * skala_peta + Vector2(_geser_x, 0.0)).floor()


func gambar_peta(reset_geser: bool = false) -> void:
	hitung_skala_peta(reset_geser)
	_tombol_node_map.clear()
	_penanda_aktif = null
	var target_wadah_node: Control = _konten_node if _konten_node != null else wadah_node
	for anak in target_wadah_node.get_children():
		anak.queue_free()
	for anak in wadah_garis.get_children():
		anak.queue_free()

	# Gambar SEMUA garis koneksi di lapisan belakang agar bentuk peta terlihat utuh
	for data_node in GameState.peta_node:
		for id_terhubung in data_node.connections:
			if id_terhubung >= 0 and id_terhubung < GameState.peta_node.size():
				var node_terhubung: MapNodeData = GameState.peta_node[id_terhubung]
				gambar_garis_koneksi(posisi_layar_dasar(data_node.position), posisi_layar_dasar(node_terhubung.position), _jenis_jalur(data_node, node_terhubung))

	# Gambar SEMUA tombol node di lapisan depan
	for data_node in GameState.peta_node:
		buat_tombol_node(data_node)

	_sinkronkan_offset_geser()
	_perbarui_indikator_geser(reset_geser)
	_perbarui_run_hud()
	_fokuskan_node_tersedia.call_deferred()


## "path_walked" = sudah dilewati, "path_open" = bisa dituju sekarang, "path" = belum.
func _jenis_jalur(dari: MapNodeData, ke: MapNodeData) -> String:
	var sekarang: int = GameState.node_saat_ini
	var sudah_dari: bool = dari.visited or dari.id == sekarang or dari.id == 0
	var sudah_ke: bool = ke.visited or ke.id == sekarang
	if sudah_dari and sudah_ke:
		return "path_walked"
	if dari.id == sekarang and not sedang_pilih_node_tersembunyi:
		return "path_open"
	return "path"


func gambar_garis_koneksi(pos_asal: Vector2, pos_tujuan: Vector2, jenis: String = "path") -> void:
	var garis := Line2D.new()
	garis.add_point(pos_asal)
	garis.add_point(pos_tujuan)
	garis.texture = load(FOLDER_PETA + jenis + ".png")
	garis.texture_mode = Line2D.LINE_TEXTURE_TILE
	garis.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	garis.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	garis.width = 2.0 * SKALA_LATAR
	if jenis == "path_open":
		garis.modulate = Color(1.22, 1.18, 1.08, 1.0)
	wadah_garis.add_child(garis)


func buat_tombol_node(data_node: MapNodeData) -> void:
	var tombol := Button.new()
	tombol.flat = true
	tombol.focus_mode = Control.FOCUS_NONE
	for gaya in ["normal", "hover", "pressed", "disabled", "focus"]:
		tombol.add_theme_stylebox_override(gaya, StyleBoxEmpty.new())
	var tile := _tekstur_peta("node_hidden")
	var ukuran_node: Vector2 = tile.texture.get_size() * SKALA_TILE
	tombol.position = posisi_layar_dasar(data_node.position) - (ukuran_node * 0.5).floor()
	tombol.size = ukuran_node

	# Alas buram di belakang tile agar garis koneksi tidak tembus di tengah node.
	var alas := ColorRect.new()
	alas.color = Color("#1d1714")
	alas.size = ukuran_node
	alas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tombol.add_child(alas)

	var sudah_selesai: bool = GameState.apakah_lawan_kalah("node_%d" % data_node.id)
	var ada_bos: bool = GameState.DATA_BOS.has(data_node.bos)

	if data_node.revealed:
		tile.texture = load(FOLDER_PETA + "node_%s.png" % _gambar_untuk_node(data_node))
	tile.size = ukuran_node
	tombol.add_child(tile)
	if data_node.revealed and ada_bos:
		_label_node(tombol, GameState.DATA_BOS[data_node.bos]["nama"].to_upper(), data_node.type == MapNodeData.Type.BOSS)

	tombol.mouse_entered.connect(_tampilkan_inspeksi_node.bind(data_node))
	tombol.mouse_exited.connect(_tutup_inspeksi_node.bind(data_node))

	var bisa_dipilih: bool = false
	if sedang_pilih_node_tersembunyi:
		if not data_node.revealed:
			tombol.disabled = false
			tombol.pressed.connect(_saat_target_reveal_ditekan.bind(data_node.id))
			bisa_dipilih = true
		else:
			tombol.disabled = true
	else:
		var node_aktif_valid := GameState.node_saat_ini >= 0 and GameState.node_saat_ini < GameState.peta_node.size()
		if data_node.id == GameState.node_saat_ini or sudah_selesai:
			tombol.disabled = true
		elif node_aktif_valid and data_node.id in GameState.peta_node[GameState.node_saat_ini].connections:
			tombol.pressed.connect(_saat_tombol_node_ditekan.bind(data_node.id))
			bisa_dipilih = true
		else:
			tombol.disabled = true

	if bisa_dipilih:
		tombol.focus_mode = Control.FOCUS_ALL
		var warna_tile_aktif := Color(1.15, 1.12, 1.05)
		tile.modulate = warna_tile_aktif
		var cincin := _tekstur_peta("ring_open")
		cincin.size = ukuran_node
		cincin.modulate = Color(1.35, 1.28, 1.1, 1.0)
		tombol.add_child(cincin)
		tombol.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sorot_masuk := func() -> void:
			cincin.texture = load(FOLDER_PETA + "ring_hover.png")
			tile.modulate = Color(1.32, 1.28, 1.18)
		var sorot_keluar := func() -> void:
			if not tombol.has_focus():
				cincin.texture = load(FOLDER_PETA + "ring_open.png")
				tile.modulate = warna_tile_aktif
		tombol.mouse_entered.connect(sorot_masuk)
		tombol.mouse_exited.connect(sorot_keluar)
		tombol.focus_entered.connect(func() -> void:
			sorot_masuk.call()
			_tampilkan_inspeksi_node(data_node, false)
			_pastikan_node_terlihat(data_node))
		tombol.focus_exited.connect(func() -> void:
			cincin.texture = load(FOLDER_PETA + "ring_open.png")
			tile.modulate = warna_tile_aktif
			_tutup_inspeksi_node(data_node))
		var kedip := cincin.create_tween().set_loops()
		kedip.tween_property(cincin, "modulate:a", 0.7, 0.45)
		kedip.tween_property(cincin, "modulate:a", 1.0, 0.45)
	else:
		if sudah_selesai:
			tile.modulate = Color(0.62, 0.6, 0.58)
			var silang := _tekstur_peta("cleared")
			silang.size = ukuran_node
			tombol.add_child(silang)
		elif data_node.id != GameState.node_saat_ini:
			tile.modulate = Color(0.82, 0.8, 0.78)   # belum bisa dituju: sedikit redup

		if data_node.id == GameState.node_saat_ini:
			var penanda := _tekstur_peta("marker")
			penanda.size = penanda.texture.get_size() * SKALA_TILE * 2
			penanda.position = Vector2(floorf((ukuran_node.x - penanda.size.x) * 0.5), -penanda.size.y - 4)
			tombol.add_child(penanda)
			_penanda_aktif = penanda
			var lompat := penanda.create_tween().set_loops()
			lompat.tween_property(penanda, "position:y", penanda.position.y + 3, 0.4).set_trans(Tween.TRANS_SINE)
			lompat.tween_property(penanda, "position:y", penanda.position.y, 0.4).set_trans(Tween.TRANS_SINE)

	_tombol_node_map[data_node.id] = tombol
	var target_wadah_node: Control = _konten_node if _konten_node != null else wadah_node
	target_wadah_node.add_child(tombol)


func _gambar_untuk_node(data_node: MapNodeData) -> String:
	match data_node.type:
		MapNodeData.Type.START: return "start"
		MapNodeData.Type.BATTLE: return "battle"
		MapNodeData.Type.SAFEZONE: return "safe"
		MapNodeData.Type.CHANCE: return "chance"
		MapNodeData.Type.BOSS, MapNodeData.Type.MINIBOSS: return "boss"
	return "hidden"


## Nama boss kecil di bawah tile (font piksel 5x7).
func _label_node(tombol: Button, teks: String, bos_utama: bool) -> void:
	var label := Label.new()
	label.text = teks
	label.add_theme_font_override("font", FONT_KECIL)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#e8d9b8") if bos_utama else Color("#c4b392"))
	label.add_theme_color_override("font_outline_color", Color("#0f0d0c"))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.size = Vector2(120, 16)
	label.position = Vector2(floorf((tombol.size.x - 120) * 0.5), tombol.size.y + 2)
	tombol.add_child(label)


func _saat_target_reveal_ditekan(node_id: int) -> void:
	if not sedang_pilih_node_tersembunyi or _sudah_geser_cukup:
		return

	var berhasil: bool = GameState.buka_satu_node(node_id)
	if berhasil and bagian_siap != "" and indeks_siap >= 0:
		GameState.hapus_item_slot(bagian_siap, indeks_siap)

	sedang_pilih_node_tersembunyi = false
	bagian_siap = ""
	indeks_siap = -1

	if berhasil:
		Sfx.mainkan("peta_lensa_recon")
		_atur_status(tr("Revealed node #%d!") % node_id)
	else:
		_atur_status(tr("That node is already revealed."))

	_perbarui_label_tombol_inventory()
	gambar_peta(false)


func _ambil_label_tipe(tipe: MapNodeData.Type) -> String:
	match tipe:
		MapNodeData.Type.START: return "Start"
		MapNodeData.Type.BATTLE: return "Battle"
		MapNodeData.Type.SAFEZONE: return "Safe"
		MapNodeData.Type.CHANCE: return "Chance"
		MapNodeData.Type.BOSS: return "BOSS"
		MapNodeData.Type.MINIBOSS: return "MINI"
	return "?"


func _ambil_warna_tipe(tipe: MapNodeData.Type) -> Color:
	match tipe:
		MapNodeData.Type.START: return Color(0.3, 0.4, 0.9)
		MapNodeData.Type.BATTLE: return Color(0.85, 0.2, 0.2)
		MapNodeData.Type.SAFEZONE: return Color(0.2, 0.75, 0.3)
		MapNodeData.Type.CHANCE: return Color(0.9, 0.8, 0.2)
		MapNodeData.Type.BOSS: return Color(0.5, 0.05, 0.05)
		MapNodeData.Type.MINIBOSS: return Color(0.45, 0.12, 0.35)
	return Color.GRAY


func _saat_tombol_node_ditekan(node_id: int) -> void:
	if _sudah_geser_cukup or _sedang_berpindah or Transisi.sedang_transisi:
		return
	if node_id < 0 or node_id >= GameState.peta_node.size():
		return
	_sedang_berpindah = true
	Sfx.mainkan("peta_pilih_node")
	_henti_tween_geser()
	await _animasi_pindah_ke_node(node_id)
	if not is_inside_tree():
		return
	GameState.pindah_ke_node(node_id)
	var tipe_node: MapNodeData.Type = GameState.peta_node[node_id].type

	match tipe_node:
		MapNodeData.Type.BATTLE:
			GameState.mulai_pertarungan_dari_peta(node_id)
		MapNodeData.Type.BOSS, MapNodeData.Type.MINIBOSS:
			GameState.masuk_ruang_bos(node_id)
		MapNodeData.Type.SAFEZONE:
			if node_id == 1:
				GameState.masuk_ruang_eksplorasi(GameState.SCENE_RUANG_TUTORIAL)
			elif not GameState.SCENE_RUANG_EKSPLORASI.is_empty():
				var idx_ruang: int = node_id % int(GameState.SCENE_RUANG_EKSPLORASI.size())
				GameState.masuk_ruang_eksplorasi(GameState.SCENE_RUANG_EKSPLORASI[idx_ruang])
		MapNodeData.Type.CHANCE:
			GameState.mulai_kejadian_dari_peta(node_id)


## Animasi penanda melompat mengikuti jalur ke node tujuan dengan jejak debu/bara + efek mendarat.
func _animasi_pindah_ke_node(node_id: int) -> void:
	var id_asal: int = GameState.node_saat_ini
	if id_asal < 0 or id_asal >= GameState.peta_node.size():
		return

	var pos_asal: Vector2 = posisi_layar_dasar(GameState.peta_node[id_asal].position)
	var pos_tujuan: Vector2 = posisi_layar_dasar(GameState.peta_node[node_id].position)
	var target_wadah_node: Control = _konten_node if _konten_node != null else wadah_node

	if _penanda_aktif != null and is_instance_valid(_penanda_aktif):
		_penanda_aktif.visible = false

	# Garis jalur menyala yang ikut memanjang dari node asal ke tujuan
	var garis_gerak := Line2D.new()
	garis_gerak.add_point(pos_asal)
	garis_gerak.add_point(pos_asal)
	garis_gerak.texture = load(FOLDER_PETA + "path_walked.png")
	garis_gerak.texture_mode = Line2D.LINE_TEXTURE_TILE
	garis_gerak.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	garis_gerak.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	garis_gerak.width = 2.0 * SKALA_LATAR
	garis_gerak.modulate = Color(1.22, 1.08, 0.82, 1.0)
	wadah_garis.add_child(garis_gerak)

	# Penanda pin yang melompat dalam busur parabola
	var penanda := _tekstur_peta("marker")
	penanda.size = penanda.texture.get_size() * SKALA_TILE * 2
	penanda.pivot_offset = penanda.size * 0.5
	penanda.z_index = 20
	var contoh_tile: Texture2D = load(FOLDER_PETA + "node_hidden.png")
	var setengah_tinggi_tile: float = (contoh_tile.get_size().y * SKALA_TILE * 0.5) if contoh_tile != null else 20.0
	var offset_pin := Vector2(-penanda.size.x * 0.5, -setengah_tinggi_tile - penanda.size.y - 4.0)
	var mulai_pin: Vector2 = pos_asal + offset_pin
	var akhir_pin: Vector2 = pos_tujuan + offset_pin
	penanda.position = mulai_pin.floor()
	target_wadah_node.add_child(penanda)

	# Partikel debu/bara hangat sepanjang lompatan
	var jejak := CPUParticles2D.new()
	jejak.position = penanda.size * 0.5
	jejak.amount = 18
	jejak.lifetime = 0.35
	jejak.direction = Vector2(0.0, 1.0)
	jejak.spread = 160.0
	jejak.gravity = Vector2(0.0, 28.0)
	jejak.initial_velocity_min = 12.0
	jejak.initial_velocity_max = 36.0
	jejak.scale_amount_min = 2.0
	jejak.scale_amount_max = 4.0
	var grad_jejak := Gradient.new()
	grad_jejak.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad_jejak.colors = PackedColorArray([
		Color(0.95, 0.78, 0.28, 0.95),
		Color(0.86, 0.60, 0.16, 0.70),
		Color(0.38, 0.25, 0.21, 0.0),
	])
	jejak.color_ramp = grad_jejak
	penanda.add_child(jejak)
	jejak.emitting = true

	var jarak: float = pos_asal.distance_to(pos_tujuan)
	var tinggi_lompat: float = clampf(jarak * 0.25, 24.0, 44.0)

	var tween_lompat := create_tween()
	tween_lompat.tween_method(func(t: float) -> void:
		var pos_pin: Vector2 = mulai_pin.lerp(akhir_pin, t)
		pos_pin.y -= sin(t * PI) * tinggi_lompat
		penanda.position = pos_pin.floor()
		if t < 0.18:
			penanda.scale = Vector2(1.18, 0.84)
		elif t < 0.78:
			penanda.scale = Vector2(0.92, 1.12)
		else:
			penanda.scale = Vector2(1.20, 0.82)
		if is_instance_valid(garis_gerak) and garis_gerak.get_point_count() >= 2:
			garis_gerak.set_point_position(1, pos_asal.lerp(pos_tujuan, t))
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween_lompat.finished
	if not is_inside_tree():
		return

	jejak.emitting = false
	penanda.scale = Vector2.ONE
	penanda.position = akhir_pin.floor()

	# Efek mendarat: gelombang cincin + percikan bara + getaran singkat pada node tujuan
	var cincin_impact := _tekstur_peta("ring_hover")
	var ukuran_cincin: Vector2 = cincin_impact.texture.get_size() * SKALA_TILE
	cincin_impact.size = ukuran_cincin
	cincin_impact.pivot_offset = ukuran_cincin * 0.5
	cincin_impact.position = (pos_tujuan - ukuran_cincin * 0.5).floor()
	cincin_impact.scale = Vector2(0.9, 0.9)
	cincin_impact.z_index = 18
	target_wadah_node.add_child(cincin_impact)

	var percikan := CPUParticles2D.new()
	percikan.position = pos_tujuan
	percikan.one_shot = true
	percikan.explosiveness = 0.92
	percikan.amount = 14
	percikan.lifetime = 0.28
	percikan.spread = 180.0
	percikan.gravity = Vector2(0.0, 20.0)
	percikan.initial_velocity_min = 34.0
	percikan.initial_velocity_max = 86.0
	percikan.scale_amount_min = 2.0
	percikan.scale_amount_max = 5.0
	percikan.color_ramp = grad_jejak
	target_wadah_node.add_child(percikan)
	percikan.emitting = true

	var tween_impact := create_tween().set_parallel(true)
	tween_impact.tween_property(cincin_impact, "scale", Vector2(1.6, 1.6), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_impact.tween_property(cincin_impact, "modulate:a", 0.0, 0.22)

	var tombol_tujuan: Button = _tombol_node_map.get(node_id, null)
	if tombol_tujuan != null and is_instance_valid(tombol_tujuan):
		var pos_awal_btn: Vector2 = tombol_tujuan.position
		var tween_getar := create_tween()
		tombol_tujuan.modulate = Color(1.38, 1.25, 1.0, 1.0)
		tween_getar.tween_property(tombol_tujuan, "position", pos_awal_btn + Vector2(3.0, -2.0), 0.04)
		tween_getar.tween_property(tombol_tujuan, "position", pos_awal_btn + Vector2(-3.0, 2.0), 0.04)
		tween_getar.tween_property(tombol_tujuan, "position", pos_awal_btn, 0.04)
		tween_getar.parallel().tween_property(tombol_tujuan, "modulate", Color.WHITE, 0.12)

	await get_tree().create_timer(0.16, false).timeout
