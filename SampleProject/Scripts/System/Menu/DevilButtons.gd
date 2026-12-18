extends Menu
class_name DevilButtons
@export var skill_description: Label

func ready() -> void:
	pass
	
func on_focused(which: InventoryButton):
	sound.play_sound_effect_from_library("cursor")
	var devil: InnocentDevil = Global.player.innocent_devil
	skill_description.text = devil.stats.getSkillByName(which.text).description

func on_button_pressed(which):
	sound.play_sound_effect_from_library("denied")
