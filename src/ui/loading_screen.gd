extends Control
## Loading screen: memuat GameState.scene_tujuan di background saat loop TV berjalan,
## lalu memutar animasi "begin" dan pindah ke scene tujuan.

const UKURAN_LAYAR := Vector2(384, 216)
const DURASI_LOOP: float = 0.1
# Durasi per frame animasi begin (ms), sesuai file .aseprite
const DURASI_BEGIN: Array[int] = [70, 70, 80, 90, 80, 90, 60, 70, 70, 80, 80, 80, 80, 80, 80, 900, 60, 90, 90, 90, 90]
const JUMLAH_LOOP: int = 24
const WAKTU_MINIMAL: float = 2.4  # selalu tampilkan minimal satu siklus penuh
const FRAME_BISA_SKIP: int = 9    # mulai frame judul, input bisa langsung skip

@export var sheetLoop: Texture2D
@export var sheetBegin: Texture2D

@onready var panggung: Control = $Stage
@onready var layar: TextureRect = $Stage/Screen
@onready var bar: TextureProgressBar = $Stage/Bar

var _frames_loop: Array[Texture2D] = []
var _frames_begin: Array[Texture2D] = []
var _tujuan: String = ""
var _fase: String = "loading"  # loading -> begin -> selesai
var _frame: int = 0
var _timer: float = 0.0
var _waktu: float = 0.0
var _progres_tampil: float = 0.0
var _scene_siap: PackedScene = null


func _ready() -> void:
	_frames_loop = _potong(sheetLoop, JUMLAH_LOOP)
	_frames_begin = _potong(sheetBegin, DURASI_BEGIN.size())
	_tujuan = GameState.scene_tujuan if GameState.scene_tujuan != "" else GameState.SCENE_PETA
	GameState.scene_tujuan = ""
	ResourceLoader.load_threaded_request(_tujuan)
	if not _frames_loop.is_empty():
		layar.texture = _frames_loop[0]
	bar.value = 0.0
	_atur_skala()
	get_viewport().size_changed.connect(_atur_skala)


func _potong(sheet: Texture2D, jumlah: int) -> Array[Texture2D]:
	var hasil: Array[Texture2D] = []
	if sheet == null:
		return hasil
	var kolom: int = maxi(1, floori(float(sheet.get_width()) / UKURAN_LAYAR.x))
	for i in jumlah:
		var potongan := AtlasTexture.new()
		potongan.atlas = sheet
		var cx: int = i % kolom
		var cy: int = floori(float(i) / kolom)
		potongan.region = Rect2(cx * UKURAN_LAYAR.x, cy * UKURAN_LAYAR.y, UKURAN_LAYAR.x, UKURAN_LAYAR.y)
		hasil.append(potongan)
	return hasil


func _atur_skala() -> void:
	var ukuran := get_viewport_rect().size
	var skala := maxf(1.0, floorf(minf(ukuran.x / UKURAN_LAYAR.x, ukuran.y / UKURAN_LAYAR.y)))
	panggung.scale = Vector2(skala, skala)
	panggung.position = ((ukuran - UKURAN_LAYAR * skala) / 2.0).floor()


func _process(delta: float) -> void:
	_waktu += delta
	match _fase:
		"loading":
			_proses_loading(delta)
		"begin":
			_proses_begin(delta)


func _proses_loading(delta: float) -> void:
	var progres: Array = []
	var status := ResourceLoader.load_threaded_get_status(_tujuan, progres)
	var target: float = progres[0] if progres.size() > 0 else 0.0
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		target = 1.0
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("Loading screen: gagal memuat " + _tujuan)
		_fase = "selesai"
		set_process(false)
		Transisi.pindah_ke_file(GameState.SCENE_MENU)
		return
	target = minf(target, _waktu / WAKTU_MINIMAL)
	_progres_tampil = move_toward(_progres_tampil, target, delta * 1.5)
	bar.value = _progres_tampil

	_timer += delta
	while _timer >= DURASI_LOOP:
		_timer -= DURASI_LOOP
		_frame = (_frame + 1) % JUMLAH_LOOP
	if _frame < _frames_loop.size():
		layar.texture = _frames_loop[_frame]

	if status == ResourceLoader.THREAD_LOAD_LOADED and _progres_tampil >= 1.0:
		_scene_siap = ResourceLoader.load_threaded_get(_tujuan)
		_mulai_begin()


func _mulai_begin() -> void:
	_fase = "begin"
	_frame = 0
	_timer = 0.0
	bar.hide()
	if not _frames_begin.is_empty():
		layar.texture = _frames_begin[0]


func _proses_begin(delta: float) -> void:
	_timer += delta * 1000.0
	while _timer >= DURASI_BEGIN[_frame]:
		_timer -= DURASI_BEGIN[_frame]
		_frame += 1
		if _frame >= _frames_begin.size():
			_selesai()
			return
	if _frame < _frames_begin.size():
		layar.texture = _frames_begin[_frame]


func _unhandled_input(event: InputEvent) -> void:
	if _fase != "begin" or _frame < FRAME_BISA_SKIP:
		return
	var tekan: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") \
		or (event is InputEventMouseButton and event.pressed)
	if tekan:
		get_viewport().set_input_as_handled()
		_selesai()


func _selesai() -> void:
	if _fase == "selesai":
		return
	_fase = "selesai"
	Transisi.pindah_ke_packed(_scene_siap)
