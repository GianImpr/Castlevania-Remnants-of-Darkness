extends Node2D
class_name Water

@export var big_water_splash: PackedScene
@export var small_water_splash: PackedScene
@export var sound: PolyphonicAudio
@export var collision: CollisionShape2D
@export var water_sprite: Sprite2D
@export var apply_extra_gravity: bool
@export var detection: Area2D
@export var drowning_detection: Area2D
@export var allow_drowning: bool = false

var excluded_bodies: Array[CharacterBody2D]
var track_bodies: Array[CharacterBody2D]
static var can_produce_small_sound: bool = true
const SMALL_SPLASH_TIME_INTERVAL: float = 0.12
const VELOCITY_FOR_BIG_SPLASH: float = 500
const SPLASH_SPAWN_OFFSET: float = 30
const SPLASH_SIZE: float = 60
const ACTIVATE_WATER_COLLISION_AFTER_SECONDS: float = 0.1

func _ready() -> void:
	excluded_bodies.clear()
	track_bodies.clear()
	drowning_detection.position.y /= drowning_detection.global_scale.y
	get_tree().create_timer(ACTIVATE_WATER_COLLISION_AFTER_SECONDS, false).timeout.connect(activateCollision)

func _process(delta: float) -> void:
	for body: CharacterBody2D in track_bodies:
		if body.velocity.x != 0 and body not in excluded_bodies:
			if "drowning" in body and body.drowning:
				return
			excluded_bodies.append(body)
			triggerSmallSplash(body)
			get_tree().create_timer(SMALL_SPLASH_TIME_INTERVAL, false).timeout.connect(func(): excluded_bodies.erase(body))
			

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.velocity.y > 0:
			triggerBigSplash(body)
		track_bodies.append(body)
	else:
		triggerSmallSplash(body)

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		if body.velocity.y < 0:
			triggerBigSplash(body)
		track_bodies.erase(body)
		
func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.get_parent() is HectorPlayer:
		Global.player.in_heavy_water = apply_extra_gravity
		return
	_on_area_2d_body_entered(area.get_parent())
	
func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.get_parent() is HectorPlayer:
		Global.player.in_heavy_water = false
		return
	_on_area_2d_body_exited(area.get_parent())

func triggerBigSplash(body: Node2D) -> void:
	if body is Enemy and body.stats.HP <= 0:
		return

	var big_splash = big_water_splash.instantiate()
	var x_pos: float = min(body.global_position.x-SPLASH_SPAWN_OFFSET, water_sprite.global_position.x-water_sprite.texture.get_size().x*water_sprite.scale.x/2+collision.shape.size.x*collision.global_scale.x-SPLASH_SIZE)
	x_pos = max(x_pos, water_sprite.global_position.x-water_sprite.texture.get_size().x*water_sprite.scale.x/2)
	
	big_splash.global_position = Vector2(x_pos, global_position.y+get_child(0).position.y)
	if Global.screen != Global.ScreenType.TRANSITION:
		MetSys.get_current_room_instance().add_child(big_splash)
	else:
		big_splash.queue_free()
		return
		
	sound.play_sound_effect_from_library("big_splash")
	if body.velocity.y > VELOCITY_FOR_BIG_SPLASH:
		big_splash.bigSplash()
	else:
		big_splash.smallSplash()

func triggerSmallSplash(body: Node2D) -> void:
	if body is Enemy and body.stats.HP <= 0:
		return

	var small_splash = small_water_splash.instantiate()
	var x_pos: float = min(body.global_position.x-SPLASH_SPAWN_OFFSET, (water_sprite.global_position.x-water_sprite.texture.get_size().x*water_sprite.scale.x/2)+collision.shape.size.x*collision.global_scale.x-SPLASH_SIZE)
	x_pos = max(x_pos, water_sprite.global_position.x-water_sprite.texture.get_size().x*water_sprite.scale.x/2)
		
	small_splash.global_position = Vector2(x_pos, global_position.y+get_child(0).position.y)
	if Global.screen != Global.ScreenType.TRANSITION:
		MetSys.get_current_room_instance().add_child(small_splash)
	else:
		small_splash.queue_free()
		return
		
	if can_produce_small_sound:
		can_produce_small_sound = false
		get_tree().create_timer(SMALL_SPLASH_TIME_INTERVAL, false).timeout.connect(func(): can_produce_small_sound = true)
		sound.play_sound_effect_from_library("small_splash")
		
	
func _on_drowning_entered(body: Node2D) -> void:
	body.startDrowning()
	
func _on_drowning_exited(body: Node2D) -> void:
	body.stopDrowning()

func activateCollision() -> void:
	drowning_detection.set_deferred("monitoring",  allow_drowning)
	detection.set_deferred("monitoring", true)
