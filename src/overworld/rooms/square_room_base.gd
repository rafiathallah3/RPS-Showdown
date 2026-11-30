class_name SquareRoomBase
extends Node2D

@export var room_id: String = "square_room"
@export var room_title: String = "Square Room"
@export var floor_color: Color = Color(0.18, 0.2, 0.24, 1.0)
@export var wall_color: Color = Color(0.1, 0.11, 0.14, 1.0)

var _active_target: Interactable = null
var _lore_open: bool = false
var _toast_tween: Tween = null

const ROOM_SIZE: float = 480.0
const HUD_TOP_MARGIN: float = 40.0

@onready var _player: CharacterBody2D = $Player
@onready var _sensor: Area2D = $Player/InteractionSensor
@onready var _camera: Camera2D = $RoomCamera
@onready var _floor_rect: ColorRect = $Floor
@onready var _wall_visuals: Node2D = $WallVisuals
@onready var _title_label: Label = $HUD/TopBar/TitleLabel
@onready var _bag_label: Label = $HUD/TopBar/BagLabel
@onready var _toast_label: Label = $HUD/ToastLabel
@onready var _lore_overlay: Control = $HUD/LoreOverlay
@onready var _lore_title_label: Label = $HUD/LoreOverlay/Panel/VBox/LoreTitle
@onready var _lore_body_label: Label = $HUD/LoreOverlay/Panel/VBox/LoreBody

func _ready() -> void:
	_apply_theme_colors()
	_title_label.text = "%s  |  WASD: Move  |  E / Space: Interact" % room_title
	_toast_label.modulate.a = 0.0
	_lore_overlay.visible = false
	_update_bag_label()
	_fit_camera_to_room()
	get_viewport().size_changed.connect(_fit_camera_to_room)
	GameState.inventory_changed.connect(_on_inventory_changed)

func _exit_tree() -> void:
	if GameState.inventory_changed.is_connected(_on_inventory_changed):
		GameState.inventory_changed.disconnect(_on_inventory_changed)

func _fit_camera_to_room() -> void:
	if _camera == null:
		return
	var vp_size := get_viewport_rect().size
	var avail_w := maxf(vp_size.x - 16.0, 64.0)
	var avail_h := maxf(vp_size.y - HUD_TOP_MARGIN - 12.0, 64.0)
	var fit_zoom := minf(avail_w / ROOM_SIZE, avail_h / ROOM_SIZE)
	_camera.zoom = Vector2(fit_zoom, fit_zoom)
	# Shift camera slightly upward in world space so the square sits cleanly below the top HUD bar
	var hud_world_offset := (HUD_TOP_MARGIN * 0.5) / maxf(fit_zoom, 0.01)
	_camera.position = Vector2(ROOM_SIZE * 0.5, ROOM_SIZE * 0.5 - hud_world_offset)

func _apply_theme_colors() -> void:
	if _floor_rect != null:
		_floor_rect.color = floor_color
	if _wall_visuals != null:
		for child in _wall_visuals.get_children():
			if child is ColorRect:
				child.color = wall_color

func _physics_process(_delta: float) -> void:
	if _lore_open:
		_set_active_target(null)
		return
	_update_closest_interactable()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var key_event := event as InputEventKey
	if _lore_open:
		if key_event.keycode in [KEY_E, KEY_SPACE, KEY_ESCAPE]:
			close_lore_modal()
			get_viewport().set_input_as_handled()
		return

	if key_event.keycode in [KEY_E, KEY_SPACE]:
		if _active_target != null and is_instance_valid(_active_target) and _active_target.is_interactable:
			_active_target.interact(_player, self)
			get_viewport().set_input_as_handled()

func _update_closest_interactable() -> void:
	var areas := _sensor.get_overlapping_areas()
	var closest: Interactable = null
	var closest_dist := INF

	for area in areas:
		if area is Interactable and area.is_interactable:
			var dist := _player.global_position.distance_squared_to(area.global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest = area

	_set_active_target(closest)

func _set_active_target(target: Interactable) -> void:
	if _active_target == target:
		return
	if _active_target != null and is_instance_valid(_active_target):
		_active_target.set_highlighted(false)
	_active_target = target
	if _active_target != null and is_instance_valid(_active_target):
		_active_target.set_highlighted(true)

func open_lore_modal(title: String, body: String) -> void:
	_lore_open = true
	_player.bolehBergerak = false
	_lore_title_label.text = title
	_lore_body_label.text = body
	_lore_overlay.visible = true

func close_lore_modal() -> void:
	_lore_open = false
	_lore_overlay.visible = false
	_player.bolehBergerak = true

func show_toast(message: String) -> void:
	_toast_label.text = message
	_toast_label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_running():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.45)

func _on_inventory_changed(_item: ItemData) -> void:
	_update_bag_label()

func _update_bag_label() -> void:
	_bag_label.text = "Bag: %d" % GameState.inventory.size()
