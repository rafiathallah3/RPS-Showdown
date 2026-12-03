extends Control
## Intro sebelum main menu: memutar animasi "intro" sekali, lalu loop "idle"
## (judul + PRESS ANY BUTTON). Tekan tombol/klik:
##   saat intro -> lompat ke judul idle
##   saat idle  -> pindah ke main menu

const SCENE_MENU: String = "res://src/ui/main_menu.tscn"
const UKURAN_FRAME := Vector2(384, 216)
const KOLOM: int = 8
# Durasi per frame (ms), sesuai intro_v2.aseprite
const DURASI_INTRO: Array[int] = [500, 90, 90, 120, 260, 110, 70, 90, 200, 110, 70, 90, 200, 110, 70, 90, 200, 110, 70, 90, 260, 60, 70, 80, 300, 160, 200, 70, 70, 70, 70, 250, 60, 60, 60, 80, 80, 70, 90, 120, 300, 70, 70, 90, 70, 70, 250]
const DURASI_IDLE: Array[int] = [500, 400, 500, 80, 100, 80, 300, 500, 400, 90, 80]

@export var sheetIntro: Texture2D
@export var sheetIdle: Texture2D

@onready var panggung: Control = $Stage
@onready var layar: TextureRect = $Stage/Screen

var _frames_intro: Array[Texture2D] = []
var _frames_idle: Array[Texture2D] = []
var _fase: String = "intro"  # intro -> idle -> keluar
var _frame: int = 0
var _timer: float = 0.0


func _ready() -> void:
	_frames_intro = _potong(sheetIntro, DURASI_INTRO.size())
	_frames_idle = _potong(sheetIdle, DURASI_IDLE.size())
	if not _frames_intro.is_empty():
		layar.texture = _frames_intro[0]
	_atur_skala()
	get_viewport().size_changed.connect(_atur_skala)


func _potong(sheet: Texture2D, jumlah: int) -> Array[Texture2D]:
	var hasil: Array[Texture2D] = []
	if sheet == null:
		return hasil
	for i in jumlah:
		var potongan := AtlasTexture.new()
		potongan.atlas = sheet
		var kolom: int = i % KOLOM
		var baris: int = floori(float(i) / KOLOM)
		potongan.region = Rect2(kolom * UKURAN_FRAME.x, baris * UKURAN_FRAME.y, UKURAN_FRAME.x, UKURAN_FRAME.y)
		hasil.append(potongan)
	return hasil


func _atur_skala() -> void:
	var ukuran := get_viewport_rect().size
	var skala := maxf(1.0, floorf(minf(ukuran.x / UKURAN_FRAME.x, ukuran.y / UKURAN_FRAME.y)))
	panggung.scale = Vector2(skala, skala)
	panggung.position = ((ukuran - UKURAN_FRAME * skala) / 2.0).floor()


func _process(delta: float) -> void:
	if _fase == "keluar":
		return
	var durasi: Array[int] = DURASI_INTRO if _fase == "intro" else DURASI_IDLE
	_timer += delta * 1000.0
	while _timer >= durasi[_frame]:
		_timer -= durasi[_frame]
		_frame += 1
		if _frame >= durasi.size():
			if _fase == "intro":
				_mulai_idle()
				return
			_frame = 0  # idle berulang terus
	_tampilkan()


func _tampilkan() -> void:
	var frames := _frames_intro if _fase == "intro" else _frames_idle
	if _frame >= 0 and _frame < frames.size():
		layar.texture = frames[_frame]


func _mulai_idle() -> void:
	_fase = "idle"
	_frame = 0
	_timer = 0.0
	_tampilkan()


func _unhandled_input(event: InputEvent) -> void:
	if _fase == "keluar" or Transisi.sedang_transisi:
		return
	var tekan: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if not tekan:
		return
	get_viewport().set_input_as_handled()
	if _fase == "intro":
		_mulai_idle()
	else:
		_fase = "keluar"
		Transisi.pindah_ke_file(SCENE_MENU)
