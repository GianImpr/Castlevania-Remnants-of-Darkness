extends StaticBody2D
class_name DialogueBoxTrigger

@export var flag_id: int
@export var repeat_if_unchecked_dialogue_id: int
@export var detection: Area2D
static var startDialogue: Callable

func _on_area_2d_area_entered(area: Area2D) -> void:
	if Global.player.stats.dialogue_flags[flag_id]:
		queue_free()
		return
	if repeat_if_unchecked_dialogue_id == 0:
		Global.player.stats.dialogue_flags[flag_id] = true
	else:
		Global.player.stats.dialogue_flags[flag_id] = Global.player.stats.dialogue_flags[repeat_if_unchecked_dialogue_id]
		
	if repeat_if_unchecked_dialogue_id == 0 or not Global.player.stats.dialogue_flags[repeat_if_unchecked_dialogue_id]:
		Global.dialogue_screen.dialogue_entries = Game.get_singleton().dialogue_compendium[flag_id-1]
		startDialogue.call()
