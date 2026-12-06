class_name OverworldUtil
extends RefCounted
## Utilitas bersama overworld: cache tekstur cahaya radial, sprite frames karakter, dan batas lantai ruangan.

const UKURAN_FRAME_KARAKTER := Vector2i(24, 32)
const ARAH_KARAKTER: Array[String] = ["down", "up", "left", "right"]
const DURASI_IDLE_KARAKTER: Array[float] = [0.5, 0.5, 0.5, 0.12]
const DURASI_JALAN_KARAKTER: float = 0.13
const BATAS_LANTAI_MIN: float = 44.0
const BATAS_LANTAI_MAX: float = 436.0

static var _cache_cahaya: Dictionary = {}
static var _cache_frames: Dictionary = {}
static var _cache_lantai: Dictionary = {}
static var _cache_hp_grayscale: ImageTexture = null


static func ambil_tekstur_hp_grayscale() -> ImageTexture:
	if _cache_hp_grayscale != null:
		return _cache_hp_grayscale
	var tex_asal: Texture2D = load("res://assets/ui/combat/v4/hp_isi.png")
	if tex_asal == null:
		return null
	var img: Image = tex_asal.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var maks_r: float = 194.0 / 255.0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0:
				var v: float = clampf(c.r / maks_r, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, c.a))
	_cache_hp_grayscale = ImageTexture.create_from_image(img)
	return _cache_hp_grayscale


static func ambil_lantai_baked(kunci: String) -> ImageTexture:
	return _cache_lantai.get(kunci, null)


static func simpan_lantai_baked(kunci: String, tex: ImageTexture) -> void:
	_cache_lantai[kunci] = tex


static func buat_tekstur_cahaya_radial(ukuran: int = 160) -> GradientTexture2D:
	if _cache_cahaya.has(ukuran):
		return _cache_cahaya[ukuran]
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
	_cache_cahaya[ukuran] = tex
	return tex


static func buat_frames_karakter(path_sheet: String) -> SpriteFrames:
	if _cache_frames.has(path_sheet):
		return _cache_frames[path_sheet]
	var sheet: Texture2D = load(path_sheet)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for baris in ARAH_KARAKTER.size():
		for jenis in ["idle", "walk"]:
			var nama: String = "%s_%s" % [jenis, ARAH_KARAKTER[baris]]
			frames.add_animation(nama)
			frames.set_animation_loop(nama, true)
			frames.set_animation_speed(nama, 1.0)
			for k in 4:
				var potong := AtlasTexture.new()
				potong.atlas = sheet
				var kolom: int = k + (4 if jenis == "walk" else 0)
				potong.region = Rect2(
					kolom * UKURAN_FRAME_KARAKTER.x,
					baris * UKURAN_FRAME_KARAKTER.y,
					UKURAN_FRAME_KARAKTER.x,
					UKURAN_FRAME_KARAKTER.y
				)
				frames.add_frame(nama, potong, DURASI_IDLE_KARAKTER[k] if jenis == "idle" else DURASI_JALAN_KARAKTER)
	_cache_frames[path_sheet] = frames
	return frames


static func batasi_dalam_ruang(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, BATAS_LANTAI_MIN, BATAS_LANTAI_MAX), clampf(pos.y, BATAS_LANTAI_MIN, BATAS_LANTAI_MAX))
