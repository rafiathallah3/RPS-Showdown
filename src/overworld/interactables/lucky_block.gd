extends Area2D

@onready var promptLabel: Label = $InteractPrompt

var prompt: InteractPrompt = null
var playerInRange: bool = false
var playerBody: Node2D = null

func _ready() -> void:
	promptLabel.visible = false   # label lama diganti prompt piksel
	prompt = InteractPrompt.new()
	prompt.target = self
	add_child(prompt)
	body_entered.connect(_onBodyEntered)
	body_exited.connect(_onBodyExited)

func _onBodyEntered(body: Node2D) -> void:
	if body.is_in_group("player"):
		playerInRange = true
		playerBody = body
		prompt.tampilkan("Interact")

func _onBodyExited(body: Node2D) -> void:
	if body == playerBody:
		playerInRange = false
		playerBody = null
		prompt.sembunyikan()

func _unhandled_input(event: InputEvent) -> void:
	if playerInRange and event.is_action_pressed("interact"):
		triggerLuckyBlock()

func triggerLuckyBlock() -> void:
	playerInRange = false
	prompt.sembunyikan()
	set_deferred("monitoring", false)

	print("Lucky Block triggered! (random event logic goes here later)")

	await get_tree().create_timer(1.0, false).timeout
	GameState.selesaiKejadian()
