class_name CharacterSave
extends RefCounted
## Penyimpanan & status karakter playable (terbuka / aktif) di user://karakter.cfg.

const FILE_SIMPAN: String = "user://karakter.cfg"

var daftar_terbuka: Array[String] = []
var karakter_aktif: String = ""
var notif_baru: Array[String] = []
var _karakter_awal: String = ""
var _data_karakter: Dictionary = {}


func _init(karakter_awal: String, data_karakter: Dictionary) -> void:
	_karakter_awal = karakter_awal
	_data_karakter = data_karakter
	daftar_terbuka = [karakter_awal]
	karakter_aktif = karakter_awal


func apakah_terbuka(id_karakter: String) -> bool:
	return id_karakter in daftar_terbuka


func ganti(id_karakter: String) -> bool:
	if not apakah_terbuka(id_karakter) or id_karakter == karakter_aktif:
		return false
	karakter_aktif = id_karakter
	simpan()
	return true


func buka(id_karakter: String) -> bool:
	if not _data_karakter.has(id_karakter) or apakah_terbuka(id_karakter):
		return false
	daftar_terbuka.append(id_karakter)
	notif_baru.append(id_karakter)
	simpan()
	return true


func simpan() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("karakter", "terbuka", daftar_terbuka)
	cfg.set_value("karakter", "aktif", karakter_aktif)
	var err := cfg.save(FILE_SIMPAN)
	if err != OK:
		push_warning("CharacterSave: gagal menyimpan data karakter (%d)" % err)


func muat() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_SIMPAN) != OK:
		return
	daftar_terbuka.clear()
	var tersimpan: Variant = cfg.get_value("karakter", "terbuka", [_karakter_awal])
	if tersimpan is Array:
		for id_karakter in tersimpan:
			if id_karakter is String and _data_karakter.has(id_karakter) and not id_karakter in daftar_terbuka:
				daftar_terbuka.append(id_karakter)
	if not _karakter_awal in daftar_terbuka:
		daftar_terbuka.push_front(_karakter_awal)
	var aktif_val: Variant = cfg.get_value("karakter", "aktif", _karakter_awal)
	var aktif: String = aktif_val if aktif_val is String else _karakter_awal
	karakter_aktif = aktif if aktif in daftar_terbuka else _karakter_awal
