extends Control

@onready var nodeContainer: Control = $nodeContainer
@onready var lineContainer: Node2D = $lineContainer
@onready var quitButton: AnimatedMenuButton = $quit

func _ready() -> void:
	quitButton.activated.connect(_onQuitButtonPressed)  # setelah animasi klik selesai
	if GameState.petaNode.is_empty():
		GameState.buatPeta()
	drawMap()

func _onQuitButtonPressed() -> void:
	GameState.keluarKeMenu()

func drawMap() -> void:
	for child in nodeContainer.get_children():
		child.queue_free()
	for child in lineContainer.get_children():
		child.queue_free()

	# Draw ALL connection lines, regardless of reveal state, so the full map shape is visible
	for mapNode in GameState.petaNode:
		for connectedId in mapNode.connections:
			var connectedNode: MapNodeData = GameState.petaNode[connectedId]
			drawConnectionLine(mapNode.position, connectedNode.position)

	# Draw ALL node buttons, regardless of reveal state
	for mapNode in GameState.petaNode:
		createNodeButton(mapNode)

func drawConnectionLine(fromPos: Vector2, toPos: Vector2) -> void:
	var line := Line2D.new()
	line.add_point(fromPos)
	line.add_point(toPos)
	line.width = 3
	line.default_color = Color.WHITE
	lineContainer.add_child(line)

func createNodeButton(mapNode: MapNodeData) -> void:
	var button := Button.new()
	var nodeSize := Vector2(80, 80)
	button.position = mapNode.position - nodeSize * 0.5
	button.size = nodeSize

	var isCleared: bool = GameState.apakahLawanKalah("node_%d" % mapNode.id)

	if mapNode.revealed:
		button.text = getLabelForType(mapNode.type)
		applyNodeStyle(button, getColorForType(mapNode.type))
	else:
		button.text = "?"
		applyNodeStyle(button, Color(0.35, 0.35, 0.35))

	if mapNode.id == GameState.nodeSaatIni or isCleared:
		button.disabled = true
	elif mapNode.id in GameState.petaNode[GameState.nodeSaatIni].connections:
		button.pressed.connect(_onNodeButtonPressed.bind(mapNode.id))
	else:
		button.disabled = true

	nodeContainer.add_child(button)

func applyNodeStyle(button: Button, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(40)
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color.WHITE

	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("disabled", style)

func getLabelForType(type: MapNodeData.Type) -> String:
	match type:
		MapNodeData.Type.START: return "Start"
		MapNodeData.Type.BATTLE: return "Battle"
		MapNodeData.Type.SAFEZONE: return "Safe"
		MapNodeData.Type.CHANCE: return "Chance"
		MapNodeData.Type.BOSS: return "BOSS"
	return "?"

func getColorForType(type: MapNodeData.Type) -> Color:
	match type:
		MapNodeData.Type.START: return Color(0.3, 0.4, 0.9)
		MapNodeData.Type.BATTLE: return Color(0.85, 0.2, 0.2)
		MapNodeData.Type.SAFEZONE: return Color(0.2, 0.75, 0.3)
		MapNodeData.Type.CHANCE: return Color(0.9, 0.8, 0.2)
		MapNodeData.Type.BOSS: return Color(0.5, 0.05, 0.05)
	return Color.GRAY

func _onNodeButtonPressed(nodeId: int) -> void:
	GameState.pindahKeNode(nodeId)
	var nodeType: MapNodeData.Type = GameState.petaNode[nodeId].type

	match nodeType:
		MapNodeData.Type.BATTLE, MapNodeData.Type.BOSS:
			GameState.mulaiPertarunganDariPeta(nodeId)
		MapNodeData.Type.SAFEZONE:
			var room_idx := nodeId % GameState.ROOM_SCENES.size()
			GameState.enter_exploration_room(GameState.ROOM_SCENES[room_idx])
		MapNodeData.Type.CHANCE:
			GameState.mulaiKejadianDariPeta(nodeId)
