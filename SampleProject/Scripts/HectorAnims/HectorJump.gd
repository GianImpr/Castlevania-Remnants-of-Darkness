extends State
class_name HectorJump
@export var JUMP_VELOCITY: float
var can_perfect_guard: bool = true
var snapped_on_platform: bool
const DOUBLE_JUMP_AFTER: float = 0.1
var double_jump_ready: bool
var FALLING_ANIM_OFFSET: float = 0.3

func enter():
	snapped_on_platform = false
	double_jump_ready = false
	get_tree().create_timer(DOUBLE_JUMP_AFTER, false).timeout.connect(func(): double_jump_ready = true)
	if player.direction == 0:
		animation.play("jump")
	else:
		animation.play("diagonal_jump")
	animation.seek(0)
	player.velocity.y = JUMP_VELOCITY
	if not player.dive_kicking:
		sound.play_sound_effect_from_library("jump")
	else:
		player.can_double_jump = true

func exit():
	player.dive_kicking = false

	
func Physics_Update(delta: float):
	if not Input.is_action_pressed("jump") and player.velocity.y < 0 and not snapped_on_platform and not player.dive_kicking:
		player.velocity.y *= 0.95*delta
		if animation.current_animation_position < FALLING_ANIM_OFFSET:
			animation.seek(FALLING_ANIM_OFFSET)
		
	#Check if player should get pushed above a one-way platform
	if animation.current_animation_position <= 0.6 and player.raycast.is_colliding() and player.raycast.get_collider() is TileMapLayer and player.velocity.y > 100 and not snapped_on_platform:
		var collider: TileMapLayer = player.raycast.get_collider()
		var collision_position: Vector2 = player.raycast.get_collision_point()
		var tile_coords = collider.local_to_map(collision_position)
		var tile: TileData = collider.get_cell_tile_data(tile_coords)
		if tile and tile.is_collision_polygon_one_way(1, 0):
			snapped_on_platform = true
			player.position.y = collision_position.y - Global.player.hurtbox.shape.get_rect().size.y -42
			#get_tree().create_tween().tween_property(player, "global_position", player.position-abs(collision_position-player.position), 0.05)
	
	if not animation.is_playing():
		animation.play("falling")
	
	can_move_with_momentum(player.velocity.y < 200)
	can_turn()
	can_attack()
	can_land()
	can_die()
	if double_jump_ready:
		can_double_jump()
	check_is_blocking()
	check_is_hurt()
