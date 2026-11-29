extends AnimatableBody2D
@export var animation: AnimationPlayer
@export var sound: PolyphonicAudio
var current_state = "idle"
var position_y: float = 0

func _physics_process(delta: float) -> void:
	position = (Vector2(position.x, position_y) / 2.0).round() * 2.0

func _on_activationbox_area_entered(area: Area2D) -> void:
	if current_state == "idle":
		animation.play("activate")
		current_state = "activate"
		sound.play_sound_effect_from_library("activate")
		await animation.animation_finished
		var tween = create_tween()
		tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.set_loops()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(self, "position_y", -500, 5)
		tween.tween_property(self, "position_y", 0, 5)
