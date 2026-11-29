extends CharacterBody2D
class_name Enemy
var direction := 1
@export var boss: bool = false
@export var sprite: Sprite2D
@export var hitbox: Area2D
@export var stats: EnemyStats
@export var damage_popup: DamagePopup
@export var iframe_timer: Timer
@export var hitbox_iframe: Area2D
@export var ray_cast_2d_left: RayCast2D
@export var ray_cast_2d_right: RayCast2D
@export var blood_particles: CPUParticles2D
@export var register_knockback: bool = false
@export var visibility_notifier: VisibleOnScreenNotifier2D
@export var idle_states: Array[String] = ["idle", "dying"]
const ENEMY_POISON_VFX_SCENE: PackedScene = preload("res://SampleProject/extra_scenes/effects/enemy_poison.tscn")
const GOLD_EXPLOSION_SCENE: PackedScene = preload("res://SampleProject/extra_scenes/effects/gold_explosion.tscn")
var is_hurt: bool = false
var stay_idle: bool = false
var poisoned: bool = false
var poison_bubbles: Node2D = null
var name_already_shown: bool = false
@export var reset_idle_when_staying_idle: bool = false
@export var agony: bool = false
@export var agony_effect: Node2D

static var body_hitbox_on_cooldown: bool = false
static var INVULNERABILITY_DURATION: float = 1

func _ready() -> void:
	if agony_effect:
		agony_effect.visible = agony
	body_hitbox_on_cooldown = false
	set_collision_mask_value(15, true)
	hitbox_iframe.set_collision_mask_value(2, true)
	if visibility_notifier:
		stay_idle = not visibility_notifier.is_on_screen()
		visibility_notifier.screen_entered.connect(setStayIdle.bind(false))
		visibility_notifier.screen_exited.connect(setStayIdle.bind(true))


func _process(delta: float) -> void:
	hitbox_iframe.set_collision_mask_value(2, (not body_hitbox_on_cooldown))
	
func turn_on_wall():
	if ray_cast_2d_right.is_colliding():
		direction = -1
		sprite.flip_h = true
	elif ray_cast_2d_left.is_colliding():
		direction = 1
		sprite.flip_h = false
		
func remove_glow_if_glowing():
	if sprite.self_modulate != Color.WHITE:
		sprite.self_modulate = Color(min(sprite.self_modulate.r+0.12, 1), min(sprite.self_modulate.g+0.12, 1), min(sprite.self_modulate.b+0.12, 1), sprite.self_modulate.a)

func calculate_damage(body, multiplier, chip_damage: int = 0, guard_break: bool = false, attribute: Global.Attribute = Global.Attribute.HIT, knockback: bool = false) -> int:
	const POISONED_MULTIPLIER: float = 0.5
	if poisoned:
		multiplier *= POISONED_MULTIPLIER
	return body.stats.calculateDamageTaken(stats.ATK, multiplier, chip_damage, guard_break, attribute, knockback)
	
func apply_damage(body, damage, attack_hitbox = hitbox_iframe, rehit_time: float = 0):
	body.damage_popup.popup(damage, 0)
	
	if body is HectorPlayer:
		body.stats.Stats["HP"] = max(body.stats.Stats["HP"]-damage, 0)
		body.is_hurt = true
		if body.stats.accessoryEquipped(Accessory.Accessories.STOIC_BELT) and not body.isGuarding() and damage < body.stats.Stats["MHP"]*0.07:
			body.is_hurt = false
		attack_hitbox.set_collision_mask_value(2, false)
	elif body is InnocentDevil:
		body.stats.Stats["Hearts"] = max(body.stats.Stats["Hearts"]-damage, 0)
		body.is_hurt = true
		attack_hitbox.set_collision_mask_value(14, false)
		
	if rehit_time > 0:
		var iframes_timer: Timer = Timer.new()
		add_child(iframes_timer)
		iframes_timer.wait_time = rehit_time
		iframes_timer.start()
		await iframes_timer.timeout
		resetHitbox(attack_hitbox)
		iframes_timer.queue_free()

func hit_target(multiplier: float, body, attack_hitbox = hitbox_iframe, chip_damage: int = 0, guard_break: bool = false, attribute: Global.Attribute = Global.Attribute.HIT, rehit_time: float = 1, knockback: bool = false):
	if stats.HP <= 0:
		return
	
	if not body_hitbox_on_cooldown or attack_hitbox != hitbox_iframe:
		body_hitbox_on_cooldown = true
		get_tree().create_timer(INVULNERABILITY_DURATION, false).timeout.connect(resetInvulnerability)
		var damage = calculate_damage(body, multiplier, chip_damage, guard_break, attribute, knockback)
		apply_damage(body, damage, attack_hitbox, rehit_time)
	if "facing_position" in self:
		if body is HectorPlayer and not body.isPetrified():
			if attribute == Global.Attribute.SLASH:
				body.setBloodForSlashDamage()
			else:
				body.resetBloodAttributes()
				
			if not body.is_on_floor():
				body.sprite.flip_h = self.facing_position == 1
			else:
				body.hurt_from_back = body.facing_position == self.facing_position
		elif body is InnocentDevil:
			if self.facing_position != body.facing_position:
				body.state_machine.current_state.turn_around()

func resetHitbox(attack_hitbox: Area2D) -> void:
	if stats.HP > 0:
		attack_hitbox.set_collision_mask_value(2, true)
		attack_hitbox.set_collision_mask_value(14, true)

static func resetInvulnerability() -> void:
	body_hitbox_on_cooldown = false

func setStayIdle(value: bool) -> void:
	stay_idle = value

func getHurtbox() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null

func applyPoison() -> void:
	if poisoned:
		return
	poisoned = true
	poison_bubbles = ENEMY_POISON_VFX_SCENE.instantiate()
	var hurtbox: CollisionShape2D = getHurtbox()
	var hurtbox_shape: Shape2D = hurtbox.shape
	var bubbles_offset: Vector2
	if hurtbox_shape is CircleShape2D:
		bubbles_offset = Vector2(hurtbox.position.x, hurtbox.position.y-hurtbox_shape.radius)
	elif hurtbox_shape is RectangleShape2D:
		bubbles_offset = Vector2(hurtbox.position.x, hurtbox.position.y-hurtbox_shape.size.y/2)
	poison_bubbles.position = bubbles_offset
	add_child(poison_bubbles)

func triggerGoldExplosion() -> void:
	var gold_explosion: GoldExplosion = GOLD_EXPLOSION_SCENE.instantiate()
	add_child(gold_explosion)
