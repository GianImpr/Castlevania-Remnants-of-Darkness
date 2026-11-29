extends RigidBody2D
@export var stats: Projectile
@export var sprite: Sprite2D
@export var hitbox_iframe: CollisionShape2D
@export var animation: AnimationPlayer
@export var hurtbox: CollisionShape2D
@export var sound: PolyphonicAudio
@export var attribute: Global.Attribute = Global.Attribute.HIT
var thrower_ATK: int
var thrower: Enemy

func _physics_process(delta: float) -> void:
	move_local_x(delta)
	if get_contact_count() > 0 or thrower == null:
		destroy()

func _on_area_2d_area_entered(area: Area2D) -> void:
	var body = area.get_parent()
	if not body.is_hurt:
		var damage = calculate_damage(body)
		apply_damage(body, damage)
	if stats.destroy_on_contact:
		destroy()

func calculate_damage(body) -> int:
	return stats.calculate_damage(body)
		
func apply_damage(body, damage):
	stats.apply_damage(body, damage)
	
func destroy():
	set_collision_layer_value(3, false)
	set_deferred("sleeping", true)
	animation.play("destroy", -1, 1.5)
