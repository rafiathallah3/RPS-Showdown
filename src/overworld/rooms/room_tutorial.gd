extends SquareRoomBase
## Ruangan Tutorial (node safe pertama setelah Start).
## Menampilkan sprite sheet 6 frame dengan lampu sorot berkedip + lore panduan & peti awal.

const PATH_SHEET_TUTORIAL: String = "res://assets/sprites/rooms/Tutorial Room-Recovered-Sheet.png"
const JUMLAH_FRAME: int = 6
const DURASI_FRAME: Array[float] = [1.4, 0.12, 0.25, 0.10, 2.0, 0.15]


func _ready() -> void:
	super._ready()
	_pasang_latar_tutorial()


func _pasang_latar_tutorial() -> void:
	if not ResourceLoader.exists(PATH_SHEET_TUTORIAL):
		return
	var sheet: Texture2D = load(PATH_SHEET_TUTORIAL)
	if sheet == null:
		return

	if _lantai_rect != null:
		_lantai_rect.visible = false
	if _visual_dinding != null:
		for anak in _visual_dinding.get_children():
			if anak is CanvasItem:
				anak.visible = false

	var lebar_frame: float = float(sheet.get_width()) / float(JUMLAH_FRAME)
	var tinggi_frame: float = float(sheet.get_height())
	var frames := SpriteFrames.new()
	frames.add_animation("flicker")
	frames.set_animation_loop("flicker", true)
	frames.set_animation_speed("flicker", 1.0)

	for i in JUMLAH_FRAME:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(lebar_frame * float(i), 0.0, lebar_frame, tinggi_frame)
		var durasi: float = DURASI_FRAME[i] if i < DURASI_FRAME.size() else 0.5
		frames.add_frame("flicker", atlas, durasi)

	var sprite := AnimatedSprite2D.new()
	sprite.name = "TutorialRoomArt"
	sprite.sprite_frames = frames
	sprite.position = Vector2(UKURAN_RUANG * 0.5, UKURAN_RUANG * 0.5)
	sprite.scale = Vector2(SKALA_SENI_RUANG, SKALA_SENI_RUANG)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.play("flicker")

	var dekor := get_node_or_null("Decor")
	if dekor != null:
		dekor.add_child(sprite)
		dekor.move_child(sprite, 0)
	else:
		add_child(sprite)
		move_child(sprite, 0)
