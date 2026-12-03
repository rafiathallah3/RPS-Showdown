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

func _init(node_id: int, node_type: Type, node_position: Vector2) -> void:
	id = node_id
	type = node_type
	position = node_position
