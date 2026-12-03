class_name SquareRoomBase
extends Node2D
## Base scene untuk ruangan eksplorasi berbentuk kotak (480x480).
## Mengatur kamera auto-fit, deteksi interactable terdekat, modal lore, dan toast HUD.

@export var room_id: String = "square_room"
@export var room_title: String = "Square Room"
@export var floor_color: Color = Color(0.18, 0.2, 0.24, 1.0)
@export var wall_color: Color = Color(0.1, 0.11, 0.14, 1.0)
@export var accent_color: Color = Color(0.79, 0.48, 0.17, 1.0)
@export var is_dark_room: bool = false
@export var ambient_darkness: Color = Color(0.14, 0.13, 0.16, 1.0)
@export var player_light_energy: float = 1.18
@export var player_light_scale: float = 1.85

var _target_aktif: Interactable = null
var _lore_terbuka: bool = false
var _inventory_terbuka: bool = false
var _inventory_ui: InventoryUI = null
var _tween_toast: Tween = null
var _lampu_pemain: PointLight2D = null
var _waktu_flicker: float = 0.0

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const UKURAN_RUANG: float = 480.0
const MARGIN_ATAS_HUD: float = 44.0

@onready var _pemain: CharacterBody2D = $Player
@onready var _sensor: Area2D = $Player/InteractionSensor
@onready var _kamera: Camera2D = $RoomCamera
@onready var _lantai_rect: ColorRect = $Floor
@onready var _visual_dinding: Node2D = $WallVisuals
@onready var _label_judul: Label = $HUD/TopBar/TitleLabel
@onready var _hint_kontrol: Label = $HUD/TopBar/ControlsHint
@onready var _badge_tas: PanelContainer = $HUD/TopBar/BagBadge
@onready var _label_tas: Label = $HUD/TopBar/BagBadge/BagLabel
@onready var _panel_toast: PanelContainer = $HUD/ToastPanel
@onready var _label_toast: Label = $HUD/ToastPanel/ToastLabel
@onready var _overlay_lore: Control = $HUD/LoreOverlay
@onready var _label_judul_lore: Label = $HUD/LoreOverlay/Panel/VBox/LoreTitle
@onready var _label_isi_lore: Label = $HUD/LoreOverlay/Panel/VBox/LoreBody


func _ready() -> void:
	_terapkan_warna_tema()
	_label_judul.text = room_title.to_upper()
	if _hint_kontrol != null:
		_hint_kontrol.text = tr("WASD: MOVE   //   E / SPACE: INTERACT   //   TAB / I: BAG")
	if _badge_tas != null:
		_badge_tas.mouse_filter = Control.MOUSE_FILTER_STOP
		_badge_tas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_badge_tas.gui_input.connect(_saat_badge_tas_diklik)
	_siapkan_inventory_ui()
	_siapkan_pencahayaan()
	set_process(is_dark_room)
	_panel_toast.modulate.a = 0.0
	_overlay_lore.visible = false
	_perbarui_label_tas()
	_sesuaikan_kamera_ke_ruang()
	get_viewport().size_changed.connect(_sesuaikan_kamera_ke_ruang)
	GameState.inventory_berubah.connect(_saat_inventory_berubah)


func _exit_tree() -> void:
	if GameState.inventory_berubah.is_connected(_saat_inventory_berubah):
		GameState.inventory_berubah.disconnect(_saat_inventory_berubah)
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_sesuaikan_kamera_ke_ruang):
		vp.size_changed.disconnect(_sesuaikan_kamera_ke_ruang)


func boleh_buka_inventory() -> bool:
	return not _lore_terbuka


func _sesuaikan_kamera_ke_ruang() -> void:
	if _kamera == null:
		return
	var ukuran_viewport := get_viewport_rect().size
	var lebar_tersedia := maxf(ukuran_viewport.x - 16.0, 64.0)
	var tinggi_tersedia := maxf(ukuran_viewport.y - MARGIN_ATAS_HUD - 12.0, 64.0)
	var zoom_pas := minf(lebar_tersedia / UKURAN_RUANG, tinggi_tersedia / UKURAN_RUANG)
	_kamera.zoom = Vector2(zoom_pas, zoom_pas)
	# Geser kamera sedikit ke atas supaya kotak ruangan pas di bawah top HUD bar
	var offset_hud_world := (MARGIN_ATAS_HUD * 0.5) / maxf(zoom_pas, 0.01)
	_kamera.position = Vector2(UKURAN_RUANG * 0.5, UKURAN_RUANG * 0.5 - offset_hud_world)


func _terapkan_warna_tema() -> void:
	if _lantai_rect != null:
		_lantai_rect.color = floor_color
		if _lantai_rect.material is ShaderMaterial:
			var mat := (_lantai_rect.material as ShaderMaterial).duplicate() as ShaderMaterial
			mat.set_shader_parameter("base_color", floor_color)
			_lantai_rect.material = mat
	if _visual_dinding != null:
		for nama in ["NorthWall", "SouthWall", "WestWall", "EastWall"]:
			var dinding := _visual_dinding.get_node_or_null(nama)
			if dinding is ColorRect:
				dinding.color = wall_color
		var trim := _visual_dinding.get_node_or_null("InnerTrim")
		if trim != null:
			var warna_trim := wall_color.lightened(0.16)
			for anak in trim.get_children():
				if anak is ColorRect:
					anak.color = warna_trim
	var strip_aksen := get_node_or_null("HUD/TopBar/AccentStripe")
	if strip_aksen is ColorRect:
		strip_aksen.color = accent_color


func _process(delta: float) -> void:
	if _lampu_pemain != null and is_instance_valid(_lampu_pemain):
		_waktu_flicker += delta
		var flicker := sin(_waktu_flicker * 7.3) * 0.045 + sin(_waktu_flicker * 13.7) * 0.025
		_lampu_pemain.energy = player_light_energy + flicker
		_lampu_pemain.texture_scale = player_light_scale + flicker * 0.35


func _physics_process(_delta: float) -> void:
	if _lore_terbuka or _inventory_terbuka:
		_atur_target_aktif(null)
		return
	_cari_interactable_terdekat()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var tombol := event as InputEventKey
	if _lore_terbuka:
		if tombol.keycode in [KEY_E, KEY_SPACE, KEY_ESCAPE]:
			tutup_modal_lore()
			get_viewport().set_input_as_handled()
		return

	if _inventory_terbuka:
		if tombol.keycode in [KEY_TAB, KEY_I, KEY_ESCAPE]:
			tutup_modal_inventory()
			get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_TAB, KEY_I]:
		if boleh_buka_inventory():
			buka_modal_inventory()
			get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_E, KEY_SPACE]:
		if _target_aktif != null and is_instance_valid(_target_aktif) and _target_aktif.is_interactable:
			_target_aktif.interact(_pemain, self)
			get_viewport().set_input_as_handled()


func _cari_interactable_terdekat() -> void:
	var daftar_area := _sensor.get_overlapping_areas()
	var terdekat: Interactable = null
	var jarak_terdekat := INF

	for area in daftar_area:
		if area is Interactable and area.is_interactable:
			var jarak := _pemain.global_position.distance_squared_to(area.global_position)
			if jarak < jarak_terdekat:
				jarak_terdekat = jarak
				terdekat = area

	_atur_target_aktif(terdekat)


func _atur_target_aktif(target: Interactable) -> void:
	if _target_aktif == target:
		return
	if _target_aktif != null and is_instance_valid(_target_aktif):
		_target_aktif.set_highlighted(false)
	_target_aktif = target
	if _target_aktif != null and is_instance_valid(_target_aktif):
		_target_aktif.set_highlighted(true)


func buka_modal_lore(judul: String, isi: String) -> void:
	_lore_terbuka = true
	_pemain.boleh_bergerak = false
	_label_judul_lore.text = judul.to_upper()
	_label_isi_lore.text = isi
	_overlay_lore.visible = true


func tutup_modal_lore() -> void:
	_lore_terbuka = false
	_overlay_lore.visible = false
	_pemain.boleh_bergerak = true


func tampilkan_toast(pesan: String) -> void:
	_label_toast.text = pesan
	_panel_toast.modulate.a = 1.0
	if _tween_toast != null and _tween_toast.is_running():
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_interval(1.8)
	_tween_toast.tween_property(_panel_toast, "modulate:a", 0.0, 0.45)


func _saat_inventory_berubah(_item: ItemData) -> void:
	_perbarui_label_tas()


func _perbarui_label_tas() -> void:
	_label_tas.text = tr("BAG: %d") % GameState.ambil_jumlah_total_item()


func _siapkan_inventory_ui() -> void:
	_inventory_ui = InventoryUI.new()
	_inventory_ui.name = "InventoryOverlay"
	$HUD.add_child(_inventory_ui)
	_inventory_ui.closed.connect(_saat_inventory_tutup)
	_inventory_ui.item_dropped.connect(_jatuhkan_item_ke_lantai)
	_inventory_ui.status_message.connect(tampilkan_toast)


func _siapkan_pencahayaan() -> void:
	if not is_dark_room:
		return
	var gelap := CanvasModulate.new()
	gelap.name = "RoomDarkness"
	gelap.color = ambient_darkness
	add_child(gelap)

	if _pemain != null:
		_lampu_pemain = PointLight2D.new()
		_lampu_pemain.name = "PlayerLantern"
		_lampu_pemain.texture = OverworldUtil.buat_tekstur_cahaya_radial(192)
		_lampu_pemain.color = Color(1.0, 0.84, 0.56, 1.0)
		_lampu_pemain.energy = player_light_energy
		_lampu_pemain.texture_scale = player_light_scale
		_lampu_pemain.blend_mode = Light2D.BLEND_MODE_ADD
		_pemain.add_child(_lampu_pemain)


static func buat_tekstur_cahaya_radial(ukuran: int = 160) -> GradientTexture2D:
	return OverworldUtil.buat_tekstur_cahaya_radial(ukuran)


func _saat_badge_tas_diklik(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not boleh_buka_inventory():
			return
		if _inventory_terbuka:
			tutup_modal_inventory()
		else:
			buka_modal_inventory()
		get_viewport().set_input_as_handled()


func buka_modal_inventory() -> void:
	if _inventory_terbuka or not boleh_buka_inventory() or _inventory_ui == null:
		return
	_inventory_terbuka = true
	_pemain.boleh_bergerak = false
	_inventory_ui.open_inventory()


func tutup_modal_inventory() -> void:
	if not _inventory_terbuka or _inventory_ui == null:
		return
	_inventory_ui.close_inventory()


func _saat_inventory_tutup() -> void:
	_inventory_terbuka = false
	if boleh_buka_inventory():
		_pemain.boleh_bergerak = true


func _jatuhkan_item_ke_lantai(item: ItemData) -> void:
	if item == null:
		return
	var wadah := get_node_or_null("Interactables")
	if wadah == null:
		wadah = self
	var sudut := randf_range(0.0, TAU)
	var offset := Vector2.from_angle(sudut) * randf_range(28.0, 44.0)
	var posisi_target := OverworldUtil.batasi_dalam_ruang(_pemain.global_position + offset)
	var item_dunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
	item_dunia.item_data = item
	item_dunia.persistence_key = ""
	wadah.add_child(item_dunia)
	item_dunia.luncurkan_dari_peti(_pemain.global_position + Vector2(0, -6), posisi_target, 26.0, 0.28)
	tampilkan_toast(tr("Dropped %s") % item.display_name)
