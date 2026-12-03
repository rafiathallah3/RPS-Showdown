extends Control

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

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

# Diatur oleh hitung_skala_peta(): 1.0 = normal, lebih kecil = peta diperkecil agar muat.
var skala_peta: float = 1.0
var jangkar_peta: Vector2 = Vector2.ZERO

# UI Inventory bersama & state reveal satu node
var lapisan_inventory: CanvasLayer = null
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

	# DEBUG: placeholder item reveal untuk pengujian bila inventory kosong
	if GameState.inventory.is_empty():
		GameState.tambah_item(GameState.buat_item_placeholder_reveal())

	if GameState.peta_node.is_empty():
		GameState.buat_peta()

	gambar_peta()
	_perbarui_label_tombol_inventory()
	_atur_status(tr("Left-click a connected node to travel, or press TAB / I to open Bag."))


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


func _perbarui_label_tombol_inventory() -> void:
	if tombol_inventory == null:
		return
	var total := GameState.ambil_jumlah_total_item()
	tombol_inventory.text = "%s (%d)" % [tr("BAG"), total] if total > 0 else tr("BAG")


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
	gambar_peta()


func _saat_pakai_item_diminta(bagian: String, indeks: int, item: ItemData) -> void:
	if item == null:
		return
	if GameState.adalah_item_reveal(item):
		bagian_siap = bagian
		indeks_siap = indeks
		sedang_pilih_node_tersembunyi = true
		_atur_status(tr("Click a hidden '?' node to reveal ONLY that node (Esc to cancel)."))
		gambar_peta()


## Menghitung skala peta agar SEMUA node muat di layar, berpusat pada node Start.
func hitung_skala_peta() -> void:
	skala_peta = 1.0
	if GameState.peta_node.is_empty():
		return
	jangkar_peta = GameState.peta_node[0].position
	var area: Vector2 = get_viewport_rect().size
	var r: float = UKURAN_NODE * 0.5
	var s: float = 1.0
	for data_node in GameState.peta_node:
		var d: Vector2 = data_node.position - jangkar_peta
		if d.x + r > 0.0:
			s = minf(s, (area.x - MARGIN_PETA.x - jangkar_peta.x) / (d.x + r))
		if d.x - r < 0.0:
			s = minf(s, (jangkar_peta.x - MARGIN_PETA.x) / (r - d.x))
		if d.y + r > 0.0:
			s = minf(s, (area.y - MARGIN_PETA.y - jangkar_peta.y) / (d.y + r))
		if d.y - r < 0.0:
			s = minf(s, (jangkar_peta.y - MARGIN_PETA.y) / (r - d.y))
	skala_peta = maxf(s, 0.2)


func posisi_layar(posisi_asli: Vector2) -> Vector2:
	return jangkar_peta + (posisi_asli - jangkar_peta) * skala_peta


func gambar_peta() -> void:
	hitung_skala_peta()
	for anak in wadah_node.get_children():
		anak.queue_free()
	for anak in wadah_garis.get_children():
		anak.queue_free()

	# Gambar SEMUA garis koneksi agar bentuk peta terlihat utuh
	for data_node in GameState.peta_node:
		for id_terhubung in data_node.connections:
			if id_terhubung >= 0 and id_terhubung < GameState.peta_node.size():
				var node_terhubung: MapNodeData = GameState.peta_node[id_terhubung]
				gambar_garis_koneksi(posisi_layar(data_node.position), posisi_layar(node_terhubung.position))

	# Gambar SEMUA tombol node
	for data_node in GameState.peta_node:
		buat_tombol_node(data_node)


func gambar_garis_koneksi(pos_asal: Vector2, pos_tujuan: Vector2) -> void:
	var garis := Line2D.new()
	garis.add_point(pos_asal)
	garis.add_point(pos_tujuan)
	garis.width = maxf(1.5, 3.0 * skala_peta)
	garis.default_color = Color.WHITE
	wadah_garis.add_child(garis)


func buat_tombol_node(data_node: MapNodeData) -> void:
	var tombol := Button.new()
	var ukuran_node := Vector2(UKURAN_NODE, UKURAN_NODE) * skala_peta
	if GameState.DATA_BOS.has(data_node.bos):
		ukuran_node *= SKALA_NODE_BOS  # node boss lebih besar supaya menonjol
	tombol.position = posisi_layar(data_node.position) - ukuran_node * 0.5
	tombol.size = ukuran_node

	var sudah_selesai: bool = GameState.apakah_lawan_kalah("node_%d" % data_node.id)

	if data_node.revealed and GameState.DATA_BOS.has(data_node.bos):
		tombol.text = GameState.DATA_BOS[data_node.bos]["nama"].to_upper()
		terapkan_gaya_node(tombol, _ambil_warna_tipe(data_node.type))
	elif data_node.revealed:
		tombol.text = _ambil_label_tipe(data_node.type)
		terapkan_gaya_node(tombol, _ambil_warna_tipe(data_node.type))
	else:
		tombol.text = "?"
		terapkan_gaya_node(tombol, Color(0.35, 0.35, 0.35))

	if sedang_pilih_node_tersembunyi:
		if not data_node.revealed:
			tombol.disabled = false
			tombol.pressed.connect(_saat_target_reveal_ditekan.bind(data_node.id))
		else:
			tombol.disabled = true
	else:
		var node_aktif_valid := GameState.node_saat_ini >= 0 and GameState.node_saat_ini < GameState.peta_node.size()
		if data_node.id == GameState.node_saat_ini or sudah_selesai:
			tombol.disabled = true
		elif node_aktif_valid and data_node.id in GameState.peta_node[GameState.node_saat_ini].connections:
			tombol.pressed.connect(_saat_tombol_node_ditekan.bind(data_node.id))
		else:
			tombol.disabled = true

	wadah_node.add_child(tombol)
	tombol.add_theme_font_size_override("font_size", maxi(8, int(tombol.get_theme_font_size("font_size") * skala_peta)))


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
	gambar_peta()


func terapkan_gaya_node(tombol: Button, warna: Color) -> void:
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = warna
	var border_tebal: int = maxi(1, roundi(3.0 * skala_peta))
	gaya.set_corner_radius_all(int(UKURAN_NODE * SKALA_NODE_BOS * skala_peta))
	gaya.border_width_left = border_tebal
	gaya.border_width_right = border_tebal
	gaya.border_width_top = border_tebal
	gaya.border_width_bottom = border_tebal
	gaya.border_color = Color.WHITE

	tombol.add_theme_stylebox_override("normal", gaya)
	tombol.add_theme_stylebox_override("hover", gaya)
	tombol.add_theme_stylebox_override("pressed", gaya)
	tombol.add_theme_stylebox_override("disabled", gaya)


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
				var idx_ruang := node_id % GameState.SCENE_RUANG_EKSPLORASI.size()
				GameState.masuk_ruang_eksplorasi(GameState.SCENE_RUANG_EKSPLORASI[idx_ruang])
		MapNodeData.Type.CHANCE:
			GameState.mulai_kejadian_dari_peta(node_id)
