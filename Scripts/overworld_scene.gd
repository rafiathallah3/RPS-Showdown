extends Node2D

@onready var pemain: CharacterBody2D = $Player
@onready var labelInfo: Label = $HUD/InfoLabel
@onready var wadahLawan: Node2D = $Opponents

func _ready() -> void:
	if GameState.adaPosisiTersimpan:
		pemain.global_position = GameState.posisiPemainTersimpan

	perbaruiHud()

func perbaruiHud() -> void:
	var totalLawan := wadahLawan.get_child_count()
	var jumlahKalah := 0
	for anak in wadahLawan.get_children():
		if "idLawan" in anak and GameState.apakahLawanKalah(anak.idLawan):
			jumlahKalah += 1

	var teksStatus := "Defeated: %d / %d  |  Move: WASD / Arrow Keys" % [jumlahKalah, totalLawan]
	if jumlahKalah >= totalLawan and totalLawan > 0:
		teksStatus = "ALL OPPONENTS DEFEATED! (%d / %d)" % [jumlahKalah, totalLawan]
	labelInfo.text = teksStatus
