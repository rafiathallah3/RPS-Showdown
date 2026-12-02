extends CharacterBody2D
## Kontrol gerak pemain 2D (WASD) untuk ruangan eksplorasi dan Chance Room.
## Sprite top-down diambil dari karakter aktif (GameState.karakterAktif) dan ikut berganti
## dengan animasi saat pemain ganti karakter.

@export var moveSpeed: float = 200.0

var bolehBergerak: bool = true

const UKURAN_FRAME := Vector2i(24, 32)
const SKALA_SPRITE: float = 2.0
const ARAH: Array[String] = ["down", "up", "left", "right"]   # urutan baris di sheet
const DURASI_IDLE: Array[float] = [0.5, 0.5, 0.5, 0.12]
const DURASI_JALAN: float = 0.13
const DIR_FX: String = "res://assets/sprites/fx/"
const UKURAN_KEPULAN := Vector2i(64, 40)
const POS_KEPULAN := Vector2(0, -4)   # titik kaki di frame (32,30) pas di kaki sprite
const DURASI_KEPULAN: Array[float] = [50, 60, 60, 70, 70, 80, 90, 100]   # ms per frame

var _sprite: AnimatedSprite2D
var _arah: String = "down"
var _sedangGanti: bool = false


func _ready() -> void:
	for nama in ["Body", "PenandaArah"]:   # kotak placeholder lama
		var lama := get_node_or_null(nama)
		if lama is CanvasItem:
			lama.visible = false
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.scale = Vector2(SKALA_SPRITE, SKALA_SPRITE)
	_sprite.position = Vector2(0, -16)   # kaki sprite pas di bawah kotak tabrakan
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_pasangKarakter(GameState.karakterAktif)
	GameState.karakter_berganti.connect(_saatKarakterBerganti)


func _exit_tree() -> void:
	if GameState.karakter_berganti.is_connected(_saatKarakterBerganti):
		GameState.karakter_berganti.disconnect(_saatKarakterBerganti)


func _physics_process(_delta: float) -> void:
	if not bolehBergerak or _sedangGanti:
		velocity = Vector2.ZERO
		move_and_slide()
		_perbaruiAnimasi()
		return
	var arahInput := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = arahInput * moveSpeed
	move_and_slide()
	_perbaruiAnimasi()


func _perbaruiAnimasi() -> void:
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


static func buatFrames(pathSheet: String) -> SpriteFrames:
	var sheet: Texture2D = load(pathSheet)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for baris in ARAH.size():
		for jenis in ["idle", "walk"]:
			var nama: String = "%s_%s" % [jenis, ARAH[baris]]
			frames.add_animation(nama)
			frames.set_animation_loop(nama, true)
			frames.set_animation_speed(nama, 1.0)
			for k in 4:
				var potong := AtlasTexture.new()
				potong.atlas = sheet
				var kolom: int = k + (4 if jenis == "walk" else 0)
				potong.region = Rect2(kolom * UKURAN_FRAME.x, baris * UKURAN_FRAME.y, UKURAN_FRAME.x, UKURAN_FRAME.y)
				frames.add_frame(nama, potong, DURASI_IDLE[k] if jenis == "idle" else DURASI_JALAN)
	return frames


func _pasangKarakter(idKarakter: String) -> void:
	var data: Dictionary = GameState.DATA_KARAKTER.get(idKarakter, GameState.DATA_KARAKTER[GameState.KARAKTER_AWAL])
	_sprite.sprite_frames = buatFrames(data["sheet"])
	_sprite.play("idle_" + _arah)


func _saatKarakterBerganti(idKarakter: String) -> void:
	mainkanAnimasiGanti(idKarakter)


## Animasi ganti karakter: kilat putih + gepeng, sprite berputar pipih, ganti, lalu memantul balik
## dengan kepulan debu pixel art.
func mainkanAnimasiGanti(idKarakter: String) -> void:
	if _sprite == null:
		return
	_sedangGanti = true
	var skala := Vector2(SKALA_SPRITE, SKALA_SPRITE)
	var t := create_tween()
	t.tween_property(_sprite, "self_modulate", Color(3, 3, 3, 1), 0.06)
	t.parallel().tween_property(_sprite, "scale", Vector2(skala.x * 1.25, skala.y * 0.75), 0.06)
	t.tween_property(_sprite, "scale", Vector2(0.0, skala.y * 1.15), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_pasangKarakter(idKarakter)
		_kepulan())
	t.tween_property(_sprite, "scale", Vector2(skala.x * 1.2, skala.y * 0.85), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_sprite, "scale", skala, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_sprite, "self_modulate", Color(1, 1, 1, 1), 0.22)
	t.tween_callback(func() -> void: _sedangGanti = false)


## Kepulan debu pixel art di lantai (assets/sprites/fx). Layer belakang digambar di belakang
## sprite pemain, layer depan menutupi kaki.
func _kepulan() -> void:
	for depan in [false, true]:
		var fx := AnimatedSprite2D.new()
		fx.sprite_frames = _framesKepulan(DIR_FX + ("poof_front_sheet.png" if depan else "poof_back_sheet.png"))
		fx.scale = Vector2(SKALA_SPRITE, SKALA_SPRITE)
		fx.position = POS_KEPULAN
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(fx)
		if not depan:
			move_child(fx, _sprite.get_index())
		fx.animation_finished.connect(fx.queue_free)
		fx.play("poof")


static func _framesKepulan(pathSheet: String) -> SpriteFrames:
	var sheet: Texture2D = load(pathSheet)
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
