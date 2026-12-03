extends CharacterBody2D
## Kontrol gerak pemain 2D (WASD) untuk ruangan eksplorasi dan Chance Room.
## Sprite top-down diambil dari karakter aktif (GameState.karakter_aktif) dan ikut berganti
## dengan animasi saat pemain ganti karakter.

@export var moveSpeed: float = 200.0

var boleh_bergerak: bool = true

const UKURAN_FRAME := Vector2i(24, 32)
const SKALA_SPRITE: float = 2.0
const ARAH: Array[String] = ["down", "up", "left", "right"]  # urutan baris di sheet
const DURASI_IDLE: Array[float] = [0.5, 0.5, 0.5, 0.12]
const DURASI_JALAN: float = 0.13
const DIR_FX: String = "res://assets/sprites/fx/"
const UKURAN_KEPULAN := Vector2i(64, 40)
const POS_KEPULAN := Vector2(0, -4)  # titik kaki di frame (32,30) pas di kaki sprite
const DURASI_KEPULAN: Array[float] = [50, 60, 60, 70, 70, 80, 90, 100]  # ms per frame

var _sprite: AnimatedSprite2D
var _arah: String = "down"
var _sedang_ganti: bool = false
var _tween_ganti: Tween = null


func _ready() -> void:
	for nama in ["Body", "PenandaArah"]:  # kotak placeholder lama
		var lama := get_node_or_null(nama)
		if lama is CanvasItem:
			lama.visible = false
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.scale = Vector2(SKALA_SPRITE, SKALA_SPRITE)
	_sprite.position = Vector2(0, -16)  # kaki sprite pas di bawah kotak tabrakan
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_pasang_karakter(GameState.karakter_aktif)
	GameState.karakter_berganti.connect(_saat_karakter_berganti)


func _exit_tree() -> void:
	if GameState.karakter_berganti.is_connected(_saat_karakter_berganti):
		GameState.karakter_berganti.disconnect(_saat_karakter_berganti)


func _physics_process(_delta: float) -> void:
	if not boleh_bergerak or _sedang_ganti:
		velocity = Vector2.ZERO
		_perbarui_animasi()
		return
	var arah_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = arah_input * moveSpeed
	move_and_slide()
	_perbarui_animasi()


func _perbarui_animasi() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var jalan := velocity.length() > 1.0
	if jalan:
		if absf(velocity.x) > absf(velocity.y):
			_arah = "right" if velocity.x > 0.0 else "left"
		else:
			_arah = "down" if velocity.y > 0.0 else "up"
	var anim := ("walk_" if jalan else "idle_") + _arah
	if _sprite.animation != anim:
		_sprite.play(anim)


static func buat_frames(path_sheet: String) -> SpriteFrames:
	return OverworldUtil.buat_frames_karakter(path_sheet)


func _pasang_karakter(id_karakter: String) -> void:
	var data: Dictionary = GameState.DATA_KARAKTER.get(id_karakter, GameState.DATA_KARAKTER[GameState.KARAKTER_AWAL])
	_sprite.sprite_frames = buat_frames(data["sheet"])
	_sprite.play("idle_" + _arah)


func _saat_karakter_berganti(id_karakter: String) -> void:
	mainkan_animasi_ganti(id_karakter)


## Animasi ganti karakter: kilat putih + gepeng, sprite berputar pipih, ganti, lalu memantul balik
## dengan kepulan debu pixel art.
func mainkan_animasi_ganti(id_karakter: String) -> void:
	if _sprite == null:
		return
	if _tween_ganti != null and _tween_ganti.is_running():
		_tween_ganti.kill()
	_sedang_ganti = true
	var skala := Vector2(SKALA_SPRITE, SKALA_SPRITE)
	_sprite.scale = skala
	_sprite.self_modulate = Color.WHITE
	_tween_ganti = create_tween()
	_tween_ganti.tween_property(_sprite, "self_modulate", Color(3, 3, 3, 1), 0.06)
	_tween_ganti.parallel().tween_property(_sprite, "scale", Vector2(skala.x * 1.25, skala.y * 0.75), 0.06)
	_tween_ganti.tween_property(_sprite, "scale", Vector2(0.0, skala.y * 1.15), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween_ganti.tween_callback(func() -> void:
		_pasang_karakter(id_karakter)
		_kepulan())
	_tween_ganti.tween_property(_sprite, "scale", Vector2(skala.x * 1.2, skala.y * 0.85), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween_ganti.tween_property(_sprite, "scale", skala, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_ganti.parallel().tween_property(_sprite, "self_modulate", Color(1, 1, 1, 1), 0.22)
	_tween_ganti.tween_callback(func() -> void: _sedang_ganti = false)


## Kepulan debu pixel art di lantai (assets/sprites/fx). Layer belakang digambar di belakang
## sprite pemain, layer depan menutupi kaki.
func _kepulan() -> void:
	for depan in [false, true]:
		var fx := AnimatedSprite2D.new()
		fx.sprite_frames = _frames_kepulan(DIR_FX + ("poof_front_sheet.png" if depan else "poof_back_sheet.png"))
		fx.scale = Vector2(SKALA_SPRITE, SKALA_SPRITE)
		fx.position = POS_KEPULAN
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(fx)
		if not depan:
			move_child(fx, _sprite.get_index())
		fx.animation_finished.connect(fx.queue_free)
		fx.play("poof")


static func _frames_kepulan(path_sheet: String) -> SpriteFrames:
	var sheet: Texture2D = load(path_sheet)
	var frames := SpriteFrames.new()
	frames.add_animation("poof")
	frames.set_animation_loop("poof", false)
	frames.set_animation_speed("poof", 100.0)
	for i in DURASI_KEPULAN.size():
		var potong := AtlasTexture.new()
		potong.atlas = sheet
		potong.region = Rect2(i * UKURAN_KEPULAN.x, 0, UKURAN_KEPULAN.x, UKURAN_KEPULAN.y)
		frames.add_frame("poof", potong, DURASI_KEPULAN[i] / 10.0)
	return frames
