extends Node2D
class_name GoldExplosion

@export var particles: GPUParticles2D
@export var gold_scene: PackedScene
@export var gold_timer: Timer
@export var sound: PolyphonicAudio
const BASE_COINS_TO_GENERATE: float = 10
var coins_to_generate: float = BASE_COINS_TO_GENERATE
var generated_coins: float = 0
var old_parent: Enemy

func _physics_process(delta: float) -> void:
	if old_parent:
		particles.global_position = old_parent.getHurtbox().global_position

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visible = false
	var enemy_target: Enemy = get_parent()
	var enemy_hurtbox: CollisionShape2D = enemy_target.getHurtbox()
	particles.global_position = enemy_hurtbox.global_position
	if enemy_hurtbox.shape is CircleShape2D:
		(particles.process_material as ParticleProcessMaterial).emission_box_extents.x = enemy_hurtbox.shape.radius
		(particles.process_material as ParticleProcessMaterial).emission_box_extents.y = enemy_hurtbox.shape.radius
	else:
		(particles.process_material as ParticleProcessMaterial).emission_box_extents.x = enemy_hurtbox.shape.size.x
		(particles.process_material as ParticleProcessMaterial).emission_box_extents.y = enemy_hurtbox.shape.size.y
	coins_to_generate += enemy_target.stats.LV/3
	if (enemy_hurtbox.shape is not CircleShape2D and enemy_hurtbox.shape.size.x <= 32 and enemy_hurtbox.shape.size.y <= 32):
		coins_to_generate /= 2
		
	sound.play_sound_effect_from_library("gold")
	old_parent = get_parent()
	self.reparent(MetSys.get_current_room_instance())
	particles.emitting = true
	gold_timer.timeout.connect(generateCoin)
	gold_timer.start()


func generateCoin() -> void:
	visible = true
	var coin: Money = gold_scene.instantiate()
	coin.global_position = particles.global_position
	coin.linear_velocity = Vector2(randf_range(-100, 100), randf_range(-400, -800))
	get_tree().create_tween().tween_property(coin, "modulate", Color.WHITE, 0.5).from(Color.TRANSPARENT)
	MetSys.get_current_room_instance().call_deferred("add_child", coin)
	generated_coins += 1
	if generated_coins >= coins_to_generate:
		gold_timer.stop()
		var tween = create_tween()
		sound.stop()
		sound.play_sound_effect_from_library("gold_finish")
		particles.emitting = false
		await particles.finished
		queue_free()
