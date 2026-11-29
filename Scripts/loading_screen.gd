extends Control
## Loading screen: loads GameState.sceneTujuan in the background while the TV loop plays,
## then plays the "begin" animation (fist punches out of the TV, title) and switches scene.
## Art is 384x216, drawn at the largest whole-number scale that fits the window.

const UKURAN_LAYAR := Vector2(384, 216)
const DURASI_LOOP: float = 0.1
# per-frame durations of the begin animation (ms), same as the .aseprite file
const DURASI_BEGIN: Array[int] = [70, 70, 80, 90, 80, 90, 60, 70, 70, 80, 80, 80, 80, 80, 80, 900, 60, 90, 90, 90, 90]
const JUMLAH_LOOP: int = 24
const WAKTU_MINIMAL: float = 2.4   # always show one full rock-paper-scissors cycle
const FRAME_BISA_SKIP: int = 9     # from the title onwards a key/click skips to the end

@export var sheetLoop: Texture2D
@export var sheetBegin: Texture2D

@onready var panggung: Control = $Stage
@onready var layar: TextureRect = $Stage/Screen
@onready var bar: TextureProgressBar = $Stage/Bar

var _framesLoop: Array[Texture2D] = []
var _framesBegin: Array[Texture2D] = []
var _tujuan: String = ""
var _fase: String = "loading"      # loading -> begin -> selesai
var _frame: int = 0
var _timer: float = 0.0
var _waktu: float = 0.0
var _progresTampil: float = 0.0
var _sceneSiap: PackedScene = null


func _ready() -> void:
	_framesLoop = _potong(sheetLoop, JUMLAH_LOOP)
	_framesBegin = _potong(sheetBegin, DURASI_BEGIN.size())
	_tujuan = GameState.sceneTujuan if GameState.sceneTujuan != "" else GameState.SCENE_DUNIA
	GameState.sceneTujuan = ""
	ResourceLoader.load_threaded_request(_tujuan)
	layar.texture = _framesLoop[0]
	bar.value = 0.0
	_aturSkala()
	get_viewport().size_changed.connect(_aturSkala)


func _potong(sheet: Texture2D, jumlah: int) -> Array[Texture2D]:
	var hasil: Array[Texture2D] = []
	for i in jumlah:
		var potongan := AtlasTexture.new()
		potongan.atlas = sheet
		potongan.region = Rect2(i * UKURAN_LAYAR.x, 0, UKURAN_LAYAR.x, UKURAN_LAYAR.y)
		hasil.append(potongan)
	return hasil


func _aturSkala() -> void:
	var ukuran := get_viewport_rect().size
	var skala := maxf(1.0, floorf(minf(ukuran.x / UKURAN_LAYAR.x, ukuran.y / UKURAN_LAYAR.y)))
	panggung.scale = Vector2(skala, skala)
	panggung.position = ((ukuran - UKURAN_LAYAR * skala) / 2.0).floor()


func _process(delta: float) -> void:
	_waktu += delta
	match _fase:
		"loading":
			_prosesLoading(delta)
		"begin":
			_prosesBegin(delta)


func _prosesLoading(delta: float) -> void:
	var progres: Array = []
	var status := ResourceLoader.load_threaded_get_status(_tujuan, progres)
	var target: float = progres[0] if progres.size() > 0 else 0.0
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		target = 1.0
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("Loading screen: gagal memuat " + _tujuan)
		set_process(false)
		return
	# the bar never runs ahead of the minimum time, so it fills smoothly even when loading is instant
	target = minf(target, _waktu / WAKTU_MINIMAL)
	_progresTampil = move_toward(_progresTampil, target, delta * 1.5)
	bar.value = _progresTampil

	_timer += delta
	while _timer >= DURASI_LOOP:
		_timer -= DURASI_LOOP
		_frame = (_frame + 1) % JUMLAH_LOOP
	layar.texture = _framesLoop[_frame]

	if status == ResourceLoader.THREAD_LOAD_LOADED and _progresTampil >= 1.0:
		_sceneSiap = ResourceLoader.load_threaded_get(_tujuan)
		_mulaiBegin()


func _mulaiBegin() -> void:
	_fase = "begin"
	_frame = 0
	_timer = 0.0
	bar.hide()   # the begin frames carry their own full bar
	layar.texture = _framesBegin[0]


func _prosesBegin(delta: float) -> void:
	_timer += delta * 1000.0
	while _timer >= DURASI_BEGIN[_frame]:
		_timer -= DURASI_BEGIN[_frame]
		_frame += 1
		if _frame >= _framesBegin.size():
			_selesai()
			return
	layar.texture = _framesBegin[_frame]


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
	Transisi.pindahKePacked(_sceneSiap)  # fade to dark, then fade into gameplay
