extends State
class_name DullahanAntiAirHead
var phase: int
@export var head_hitbox: CollisionShape2D
@export var head_light: PointLight2D

func enter():
	player.velocity.x = 0
	animation.call_deferred("stop")
	phase = 0
	
func exit():
	pass
	
func Update(delta: float):
	if phase == 0:
		phase = 1
		head_hitbox.set_deferred("disabled", false)
		animation.play("throw_head", -1, 1.5)
		_enlight_head(Color.YELLOW)
		await animation.animation_finished
		head_hitbox.set_deferred("disabled", true)
		animation.play("catch_head", -1, -1.5, true)
		await animation.animation_finished
		Transitioned.emit(self, "teleport")
		
func _enlight_head(color: Color) -> void:
	var tween = get_tree().create_tween()
	sound.get_child(0).play_sound_effect_from_library("head_light")
	head_light.color = color
	tween.tween_property(head_light, "energy", 15, 0.5)
	await tween.finished
	tween = get_tree().create_tween()
	tween.tween_property(head_light, "energy", 0, 0.5)
	await tween.finished
