extends Control

enum Choice { ROCK, PAPER, SCISSORS }

@export var darahMaksimal: int = 5
@export var waktuRonde: int = 5
@export var waktuTampilHasil: int = 2
@export var tambahanWaktu: int = 3
@export var waktuTampilPetunjuk: float = 2.0
@export var kecepatanAnimasiItem: float = 8.0

const SHEET_PEMUKUL_BISBOL: Texture2D = preload("res://assets/sprites/items/baseball_bat_idle_sheet.png")
const SHEET_JAM_PASIR_PECAH: Texture2D = preload("res://assets/sprites/items/broken_hourglass_idle_sheet.png")

@onready var labelHitungMundur: Label = $Countdown
@onready var labelDarahPemain: Label = $playerHPLabel
@onready var labelDarahLawan: Label = $opponentHPLabel
@onready var labelPilihanPemain: Label = $playerBox/playerChoiceLabel
@onready var labelPilihanLawan: Label = $opponentBox/opponentChoiceLabel
@onready var labelHasil: Label = $resultLabel
@onready var labelStatusItem: Label = $itemStatusLabel
@onready var tombolMainLagi: Button = $playAgainButton

@onready var timerRonde: Timer = $roundTimer
@onready var timerReset: Timer = $resetTimer

@onready var tombolBatu: Button = $choiceButtons/Rock
@onready var tombolKertas: Button = $choiceButtons/Paper
@onready var tombolGunting: Button = $choiceButtons/Gunting

@onready var tombolPemukulBisbol: Button = $actualInventory/baseballBatSlot/baseballBat
@onready var labelKetPemukulBisbol: Label = $actualInventory/baseballBatSlot/baseballBatDesc
@onready var tombolJamPasirPecah: Button = $actualInventory/brokenHourglassSlot/brokenHourglass
@onready var labelKetJamPasirPecah: Label = $actualInventory/brokenHourglassSlot/brokenHourglassDesc
@onready var tombolEsTehManis: Button = $actualInventory/esTehManisSlot/esTehManis
@onready var labelKetEsTehManis: Label = $actualInventory/esTehManisSlot/esTehManisDesc
@onready var tombolSuratCintaBasi: Button = $actualInventory/expiredLoveLetterSlot/expiredLoveLetter
@onready var labelKetSuratCintaBasi: Label = $actualInventory/expiredLoveLetterSlot/expiredLoveLetterDesc

var darahPemain: int = 5
var darahLawan: int = 5
var pilihanPemain: int = -1
var pilihanLawan: int = -1
var damageGandaAktif: bool = false
var pertandinganSelesai: bool = false

var pemukulDipakai: bool = false
var jamPasirDipakai: bool = false
var esTehDipakai: bool = false
var suratDipakai: bool = false

var daftarAnimasiItem: Array[Dictionary] = []
var pemainMenang: bool = false
var tombolKembaliDunia: Button = null

func _ready() -> void:
	tombolBatu.pressed.connect(_onChoicePressed.bind(Choice.ROCK))
	tombolKertas.pressed.connect(_onChoicePressed.bind(Choice.PAPER))
	tombolGunting.pressed.connect(_onChoicePressed.bind(Choice.SCISSORS))

	tombolPemukulBisbol.pressed.connect(_onBaseballBatPressed)
	tombolJamPasirPecah.pressed.connect(_onBrokenHourglassPressed)
	tombolEsTehManis.pressed.connect(_onEsTehManisPressed)
	tombolSuratCintaBasi.pressed.connect(_onExpiredLoveLetterPressed)

	tombolMainLagi.pressed.connect(_onTombolMainLagiPressed)
	siapkanTombolKembaliDunia()

	timerRonde.one_shot = true
	timerRonde.timeout.connect(_onRoundTimerTimeout)

	timerReset.one_shot = true
	timerReset.timeout.connect(_onResetTimerTimeout)

	pasangAnimasiItem(tombolPemukulBisbol, SHEET_PEMUKUL_BISBOL, 8)
	pasangAnimasiItem(tombolJamPasirPecah, SHEET_JAM_PASIR_PECAH, 8)

	startMatch()

func pasangAnimasiItem(tombol: Button, lembarSprite: Texture2D, jumlahFrame: int) -> void:
	var lebarFrame: float = lembarSprite.get_width() / float(jumlahFrame)
	var tinggiFrame: float = lembarSprite.get_height()
	var atlas := AtlasTexture.new()
	atlas.atlas = lembarSprite
	atlas.region = Rect2(0.0, 0.0, lebarFrame, tinggiFrame)
	tombol.icon = atlas
	daftarAnimasiItem.append({
		"tombol": tombol,
		"atlas": atlas,
		"jumlahFrame": jumlahFrame,
		"lebarFrame": lebarFrame,
		"tinggiFrame": tinggiFrame,
		"frameSekarang": 0,
		"waktuFrame": 0.0,
	})

func perbaruiAnimasiItem(delta: float) -> void:
	if kecepatanAnimasiItem <= 0.0:
		return
	var durasiFrame: float = 1.0 / kecepatanAnimasiItem
	for data in daftarAnimasiItem:
		var tombol: Button = data["tombol"]
		var atlas: AtlasTexture = data["atlas"]
		if tombol.disabled:
			if data["frameSekarang"] != 0:
				data["frameSekarang"] = 0
				data["waktuFrame"] = 0.0
				atlas.region = Rect2(0.0, 0.0, data["lebarFrame"], data["tinggiFrame"])
			continue
		data["waktuFrame"] += delta
		if data["waktuFrame"] >= durasiFrame:
			data["waktuFrame"] -= durasiFrame
			data["frameSekarang"] = (data["frameSekarang"] + 1) % data["jumlahFrame"]
			atlas.region = Rect2(data["frameSekarang"] * data["lebarFrame"], 0.0, data["lebarFrame"], data["tinggiFrame"])

func _process(delta: float) -> void:
	if not timerRonde.is_stopped():
		labelHitungMundur.text = str(int(ceil(timerRonde.time_left)))
	perbaruiAnimasiItem(delta)

func startMatch() -> void:
	darahPemain = darahMaksimal
	darahLawan = darahMaksimal
	pertandinganSelesai = false

	pemukulDipakai = false
	jamPasirDipakai = false
	esTehDipakai = false
	suratDipakai = false

	tombolMainLagi.visible = false
	if tombolKembaliDunia != null:
		tombolKembaliDunia.visible = false
	pemainMenang = false
	updateHPLabels()
	resetItemLabels()
	startRound()

func siapkanTombolKembaliDunia() -> void:
	var pusatX: float = tombolMainLagi.position.x + tombolMainLagi.size.x * 0.5
	tombolMainLagi.size.x = max(tombolMainLagi.size.x, 220.0)
	tombolMainLagi.position.x = pusatX - tombolMainLagi.size.x * 0.5

	tombolKembaliDunia = Button.new()
	tombolKembaliDunia.name = "returnWorldButton"
	tombolKembaliDunia.text = "Return to World"
	tombolKembaliDunia.visible = false
	tombolKembaliDunia.add_theme_font_size_override("font_size", 20)
	tombolKembaliDunia.size = tombolMainLagi.size
	tombolKembaliDunia.position = Vector2(tombolMainLagi.position.x, tombolMainLagi.position.y + tombolMainLagi.size.y + 10.0)
	tombolKembaliDunia.pressed.connect(_onTombolKembaliDuniaPressed)
	add_child(tombolKembaliDunia)

func _onTombolMainLagiPressed() -> void:
	if pemainMenang and GameState.id_lawan_aktif != "":
		GameState.kembali_ke_dunia(true)
	else:
		startMatch()

func _onTombolKembaliDuniaPressed() -> void:
	GameState.kalah_total()

func updateHPLabels() -> void:
	labelDarahPemain.text = "YOU HP: %d / %d" % [darahPemain, darahMaksimal]
	var namaMusuh: String = GameState.nama_lawan_aktif if GameState.nama_lawan_aktif != "" else "ENEMY"
	labelDarahLawan.text = "%s HP: %d / %d" % [namaMusuh, darahLawan, darahMaksimal]
	if labelDarahLawan.size.x < 340.0:
		var pusatLawanX: float = labelDarahLawan.position.x + labelDarahLawan.size.x * 0.5
		labelDarahLawan.size.x = 340.0
		labelDarahLawan.position.x = pusatLawanX - 170.0

func resetItemLabels() -> void:
	labelKetPemukulBisbol.text = "Used" if pemukulDipakai else "Baseball Bat (2x DMG)"
	labelKetJamPasirPecah.text = "Used" if jamPasirDipakai else "Broken Hourglass (+%ds)" % tambahanWaktu
	labelKetEsTehManis.text = "Used" if esTehDipakai else "Es Teh Manis (+1 HP)"
	labelKetSuratCintaBasi.text = "Used" if suratDipakai else "Love Letter (Peek)"

func setItemButtonsEnabled(aktif: bool) -> void:
	tombolPemukulBisbol.disabled = (not aktif) or pemukulDipakai
	tombolJamPasirPecah.disabled = (not aktif) or jamPasirDipakai
	tombolEsTehManis.disabled = (not aktif) or esTehDipakai
	tombolSuratCintaBasi.disabled = (not aktif) or suratDipakai

func startRound() -> void:
	pilihanPemain = -1
	pilihanLawan = randi() % 3
	damageGandaAktif = false

	labelPilihanPemain.text = "?"
	labelPilihanLawan.text = "?"
	labelHasil.text = ""
	labelStatusItem.text = ""
	resetItemLabels()

	tombolBatu.disabled = false
	tombolKertas.disabled = false
	tombolGunting.disabled = false
	setItemButtonsEnabled(true)

	timerRonde.wait_time = waktuRonde
	timerRonde.start()
	labelHitungMundur.text = str(waktuRonde)

func _onChoicePressed(pilihan: int) -> void:
	pilihanPemain = pilihan
	labelPilihanPemain.text = Choice.keys()[pilihan]

func _onBaseballBatPressed() -> void:
	if pemukulDipakai or timerRonde.is_stopped():
		return
	pemukulDipakai = true
	damageGandaAktif = true
	tombolPemukulBisbol.disabled = true
	labelKetPemukulBisbol.text = "2x DMG ACTIVE!"
	labelStatusItem.text = "Baseball Bat ready! Win for 2x DMG!"

func _onBrokenHourglassPressed() -> void:
	if jamPasirDipakai or timerRonde.is_stopped():
		return
	jamPasirDipakai = true
	tombolJamPasirPecah.disabled = true
	timerRonde.start(timerRonde.time_left + tambahanWaktu)
	labelKetJamPasirPecah.text = "+%d Seconds!" % tambahanWaktu
	labelStatusItem.text = "Time stretched! +%d seconds!" % tambahanWaktu

func _onEsTehManisPressed() -> void:
	if esTehDipakai or timerRonde.is_stopped():
		return
	if darahPemain >= darahMaksimal:
		labelStatusItem.text = "HP is already full!"
		return
	esTehDipakai = true
	tombolEsTehManis.disabled = true
	darahPemain = min(darahPemain + 1, darahMaksimal)
	updateHPLabels()
	labelKetEsTehManis.text = "Healed +1 HP!"
	labelStatusItem.text = "Refreshing Es Teh Manis! +1 HP!"

func _onExpiredLoveLetterPressed() -> void:
	if suratDipakai or timerRonde.is_stopped():
		return
	suratDipakai = true
	tombolSuratCintaBasi.disabled = true
	var persentase := randi_range(65, 95)
	var namaPilihan: String = Choice.keys()[pilihanLawan].capitalize()
	var teksPetunjuk: String = "%s (%d%%)" % [namaPilihan, persentase]
	labelKetSuratCintaBasi.text = teksPetunjuk
	labelStatusItem.text = "Opponent distracted! Likely: " + teksPetunjuk

func _onRoundTimerTimeout() -> void:
	labelHitungMundur.text = "0"

	tombolBatu.disabled = true
	tombolKertas.disabled = true
	tombolGunting.disabled = true
	setItemButtonsEnabled(false)

	labelPilihanLawan.text = Choice.keys()[pilihanLawan]

	if pilihanPemain == -1:
		darahPemain = max(0, darahPemain - 1)
		labelHasil.text = "NO CHOOSE! -1 HP"
	elif pilihanPemain == pilihanLawan:
		labelHasil.text = "DRAW TOLOL!"
	elif isPlayerWin(pilihanPemain, pilihanLawan):
		var kerusakan := 2 if damageGandaAktif else 1
		darahLawan = max(0, darahLawan - kerusakan)
		if damageGandaAktif:
			labelHasil.text = "SMASH! -2 HP"
		else:
			labelHasil.text = "WIN! -1 HP"
	else:
		darahPemain = max(0, darahPemain - 1)
		labelHasil.text = "LOSER! -1 HP"

	updateHPLabels()

	if darahLawan <= 0:
		pertandinganSelesai = true
		pemainMenang = true
		labelStatusItem.text = "VICTORY! You defeated the opponent!"
		tombolMainLagi.text = "Return to World" if GameState.id_lawan_aktif != "" else "Play Again"
		tombolMainLagi.visible = true
	elif darahPemain <= 0:
		pertandinganSelesai = true
		pemainMenang = false
		labelStatusItem.text = "DEFEAT! Better luck next time!"
		tombolMainLagi.text = "Rematch"
		tombolMainLagi.visible = true
		if tombolKembaliDunia != null and GameState.id_lawan_aktif != "":
			tombolKembaliDunia.visible = true
	else:
		timerReset.wait_time = waktuTampilHasil
		timerReset.start()

func _onResetTimerTimeout() -> void:
	if not pertandinganSelesai:
		startRound()

func isPlayerWin(pemain: int, lawan: int) -> bool:
	return (
		(pemain == Choice.ROCK and lawan == Choice.SCISSORS) or
		(pemain == Choice.SCISSORS and lawan == Choice.PAPER) or
		(pemain == Choice.PAPER and lawan == Choice.ROCK)
	)
