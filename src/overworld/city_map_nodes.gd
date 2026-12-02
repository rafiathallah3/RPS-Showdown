extends Control

@onready var nodeContainer: Control = $nodeContainer
@onready var lineContainer: Node2D = $lineContainer
@onready var quitButton: AnimatedMenuButton = $quit

## Space kept free around the map (so nodes never touch the screen edge).
const MARGIN_PETA: Vector2 = Vector2(30, 30)
const UKURAN_NODE: float = 80.0
const SKALA_NODE_BOS: float = 1.4

# Set by hitungSkalaPeta(): 1.0 = normal size, smaller = map is shrunk to fit the screen.
var skalaPeta: float = 1.0
var jangkarPeta: Vector2 = Vector2.ZERO

func _ready() -> void:
	quitButton.activated.connect(_onQuitButtonPressed)  # setelah animasi klik selesai
	if GameState.petaNode.is_empty():
		GameState.buatPeta()
	drawMap()

func _onQuitButtonPressed() -> void:
	GameState.keluarKeMenu()

## Works out how much the map must shrink so that EVERY node fits on screen.
## The map is scaled around the Start node, so Start stays where it is.
func hitungSkalaPeta() -> void:
	skalaPeta = 1.0
	if GameState.petaNode.is_empty():
		return
	jangkarPeta = GameState.petaNode[0].position
	var area: Vector2 = get_viewport_rect().size
	var r: float = UKURAN_NODE * 0.5
	var s: float = 1.0
	for mapNode in GameState.petaNode:
		var d: Vector2 = mapNode.position - jangkarPeta
		if d.x + r > 0.0:
			s = minf(s, (area.x - MARGIN_PETA.x - jangkarPeta.x) / (d.x + r))
		if d.x - r < 0.0:
			s = minf(s, (jangkarPeta.x - MARGIN_PETA.x) / (r - d.x))
		if d.y + r > 0.0:
			s = minf(s, (area.y - MARGIN_PETA.y - jangkarPeta.y) / (d.y + r))
		if d.y - r < 0.0:
			s = minf(s, (jangkarPeta.y - MARGIN_PETA.y) / (r - d.y))
	skalaPeta = maxf(s, 0.2)

func posisiLayar(posisiAsli: Vector2) -> Vector2:
	return jangkarPeta + (posisiAsli - jangkarPeta) * skalaPeta

func drawMap() -> void:
	hitungSkalaPeta()
	for child in nodeContainer.get_children():
		child.queue_free()
	for child in lineContainer.get_children():
		child.queue_free()

	# Draw ALL connection lines, regardless of reveal state, so the full map shape is visible
	for mapNode in GameState.petaNode:
		for connectedId in mapNode.connections:
			var connectedNode: MapNodeData = GameState.petaNode[connectedId]
			drawConnectionLine(posisiLayar(mapNode.position), posisiLayar(connectedNode.position))

	# Draw ALL node buttons, regardless of reveal state
	for mapNode in GameState.petaNode:
		createNodeButton(mapNode)

func drawConnectionLine(fromPos: Vector2, toPos: Vector2) -> void:
	var line := Line2D.new()
	line.add_point(fromPos)
	line.add_point(toPos)
	line.width = maxf(1.5, 3.0 * skalaPeta)
	line.default_color = Color.WHITE
	lineContainer.add_child(line)

func createNodeButton(mapNode: MapNodeData) -> void:
	var button := Button.new()
	var nodeSize := Vector2(UKURAN_NODE, UKURAN_NODE) * skalaPeta
	if GameState.DATA_BOS.has(mapNode.bos):
		nodeSize *= SKALA_NODE_BOS   # node boss lebih besar supaya menonjol
	button.position = posisiLayar(mapNode.position) - nodeSize * 0.5
	button.size = nodeSize
	button.add_theme_font_size_override("font_size", maxi(8, int(button.get_theme_font_size("font_size") * skalaPeta)))

	var isCleared: bool = GameState.apakahLawanKalah("node_%d" % mapNode.id)

	if mapNode.revealed and GameState.DATA_BOS.has(mapNode.bos):
		button.text = GameState.DATA_BOS[mapNode.bos]["nama"].to_upper()   # nama boss di node-nya
		applyNodeStyle(button, getColorForType(mapNode.type))
	elif mapNode.revealed:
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
	var borderTebal: int = maxi(1, roundi(3.0 * skalaPeta))
	style.set_corner_radius_all(int(UKURAN_NODE * SKALA_NODE_BOS * skalaPeta))
	style.border_width_left = borderTebal
	style.border_width_right = borderTebal
	style.border_width_top = borderTebal
	style.border_width_bottom = borderTebal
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
		MapNodeData.Type.MINIBOSS: return Color(0.45, 0.12, 0.35)
	return Color.GRAY

func _onNodeButtonPressed(nodeId: int) -> void:
	GameState.pindahKeNode(nodeId)
	var nodeType: MapNodeData.Type = GameState.petaNode[nodeId].type

	match nodeType:
		MapNodeData.Type.BATTLE:
			GameState.mulaiPertarunganDariPeta(nodeId)
		MapNodeData.Type.BOSS, MapNodeData.Type.MINIBOSS:
			GameState.masukRuangBos(nodeId)   # ruangan boss + dialog dulu, baru duel
		MapNodeData.Type.SAFEZONE:
			var room_idx := nodeId % GameState.ROOM_SCENES.size()
			GameState.enter_exploration_room(GameState.ROOM_SCENES[room_idx])
		MapNodeData.Type.CHANCE:
			GameState.mulaiKejadianDariPeta(nodeId)
