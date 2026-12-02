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

var _targetAktif: Interactable = null
var _loreTerbuka: bool = false
var _inventoryTerbuka: bool = false
var _inventoryUI: InventoryUI = null
var _tweenToast: Tween = null
var _lampuPemain: PointLight2D = null
var _waktuFlicker: float = 0.0

const SCENE_WORLD_ITEM: PackedScene = preload("res://src/overworld/interactables/world_item.tscn")
const UKURAN_RUANG: float = 480.0
const MARGIN_ATAS_HUD: float = 44.0

@onready var _pemain: CharacterBody2D = $Player
@onready var _sensor: Area2D = $Player/InteractionSensor
@onready var _kamera: Camera2D = $RoomCamera
@onready var _lantaiRect: ColorRect = $Floor
@onready var _visualDinding: Node2D = $WallVisuals
@onready var _labelJudul: Label = $HUD/TopBar/TitleLabel
@onready var _hintKontrol: Label = $HUD/TopBar/ControlsHint
@onready var _badgeTas: PanelContainer = $HUD/TopBar/BagBadge
@onready var _labelTas: Label = $HUD/TopBar/BagBadge/BagLabel
@onready var _panelToast: PanelContainer = $HUD/ToastPanel
@onready var _labelToast: Label = $HUD/ToastPanel/ToastLabel
@onready var _overlayLore: Control = $HUD/LoreOverlay
@onready var _labelJudulLore: Label = $HUD/LoreOverlay/Panel/VBox/LoreTitle
@onready var _labelIsiLore: Label = $HUD/LoreOverlay/Panel/VBox/LoreBody


func _ready() -> void:
	_terapkanWarnaTema()
	_labelJudul.text = room_title.to_upper()
	if _hintKontrol != null:
		_hintKontrol.text = tr("WASD: MOVE   //   E / SPACE: INTERACT   //   TAB / I: BAG")
	if _badgeTas != null:
		_badgeTas.mouse_filter = Control.MOUSE_FILTER_STOP
		_badgeTas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_badgeTas.gui_input.connect(_saatBadgeTasDiklik)
	_siapkanInventoryUI()
	_siapkanPencahayaan()
	_panelToast.modulate.a = 0.0
	_overlayLore.visible = false
	_perbaruiLabelTas()
	_sesuaikanKameraKeRuang()
	get_viewport().size_changed.connect(_sesuaikanKameraKeRuang)
	GameState.inventory_changed.connect(_saatInventoryBerubah)


func _exit_tree() -> void:
	if GameState.inventory_changed.is_connected(_saatInventoryBerubah):
		GameState.inventory_changed.disconnect(_saatInventoryBerubah)


func _sesuaikanKameraKeRuang() -> void:
	if _kamera == null:
		return
	var ukuranViewport := get_viewport_rect().size
	var lebarTersedia := maxf(ukuranViewport.x - 16.0, 64.0)
	var tinggiTersedia := maxf(ukuranViewport.y - MARGIN_ATAS_HUD - 12.0, 64.0)
	var zoomPas := minf(lebarTersedia / UKURAN_RUANG, tinggiTersedia / UKURAN_RUANG)
	_kamera.zoom = Vector2(zoomPas, zoomPas)
	# Geser kamera sedikit ke atas supaya kotak ruangan pas di bawah top HUD bar
	var offsetHudWorld := (MARGIN_ATAS_HUD * 0.5) / maxf(zoomPas, 0.01)
	_kamera.position = Vector2(UKURAN_RUANG * 0.5, UKURAN_RUANG * 0.5 - offsetHudWorld)


func _terapkanWarnaTema() -> void:
	if _lantaiRect != null:
		_lantaiRect.color = floor_color
		if _lantaiRect.material is ShaderMaterial:
			var mat := (_lantaiRect.material as ShaderMaterial).duplicate() as ShaderMaterial
			mat.set_shader_parameter("base_color", floor_color)
			_lantaiRect.material = mat
	if _visualDinding != null:
		for nama in ["NorthWall", "SouthWall", "WestWall", "EastWall"]:
			var dinding := _visualDinding.get_node_or_null(nama)
			if dinding is ColorRect:
				dinding.color = wall_color
		var trim := _visualDinding.get_node_or_null("InnerTrim")
		if trim != null:
			var warnaTrim := wall_color.lightened(0.16)
			for anak in trim.get_children():
				if anak is ColorRect:
					anak.color = warnaTrim
	var stripAksen := get_node_or_null("HUD/TopBar/AccentStripe")
	if stripAksen is ColorRect:
		stripAksen.color = accent_color


func _process(delta: float) -> void:
	if _lampuPemain != null and is_instance_valid(_lampuPemain):
		_waktuFlicker += delta
		var flicker := sin(_waktuFlicker * 7.3) * 0.045 + sin(_waktuFlicker * 13.7) * 0.025
		_lampuPemain.energy = player_light_energy + flicker
		_lampuPemain.texture_scale = player_light_scale + flicker * 0.35


func _physics_process(_delta: float) -> void:
	if _loreTerbuka or _inventoryTerbuka:
		_aturTargetAktif(null)
		return
	_cariInteractableTerdekat()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var tombol := event as InputEventKey
	if _loreTerbuka:
		if tombol.keycode in [KEY_E, KEY_SPACE, KEY_ESCAPE]:
			close_lore_modal()
			get_viewport().set_input_as_handled()
		return

	if _inventoryTerbuka:
		if tombol.keycode in [KEY_TAB, KEY_I, KEY_ESCAPE]:
			close_inventory_modal()
			get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_TAB, KEY_I]:
		open_inventory_modal()
		get_viewport().set_input_as_handled()
		return

	if tombol.keycode in [KEY_E, KEY_SPACE]:
		if _targetAktif != null and is_instance_valid(_targetAktif) and _targetAktif.is_interactable:
			_targetAktif.interact(_pemain, self)
			get_viewport().set_input_as_handled()


func _cariInteractableTerdekat() -> void:
	var daftarArea := _sensor.get_overlapping_areas()
	var terdekat: Interactable = null
	var jarakTerdekat := INF

	for area in daftarArea:
		if area is Interactable and area.is_interactable:
			var jarak := _pemain.global_position.distance_squared_to(area.global_position)
			if jarak < jarakTerdekat:
				jarakTerdekat = jarak
				terdekat = area

	_aturTargetAktif(terdekat)


func _aturTargetAktif(target: Interactable) -> void:
	if _targetAktif == target:
		return
	if _targetAktif != null and is_instance_valid(_targetAktif):
		_targetAktif.set_highlighted(false)
	_targetAktif = target
	if _targetAktif != null and is_instance_valid(_targetAktif):
		_targetAktif.set_highlighted(true)


func open_lore_modal(title: String, body: String) -> void:
	_loreTerbuka = true
	_pemain.bolehBergerak = false
	_labelJudulLore.text = title.to_upper()
	_labelIsiLore.text = body
	_overlayLore.visible = true


func close_lore_modal() -> void:
	_loreTerbuka = false
	_overlayLore.visible = false
	_pemain.bolehBergerak = true


func show_toast(message: String) -> void:
	_labelToast.text = message
	_panelToast.modulate.a = 1.0
	if _tweenToast != null and _tweenToast.is_running():
		_tweenToast.kill()
	_tweenToast = create_tween()
	_tweenToast.tween_interval(1.8)
	_tweenToast.tween_property(_panelToast, "modulate:a", 0.0, 0.45)


func _saatInventoryBerubah(_item: ItemData) -> void:
	_perbaruiLabelTas()


func _perbaruiLabelTas() -> void:
	_labelTas.text = tr("BAG: %d") % GameState.get_total_item_count()


func _siapkanInventoryUI() -> void:
	_inventoryUI = InventoryUI.new()
	_inventoryUI.name = "InventoryOverlay"
	$HUD.add_child(_inventoryUI)
	_inventoryUI.closed.connect(_saatInventoryTutup)
	_inventoryUI.item_dropped.connect(_jatuhkanItemKeLantai)
	_inventoryUI.status_message.connect(show_toast)


func _siapkanPencahayaan() -> void:
	if not is_dark_room:
		return
	var gelap := CanvasModulate.new()
	gelap.name = "RoomDarkness"
	gelap.color = ambient_darkness
	add_child(gelap)

	if _pemain != null:
		_lampuPemain = PointLight2D.new()
		_lampuPemain.name = "PlayerLantern"
		_lampuPemain.texture = _buatTeksturCahayaRadial(192)
		_lampuPemain.color = Color(1.0, 0.84, 0.56, 1.0)
		_lampuPemain.energy = player_light_energy
		_lampuPemain.texture_scale = player_light_scale
		_lampuPemain.blend_mode = Light2D.BLEND_MODE_ADD
		_pemain.add_child(_lampuPemain)


static func _buatTeksturCahayaRadial(ukuran: int = 160) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.72),
		Color(1.0, 1.0, 1.0, 0.22),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = ukuran
	tex.height = ukuran
	return tex


func _saatBadgeTasDiklik(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _loreTerbuka:
			return
		if _inventoryTerbuka:
			close_inventory_modal()
		else:
			open_inventory_modal()
		get_viewport().set_input_as_handled()


func open_inventory_modal() -> void:
	if _inventoryTerbuka or _loreTerbuka or _inventoryUI == null:
		return
	_inventoryTerbuka = true
	_pemain.bolehBergerak = false
	_inventoryUI.open_inventory()


func close_inventory_modal() -> void:
	if not _inventoryTerbuka or _inventoryUI == null:
		return
	_inventoryUI.close_inventory()


func _saatInventoryTutup() -> void:
	_inventoryTerbuka = false
	_pemain.bolehBergerak = true


func _jatuhkanItemKeLantai(item: ItemData) -> void:
	if item == null:
		return
	var wadah := get_node_or_null("Interactables")
	if wadah == null:
		wadah = self
	var sudut := randf_range(0.0, TAU)
	var offset := Vector2.from_angle(sudut) * randf_range(28.0, 44.0)
	var target_pos := Vector2(
		clampf(_pemain.global_position.x + offset.x, 44.0, 436.0),
		clampf(_pemain.global_position.y + offset.y, 44.0, 436.0)
	)
	var itemDunia: WorldItem = SCENE_WORLD_ITEM.instantiate()
	itemDunia.item_data = item
	itemDunia.persistence_key = ""
	wadah.add_child(itemDunia)
	itemDunia.launch_from_chest(_pemain.global_position + Vector2(0, -6), target_pos, 26.0, 0.28)
	show_toast(tr("Dropped %s") % item.display_name)
