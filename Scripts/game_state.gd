extends Node

const SCENE_DUNIA: String = "res://Scenes/cityMapNodes.tscn"
const SCENE_PETA: String = "res://Scenes/cityMapNodes.tscn"
const SCENE_BERTARUNG: String = "res://Scenes/fighting.tscn"
const SCENE_LOADING: String = "res://Scenes/loading_screen.tscn"
const SCENE_KEJADIAN: String = "res://Scenes/ChanceRoom.tscn"

var posisiPemainTersimpan: Vector2 = Vector2.ZERO
var adaPosisiTersimpan: bool = false
var idLawanAktif: String = ""
var namaLawanAktif: String = ""
var daftarLawanKalah: Dictionary = {}
var sceneTujuan: String = ""  # scene the loading screen should open next

var petaNode: Array[MapNodeData] = []
var nodeSaatIni: int = 0

func mulaiPertarungan(idLawan: String, namaLawan: String, posisiPemain: Vector2) -> void:
	idLawanAktif = idLawan
	namaLawanAktif = namaLawan
	posisiPemainTersimpan = posisiPemain
	adaPosisiTersimpan = true
	Transisi.pindahKeFile(SCENE_BERTARUNG)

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
	Transisi.pindahKeFile(SCENE_PETA)

func resetSemuaData() -> void:
	posisiPemainTersimpan = Vector2.ZERO
	adaPosisiTersimpan = false
	idLawanAktif = ""
	namaLawanAktif = ""
	daftarLawanKalah.clear()
	petaNode.clear()
	nodeSaatIni = 0
	
func kalahTotal() -> void:
	resetSemuaData()
	Transisi.pindahKeFile(SCENE_DUNIA)

## Go to a scene through the loading screen (TV animation + real background loading).
func pindahDenganLoading(pathScene: String) -> void:
	sceneTujuan = pathScene
	Transisi.pindahKeFile(SCENE_LOADING)  # fade out, loading screen, fade in

func buatPeta() -> void:
	petaNode.clear()

	petaNode.append(MapNodeData.new(0, MapNodeData.Type.START, Vector2(380, 540)))

	petaNode.append(MapNodeData.new(1, MapNodeData.Type.SAFEZONE, Vector2(380, 430)))
	petaNode[0].connections = [1]

	petaNode.append(MapNodeData.new(2, MapNodeData.Type.BATTLE, Vector2(180, 300)))
	petaNode.append(MapNodeData.new(3, MapNodeData.Type.SAFEZONE, Vector2(380, 300)))
	petaNode.append(MapNodeData.new(4, MapNodeData.Type.CHANCE, Vector2(580, 300)))
	petaNode[1].connections = [2, 3, 4]

	petaNode.append(MapNodeData.new(5, MapNodeData.Type.BATTLE, Vector2(490, 170)))
	petaNode.append(MapNodeData.new(6, MapNodeData.Type.SAFEZONE, Vector2(670, 170)))

	petaNode[2].connections = [7]
	petaNode[3].connections = [7]
	petaNode[4].connections = [5, 6]

	petaNode.append(MapNodeData.new(7, MapNodeData.Type.BOSS, Vector2(380, 60)))
	petaNode[5].connections = [7]
	petaNode[6].connections = [7]

	nodeSaatIni = 0
	bukaNodeTerhubung()

func bukaNodeTerhubung() -> void:
	petaNode[nodeSaatIni].visited = true
	petaNode[nodeSaatIni].revealed = true
	for idTerhubung in petaNode[nodeSaatIni].connections:
		petaNode[idTerhubung].revealed = true

func pindahKeNode(nodeId: int) -> void:
	nodeSaatIni = nodeId
	bukaNodeTerhubung()

func mulaiPertarunganDariPeta(nodeId: int) -> void:
	idLawanAktif = "node_%d" % nodeId
	namaLawanAktif = "Encounter"
	Transisi.pindahKeFile(SCENE_BERTARUNG)
	
func mulaiKejadianDariPeta(nodeId: int) -> void:
	idLawanAktif = "node_%d" % nodeId
	namaLawanAktif = "Chance Event"
	Transisi.pindahKeFile(SCENE_KEJADIAN)

func selesaiKejadian() -> void:
	if idLawanAktif != "":
		tandaiLawanKalah(idLawanAktif)
	idLawanAktif = ""
	namaLawanAktif = ""
	Transisi.pindahKeFile(SCENE_DUNIA)
