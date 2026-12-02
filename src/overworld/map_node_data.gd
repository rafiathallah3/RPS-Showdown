class_name MapNodeData
extends RefCounted

enum Type { START, BATTLE, SAFEZONE, CHANCE, BOSS, MINIBOSS }

var id: int
var type: Type
var connections: Array[int] = []
var position: Vector2
var visited: bool = false
var revealed: bool = false
## id boss di node ini ("valentine", "cataclysm", "deus"), kosong = node biasa.
var bos: String = ""

func _init(nodeId: int, nodeType: Type, nodePosition: Vector2) -> void:
	id = nodeId
	type = nodeType
	position = nodePosition
