extends Node
## Bunyi "bo-bo-bo" saat subtitle / dialog muncul huruf demi huruf.
## Tidak mengubah script lain: hanya MENGAMATI label teksnya tiap frame
## (opening cutscene, layar akhir run, kotak dialog). Dibuat oleh musik.gd.

const SUARA: Array[AudioStream] = [
	preload("res://assets/audio/sfx/subtitle_bobo_1.wav"),
	preload("res://assets/audio/sfx/subtitle_bobo_2.wav"),
	preload("res://assets/audio/sfx/subtitle_bobo_3.wav"),
	preload("res://assets/audio/sfx/subtitle_bobo_4.wav"),
	preload("res://assets/audio/sfx/subtitle_bobo_5.wav"),
]
# script yang diamati -> nama variabel label teksnya
const PANTAU := {
	"res://src/ui/opening_cutscene.gd": "_subtitle",
	"res://src/ui/akhir_run.gd": "_subtitle",
	"res://src/ui/kotak_dialog.gd": "_teks",
}
const TIAP_HURUF := 2        # bunyi tiap 2 huruf
const JEDA_MIN := 0.055      # jarak minimal antar bunyi (detik)
const LONCAT_MAKS := 4       # lebih dari ini dalam 1 frame = teks di-skip, tidak berbunyi
const VOLUME_DB := -13.0
const BUKAN_HURUF := " \n\t,.!?;:-'\"()…"

var _pantau: Array[Dictionary] = []
var _pemutar: Array[AudioStreamPlayer] = []
var _giliran := 0
var _jeda := 0.0
var jumlah_bunyi := 0        # untuk pengujian


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = &"SFX"
		p.volume_db = VOLUME_DB
		add_child(p)
		_pemutar.append(p)
	get_tree().node_added.connect(_saat_node_ditambah)
	_cari_yang_ada(get_tree().root)


func _exit_tree() -> void:
	for p in _pemutar:
		p.stop()
		p.stream = null


func _cari_yang_ada(n: Node) -> void:
	_saat_node_ditambah(n)
	for c in n.get_children():
		_cari_yang_ada(c)


func _saat_node_ditambah(n: Node) -> void:
	var s: Script = n.get_script()
	if s != null and PANTAU.has(s.resource_path):
		_pantau.append({"node": n, "prop": PANTAU[s.resource_path], "teks": "", "terlihat": 0, "hitung": 0})


func _process(delta: float) -> void:
	_jeda -= delta
	for i in range(_pantau.size() - 1, -1, -1):
		var d: Dictionary = _pantau[i]
		var n: Variant = d["node"]
		if not is_instance_valid(n):
			_pantau.remove_at(i)
			continue
		var l: Variant = (n as Node).get(d["prop"])
		if not (l is Label) or not is_instance_valid(l):
			continue
		_periksa(d, l as Label)


func _periksa(d: Dictionary, l: Label) -> void:
	var teks := l.text
	var total := l.get_total_character_count()
	var vis := l.visible_characters
	if vis < 0:
		vis = total
	if teks != d["teks"]:
		# kalimat baru: mulai hitung dari awal
		# (kalau langsung tampil penuh, anggap sudah terlihat semua: tidak berbunyi)
		d["teks"] = teks
		d["hitung"] = 0
		d["terlihat"] = 0 if vis <= LONCAT_MAKS else vis
	var lama: int = d["terlihat"]
	if vis <= lama:
		d["terlihat"] = vis
		return
	d["terlihat"] = vis
	if vis - lama > LONCAT_MAKS or not l.is_visible_in_tree() or l.modulate.a < 0.1:
		return
	for k in range(lama, vis):
		if k >= teks.length() or BUKAN_HURUF.contains(teks[k]):
			continue
		d["hitung"] += 1
		if d["hitung"] % TIAP_HURUF == 1:
			_bunyi()


func _bunyi() -> void:
	if _jeda > 0.0:
		return
	_jeda = JEDA_MIN
	var p := _pemutar[_giliran]
	_giliran = (_giliran + 1) % _pemutar.size()
	p.stream = SUARA[randi() % SUARA.size()]
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()
	jumlah_bunyi += 1
