class_name AnimatedMenuButton
extends TextureButton
## Tombol menu pixel-art dengan tiga state dari sprite sheet:
## normal (1 gambar), hover (loop), dan pressed (sekali putar).
## `activated` dipancarkan setelah animasi klik selesai.

signal activated

@export var normal_texture: Texture2D
@export var hover_sheet: Texture2D
@export var pressed_sheet: Texture2D
@export var hover_frames: int = 6
@export var pressed_frames: int = 5
@export var frame_size: Vector2i = Vector2i(104, 36)
@export var hover_fps: float = 9.0
@export var pressed_fps: float = 14.0
@export var pixel_scale: int = 3

var _frames_hover: Array[Texture2D] = []
var _frames_pressed: Array[Texture2D] = []
var _state: String = "normal"
var _frame: int = 0
var _timer: float = 0.0


func _ready() -> void:
	_frames_hover = _potong_sheet(hover_sheet, hover_frames)
	_frames_pressed = _potong_sheet(pressed_sheet, pressed_frames)
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = Vector2(frame_size * pixel_scale)
	focus_mode = Control.FOCUS_ALL
	texture_normal = normal_texture
	set_process(false)
	mouse_entered.connect(_saat_mouse_masuk)
	mouse_exited.connect(_saat_mouse_keluar)
	focus_entered.connect(_saat_fokus_masuk)
	focus_exited.connect(_saat_fokus_keluar)
	pressed.connect(_saat_ditekan)


## Dipanggil autoload Bahasa setelah gambar tombol ditukar ke versi bahasa lain.
func muat_ulang_sheet() -> void:
	_frames_hover = _potong_sheet(hover_sheet, hover_frames)
	_frames_pressed = _potong_sheet(pressed_sheet, pressed_frames)
	_tampilkan_frame()


func _potong_sheet(sheet: Texture2D, jumlah: int) -> Array[Texture2D]:
	var hasil: Array[Texture2D] = []
	if sheet == null:
		return hasil
	for i in jumlah:
		var potongan := AtlasTexture.new()
		potongan.atlas = sheet
		potongan.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
		hasil.append(potongan)
	return hasil


func _saat_mouse_masuk() -> void:
	if not disabled:
		grab_focus()


func _saat_mouse_keluar() -> void:
	if has_focus() and _state != "pressed":
		release_focus()


func _saat_fokus_masuk() -> void:
	if _state != "pressed":
		_ganti_state("hover")


func _saat_fokus_keluar() -> void:
	if _state != "pressed":
		_ganti_state("normal")


func _saat_ditekan() -> void:
	if _state == "pressed":
		return
	_ganti_state("pressed")


func _ganti_state(baru: String) -> void:
	_state = baru
	_frame = 0
	_timer = 0.0
	set_process(_state != "normal")
	_tampilkan_frame()


func _tampilkan_frame() -> void:
	match _state:
		"hover":
			if not _frames_hover.is_empty():
				texture_normal = _frames_hover[_frame % _frames_hover.size()]
		"pressed":
			if not _frames_pressed.is_empty():
				texture_normal = _frames_pressed[min(_frame, _frames_pressed.size() - 1)]
		_:
			texture_normal = normal_texture


func _process(delta: float) -> void:
	if _state == "normal":
		set_process(false)
		return
	var fps := maxf(hover_fps if _state == "hover" else pressed_fps, 0.1)
	_timer += delta
	if _timer < 1.0 / fps:
		return
	_timer -= 1.0 / fps
	_frame += 1
	if _state == "pressed" and _frame >= _frames_pressed.size():
		_ganti_state("hover" if has_focus() else "normal")
		activated.emit()
		return
	_tampilkan_frame()
