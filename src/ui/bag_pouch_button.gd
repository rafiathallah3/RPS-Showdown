class_name BagPouchButton
extends Button
## Tombol kantong tas pixel-art bersama (dipakai di Peta dan semua Ruangan Eksplorasi/Boss/Chance).
## Otomatis berganti sprite kosong/isi dan memperbarui lencana jumlah item saat GameState.inventory_berubah.

const TEKSTUR_KOSONG: Texture2D = preload("res://assets/ui/map/bag_pouch_kosong.png")
const TEKSTUR_ISI: Texture2D = preload("res://assets/ui/map/bag_pouch_isi.png")
const FONT_KECIL: FontFile = preload("res://assets/ui/interact/font_5x7.fnt")

@export var skala_piksel: int = 3

var _gambar_tas: TextureRect = null
var _lencana_tas: Label = null
var _tween_hover: Tween = null
var _tween_pop: Tween = null
var _jumlah_terakhir: int = -1


func _ready() -> void:
	_bangun_tampilan()
	perbarui_tampilan(false)
	if not mouse_entered.is_connected(_animasi_hover.bind(true)):
		mouse_entered.connect(_animasi_hover.bind(true))
	if not mouse_exited.is_connected(_animasi_hover.bind(false)):
		mouse_exited.connect(_animasi_hover.bind(false))
	var gs := _ambil_game_state()
	if gs != null and not gs.inventory_berubah.is_connected(_saat_inventory_berubah):
		gs.inventory_berubah.connect(_saat_inventory_berubah)


func _exit_tree() -> void:
	if _tween_hover != null and _tween_hover.is_valid():
		_tween_hover.kill()
	_tween_hover = null
	if _tween_pop != null and _tween_pop.is_valid():
		_tween_pop.kill()
	_tween_pop = null
	var gs := _ambil_game_state()
	if gs != null and gs.inventory_berubah.is_connected(_saat_inventory_berubah):
		gs.inventory_berubah.disconnect(_saat_inventory_berubah)


func _ambil_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func atur_skala(skala: int) -> void:
	skala_piksel = maxi(skala, 1)
	if _gambar_tas != null:
		_terapkan_ukuran()


func _bangun_tampilan() -> void:
	if _gambar_tas != null:
		return
	var kosong := StyleBoxEmpty.new()
	for gaya in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(gaya, kosong)
	text = ""
	icon = null
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = tr("BAG")

	_gambar_tas = TextureRect.new()
	_gambar_tas.name = "PouchSprite"
	_gambar_tas.texture = TEKSTUR_KOSONG
	_gambar_tas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gambar_tas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gambar_tas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gambar_tas)

	_lencana_tas = Label.new()
	_lencana_tas.name = "CountBadge"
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
	add_child(_lencana_tas)

	_terapkan_ukuran()


func _terapkan_ukuran() -> void:
	var skala: int = maxi(skala_piksel, 1)
	var ukuran: Vector2 = TEKSTUR_KOSONG.get_size() * skala
	size = ukuran
	custom_minimum_size = ukuran
	pivot_offset = ukuran * 0.5
	_gambar_tas.size = ukuran
	_gambar_tas.pivot_offset = ukuran * 0.5
	var ukuran_font: int = 14 if skala >= 3 else 12
	_lencana_tas.add_theme_font_size_override("font_size", ukuran_font)
	var geser_kanan: float = 30.0 if skala >= 3 else 24.0
	_lencana_tas.position = Vector2(ukuran.x - geser_kanan, 2.0)


func perbarui_tampilan(dengan_animasi: bool = false) -> void:
	if _gambar_tas == null:
		_bangun_tampilan()
	var gs := _ambil_game_state()
	var total: int = gs.ambil_jumlah_total_item() if gs != null else 0
	_gambar_tas.texture = TEKSTUR_ISI if total > 0 else TEKSTUR_KOSONG
	_lencana_tas.text = str(total)
	_lencana_tas.visible = total > 0
	if dengan_animasi and _jumlah_terakhir >= 0 and total > _jumlah_terakhir:
		_animasi_pop()
	_jumlah_terakhir = total


func _saat_inventory_berubah(_item: ItemData) -> void:
	perbarui_tampilan(true)


func _animasi_hover(masuk: bool) -> void:
	if _gambar_tas == null:
		return
	if _tween_hover != null and _tween_hover.is_valid():
		_tween_hover.kill()
	_tween_hover = create_tween().set_parallel(true)
	_tween_hover.tween_property(_gambar_tas, "position:y", -4.0 if masuk else 0.0, 0.08)
	_tween_hover.tween_property(_gambar_tas, "modulate", Color(1.18, 1.14, 1.08) if masuk else Color.WHITE, 0.08)


func _animasi_pop() -> void:
	if _gambar_tas == null:
		return
	if _tween_pop != null and _tween_pop.is_valid():
		_tween_pop.kill()
	_gambar_tas.scale = Vector2(1.14, 0.90)
	_tween_pop = create_tween()
	_tween_pop.tween_property(_gambar_tas, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
