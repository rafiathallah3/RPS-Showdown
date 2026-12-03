class_name TierData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var rank: int = 10  # Setiap tier naik kelipatan 10
@export var color: Color = Color.WHITE
@export_range(0.0, 100000.0, 1.0) var upgrade_cost: float = 100.0
@export_range(0.0, 100000.0, 1.0) var default_sacrifice_price: float = 15.0
@export_range(0.0, 1000.0, 0.1) var drop_weight: float = 55.0

