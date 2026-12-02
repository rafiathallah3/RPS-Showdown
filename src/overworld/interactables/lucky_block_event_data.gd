class_name LuckyBlockEventData
extends Resource

enum ActionType {
	KICK_TO_MENU,
	QUIT_GAME,
	BACK_TO_MAP,
	START_BATTLE,
	GRANT_REVEAL_ITEM,
}

@export var id: String = "custom_event"
@export var label: String = "Something happened!"
@export var action_type: ActionType = ActionType.BACK_TO_MAP
## Input your desired chance (e.g., 20 for 20%, 50 for 50%). Normalized automatically against all events.
@export_range(0.0, 100.0, 0.1, "suffix:%") var chance_input: float = 25.0
