class_name ItemUseBanner
extends PanelContainer
## Banner notifikasi wasteland saat item dipakai atau pasif aktif (pemain maupun lawan).
## Muncul di bawah portrait sisi kiri (pemain) atau kanan (lawan) dengan animasi slide + flash.

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

const WARNA_BG := Color(0.085, 0.075, 0.095, 0.96)
const WARNA_BG_IKON := Color(0.13, 0.11, 0.135, 1.0)
const WARNA_TEPI_PEMAIN := Color(0.78, 0.16, 0.18, 1.0)
const WARNA_TEPI_LAWAN := Color(0.86, 0.60, 0.16, 1.0)
const WARNA_TEPI_PASIF := Color(0.84, 0.77, 0.61, 1.0)
const WARNA_TEKS_TULANG := Color(0.91, 0.85, 0.71, 1.0)
const WARNA_TEKS_REDUP := Color(0.62, 0.56, 0.50, 1.0)
const WARNA_TEKS_DARAH := Color(0.95, 0.30, 0.28, 1.0)
const WARNA_TEKS_AMBER := Color(0.95, 0.72, 0.24, 1.0)

const LEBAR_MIN: float = 248.0
const DURASI_TAHAN: float = 4.0
const WARNA_REL_WAKTU := Color(0.18, 0.14, 0.13, 0.92)

@export var durasi_tahan: float = DURASI_TAHAN

var _adalah_pemain: bool = true
var _bingkai_ikon: PanelContainer
var _ikon_rect: TextureRect
var _label_aktor: Label
var _label_nama: Label
var _label_detail: Label
var _isi_waktu: ColorRect

var _sb_pemain: StyleBoxFlat
var _sb_lawan: StyleBoxFlat
var _sb_pasif: StyleBoxFlat
var _sb_ikon: StyleBoxFlat
var _tween_tampil: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = false
	z_index = 45
	visible = false
	_bangun_ui()


func _exit_tree() -> void:
	_henti_tween()


func atur_sisi(is_pemain: bool) -> void:
	_adalah_pemain = is_pemain


func _bangun_ui() -> void:
	if _bingkai_ikon != null:
		return

	_sb_pemain = _buat_gaya_panel(WARNA_TEPI_PEMAIN)
	_sb_lawan = _buat_gaya_panel(WARNA_TEPI_LAWAN)
	_sb_pasif = _buat_gaya_panel(WARNA_TEPI_PASIF)

	_sb_ikon = StyleBoxFlat.new()
	_sb_ikon.bg_color = WARNA_BG_IKON
	_sb_ikon.border_color = Color(0.38, 0.25, 0.21, 1.0)
	_sb_ikon.set_border_width_all(2)
	_sb_ikon.set_corner_radius_all(0)

	custom_minimum_size = Vector2(LEBAR_MIN, 0.0)
	add_theme_stylebox_override("panel", _sb_pemain)

	var wadah_akar := VBoxContainer.new()
	wadah_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wadah_akar.add_theme_constant_override("separation", 0)
	add_child(wadah_akar)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	wadah_akar.add_child(margin)

	var baris := HBoxContainer.new()
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris.add_theme_constant_override("separation", 8)
	margin.add_child(baris)

	_bingkai_ikon = PanelContainer.new()
	_bingkai_ikon.custom_minimum_size = Vector2(36, 36)
	_bingkai_ikon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bingkai_ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_ikon.add_theme_stylebox_override("panel", _sb_ikon)
	baris.add_child(_bingkai_ikon)

	_ikon_rect = TextureRect.new()
	_ikon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ikon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ikon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ikon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai_ikon.add_child(_ikon_rect)

	var kolom := VBoxContainer.new()
	kolom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kolom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kolom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kolom.add_theme_constant_override("separation", 2)
	baris.add_child(kolom)

	_label_aktor = _buat_label(9, WARNA_TEKS_DARAH)
	kolom.add_child(_label_aktor)

	_label_nama = _buat_label(12, WARNA_TEKS_TULANG)
	kolom.add_child(_label_nama)

	_label_detail = _buat_label(10, WARNA_TEKS_AMBER)
	kolom.add_child(_label_detail)

	var rel_waktu := Control.new()
	rel_waktu.name = "TimerTrack"
	rel_waktu.custom_minimum_size = Vector2(0.0, 2.0)
	rel_waktu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wadah_akar.add_child(rel_waktu)

	var latar_waktu := ColorRect.new()
	latar_waktu.set_anchors_preset(Control.PRESET_FULL_RECT)
	latar_waktu.color = WARNA_REL_WAKTU
	latar_waktu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rel_waktu.add_child(latar_waktu)

	_isi_waktu = ColorRect.new()
	_isi_waktu.name = "TimerFill"
	_isi_waktu.anchor_left = 0.0
	_isi_waktu.anchor_top = 0.0
	_isi_waktu.anchor_right = 1.0
	_isi_waktu.anchor_bottom = 1.0
	_isi_waktu.color = WARNA_TEPI_PEMAIN
	_isi_waktu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rel_waktu.add_child(_isi_waktu)


func tampilkan(
	item: ItemData,
	posisi_dasar: Vector2,
	is_pemain: bool = true,
	is_pasif: bool = false,
	detail_efek: String = ""
) -> void:
	if item == null:
		return
	if _bingkai_ikon == null:
		_bangun_ui()

	_adalah_pemain = is_pemain
	_ikon_rect.texture = item.icon

	var warna_bilah: Color = WARNA_TEPI_PEMAIN
	if is_pasif:
		_label_aktor.text = tr("PASSIVE TRIGGERED") if is_pemain else tr("ENEMY PASSIVE")
		_label_aktor.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		add_theme_stylebox_override("panel", _sb_pasif)
		warna_bilah = WARNA_TEPI_PASIF
	elif is_pemain:
		_label_aktor.text = tr("YOU USED")
		_label_aktor.add_theme_color_override("font_color", WARNA_TEKS_DARAH)
		add_theme_stylebox_override("panel", _sb_pemain)
		warna_bilah = WARNA_TEPI_PEMAIN
	else:
		_label_aktor.text = tr("ENEMY USED")
		_label_aktor.add_theme_color_override("font_color", WARNA_TEKS_AMBER)
		add_theme_stylebox_override("panel", _sb_lawan)
		warna_bilah = WARNA_TEPI_LAWAN

	if _isi_waktu != null:
		_isi_waktu.color = warna_bilah
		_isi_waktu.anchor_right = 1.0

	var nama_item: String = item.display_name.strip_edges()
	_label_nama.text = tr(nama_item).to_upper() if nama_item != "" else tr("RELIC")
	var teks_detail: String = detail_efek.strip_edges()
	if teks_detail == "":
		teks_detail = tr(item.get_short_label())
	_label_detail.text = teks_detail
	_label_detail.visible = teks_detail != ""

	reset_size()
	var ukuran: Vector2 = get_combined_minimum_size()
	size = ukuran

	var target_pos: Vector2 = posisi_dasar.round()
	if not is_pemain:
		target_pos.x = roundf(posisi_dasar.x - ukuran.x)

	var geser_x: float = -24.0 if is_pemain else 24.0
	position = target_pos + Vector2(geser_x, 0.0)
	pivot_offset = ukuran * 0.5
	scale = Vector2(0.88, 0.88)
	modulate = Color(1.45, 1.32, 1.05, 0.0)
	visible = true

	_henti_tween()
	if _isi_waktu != null:
		_isi_waktu.anchor_right = 1.0
	_tween_tampil = create_tween()
	_tween_tampil.set_parallel(true)
	_tween_tampil.tween_property(self, "position", target_pos, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_tampil.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_tampil.tween_property(self, "modulate", Color(1.35, 1.25, 1.0, 1.0), 0.10)
	_tween_tampil.chain().set_parallel(false)
	_tween_tampil.tween_property(self, "modulate", Color.WHITE, 0.14)
	var lama_tahan: float = maxf(0.5, durasi_tahan)
	if _isi_waktu != null:
		_tween_tampil.tween_property(_isi_waktu, "anchor_right", 0.0, lama_tahan).set_trans(Tween.TRANS_LINEAR)
	else:
		_tween_tampil.tween_interval(lama_tahan)
	_tween_tampil.tween_property(self, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween_tampil.tween_callback(func() -> void: visible = false)


func _henti_tween() -> void:
	if _tween_tampil != null and _tween_tampil.is_running():
		_tween_tampil.kill()
	_tween_tampil = null


func _buat_gaya_panel(warna_tepi: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WARNA_BG
	sb.border_color = warna_tepi
	sb.set_border_width_all(2)
	sb.border_width_left = 4
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(3, 3)
	return sb


func _buat_label(ukuran: int, warna: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", ukuran)
	lbl.add_theme_color_override("font_color", warna)
	return lbl
