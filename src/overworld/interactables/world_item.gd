class_name WorldItem
extends Interactable

@export var item_data: ItemData
@export var persistence_key: String = ""

var _is_launching: bool = false
var _bob_time: float = 0.0
var _base_sprite_y: float = 0.0

@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _glow: ColorRect = $Visual/RarityGlow
@onready var _shadow: ColorRect = $Shadow
@onready var _visual: Node2D = $Visual

func _ready() -> void:
	super._ready()
	if persistence_key != "" and GameState.is_item_collected(persistence_key):
		queue_free()
		return
	_refresh_visuals()
	_base_sprite_y = _visual.position.y

func _process(delta: float) -> void:
	if not _is_launching and is_interactable:
		_bob_time += delta * 3.5
		_visual.position.y = _base_sprite_y + sin(_bob_time) * 2.5

func _refresh_visuals() -> void:
	if item_data != null:
		prompt_text = "Grab %s" % item_data.display_name
		if item_data.icon != null:
			_sprite.texture = item_data.icon
			var tex_size := item_data.icon.get_size()
			var max_dim := maxf(tex_size.x, tex_size.y)
			if max_dim > 0.0:
				var scale_factor := 28.0 / max_dim
				_sprite.scale = Vector2(scale_factor, scale_factor)
		var tier_color := Color(0.85, 0.85, 0.85, 0.35)
		if item_data.tier != null:
			tier_color = item_data.tier.color
			tier_color.a = 0.35
		_glow.color = tier_color
	else:
		prompt_text = "Grab Item"

func launch_from_chest(start_pos: Vector2, target_pos: Vector2, arc_height: float = 42.0, duration: float = 0.42) -> void:
	global_position = start_pos
	is_interactable = false
	_is_launching = true
	set_highlighted(false)

	var tween := create_tween()
	tween.tween_method(
		func(t: float) -> void:
			global_position = start_pos.lerp(target_pos, t)
			var arc := 4.0 * arc_height * t * (1.0 - t)
			_visual.position.y = -arc
			var shadow_scale := clampf(1.0 - (arc / (arc_height * 1.6)), 0.45, 1.0)
			_shadow.scale = Vector2(shadow_scale, shadow_scale),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Small Apex-style landing bounce
	var bounce_height := arc_height * 0.24
	tween.tween_method(
		func(t: float) -> void:
			var arc := 4.0 * bounce_height * t * (1.0 - t)
			_visual.position.y = -arc,
		0.0, 1.0, 0.16
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_callback(func() -> void:
		_visual.position.y = 0.0
		_shadow.scale = Vector2.ONE
		_is_launching = false
		is_interactable = true
	)

func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable or _is_launching:
		return
	if persistence_key != "":
		GameState.mark_item_collected(persistence_key)
	if item_data != null:
		GameState.add_item(item_data)
		if room != null and room.has_method("show_toast"):
			var tier_str := " [%s]" % item_data.get_tier_name() if item_data.tier != null else ""
			room.show_toast("Picked up %s%s" % [item_data.display_name, tier_str])
	queue_free()
