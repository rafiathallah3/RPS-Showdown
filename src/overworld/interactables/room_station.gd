class_name RoomStation
extends Interactable
## Interactable yang membuka scene UI station (mis. Barter Shop atau Upgrader) sebagai overlay di ruangan.

@export var station_scene: PackedScene
@export var station_id: String = "shop"


func interact(_player: Node2D, room: Node) -> void:
	if not is_interactable:
		return
	if station_scene == null:
		push_warning("RoomStation: station_scene belum diisi pada '%s'." % name)
		return
	if room != null and room.has_method("buka_station"):
		room.buka_station(station_id, station_scene)
