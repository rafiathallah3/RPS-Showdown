extends Control

enum Choice { ROCK, PAPER, SCISSORS }

@export var round_time: int = 5           
@export var result_display_time: int = 2   

@onready var countdown_label: Label = $Countdown
@onready var player_choice_label: Label = $playerBox/playerChoiceLabel
@onready var opponent_choice_label: Label = $opponentBox/opponentChoiceLabel
@onready var result_label: Label = $resultLabel

@onready var round_timer: Timer = $roundTimer
@onready var reset_timer: Timer = $resetTimer

@onready var rock_button: Button = $choiceButtons/Rock
@onready var paper_button: Button = $choiceButtons/Paper
@onready var scissors_button: Button = $choiceButtons/Gunting

var player_choice: int = -1

func _ready() -> void:
	rock_button.pressed.connect(_on_choice_pressed.bind(Choice.ROCK))
	paper_button.pressed.connect(_on_choice_pressed.bind(Choice.PAPER))
	scissors_button.pressed.connect(_on_choice_pressed.bind(Choice.SCISSORS))

	round_timer.one_shot = true
	round_timer.timeout.connect(_on_round_timer_timeout)

	reset_timer.one_shot = true
	reset_timer.timeout.connect(_on_reset_timer_timeout)

	start_round()

func _process(_delta: float) -> void:
	if not round_timer.is_stopped():
		countdown_label.text = str(int(ceil(round_timer.time_left)))

func start_round() -> void:
	player_choice = -1
	player_choice_label.text = "YOUR PICK"
	opponent_choice_label.text = "YOUR PICK"
	result_label.text = ""

	rock_button.disabled = false
	paper_button.disabled = false
	scissors_button.disabled = false

	round_timer.wait_time = round_time
	round_timer.start()
	countdown_label.text = str(round_time)

func _on_choice_pressed(choice: int) -> void:
	player_choice = choice
	player_choice_label.text = Choice.keys()[choice]

func _on_round_timer_timeout() -> void:
	rock_button.disabled = true
	paper_button.disabled = true
	scissors_button.disabled = true

	var ai_choice: int = randi() % 3
	opponent_choice_label.text = Choice.keys()[ai_choice]

	if player_choice == -1:
		result_label.text = "LOSER! (DIDNT PICK)"
	else:
		result_label.text = get_result_text(player_choice, ai_choice)

	reset_timer.wait_time = result_display_time
	reset_timer.start()

func _on_reset_timer_timeout() -> void:
	start_round()

func get_result_text(p: int, a: int) -> String:
	if p == a:
		return "DRAW GOBLOK"
	var player_wins := (
		(p == Choice.ROCK and a == Choice.SCISSORS) or
		(p == Choice.SCISSORS and a == Choice.PAPER) or
		(p == Choice.PAPER and a == Choice.ROCK)
	)

	if player_wins:
		return "WINNER"
	else:
		return "LOSER!"
