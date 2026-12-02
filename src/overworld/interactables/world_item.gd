class_name WorldItem
extends Interactable
## Item yang jatuh di dunia/ruangan dan bisa diambil pemain ke inventory GameState.

const SHADER_HALO: Shader = preload("res://shaders/rarity_halo.gdshader")

@export var item_data: ItemData
@export var persistence_key: String = ""

var _sedangTerbang: bool = false
var _waktuMelayang: float = 0.0
var _posisiDasarY: float = 0.0
var _animTimer: float = 0.0
var _hasIdleSheet: bool = false
var _tierColor: Color = Color(0.85, 0.85, 0.85, 1.0)
var _auraBaseAlpha: float = 0.32
var _auraPulseAmp: float = 0.14
var _auraPulseSpeed: float = 1.6
var _lightBaseEnergy: float = 0.45
var _lampuRarity: PointLight2D = null
var _partikelRarity: CPUParticles2D = null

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
	_waktuMelayang = randf_range(0.0, TAU)


func _process(delta: float) -> void:
	if _hasIdleSheet and item_data != null and item_data.idle_frames > 1:
		_animTimer += delta * maxf(item_data.idle_fps, 1.0)
		if _animTimer >= 1.0:
			var steps := int(_animTimer)
			_animTimer -= float(steps)
			_sprite.frame = (_sprite.frame + steps) % item_data.idle_frames

	if not _sedangTerbang and is_interactable:
		_waktuMelayang += delta * 3.5
		var bob := sin(_waktuMelayang) * 2.5
		_visual.position.y = round(_posisiDasarY + bob)
		var shadow_sx := clampf(1.0 - bob * 0.05, 0.82, 1.12)
		_bayangan.scale = Vector2(shadow_sx, 1.0)

		if _lampuRarity != null and is_instance_valid(_lampuRarity):
			var pulse := 0.5 + 0.5 * sin(_waktuMelayang * _auraPulseSpeed)
			_lampuRarity.energy = _lightBaseEnergy + pulse * (_lightBaseEnergy * 0.35)


func _perbaruiVisual() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hasIdleSheet = false
	_sprite.hframes = 1
	_sprite.vframes = 1
	_sprite.frame = 0

	if item_data != null:
		prompt_text = tr("Grab %s") % item_data.display_name
		var frame_size := Vector2.ZERO
		if item_data.idle_sheet != null and item_data.idle_frames > 1:
			_hasIdleSheet = true
			_sprite.texture = item_data.idle_sheet
			_sprite.hframes = item_data.idle_frames
			_sprite.frame = randi() % item_data.idle_frames
			var sheet_size := item_data.idle_sheet.get_size()
			frame_size = Vector2(sheet_size.x / float(item_data.idle_frames), sheet_size.y)
		elif item_data.icon != null:
			_sprite.texture = item_data.icon
			frame_size = item_data.icon.get_size()

		var sisiTerbesar := maxf(frame_size.x, frame_size.y)
		if sisiTerbesar > 0.0:
			var faktorSkala := 28.0 / sisiTerbesar
			_sprite.scale = Vector2(faktorSkala, faktorSkala)

		var rank := 10
		if item_data.tier != null:
			_tierColor = item_data.tier.color
			rank = item_data.tier.rank
		else:
			_tierColor = Color(0.85, 0.85, 0.85, 1.0)

		# Scale aura, sparkles, and point light by rarity tier
		var light_scale := 0.55
		var sparkle_amount := 4
		if rank >= 40: # Legendary
			_auraBaseAlpha = 0.62
			_auraPulseAmp = 0.24
			_auraPulseSpeed = 2.6
			_lightBaseEnergy = 1.05
			light_scale = 0.95
			sparkle_amount = 10
		elif rank >= 30: # Epic
			_auraBaseAlpha = 0.52
			_auraPulseAmp = 0.20
			_auraPulseSpeed = 2.2
			_lightBaseEnergy = 0.85
			light_scale = 0.82
			sparkle_amount = 8
		elif rank >= 20: # Rare
			_auraBaseAlpha = 0.44
			_auraPulseAmp = 0.16
			_auraPulseSpeed = 1.8
			_lightBaseEnergy = 0.68
			light_scale = 0.70
			sparkle_amount = 6
		else: # Common
			_auraBaseAlpha = 0.28
			_auraPulseAmp = 0.10
			_auraPulseSpeed = 1.4
			_lightBaseEnergy = 0.42
			light_scale = 0.52
			sparkle_amount = 3

		_terapkanHaloRarity()
		_terapkanPartikelRarity(sparkle_amount)
		_terapkanLampuRarity(light_scale)
	else:
		prompt_text = "Grab Item"


func _terapkanHaloRarity() -> void:
	_cahayaRarity.offset_left = -22.0
	_cahayaRarity.offset_top = -22.0
	_cahayaRarity.offset_right = 22.0
	_cahayaRarity.offset_bottom = 22.0
	_cahayaRarity.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_HALO
	mat.set_shader_parameter("halo_color", _tierColor)
	mat.set_shader_parameter("base_alpha", _auraBaseAlpha)
	mat.set_shader_parameter("pulse_amp", _auraPulseAmp)
	mat.set_shader_parameter("pulse_speed", _auraPulseSpeed)
	_cahayaRarity.material = mat


func _terapkanPartikelRarity(jumlah: int) -> void:
	if _partikelRarity != null and is_instance_valid(_partikelRarity):
		_partikelRarity.queue_free()
	_partikelRarity = CPUParticles2D.new()
	_partikelRarity.name = "RaritySparkles"
	_partikelRarity.amount = jumlah
	_partikelRarity.lifetime = 0.95
	_partikelRarity.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_partikelRarity.emission_rect_extents = Vector2(11.0, 5.0)
	_partikelRarity.position = Vector2(0.0, 6.0)
	_partikelRarity.direction = Vector2(0.0, -1.0)
	_partikelRarity.spread = 22.0
	_partikelRarity.gravity = Vector2.ZERO
	_partikelRarity.initial_velocity_min = 10.0
	_partikelRarity.initial_velocity_max = 22.0
	_partikelRarity.scale_amount_min = 1.5
	_partikelRarity.scale_amount_max = 2.5
	var grad := Gradient.new()
	var bright := _tierColor.lightened(0.35)
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([
		Color(bright.r, bright.g, bright.b, 0.0),
		Color(bright.r, bright.g, bright.b, 0.95),
		Color(_tierColor.r, _tierColor.g, _tierColor.b, 0.0),
	])
	_partikelRarity.color_ramp = grad
	_visual.add_child(_partikelRarity)


func _terapkanLampuRarity(skala: float) -> void:
	if _lampuRarity != null and is_instance_valid(_lampuRarity):
		_lampuRarity.queue_free()
	_lampuRarity = PointLight2D.new()
	_lampuRarity.name = "RarityLight"
	_lampuRarity.texture = SquareRoomBase._buatTeksturCahayaRadial(128)
	_lampuRarity.color = _tierColor.lightened(0.2)
	_lampuRarity.energy = _lightBaseEnergy
	_lampuRarity.texture_scale = skala
	_lampuRarity.blend_mode = Light2D.BLEND_MODE_ADD
	_visual.add_child(_lampuRarity)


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
	if item_data != null:
		if not GameState.add_item(item_data):
			if room != null and room.has_method("show_toast"):
				room.show_toast(tr("STASH FULL"))
			return
		if persistence_key != "":
			GameState.mark_item_collected(persistence_key)
		if room != null and room.has_method("show_toast"):
			var teksTier := " [%s]" % item_data.get_tier_name() if item_data.tier != null else ""
			room.show_toast(tr("Picked up %s%s") % [item_data.display_name, teksTier])
	elif persistence_key != "":
		GameState.mark_item_collected(persistence_key)
	queue_free()
