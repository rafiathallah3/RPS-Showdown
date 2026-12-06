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
var _cache_path: Dictionary = {}
var _cache_tex: Dictionary = {}
var _dir_i18n_ada: Dictionary = {}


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
	var props: Array[String]
	if node is AnimatedMenuButton:
		props = ["texture_normal", "normal_texture", "hover_sheet", "pressed_sheet"]
	elif node is TextureRect or node is Sprite2D or node is NinePatchRect:
		props = ["texture"]
	elif node is TextureButton:
		props = ["texture_normal"]
	else:
		return

	var berubah := false
	for prop in props:
		var tekstur: Variant = node.get(prop)
		if not tekstur is Texture2D or not tekstur.resource_path.begins_with(DIR_UI):
			continue
		var path_baru := _path_untuk(tekstur.resource_path)
		if path_baru != tekstur.resource_path:
			var tex_baru: Texture2D = _cache_tex.get(path_baru, null)
			if tex_baru == null:
				tex_baru = load(path_baru) as Texture2D
				if tex_baru != null:
					_cache_tex[path_baru] = tex_baru
			if tex_baru != null:
				node.set(prop, tex_baru)
				berubah = true
	if berubah and node.has_method("muat_ulang_sheet"):
		node.call("muat_ulang_sheet")


func _ada_dir_i18n(kode_bahasa: String) -> bool:
	if _dir_i18n_ada.has(kode_bahasa):
		return bool(_dir_i18n_ada[kode_bahasa])
	var ada: bool = DirAccess.dir_exists_absolute(DIR_I18N + kode_bahasa)
	_dir_i18n_ada[kode_bahasa] = ada
	return ada


func _path_untuk(path: String) -> String:
	var kunci := kode + "|" + path
	if _cache_path.has(kunci):
		return _cache_path[kunci]
	var rel := path.trim_prefix(DIR_UI)
	var dari_i18n := rel.begins_with("i18n/")
	if dari_i18n:
		var idx_slash := rel.find("/", 5)
		if idx_slash != -1:
			rel = rel.substr(idx_slash + 1)  # buang "i18n/<kode>/"
	var hasil := DIR_UI + rel
	if _ada_dir_i18n(kode):
		var kandidat := DIR_I18N + kode + "/" + rel
		if ResourceLoader.exists(kandidat):
			hasil = kandidat
	_cache_path[kunci] = hasil
	return hasil
