extends Node
## Autoload "Bahasa": pilihan bahasa game (English / Indonesia).
## - Teks: pakai sistem terjemahan Godot (localization/teks.csv). Label & Button yang teksnya
##   persis sama dengan key di CSV otomatis ikut berganti, teks berformat dibungkus tr() di kodenya.
## - Gambar yang teksnya tertanam (tombol, header panel): versi tiap bahasa ada di
##   res://assets/ui/i18n/<kode>/<path relatif dari assets/ui/>. Kalau tidak ada, dipakai gambar asli.
## - Pilihan disimpan di user://pengaturan.cfg.

signal bahasa_berganti(kode: String)

const DAFTAR: Array[String] = ["en", "id"]
const NAMA: Dictionary = {"en": "ENGLISH", "id": "INDONESIA"}
const FILE_PENGATURAN: String = "user://pengaturan.cfg"
const DIR_UI: String = "res://assets/ui/"
const DIR_I18N: String = "res://assets/ui/i18n/"
const PROP_TEKSTUR: Array[String] = ["texture", "texture_normal", "normal_texture", "hover_sheet", "pressed_sheet"]

var kode: String = "en"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PENGATURAN) == OK:
		var nilai: Variant = cfg.get_value("umum", "bahasa", "en")
		if nilai is String:
			kode = nilai
	if not kode in DAFTAR:
		kode = "en"
	TranslationServer.set_locale(kode)
	get_tree().node_added.connect(_tukar_tekstur)


func nama_bahasa() -> String:
	return NAMA[kode]


func setel(kode_baru: String) -> void:
	if kode_baru == kode or not kode_baru in DAFTAR:
		return
	kode = kode_baru
	TranslationServer.set_locale(kode)
	var cfg := ConfigFile.new()
	cfg.load(FILE_PENGATURAN)
	cfg.set_value("umum", "bahasa", kode)
	var err := cfg.save(FILE_PENGATURAN)
	if err != OK:
		push_warning("Bahasa: gagal menyimpan pengaturan bahasa (%d)" % err)
	_tukar_semua(get_tree().root)
	bahasa_berganti.emit(kode)


## Ganti ke bahasa berikutnya di DAFTAR (dipakai tombol bahasa di Settings).
func berikutnya(arah: int = 1) -> void:
	setel(DAFTAR[wrapi(DAFTAR.find(kode) + arah, 0, DAFTAR.size())])


func _tukar_semua(node: Node) -> void:
	_tukar_tekstur(node)
	for anak in node.get_children():
		_tukar_semua(anak)


func _tukar_tekstur(node: Node) -> void:
	if not (node is CanvasItem):
		return
	var berubah := false
	for prop in PROP_TEKSTUR:
		var tekstur: Variant = node.get(prop)
		if not tekstur is Texture2D or not tekstur.resource_path.begins_with(DIR_UI):
			continue
		var path_baru := _path_untuk(tekstur.resource_path)
		if path_baru != tekstur.resource_path:
			node.set(prop, load(path_baru))
			berubah = true
	if berubah and node.has_method("muat_ulang_sheet"):
		node.call("muat_ulang_sheet")


func _path_untuk(path: String) -> String:
	var rel := path.trim_prefix(DIR_UI)
	if rel.begins_with("i18n/"):
		var idx_slash := rel.find("/", 5)
		if idx_slash != -1:
			rel = rel.substr(idx_slash + 1)  # buang "i18n/<kode>/"
	var kandidat := DIR_I18N + kode + "/" + rel
	if ResourceLoader.exists(kandidat):
		return kandidat
	return DIR_UI + rel
