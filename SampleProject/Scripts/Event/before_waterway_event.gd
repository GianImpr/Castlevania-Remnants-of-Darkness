extends DialogueBoxTrigger

func _on_area_2d_area_entered(area: Area2D) -> void:
	super(area)
	detection.set_deferred("monitoring", false)
	await Global.dialogue_screen.dialogue_ended
	Global.player.forceRun(-1, 0.5)
	await (Global.player.state_machine.current_state as HectorRun).forced_run_finished
	detection.set_deferred("monitoring", true)
