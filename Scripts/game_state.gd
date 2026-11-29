extends Node

const SCENE_DUNIA: String = "res://Scenes/overworld.tscn"
const SCENE_BERTARUNG: String = "res://Scenes/fighting.tscn"
const SCENE_LOADING: String = "res://Scenes/loading_screen.tscn"

var posisiPemainTersimpan: Vector2 = Vector2.ZERO
var adaPosisiTersimpan: bool = false
var idLawanAktif: String = ""
var namaLawanAktif: String = ""
var daftarLawanKalah: Dictionary = {}
var sceneTujuan: String = ""  # scene the loading screen should open next

func mulaiPertarungan(idLawan: String, namaLawan: String, posisiPemain: Vector2) -> void:
	idLawanAktif = idLawan
	namaLawanAktif = namaLawan
	posisiPemainTersimpan = posisiPemain
	adaPosisiTersimpan = true
	get_tree().change_scene_to_file(SCENE_BERTARUNG)

func tandaiLawanKalah(idLawan: String) -> void:
	if idLawan != "":
		daftarLawanKalah[idLawan] = true

func apakahLawanKalah(idLawan: String) -> bool:
	return daftarLawanKalah.get(idLawan, false)

func kembaliKeDunia(menang: bool) -> void:
	if menang and idLawanAktif != "":
		tandaiLawanKalah(idLawanAktif)
	else:
		adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	get_tree().change_scene_to_file(SCENE_DUNIA)

func resetSemuaData() -> void:
	posisiPemainTersimpan = Vector2.ZERO
	adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	daftarLawanKalah.clear()

## Go to a scene through the loading screen (TV animation + real background loading).
## ON HOLD: loading_screen.tscn is not in the project right now (backup: aspeirte/loading_screen/godot_backup).
## Do not call this until the loading screen is added back.
func pindahDenganLoading(pathScene: String) -> void:
	sceneTujuan = pathScene
	Transisi.pindahKeFile(SCENE_LOADING)  # fade out, loading screen, fade in
