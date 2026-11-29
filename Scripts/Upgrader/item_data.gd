class_name ItemData
extends Resource 

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D 
@export var tier: TierData
@export var upgrade_power_override: float = -1.0 

func get_upgrade_price() -> float: 
	if upgrade_power_override >= 0.0: 
		return upgrade_power_override 
	return tier.default_sacrifice_price if tier != null else 0.0 

func get_tier_name() -> String: 
	return tier.display_name if tier != null else "Unknown"
	
func get_tier_rank() -> int: 
	return tier.rank if tier != null else 0 
	
