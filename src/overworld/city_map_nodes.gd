extends Control

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")
const FONT_KECIL: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")
const FOLDER_PETA: String = "res://assets/ui/map/"

@onready var wadah_node: Control = $nodeContainer
@onready var wadah_garis: Node2D = $lineContainer
@onready var tombol_keluar: AnimatedMenuButton = $quit

@onready var lapisan_ui: Control = get_node_or_null("uiLayer")
@onready var tombol_inventory: Button = get_node_or_null("uiLayer/inventoryButton")
@onready var panel_inventory_lama: Control = get_node_or_null("uiLayer/inventoryPanel")
@onready var label_status: Label = get_node_or_null("uiLayer/statusLabel")

## Ruang kosong di tepi layar agar node tidak menempel ke pinggir.
const MARGIN_PETA: Vector2 = Vector2(30, 30)
const UKURAN_NODE: float = 80.0
const SKALA_NODE_BOS: float = 1.4

# ---------- Tampilan peta pixel (kertas peta kota, tile node, jalur putus-putus) ----------
const SKALA_LATAR: int = 3                                   ## map_bg 384x216 -> 1152x648
const AREA_NODE_LATAR: Rect2 = Rect2(24, 38, 208, 142)      ## tempat pusat node di kertas (piksel map_bg)
const POSISI_LEGENDA: Vector2 = Vector2(267, 54)            ## piksel map_bg
const SKALA_TILE: int = 1                                    ## tile 46x40, sama untuk semua node
const SKALA_TAS: int = 3                                     ## sama dengan SKALA_LATAR peta

## Skala tetap yang aman agar muat tinggi area peta (tanpa terpotong atas/bawah); geser ke kanan untuk peta lebar.
const SKALA_PETA_MAKS: float = 1.0
const JARAK_GESER_KLIK_MIN: float = 6.0

var skala_peta: float = SKALA_PETA_MAKS
var jangkar_peta: Vector2 = Vector2.ZERO
var _geser_x: float = 0.0
var _geser_min_x: float = 0.0
var _geser_max_x: float = 0.0

var _sedang_geser: bool = false
var _sudah_geser_cukup: bool = false
var _titik_awal_geser: Vector2 = Vector2.ZERO
var _geser_awal_x: float = 0.0

var _latar: TextureRect
var _legenda: TextureRect
var _area_peta: Rect2 = Rect2(0, 0, 1152, 648)
var _clip_garis: Control = null

# UI Inventory bersama & state reveal satu node
var lapisan_inventory: CanvasLayer = null
var _gambar_tas: TextureRect = null
var _lencana_tas: Label = null
var _tween_tas: Tween = null
var inventory_ui: InventoryUI = null
var _banner_status: PanelContainer = null
var bagian_siap: String = ""
var indeks_siap: int = -1
var sedang_pilih_node_tersembunyi: bool = false


func _ready() -> void:
	tombol_keluar.activated.connect(_saat_tombol_keluar_ditekan)

	if panel_inventory_lama != null:
		panel_inventory_lama.visible = false

	_siapkan_inventory_ui()
	_atur_tombol_inventory()
	_siapkan_banner_status()

	if not GameState.inventory_berubah.is_connected(_saat_inventory_berubah):
		GameState.inventory_berubah.connect(_saat_inventory_berubah)

	# Recon Lens gratis: sekali per run (dulu setiap kali tas kosong, jadi tak terbatas)
	if not GameState.lensa_awal_diberikan:
		GameState.lensa_awal_diberikan = true
		GameState.tambah_item(GameState.buat_item_placeholder_reveal())

	if GameState.peta_node.is_empty():
		GameState.buat_peta()

	_pasang_latar_peta()
	_siapkan_wadah_terpotong()
	_atur_latar_peta(true)
	_perbarui_label_tombol_inventory()
	_atur_status(tr("Drag left/right inside the map to explore, left-click a node, or press TAB / I."))


func _exit_tree() -> void:
	if GameState.inventory_berubah.is_connected(_saat_inventory_berubah):
		GameState.inventory_berubah.disconnect(_saat_inventory_berubah)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_TAB, KEY_I]:
			if inventory_ui != null and not inventory_ui.is_open:
				_saat_toggle_inventory_ditekan()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and sedang_pilih_node_tersembunyi:
			_batalkan_pilih_node()
			get_viewport().set_input_as_handled()


## Geser hanya horizontal (X) dan terbatas di dalam area peta.
func _gui_input(event: InputEvent) -> void:
	if inventory_ui != null and inventory_ui.is_open:
		return

	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed and _area_peta.has_point(event.position):
				_sedang_geser = true
				_sudah_geser_cukup = false
				_titik_awal_geser = event.position
				_geser_awal_x = _geser_x
			elif not event.pressed:
				_sedang_geser = false
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			_terapkan_geser_x(_geser_x - 48.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			_terapkan_geser_x(_geser_x + 48.0)
	elif event is InputEventMouseMotion and _sedang_geser:
		var delta_x: float = event.position.x - _titik_awal_geser.x
		if absf(delta_x) >= JARAK_GESER_KLIK_MIN:
			_sudah_geser_cukup = true
		_terapkan_geser_x(_geser_awal_x + delta_x)


func _terapkan_geser_x(geser_baru_x: float) -> void:
	var clamped_x: float = clampf(geser_baru_x, _geser_min_x, _geser_max_x)
	if is_equal_approx(clamped_x, _geser_x):
		return
	_geser_x = clamped_x
	gambar_peta(false)


func _siapkan_wadah_terpotong() -> void:
	# Garis selalu di belakang node, keduanya terpotong rapi di dalam _area_peta.
	if wadah_garis != null:
		if wadah_garis.get_parent() != null:
			wadah_garis.get_parent().remove_child(wadah_garis)
		_clip_garis = Control.new()
		_clip_garis.name = "LineClipArea"
		_clip_garis.clip_contents = true
		_clip_garis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clip_garis)
		wadah_garis.position = Vector2.ZERO
		_clip_garis.add_child(wadah_garis)

	if wadah_node != null:
		wadah_node.clip_contents = true
		wadah_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if wadah_node.get_parent() != self:
			if wadah_node.get_parent() != null:
				wadah_node.get_parent().remove_child(wadah_node)
			add_child(wadah_node)

	_sinkronkan_wadah_ke_area_peta()


func _sinkronkan_wadah_ke_area_peta() -> void:
	if _clip_garis != null:
		_clip_garis.position = _area_peta.position
		_clip_garis.size = _area_peta.size
	if wadah_node != null:
		wadah_node.position = _area_peta.position
		wadah_node.size = _area_peta.size
	# Pastikan urutan z-order: _clip_garis di bawah wadah_node, di atas _legenda.
	var indeks_dasar: int = 3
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
	lapisan_inventory.add_child(inventory_ui)


func _siapkan_banner_status() -> void:
	if lapisan_ui == null:
		return
	_banner_status = PanelContainer.new()
	_banner_status.name = "StatusBanner"
	_banner_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_banner_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_banner_status.offset_top = -54.0
	_banner_status.offset_bottom = -16.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#322a25")
	sb.border_color = Color("#0f0d0c")
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0.059, 0.051, 0.047, 0.75)
	sb.shadow_offset = Vector2(2, 2)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_banner_status.add_theme_stylebox_override("panel", sb)

	label_status = Label.new()
	label_status.add_theme_font_override("font", PIXEL_FONT)
	label_status.add_theme_font_size_override("font_size", 14)
	label_status.add_theme_color_override("font_color", Color("#c4b392"))
	label_status.add_theme_color_override("font_shadow_color", Color("#0f0d0c"))
	label_status.add_theme_constant_override("shadow_offset_x", 2)
	label_status.add_theme_constant_override("shadow_offset_y", 2)
	label_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_status.add_child(label_status)
	lapisan_ui.add_child(_banner_status)


func _atur_tombol_inventory() -> void:
	if tombol_inventory == null:
		return
	if not tombol_inventory.pressed.is_connected(_saat_toggle_inventory_ditekan):
		tombol_inventory.pressed.connect(_saat_toggle_inventory_ditekan)
	_ubah_tombol_jadi_pouch()


## Tombol teks "BAG" diganti gambar pouch; jumlah item tampil di lencana merah di pojok.
func _ubah_tombol_jadi_pouch() -> void:
	var kosong := StyleBoxEmpty.new()
	for gaya in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		tombol_inventory.add_theme_stylebox_override(gaya, kosong)
	tombol_inventory.text = ""
	tombol_inventory.flat = true
	tombol_inventory.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tombol_inventory.tooltip_text = tr("BAG")
	var tekstur: Texture2D = load(FOLDER_PETA + "bag_pouch_kosong.png")
	var ukuran := tekstur.get_size() * SKALA_TAS
	tombol_inventory.size = ukuran
	tombol_inventory.custom_minimum_size = ukuran
	_gambar_tas = TextureRect.new()
	_gambar_tas.texture = tekstur
	_gambar_tas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gambar_tas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gambar_tas.size = ukuran
	_gambar_tas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tombol_inventory.add_child(_gambar_tas)
	_lencana_tas = Label.new()
	_lencana_tas.add_theme_font_override("font", FONT_KECIL)
	_lencana_tas.add_theme_color_override("font_color", Color("e8dcc0"))
	_lencana_tas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lencana_tas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var latar := StyleBoxFlat.new()
	latar.bg_color = Color("9c1f1f")
	latar.border_color = Color("16120f")
	latar.set_border_width_all(2)
	latar.set_content_margin_all(2)
	latar.content_margin_left = 5
	latar.content_margin_right = 5
	_lencana_tas.add_theme_stylebox_override("normal", latar)
	_lencana_tas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lencana_tas.position = Vector2(ukuran.x - 30, 2)
	tombol_inventory.add_child(_lencana_tas)
	tombol_inventory.mouse_entered.connect(_animasi_tas.bind(true))
	tombol_inventory.mouse_exited.connect(_animasi_tas.bind(false))


func _animasi_tas(masuk: bool) -> void:
	if _gambar_tas == null:
		return
	if _tween_tas != null and _tween_tas.is_valid():
		_tween_tas.kill()
	_tween_tas = create_tween().set_parallel(true)
	_tween_tas.tween_property(_gambar_tas, "position:y", -4.0 if masuk else 0.0, 0.08)
	_tween_tas.tween_property(_gambar_tas, "modulate", Color(1.18, 1.14, 1.08) if masuk else Color.WHITE, 0.08)


func _perbarui_label_tombol_inventory() -> void:
	if tombol_inventory == null:
		return
	var total := GameState.ambil_jumlah_total_item()
	if _gambar_tas == null:
		tombol_inventory.text = "%s (%d)" % [tr("BAG"), total] if total > 0 else tr("BAG")
		return
	_gambar_tas.texture = load(FOLDER_PETA + ("bag_pouch_isi.png" if total > 0 else "bag_pouch_kosong.png"))
	_lencana_tas.text = str(total)
	_lencana_tas.visible = total > 0


func _saat_tombol_keluar_ditekan() -> void:
	GameState.keluar_ke_menu()


func _saat_toggle_inventory_ditekan() -> void:
	if inventory_ui == null:
		return
	if inventory_ui.is_open:
		inventory_ui.close_inventory()
	else:
		if sedang_pilih_node_tersembunyi:
			_batalkan_pilih_node()
		inventory_ui.open_inventory()


func _saat_inventory_berubah(_item: ItemData) -> void:
	_perbarui_label_tombol_inventory()


func _atur_status(teks: String) -> void:
	if label_status != null:
		label_status.text = teks.to_upper()
		if sedang_pilih_node_tersembunyi:
			label_status.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
		else:
			label_status.add_theme_color_override("font_color", Color(0.91, 0.85, 0.71, 1.0))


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
		_atur_status(tr("Click a hidden '?' node to reveal ONLY that node (Esc to cancel)."))
		gambar_peta(false)


## Kertas peta (map_bg) di tengah layar dengan skala bulat supaya pikselnya tajam.
func _pasang_latar_peta() -> void:
	var wombat := get_node_or_null("Wombat")
	if wombat != null:
		wombat.visible = false
	var meja := ColorRect.new()
	meja.color = Color(0.098, 0.086, 0.078)
	meja.set_anchors_preset(Control.PRESET_FULL_RECT)
	meja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(meja)
	move_child(meja, 0)
	_latar = _tekstur_peta("map_bg")
	add_child(_latar)
	move_child(_latar, 1)
	_legenda = _tekstur_peta("map_legend")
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
	_legenda.position = asal + POSISI_LEGENDA * SKALA_LATAR
	_legenda.size = _legenda.texture.get_size() * SKALA_LATAR
	_area_peta = Rect2(asal + AREA_NODE_LATAR.position * SKALA_LATAR, AREA_NODE_LATAR.size * SKALA_LATAR)
	_sinkronkan_wadah_ke_area_peta()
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
	# Margin aman agar tile, penanda atas, dan label bos tidak pernah terpotong tepi _area_peta.
	var margin_atas: float = ukuran_tile.y * 0.5 + 24.0
	var margin_bawah: float = ukuran_tile.y * 0.5 + 24.0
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


## Koordinat lokal di dalam wadah_node & wadah_garis (yang sudah sejajar dengan _area_peta).
func posisi_layar(posisi_asli: Vector2) -> Vector2:
	return (jangkar_peta + posisi_asli * skala_peta + Vector2(_geser_x, 0.0)).floor()


func gambar_peta(reset_geser: bool = false) -> void:
	hitung_skala_peta(reset_geser)
	for anak in wadah_node.get_children():
		anak.queue_free()
	for anak in wadah_garis.get_children():
		anak.queue_free()

	# Gambar SEMUA garis koneksi di lapisan belakang agar bentuk peta terlihat utuh
	for data_node in GameState.peta_node:
		for id_terhubung in data_node.connections:
			if id_terhubung >= 0 and id_terhubung < GameState.peta_node.size():
				var node_terhubung: MapNodeData = GameState.peta_node[id_terhubung]
				gambar_garis_koneksi(posisi_layar(data_node.position), posisi_layar(node_terhubung.position), _jenis_jalur(data_node, node_terhubung))

	# Gambar SEMUA tombol node di lapisan depan
	for data_node in GameState.peta_node:
		buat_tombol_node(data_node)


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
	wadah_garis.add_child(garis)


func buat_tombol_node(data_node: MapNodeData) -> void:
	var tombol := Button.new()
	tombol.flat = true
	tombol.focus_mode = Control.FOCUS_NONE
	for gaya in ["normal", "hover", "pressed", "disabled", "focus"]:
		tombol.add_theme_stylebox_override(gaya, StyleBoxEmpty.new())
	var tile := _tekstur_peta("node_hidden")
	var ukuran_node: Vector2 = tile.texture.get_size() * SKALA_TILE
	tombol.position = posisi_layar(data_node.position) - (ukuran_node * 0.5).floor()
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
		tombol.tooltip_text = GameState.DATA_BOS[data_node.bos]["nama"] if ada_bos else _ambil_label_tipe(data_node.type)
	else:
		tombol.tooltip_text = "?"
	tile.size = ukuran_node
	tombol.add_child(tile)
	if data_node.revealed and ada_bos:
		_label_node(tombol, GameState.DATA_BOS[data_node.bos]["nama"].to_upper(), data_node.type == MapNodeData.Type.BOSS)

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
		var cincin := _tekstur_peta("ring_open")
		cincin.size = ukuran_node
		tombol.add_child(cincin)
		tombol.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tombol.mouse_entered.connect(func() -> void:
			cincin.texture = load(FOLDER_PETA + "ring_hover.png")
			tile.modulate = Color(1.18, 1.15, 1.1))
		tombol.mouse_exited.connect(func() -> void:
			cincin.texture = load(FOLDER_PETA + "ring_open.png")
			tile.modulate = Color.WHITE)
		var kedip := cincin.create_tween().set_loops()
		kedip.tween_property(cincin, "modulate:a", 0.45, 0.5)
		kedip.tween_property(cincin, "modulate:a", 1.0, 0.5)
	elif sudah_selesai:
		tile.modulate = Color(0.62, 0.6, 0.58)
		var silang := _tekstur_peta("cleared")
		silang.size = ukuran_node
		tombol.add_child(silang)
	elif data_node.id == GameState.node_saat_ini:
		var penanda := _tekstur_peta("marker")
		penanda.size = penanda.texture.get_size() * SKALA_TILE * 2
		penanda.position = Vector2(floorf((ukuran_node.x - penanda.size.x) * 0.5), -penanda.size.y - 4)
		tombol.add_child(penanda)
		var lompat := penanda.create_tween().set_loops()
		lompat.tween_property(penanda, "position:y", penanda.position.y + 3, 0.4).set_trans(Tween.TRANS_SINE)
		lompat.tween_property(penanda, "position:y", penanda.position.y, 0.4).set_trans(Tween.TRANS_SINE)
	else:
		tile.modulate = Color(0.82, 0.8, 0.78)   # belum bisa dituju: sedikit redup

	wadah_node.add_child(tombol)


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
	if not sedang_pilih_node_tersembunyi:
		return

	if GameState.buka_satu_node(node_id):
		if bagian_siap != "" and indeks_siap >= 0:
			GameState.hapus_item_slot(bagian_siap, indeks_siap)
		_atur_status(tr("Revealed node #%d!") % node_id)
	else:
		_atur_status(tr("That node is already revealed."))

	sedang_pilih_node_tersembunyi = false
	bagian_siap = ""
	indeks_siap = -1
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
	if _sudah_geser_cukup:
		return
	if node_id < 0 or node_id >= GameState.peta_node.size():
		return
	GameState.pindah_ke_node(node_id)
	var tipe_node: MapNodeData.Type = GameState.peta_node[node_id].type

	match tipe_node:
		MapNodeData.Type.BATTLE:
			GameState.mulai_pertarungan_dari_peta(node_id)
		MapNodeData.Type.BOSS, MapNodeData.Type.MINIBOSS:
			GameState.masuk_ruang_bos(node_id)
		MapNodeData.Type.SAFEZONE:
			if not GameState.SCENE_RUANG_EKSPLORASI.is_empty():
				var idx_ruang: int = node_id % int(GameState.SCENE_RUANG_EKSPLORASI.size())
				GameState.masuk_ruang_eksplorasi(GameState.SCENE_RUANG_EKSPLORASI[idx_ruang])
		MapNodeData.Type.CHANCE:
			GameState.mulai_kejadian_dari_peta(node_id)
