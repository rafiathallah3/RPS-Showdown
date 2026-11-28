extends Control

enum Choice { ROCK, PAPER, SCISSORS }

@export var roundTime: int = 5           
@export var resultDisplayTime: int = 2
@export var extraTimeAmount: int = 2
@export var chanceDisplayTime: float = 0.6

@onready var countdownLabel: Label = $Countdown
@onready var playerChoiceLabel: Label = $playerBox/playerChoiceLabel
@onready var opponentChoiceLabel: Label = $opponentBox/opponentChoiceLabel
@onready var resultLabel: Label = $resultLabel

@onready var roundTimer: Timer = $roundTimer
@onready var resetTimer: Timer = $resetTimer

@onready var rockButton: Button = $choiceButtons/Rock
@onready var paperButton: Button = $choiceButtons/Paper
@onready var scissorsButton: Button = $choiceButtons/Gunting

@onready var chanceShowerButton: Button = $actualInventory/chanceShowerSlot/chanceShower
@onready var chanceShowerDescLabel: Label = $actualInventory/chanceShowerSlot/chanceShowerDesc
@onready var extraTimeButton: Button = $actualInventory/extraTimeSlot/extraTime
@onready var extraTimeDescLabel: Label = $actualInventory/extraTimeSlot/extraTimeDesc

var playerChoice: int = -1
var aiChoice: int = -1

func _ready() -> void:
	rockButton.pressed.connect(_onChoicePressed.bind(Choice.ROCK))
	paperButton.pressed.connect(_onChoicePressed.bind(Choice.PAPER))
	scissorsButton.pressed.connect(_onChoicePressed.bind(Choice.SCISSORS))

	chanceShowerButton.pressed.connect(_onChanceShowerPressed)
	extraTimeButton.pressed.connect(_onExtraTimePressed)

	roundTimer.one_shot = true
	roundTimer.timeout.connect(_onRoundTimerTimeout)

	resetTimer.one_shot = true
	resetTimer.timeout.connect(_onResetTimerTimeout)

	startRound()

func _process(_delta: float) -> void:
	if not roundTimer.is_stopped():
		countdownLabel.text = str(int(ceil(roundTimer.time_left)))

func startRound() -> void:
	playerChoice = -1
	aiChoice = randi() % 3

	playerChoiceLabel.text = "?"
	opponentChoiceLabel.text = "?"
	resultLabel.text = ""
	chanceShowerDescLabel.text = ""
	extraTimeDescLabel.text = ""

	rockButton.disabled = false
	paperButton.disabled = false
	scissorsButton.disabled = false

	chanceShowerButton.disabled = false
	extraTimeButton.disabled = false

	roundTimer.wait_time = roundTime
	roundTimer.start()
	countdownLabel.text = str(roundTime)

func _onChoicePressed(choice: int) -> void:
	playerChoice = choice
	playerChoiceLabel.text = Choice.keys()[choice]

func showTemporaryHint(label: Label, text: String, duration: float) -> void:
	label.text = text
	await get_tree().create_timer(duration).timeout
	label.text = ""

func _onChanceShowerPressed() -> void:
	var percentage := randi_range(60, 90)
	var choiceName: String = Choice.keys()[aiChoice].capitalize()
	var hintText: String = choiceName + " in " + str(percentage) + "%"

	showTemporaryHint(chanceShowerDescLabel, hintText, chanceDisplayTime)
	chanceShowerButton.disabled = true

func _onExtraTimePressed() -> void:
	roundTimer.start(roundTimer.time_left + extraTimeAmount)
	
	var hintText: String = "+" + str(extraTimeAmount) + " Seconds"
	showTemporaryHint(extraTimeDescLabel, hintText, chanceDisplayTime)
	extraTimeButton.disabled = true

func _onRoundTimerTimeout() -> void:
	countdownLabel.text = "0"

	rockButton.disabled = true
	paperButton.disabled = true
	scissorsButton.disabled = true

	chanceShowerButton.disabled = true
	extraTimeButton.disabled = true

	opponentChoiceLabel.text = Choice.keys()[aiChoice]

	if playerChoice == -1:
		resultLabel.text = "NO CHOOSE"
	else:
		resultLabel.text = getResultText(playerChoice, aiChoice)

	resetTimer.wait_time = resultDisplayTime
	resetTimer.start()

func _onResetTimerTimeout() -> void:
	startRound()

func getResultText(p: int, a: int) -> String:
	if p == a:
		return "DRAW TOLOL!"
	var playerWins := (
		(p == Choice.ROCK and a == Choice.SCISSORS) or
		(p == Choice.SCISSORS and a == Choice.PAPER) or
		(p == Choice.PAPER and a == Choice.ROCK)
	)

	if playerWins:
		return "WIN!"
	else:
		return "LOSER!"
