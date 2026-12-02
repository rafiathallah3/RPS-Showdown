class_name WorldItem
extends Interactable
## Item yang jatuh di dunia/ruangan dan bisa diambil pemain ke inventory GameState.

@export var item_data: ItemData
@export var persistence_key: String = ""

var _sedangTerbang: bool = false
var _waktuMelayang: float = 0.0
var _posisiDasarY: float = 0.0

@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _cahayaRarity: ColorRect = $Visual/RarityGlow
@onready var _bayangan: ColorRect = $Shadow
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	super._ready()
	if persistence_key != "" and GameState.is_item_collected(persistence_key):
		queue_free()
		return
	_perbaruiVisual()
	_posisiDasarY = _visual.position.y


func _process(delta: float) -> void:
	if not _sedangTerbang and is_interactable:
		_waktuMelayang += delta * 3.5
		_visual.position.y = _posisiDasarY + sin(_waktuMelayang) * 2.5


func _perbaruiVisual() -> void:
	if item_data != null:
		prompt_text = tr("Grab %s") % item_data.display_name
		if item_data.icon != null:
			_sprite.texture = item_data.icon
			var ukuranTekstur := item_data.icon.get_size()
			var sisiTerbesar := maxf(ukuranTekstur.x, ukuranTekstur.y)
			if sisiTerbesar > 0.0:
				var faktorSkala := 28.0 / sisiTerbesar
				_sprite.scale = Vector2(faktorSkala, faktorSkala)
		var warnaTier := Color(0.85, 0.85, 0.85, 0.35)
		if item_data.tier != null:
			warnaTier = item_data.tier.color
			warnaTier.a = 0.35
		_cahayaRarity.color = warnaTier
	else:
		prompt_text = "Grab Item"


func launch_from_chest(start_pos: Vector2, target_pos: Vector2, arc_height: float = 42.0, duration: float = 0.42) -> void:
	global_position = start_pos
	is_interactable = false
	_sedangTerbang = true
	set_highlighted(false)

	var tween := create_tween()
	tween.tween_method(
		func(t: float) -> void:
			global_position = start_pos.lerp(target_pos, t)
			var lengkung := 4.0 * arc_height * t * (1.0 - t)
			_visual.position.y = -lengkung
			var skalaBayangan := clampf(1.0 - (lengkung / (arc_height * 1.6)), 0.45, 1.0)
			_bayangan.scale = Vector2(skalaBayangan, skalaBayangan),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Pantulan kecil saat mendarat di lantai
	var tinggiPantulan := arc_height * 0.24
	tween.tween_method(
		func(t: float) -> void:
			var lengkung := 4.0 * tinggiPantulan * t * (1.0 - t)
			_visual.position.y = -lengkung,
		0.0, 1.0, 0.16
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_callback(func() -> void:
		_visual.position.y = 0.0
		_bayangan.scale = Vector2.ONE
		_sedangTerbang = false
		is_interactable = true
	)


func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable or _sedangTerbang:
		return
	if persistence_key != "":
		GameState.mark_item_collected(persistence_key)
	if item_data != null:
		GameState.add_item(item_data)
		if room != null and room.has_method("show_toast"):
			var teksTier := " [%s]" % item_data.get_tier_name() if item_data.tier != null else ""
			room.show_toast(tr("Picked up %s%s") % [item_data.display_name, teksTier])
	queue_free()
