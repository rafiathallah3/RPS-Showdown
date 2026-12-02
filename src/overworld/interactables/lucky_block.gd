extends Area2D

@onready var promptLabel: Label = get_node_or_null("InteractPrompt")

@export var event_delay: float = 1.0
@export var print_chances_on_ready: bool = true

var prompt: InteractPrompt = null
var playerInRange: bool = false
var playerBody: Node2D = null
var isTriggered: bool = false

# =========================================================================
# FLEXIBLE EVENT LIST
# How to add more events later:
#   1) Add a new dictionary inside _get_events() with:
#        - "id": unique event name (used in _execute_event)
#        - "label": message shown/printed when rolled
#        - "chance": weight/chance value (percentages auto-calculate from all chances)
#   2) Add a matching `case "<your_id>":` inside _execute_event(event_id).
# =========================================================================
func _get_events() -> Array[Dictionary]:
	return [
		{
			"id": "kick",
			"label": "KICKED FROM THE GAME!",
			# PERCENTAGE: ~33.3% (33.4 out of 100.0 total chance)
			"chance": 33.3,
		},
		{
			"id": "back_to_map",
			"label": "Returned to the world map.",
			# PERCENTAGE: ~33.3% (33.3 out of 100.0 total chance)
			"chance": 33.3,
		},
		{
			"id": "battle",
			"label": "AMBUSH! Turns into a battle!",
			# PERCENTAGE: ~33.3% (33.3 out of 100.0 total chance)
			"chance": 33.3,
		},

		# --- ADD MORE EVENTS HERE LATER ---
		# Example:
		# {
		# 	"id": "reveal_one_node",
		# 	"label": "You found a Recon Lens!",
		# 	# PERCENTAGE: updates automatically based on the sum of all "chance" values
		# 	"chance": 20.0,
		# },
	]

func _ready() -> void:
	randomize()
	if promptLabel != null:
		promptLabel.visible = false   # label lama diganti prompt piksel

	prompt = InteractPrompt.new()
	prompt.target = self
	add_child(prompt)

	body_entered.connect(_onBodyEntered)
	body_exited.connect(_onBodyExited)

	if print_chances_on_ready:
		_print_all_chances()

# Returns the exact percentage (0..100) for an event based on total chance sum.
func get_event_percent(ev: Dictionary) -> float:
	var events: Array[Dictionary] = _get_events()
	var total: float = 0.0
	for item in events:
		total += maxf(float(item.get("chance", 0.0)), 0.0)

	var current: float = maxf(float(ev.get("chance", 0.0)), 0.0)
	if total <= 0.0:
		return 100.0 / float(maxi(events.size(), 1))
	return (current / total) * 100.0

func _print_all_chances() -> void:
	var events: Array[Dictionary] = _get_events()
	print("[LuckyBlock] Percentage per event:")
	for ev in events:
		print("  - %s: %.1f%% (chance=%.1f) | %s" % [
			str(ev.get("id", "")),
			get_event_percent(ev),
			float(ev.get("chance", 0.0)),
			str(ev.get("label", "")),
		])

func _onBodyEntered(body: Node2D) -> void:
	if isTriggered:
		return
	if body.is_in_group("player"):
		playerInRange = true
		playerBody = body
		if prompt != null:
			prompt.tampilkan("Interact")

func _onBodyExited(body: Node2D) -> void:
	if body == playerBody:
		playerInRange = false
		playerBody = null
		if prompt != null:
			prompt.sembunyikan()

func _unhandled_input(event: InputEvent) -> void:
	if not isTriggered and playerInRange and event.is_action_pressed("interact"):
		triggerLuckyBlock()

func triggerLuckyBlock() -> void:
	if isTriggered:
		return
	isTriggered = true
	playerInRange = false
	if prompt != null:
		prompt.sembunyikan()
	set_deferred("monitoring", false)

	var chosen: Dictionary = _pick_random_event()
	var chosen_id: String = str(chosen.get("id", "back_to_map"))
	var pct: float = get_event_percent(chosen)

	print("[LuckyBlock] Rolled '%s' (%.1f%%): %s" % [
		chosen_id,
		pct,
		str(chosen.get("label", "")),
	])

	if event_delay > 0.0:
		await get_tree().create_timer(event_delay, false).timeout

	_execute_event(chosen_id)

func _pick_random_event() -> Dictionary:
	var events: Array[Dictionary] = _get_events()
	if events.is_empty():
		return {"id": "back_to_map", "label": "Returned to the world map.", "chance": 100.0}

	var total: float = 0.0
	for ev in events:
		total += maxf(float(ev.get("chance", 0.0)), 0.0)

	if total <= 0.0:
		return events[randi() % events.size()]

	var roll: float = randf_range(0.0, total)
	var running: float = 0.0
	for ev in events:
		running += maxf(float(ev.get("chance", 0.0)), 0.0)
		if roll <= running:
			return ev

	return events[events.size() - 1]

# =========================================================================
# EVENT EXECUTION
# Add a new `case` branch here for each new event ID added above.
# =========================================================================
func _execute_event(event_id: String) -> void:
	match event_id:
		"kick":
			# Kicked back to main menu (swap with get_tree().quit() if you want to exit app)
			get_tree().quit()

		"back_to_map":
			# Marks the chance event cleared and returns to the world map
			GameState.selesaiKejadian()

		"battle":
			# Starts a battle tied to the current chance node
			var battle_id: String = GameState.idLawanAktif
			if battle_id == "":
				battle_id = "node_%d" % GameState.nodeSaatIni
			var return_pos: Vector2 = playerBody.global_position if playerBody != null else Vector2.ZERO
			GameState.mulaiPertarungan(battle_id, "Lucky Block Ambush", return_pos)

		# --- ADD NEW EVENT ACTIONS HERE LATER ---
		# "reveal_one_node":
		# 	if GameState.has_method("buatItemPlaceholderReveal"):
		# 		GameState.add_item(GameState.buatItemPlaceholderReveal())
		# 	GameState.selesaiKejadian()

		_:
			GameState.selesaiKejadian()
