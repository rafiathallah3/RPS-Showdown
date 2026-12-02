extends StaticBody2D

@export var idLawan: String = "npc_1"
@export var namaLawan: String = "Challenger"
@export var waktuTandaSeru: float = 0.7

var sudahKalah: bool = false
var sedangMemicu: bool = false

@onready var zonaPertemuan: Area2D = $EncounterZone
@onready var zonaVisual: ColorRect = $ZoneVisual
@onready var badanVisual: ColorRect = $BodyVisual
@onready var labelNama: Label = $NameLabel
@onready var labelTandaSeru: Label = $AlertLabel

func _ready() -> void:
	labelTandaSeru.visible = false
	zonaPertemuan.body_entered.connect(_onEncounterZoneBodyEntered)
	perbaruiStatusKalah()

func perbaruiStatusKalah() -> void:
	sudahKalah = GameState.apakahLawanKalah(idLawan)
	if sudahKalah:
		zonaPertemuan.set_deferred("monitoring", false)
		zonaPertemuan.set_deferred("monitorable", false)
		zonaVisual.visible = false
		badanVisual.color = Color(0.45, 0.45, 0.48, 0.75)
		labelNama.text = "%s\n(Defeated)" % namaLawan
	else:
		zonaVisual.visible = true
		labelNama.text = namaLawan

func _onEncounterZoneBodyEntered(badan: Node) -> void:
	if sudahKalah or sedangMemicu:
		return
	if not badan.is_in_group("player"):
		return

	sedangMemicu = true
	if "bolehBergerak" in badan:
		badan.bolehBergerak = false

	labelTandaSeru.visible = true
	await get_tree().create_timer(waktuTandaSeru, false).timeout
	GameState.mulaiPertarungan(idLawan, namaLawan, badan.global_position)
