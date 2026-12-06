class_name RoomStore
extends SquareRoomBase
## Ruangan Store Room (varian Safe Node) dengan Shopkeeper (Barter Shop) dan PC Terminal (Upgrader).

const LEBAR_TOKO: float = 756.0   # 378 px * 2.0
const TINGGI_TOKO: float = 468.0  # 234 px * 2.0
## Batas lantai untuk prompt [E] (ruangan ini lebih lebar dari ruangan biasa 480x480)
var lantai_prompt: Rect2 = Rect2(16.0, 16.0, LEBAR_TOKO - 32.0, TINGGI_TOKO - 32.0)

var _station_terbuka: bool = false
var _station_wrapper_aktif: Control = null
var _station_konten_aktif: Control = null
var _cache_wrapper: Dictionary = {}  # station_id -> Control wrapper
var _cache_konten: Dictionary = {}   # station_id -> Control scene instance


func _ready() -> void:
	_nonaktifkan_dinding_kotak()
	super._ready()


func _nonaktifkan_dinding_kotak() -> void:
	var dinding_lama := get_node_or_null("WallCollisions")
	if dinding_lama != null:
		for anak in dinding_lama.get_children():
			if anak is CollisionShape2D:
				anak.disabled = true


func _terapkan_warna_tema() -> void:
	# Sembunyikan lantai & dinding kotak bawaan karena Store Room memakai layout Topdown_shop.png
	if _lantai_rect != null:
		_lantai_rect.visible = false
	if _visual_dinding != null:
		_visual_dinding.visible = false
	var strip_aksen := get_node_or_null("HUD/TopBar/AccentStripe")
	if strip_aksen is ColorRect:
		strip_aksen.color = accent_color


func _sesuaikan_kamera_ke_ruang() -> void:
	if _kamera == null:
		return
	var ukuran_viewport := get_viewport_rect().size
	var lebar_tersedia := maxf(ukuran_viewport.x - 16.0, 64.0)
	var tinggi_tersedia := maxf(ukuran_viewport.y - MARGIN_ATAS_HUD - 12.0, 64.0)
	var zoom_pas := minf(lebar_tersedia / LEBAR_TOKO, tinggi_tersedia / TINGGI_TOKO)
	_kamera.zoom = Vector2(zoom_pas, zoom_pas)
	var offset_hud_world := (MARGIN_ATAS_HUD * 0.5) / maxf(zoom_pas, 0.01)
	_kamera.position = Vector2(LEBAR_TOKO * 0.5, TINGGI_TOKO * 0.5 - offset_hud_world)


func boleh_buka_inventory() -> bool:
	return super() and not _station_terbuka


func _physics_process(delta: float) -> void:
	if _station_terbuka:
		_atur_target_aktif(null)
		return
	super(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _station_terbuka:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			tutup_station()
			get_viewport().set_input_as_handled()
		return
	super(event)


func buka_station(station_id: String, scene: PackedScene) -> void:
	if _station_terbuka or scene == null:
		return
	_station_terbuka = true
	_pemain.boleh_bergerak = false
	_atur_target_aktif(null)

	var wrapper: Control
	var konten: Control

	if _cache_wrapper.has(station_id) and is_instance_valid(_cache_wrapper[station_id]):
		wrapper = _cache_wrapper[station_id]
		konten = _cache_konten[station_id]
		wrapper.visible = true
		_segarkan_station(konten)
	else:
		wrapper = Control.new()
		wrapper.name = "StationOverlay_" + station_id
		wrapper.set_anchors_preset(Control.PRESET_FULL_RECT)
		wrapper.mouse_filter = Control.MOUSE_FILTER_STOP

		var dimmer := ColorRect.new()
		dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
		dimmer.color = Color(0.04, 0.05, 0.07, 0.86)
		wrapper.add_child(dimmer)

		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		wrapper.add_child(center)

		var frame := Control.new()
		frame.custom_minimum_size = Vector2(1155, 648)
		center.add_child(frame)

		konten = scene.instantiate() as Control
		frame.add_child(konten)
		_sembunyikan_test_controls(konten)

		var btn_tutup := Button.new()
		btn_tutup.name = "CloseStationButton"
		btn_tutup.text = "Close [ESC]"
		btn_tutup.position = Vector2(1012, 14)
		btn_tutup.custom_minimum_size = Vector2(124, 34)
		btn_tutup.pressed.connect(tutup_station)
		frame.add_child(btn_tutup)

		$HUD.add_child(wrapper)
		_cache_wrapper[station_id] = wrapper
		_cache_konten[station_id] = konten

	_station_wrapper_aktif = wrapper
	_station_konten_aktif = konten


func _sembunyikan_test_controls(konten: Control) -> void:
	for nama in ["TestControls", "TestControlsBg"]:
		var n := konten.get_node_or_null(nama)
		if n is CanvasItem:
			n.visible = false


func _segarkan_station(konten: Control) -> void:
	if konten == null or not is_instance_valid(konten):
		return
	if konten.has_method("_refresh_all"):
		konten.call("_refresh_all")
	elif konten.has_method("_refresh_ui"):
		konten.call("_refresh_ui")


func tutup_station() -> void:
	if not _station_terbuka:
		return
	# Jangan tutup saat roda upgrader masih berputar
	if _station_konten_aktif != null and is_instance_valid(_station_konten_aktif):
		var roda := _station_konten_aktif.get_node_or_null("UpgradeWheel")
		if roda != null and bool(roda.get("is_spin")):
			return

	_station_terbuka = false
	if _station_wrapper_aktif != null and is_instance_valid(_station_wrapper_aktif):
		_station_wrapper_aktif.visible = false
	_station_wrapper_aktif = null
	_station_konten_aktif = null
	if boleh_buka_inventory():
		_pemain.boleh_bergerak = true
