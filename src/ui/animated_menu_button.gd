class_name AnimatedMenuButton
extends TextureButton
## Pixel-art menu button with three states taken from sprite sheets:
## normal (1 image), hover (looping strip) and pressed (one-shot strip).
## Mouse hover and keyboard/gamepad focus both play the hover animation.
## `activated` fires after the click animation finishes, so the player sees it.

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

var _framesHover: Array[Texture2D] = []
var _framesPressed: Array[Texture2D] = []
var _state: String = "normal"
var _frame: int = 0
var _timer: float = 0.0


func _ready() -> void:
	_framesHover = _potongSheet(hover_sheet, hover_frames)
	_framesPressed = _potongSheet(pressed_sheet, pressed_frames)
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = Vector2(frame_size * pixel_scale)
	focus_mode = Control.FOCUS_ALL
	texture_normal = normal_texture
	mouse_entered.connect(_onMouseMasuk)
	mouse_exited.connect(_onMouseKeluar)
	focus_entered.connect(_onFokusMasuk)
	focus_exited.connect(_onFokusKeluar)
	pressed.connect(_onDitekan)


## Dipanggil autoload Bahasa setelah gambar tombol ditukar ke versi bahasa lain.
func muatUlangSheet() -> void:
	_framesHover = _potongSheet(hover_sheet, hover_frames)
	_framesPressed = _potongSheet(pressed_sheet, pressed_frames)
	_tampilkanFrame()


func _potongSheet(sheet: Texture2D, jumlah: int) -> Array[Texture2D]:
	var hasil: Array[Texture2D] = []
	if sheet == null:
		return hasil
	for i in jumlah:
		var potongan := AtlasTexture.new()
		potongan.atlas = sheet
		potongan.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
		hasil.append(potongan)
	return hasil


func _onMouseMasuk() -> void:
	if not disabled:
		grab_focus()  # mouse and keyboard share one highlighted button


func _onMouseKeluar() -> void:
	if has_focus() and _state != "pressed":
		release_focus()


func _onFokusMasuk() -> void:
	if _state != "pressed":
		_gantiState("hover")


func _onFokusKeluar() -> void:
	if _state != "pressed":
		_gantiState("normal")


func _onDitekan() -> void:
	if _state == "pressed":
		return
	_gantiState("pressed")


func _gantiState(baru: String) -> void:
	_state = baru
	_frame = 0
	_timer = 0.0
	_tampilkanFrame()


func _tampilkanFrame() -> void:
	match _state:
		"hover":
			if not _framesHover.is_empty():
				texture_normal = _framesHover[_frame % _framesHover.size()]
		"pressed":
			if not _framesPressed.is_empty():
				texture_normal = _framesPressed[min(_frame, _framesPressed.size() - 1)]
		_:
			texture_normal = normal_texture


func _process(delta: float) -> void:
	if _state == "normal":
		return
	var fps := hover_fps if _state == "hover" else pressed_fps
	_timer += delta
	if _timer < 1.0 / fps:
		return
	_timer -= 1.0 / fps
	_frame += 1
	if _state == "pressed" and _frame >= _framesPressed.size():
		_gantiState("hover" if has_focus() else "normal")
		activated.emit()
		return
	_tampilkanFrame()
