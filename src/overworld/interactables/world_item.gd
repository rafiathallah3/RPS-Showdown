class_name WorldItem
extends Interactable
## Item yang jatuh di dunia/ruangan dan bisa diambil pemain ke inventory GameState.

const SHADER_HALO: Shader = preload("res://shaders/rarity_halo.gdshader")
static var _cache_halo_mat: Dictionary = {}
static var _cache_grad: Dictionary = {}

@export var item_data: ItemData
@export var persistence_key: String = ""

var _sedang_terbang: bool = false
var _waktu_melayang: float = 0.0
var _posisi_dasar_y: float = 0.0
var _timer_anim: float = 0.0
var _punya_idle_sheet: bool = false
var _warna_tier: Color = Color(0.85, 0.85, 0.85, 1.0)
var _alpha_aura_dasar: float = 0.32
var _amplitudo_denyut_aura: float = 0.14
var _kecepatan_denyut_aura: float = 1.6
var _energi_lampu_dasar: float = 0.45
var _lampu_rarity: PointLight2D = null
var _partikel_rarity: CPUParticles2D = null
var _tween_luncur: Tween = null

@onready var _sprite: Sprite2D = $Visual/Sprite
@onready var _cahaya_rarity: ColorRect = $Visual/RarityGlow
@onready var _bayangan: ColorRect = $Shadow
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	super._ready()
	if persistence_key != "" and GameState.apakah_item_terambil(persistence_key):
		queue_free()
		return
	_perbarui_visual()
	_posisi_dasar_y = _visual.position.y
	_waktu_melayang = randf_range(0.0, TAU)


func _process(delta: float) -> void:
	if _punya_idle_sheet and item_data != null and item_data.idle_frames > 1:
		_timer_anim += delta * maxf(item_data.idle_fps, 1.0)
		if _timer_anim >= 1.0:
			var langkah := int(_timer_anim)
			_timer_anim -= float(langkah)
			_sprite.frame = (_sprite.frame + langkah) % item_data.idle_frames

	if not _sedang_terbang and is_interactable:
		_waktu_melayang += delta * 3.5
		var bob := sin(_waktu_melayang) * 2.5
		_visual.position.y = round(_posisi_dasar_y + bob)
		var skala_bayangan_x := clampf(1.0 - bob * 0.05, 0.82, 1.12)
		_bayangan.scale = Vector2(skala_bayangan_x, 1.0)

		if _lampu_rarity != null and is_instance_valid(_lampu_rarity):
			var denyut := 0.5 + 0.5 * sin(_waktu_melayang * _kecepatan_denyut_aura)
			_lampu_rarity.energy = _energi_lampu_dasar + denyut * (_energi_lampu_dasar * 0.35)


func _perbarui_visual() -> void:
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_punya_idle_sheet = false
	_sprite.hframes = 1
	_sprite.vframes = 1
	_sprite.frame = 0

	if item_data != null:
		prompt_text = tr("Grab %s") % item_data.display_name
		var ukuran_frame := Vector2.ZERO
		if item_data.idle_sheet != null and item_data.idle_frames > 1:
			_punya_idle_sheet = true
			_sprite.texture = item_data.idle_sheet
			_sprite.hframes = item_data.idle_frames
			_sprite.frame = randi() % item_data.idle_frames
			var ukuran_sheet := item_data.idle_sheet.get_size()
			ukuran_frame = Vector2(ukuran_sheet.x / float(item_data.idle_frames), ukuran_sheet.y)
		elif item_data.icon != null:
			_sprite.texture = item_data.icon
			ukuran_frame = item_data.icon.get_size()

		var sisi_terbesar := maxf(ukuran_frame.x, ukuran_frame.y)
		if sisi_terbesar > 0.0:
			var faktor_skala := 28.0 / sisi_terbesar
			_sprite.scale = Vector2(faktor_skala, faktor_skala)

		var rank := 10
		if item_data.tier != null:
			_warna_tier = item_data.tier.color
			rank = item_data.tier.rank
		else:
			_warna_tier = Color(0.85, 0.85, 0.85, 1.0)

		# Skala aura, partikel, dan cahaya sesuai tier rarity
		var skala_lampu := 0.55
		var jumlah_kilau := 4
		if rank >= 40:  # Legendary
			_alpha_aura_dasar = 0.62
			_amplitudo_denyut_aura = 0.24
			_kecepatan_denyut_aura = 2.6
			_energi_lampu_dasar = 1.05
			skala_lampu = 0.95
			jumlah_kilau = 10
		elif rank >= 30:  # Epic
			_alpha_aura_dasar = 0.52
			_amplitudo_denyut_aura = 0.20
			_kecepatan_denyut_aura = 2.2
			_energi_lampu_dasar = 0.85
			skala_lampu = 0.82
			jumlah_kilau = 8
		elif rank >= 20:  # Rare
			_alpha_aura_dasar = 0.44
			_amplitudo_denyut_aura = 0.16
			_kecepatan_denyut_aura = 1.8
			_energi_lampu_dasar = 0.68
			skala_lampu = 0.70
			jumlah_kilau = 6
		else:  # Common
			_alpha_aura_dasar = 0.28
			_amplitudo_denyut_aura = 0.10
			_kecepatan_denyut_aura = 1.4
			_energi_lampu_dasar = 0.42
			skala_lampu = 0.52
			jumlah_kilau = 3

		_terapkan_halo_rarity()
		_terapkan_partikel_rarity(jumlah_kilau)
		_terapkan_lampu_rarity(skala_lampu)
	else:
		prompt_text = "Grab Item"


func _terapkan_halo_rarity() -> void:
	_cahaya_rarity.offset_left = -22.0
	_cahaya_rarity.offset_top = -22.0
	_cahaya_rarity.offset_right = 22.0
	_cahaya_rarity.offset_bottom = 22.0
	_cahaya_rarity.color = Color.WHITE
	var kunci := "%s|%.2f|%.2f|%.2f" % [_warna_tier.to_html(true), _alpha_aura_dasar, _amplitudo_denyut_aura, _kecepatan_denyut_aura]
	var mat: ShaderMaterial = _cache_halo_mat.get(kunci, null)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = SHADER_HALO
		mat.set_shader_parameter("halo_color", _warna_tier)
		mat.set_shader_parameter("base_alpha", _alpha_aura_dasar)
		mat.set_shader_parameter("pulse_amp", _amplitudo_denyut_aura)
		mat.set_shader_parameter("pulse_speed", _kecepatan_denyut_aura)
		_cache_halo_mat[kunci] = mat
	_cahaya_rarity.material = mat


func _terapkan_partikel_rarity(jumlah: int) -> void:
	if _partikel_rarity != null and is_instance_valid(_partikel_rarity):
		_partikel_rarity.queue_free()
	_partikel_rarity = CPUParticles2D.new()
	_partikel_rarity.name = "RaritySparkles"
	_partikel_rarity.amount = jumlah
	_partikel_rarity.lifetime = 0.95
	_partikel_rarity.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_partikel_rarity.emission_rect_extents = Vector2(11.0, 5.0)
	_partikel_rarity.position = Vector2(0.0, 6.0)
	_partikel_rarity.direction = Vector2(0.0, -1.0)
	_partikel_rarity.spread = 22.0
	_partikel_rarity.gravity = Vector2.ZERO
	_partikel_rarity.initial_velocity_min = 10.0
	_partikel_rarity.initial_velocity_max = 22.0
	_partikel_rarity.scale_amount_min = 1.5
	_partikel_rarity.scale_amount_max = 2.5
	var kunci_grad := _warna_tier.to_html(true)
	var grad: Gradient = _cache_grad.get(kunci_grad, null)
	if grad == null:
		grad = Gradient.new()
		var terang := _warna_tier.lightened(0.35)
		grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		grad.colors = PackedColorArray([
			Color(terang.r, terang.g, terang.b, 0.0),
			Color(terang.r, terang.g, terang.b, 0.95),
			Color(_warna_tier.r, _warna_tier.g, _warna_tier.b, 0.0),
		])
		_cache_grad[kunci_grad] = grad
	_partikel_rarity.color_ramp = grad
	_visual.add_child(_partikel_rarity)


func _terapkan_lampu_rarity(skala: float) -> void:
	if _lampu_rarity != null and is_instance_valid(_lampu_rarity):
		_lampu_rarity.queue_free()
		_lampu_rarity = null
	var ruang := get_tree().current_scene
	if ruang == null or not bool(ruang.get("is_dark_room")):
		return
	_lampu_rarity = PointLight2D.new()
	_lampu_rarity.name = "RarityLight"
	_lampu_rarity.texture = OverworldUtil.buat_tekstur_cahaya_radial(128)
	_lampu_rarity.color = _warna_tier.lightened(0.2)
	_lampu_rarity.energy = _energi_lampu_dasar
	_lampu_rarity.texture_scale = skala
	_lampu_rarity.blend_mode = Light2D.BLEND_MODE_ADD
	_visual.add_child(_lampu_rarity)


func luncurkan_dari_peti(pos_awal: Vector2, pos_target: Vector2, tinggi_lengkung: float = 42.0, durasi: float = 0.42) -> void:
	if _tween_luncur != null and _tween_luncur.is_running():
		_tween_luncur.kill()
	global_position = pos_awal
	is_interactable = false
	_sedang_terbang = true
	set_highlighted(false)

	var tinggi_aman := maxf(tinggi_lengkung, 1.0)
	_tween_luncur = create_tween()
	_tween_luncur.tween_method(
		func(t: float) -> void:
			global_position = pos_awal.lerp(pos_target, t)
			var lengkung := 4.0 * tinggi_lengkung * t * (1.0 - t)
			_visual.position.y = -lengkung
			var skala_bayangan := clampf(1.0 - (lengkung / (tinggi_aman * 1.6)), 0.45, 1.0)
			_bayangan.scale = Vector2(skala_bayangan, skala_bayangan),
		0.0, 1.0, durasi
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Pantulan kecil saat mendarat di lantai
	var tinggi_pantulan := tinggi_lengkung * 0.24
	_tween_luncur.tween_method(
		func(t: float) -> void:
			var lengkung := 4.0 * tinggi_pantulan * t * (1.0 - t)
			_visual.position.y = -lengkung,
		0.0, 1.0, 0.16
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_tween_luncur.tween_callback(func() -> void:
		_visual.position.y = 0.0
		_bayangan.scale = Vector2.ONE
		_sedang_terbang = false
		is_interactable = true
	)


func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable or _sedang_terbang:
		return
	if item_data != null:
		if not GameState.tambah_item(item_data):
			if room != null and room.has_method("tampilkan_toast"):
				room.tampilkan_toast(tr("STASH FULL"))
			return
		Sfx.mainkan("item_ambil")
		if persistence_key != "":
			GameState.tandai_item_terambil(persistence_key)
		if room != null and room.has_method("tampilkan_toast"):
			var teks_tier := " [%s]" % item_data.get_tier_name() if item_data.tier != null else ""
			room.tampilkan_toast(tr("Picked up %s%s") % [item_data.display_name, teks_tier])
	elif persistence_key != "":
		GameState.tandai_item_terambil(persistence_key)
	queue_free()
