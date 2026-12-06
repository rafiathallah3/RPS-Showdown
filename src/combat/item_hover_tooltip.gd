class_name ItemHoverTooltip
extends PanelContainer
## Kartu tooltip hover item duel bergaya pixel-art wasteland (mengikuti rps-ui-design).

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

# Palet kanonik rps-ui-design
const COL_PANEL_FILL := Color(0.095, 0.082, 0.105, 0.96)
const COL_PANEL_WARM := Color(0.14, 0.12, 0.11, 1.0)
const COL_BORDER_RUST := Color(0.38, 0.25, 0.21, 1.0)
const COL_BORDER_SUBTLE := Color(0.27, 0.22, 0.19, 1.0)
const COL_GOLD := Color(0.95, 0.78, 0.28, 1.0)
const COL_AMBER := Color(0.86, 0.60, 0.16, 1.0)
const COL_TEXT_PARCHMENT := Color(0.91, 0.85, 0.71, 1.0)
const COL_TEXT_MUTED := Color(0.55, 0.50, 0.46, 1.0)

const LEBAR_KARTU: float = 312.0
const JARAK_DARI_SLOT: float = 12.0
const MARGIN_LAYAR: float = 12.0

var _cache_gaya: Dictionary = {}
var _tween_pop: Tween = null
var _jangkar_aktif: Control = null

var _bingkai_ikon: PanelContainer
var _ikon_item: TextureRect
var _label_nama: Label
var _badge_tier: PanelContainer
var _label_tier: Label
var _badge_tipe: PanelContainer
var _label_tipe: Label
var _label_efek_singkat: Label
var _label_deskripsi: Label
var _pemisah_status: ColorRect
var _label_status: Label


func _ready() -> void:
	visible = false
	z_index = 90
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size = Vector2(LEBAR_KARTU, 0.0)
	size = Vector2(LEBAR_KARTU, 0.0)
	_bangun_ui()


func _exit_tree() -> void:
	if _tween_pop != null and _tween_pop.is_running():
		_tween_pop.kill()
	_tween_pop = null
	_jangkar_aktif = null


func _bangun_ui() -> void:
	add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_FILL, COL_BORDER_RUST, 3, 6, 12))

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# Header: Ikon + Nama + Badge Tier & Tipe
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	_bingkai_ikon = PanelContainer.new()
	_bingkai_ikon.custom_minimum_size = Vector2(48, 48)
	_bingkai_ikon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bingkai_ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_ikon.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, COL_BORDER_RUST, 2, 2, 4))
	header.add_child(_bingkai_ikon)

	_ikon_item = TextureRect.new()
	_ikon_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ikon_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ikon_item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ikon_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_ikon.add_child(_ikon_item)

	var kolom_judul := VBoxContainer.new()
	kolom_judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kolom_judul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kolom_judul.add_theme_constant_override("separation", 4)
	header.add_child(kolom_judul)

	_label_nama = Label.new()
	_label_nama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_nama.custom_minimum_size = Vector2(LEBAR_KARTU - 24.0 - 48.0 - 10.0, 0.0)
	_label_nama.add_theme_font_override("font", PIXEL_FONT)
	_label_nama.add_theme_font_size_override("font_size", 15)
	_label_nama.add_theme_color_override("font_color", COL_GOLD)
	_label_nama.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kolom_judul.add_child(_label_nama)

	var baris_badge := HBoxContainer.new()
	baris_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris_badge.add_theme_constant_override("separation", 6)
	kolom_judul.add_child(baris_badge)

	_badge_tier = PanelContainer.new()
	_badge_tier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_tier.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, COL_BORDER_SUBTLE, 2, 2, 3))
	baris_badge.add_child(_badge_tier)

	_label_tier = Label.new()
	_label_tier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_tier.add_theme_font_override("font", PIXEL_FONT)
	_label_tier.add_theme_font_size_override("font_size", 10)
	_badge_tier.add_child(_label_tier)

	_badge_tipe = PanelContainer.new()
	_badge_tipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_tipe.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, COL_BORDER_SUBTLE, 2, 2, 3))
	baris_badge.add_child(_badge_tipe)

	_label_tipe = Label.new()
	_label_tipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_tipe.add_theme_font_override("font", PIXEL_FONT)
	_label_tipe.add_theme_font_size_override("font_size", 10)
	_badge_tipe.add_child(_label_tipe)

	vbox.add_child(_buat_pemisah())

	# Tag efek singkat
	_label_efek_singkat = Label.new()
	_label_efek_singkat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_efek_singkat.custom_minimum_size = Vector2(LEBAR_KARTU - 24.0, 0.0)
	_label_efek_singkat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_efek_singkat.add_theme_font_override("font", PIXEL_FONT)
	_label_efek_singkat.add_theme_font_size_override("font_size", 12)
	_label_efek_singkat.add_theme_color_override("font_color", COL_AMBER)
	vbox.add_child(_label_efek_singkat)

	# Deskripsi penuh ItemData
	_label_deskripsi = Label.new()
	_label_deskripsi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_deskripsi.custom_minimum_size = Vector2(LEBAR_KARTU - 24.0, 0.0)
	_label_deskripsi.add_theme_font_override("font", PIXEL_FONT)
	_label_deskripsi.add_theme_font_size_override("font_size", 12)
	_label_deskripsi.add_theme_constant_override("line_spacing", 6)
	_label_deskripsi.add_theme_color_override("font_color", COL_TEXT_PARCHMENT)
	_label_deskripsi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_label_deskripsi)

	# Footer status live duel (cooldown / stack / sudah dipakai)
	_pemisah_status = _buat_pemisah()
	_pemisah_status.visible = false
	vbox.add_child(_pemisah_status)

	_label_status = Label.new()
	_label_status.visible = false
	_label_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_status.custom_minimum_size = Vector2(LEBAR_KARTU - 24.0, 0.0)
	_label_status.add_theme_font_override("font", PIXEL_FONT)
	_label_status.add_theme_font_size_override("font_size", 11)
	_label_status.add_theme_color_override("font_color", COL_TEXT_MUTED)
	_label_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_label_status)


## Menampilkan tooltip di atas kontrol jangkar dengan data ItemData dan catatan status duel opsional.
func tampilkan_untuk_item(item: ItemData, jangkar: Control, catatan_status: String = "") -> void:
	if item == null or not is_instance_valid(jangkar):
		sembunyikan()
		return
	if _bingkai_ikon == null:
		_bangun_ui()
	_jangkar_aktif = jangkar

	var warna_tier: Color = item.tier.color if item.tier != null else COL_BORDER_RUST
	add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_FILL, warna_tier.darkened(0.15), 3, 6, 12))
	_bingkai_ikon.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, warna_tier, 2, 2, 4))

	_ikon_item.texture = item.icon
	var nama_tampil: String = item.display_name.strip_edges()
	_label_nama.text = nama_tampil.to_upper() if nama_tampil != "" else tr("RELIC")

	_label_tier.text = item.get_tier_name().to_upper()
	_label_tier.add_theme_color_override("font_color", warna_tier)
	_badge_tier.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, warna_tier.darkened(0.25), 2, 2, 3))

	if item.is_passive():
		_label_tipe.text = tr("PASSIVE")
		_label_tipe.add_theme_color_override("font_color", COL_GOLD)
		_badge_tipe.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, COL_GOLD.darkened(0.3), 2, 2, 3))
	else:
		_label_tipe.text = tr("ACTIVE")
		_label_tipe.add_theme_color_override("font_color", COL_AMBER)
		_badge_tipe.add_theme_stylebox_override("panel", _buat_gaya_panel(COL_PANEL_WARM, COL_AMBER.darkened(0.3), 2, 2, 3))

	var tag_singkat: String = item.get_short_label()
	_label_efek_singkat.text = "[ %s ]" % tag_singkat
	_label_efek_singkat.visible = tag_singkat != ""

	var desk: String = item.description.strip_edges()
	_label_deskripsi.text = desk if desk != "" else tr("No description available.")

	var ada_status: bool = catatan_status.strip_edges() != ""
	_pemisah_status.visible = ada_status
	_label_status.visible = ada_status
	if ada_status:
		_label_status.text = catatan_status

	modulate.a = 0.0
	size = Vector2(LEBAR_KARTU, 0.0)
	visible = true
	reset_size()
	_posisikan_di_atas.call_deferred(jangkar)


func sembunyikan() -> void:
	_jangkar_aktif = null
	if _tween_pop != null and _tween_pop.is_running():
		_tween_pop.kill()
	visible = false


func _posisikan_di_atas(jangkar: Control) -> void:
	if not visible or not is_instance_valid(jangkar):
		return
	size = Vector2(LEBAR_KARTU, 0.0)
	reset_size()
	var ukuran_vp: Vector2 = get_viewport_rect().size
	var rect_jangkar: Rect2 = jangkar.get_global_rect()
	var ukuran_kartu: Vector2 = Vector2(maxf(size.x, LEBAR_KARTU), size.y)

	var pos_x: float = rect_jangkar.position.x + (rect_jangkar.size.x - ukuran_kartu.x) * 0.5
	var pos_y: float = rect_jangkar.position.y - ukuran_kartu.y - JARAK_DARI_SLOT
	# Jika tidak muat di atas slot (mis. Passive strip di bar atas), tampilkan di bawah slot
	if pos_y < MARGIN_LAYAR:
		pos_y = rect_jangkar.position.y + rect_jangkar.size.y + JARAK_DARI_SLOT

	pos_x = clampf(pos_x, MARGIN_LAYAR, maxf(MARGIN_LAYAR, ukuran_vp.x - ukuran_kartu.x - MARGIN_LAYAR))
	pos_y = clampf(pos_y, MARGIN_LAYAR, maxf(MARGIN_LAYAR, ukuran_vp.y - ukuran_kartu.y - MARGIN_LAYAR))
	global_position = Vector2(roundf(pos_x), roundf(pos_y))
	pivot_offset = ukuran_kartu * 0.5
	_putar_animasi_pop()


func _putar_animasi_pop() -> void:
	if _tween_pop != null and _tween_pop.is_running():
		_tween_pop.kill()
	pivot_offset = size * 0.5
	scale = Vector2(0.85, 0.85)
	modulate.a = 0.0
	_tween_pop = create_tween().set_parallel(true)
	_tween_pop.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_pop.tween_property(self, "modulate:a", 1.0, 0.10)


func _buat_pemisah() -> ColorRect:
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = COL_BORDER_SUBTLE
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return div


func _buat_gaya_panel(
	isi: Color = COL_PANEL_FILL,
	tepi: Color = COL_BORDER_RUST,
	lebar: int = 3,
	atas: int = 6,
	margin: int = 12
) -> StyleBoxFlat:
	var kunci: String = "%s|%s|%d|%d|%d" % [isi.to_html(true), tepi.to_html(true), lebar, atas, margin]
	if _cache_gaya.has(kunci):
		return _cache_gaya[kunci]
	var g := StyleBoxFlat.new()
	g.bg_color = isi
	g.border_color = tepi
	g.set_border_width_all(lebar)
	g.border_width_top = atas
	g.set_content_margin_all(margin)
	if margin > 0:
		g.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
		g.shadow_offset = Vector2(6, 6)
	_cache_gaya[kunci] = g
	return g
