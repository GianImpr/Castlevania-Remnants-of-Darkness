extends Control
class_name BossBar
@export var animation: AnimationPlayer
var enemy: Enemy:
	set(value):
		enemy = value
		await get_tree().create_timer(0.01).timeout
		if is_single_bar and twin_right_bar.enemy != null:
			twin_left_bar.enemy = value
		else:
			prepareBar(enemy)
		
@export var yellow_bar: TextureProgressBar
@export var blue_bar: TextureProgressBar
@export var yellow_damage: TextureProgressBar
@export var blue_damage: TextureProgressBar
@export var damage_display_duration: Timer
@export var label: Label
@export var orb_animation: AnimationPlayer
@export var twin_boss_bar: BossBar
@export var twin_left_bar: BossBar
@export var twin_right_bar: BossBar
@export var is_single_bar: bool
var displayed_HP: int = 0
var displayed_MHP: int = 1
var damage_deplete_tween: Tween

func _ready():
	if is_single_bar:
		visible = false
		Global.boss_bar = self
	
func prepareBar(body: Enemy):
	displayed_HP = body.stats.HP
	displayed_MHP = body.stats.HP
	label.text = body.stats.enemy_name
	animation.play("initialize")
	if orb_animation != null:
		orb_animation.play("pulse_slow")
	
func _process(delta: float) -> void:
	if enemy == null and ((visible and is_single_bar) or (not is_single_bar and twin_boss_bar.enemy == null and get_parent().get_parent().visible)):
		animation.play("vanish")
		await animation.animation_finished
		if orb_animation != null:
			orb_animation.stop()
	if enemy == null:
		return
	if displayed_HP > enemy.stats.HP:
		displayed_HP = enemy.stats.HP
		if animation.current_animation == "initialize":
			await get_tree().create_timer(0.1).timeout
			yellow_damage.value = 500
			blue_damage.value = 500
		animation.play("shake")
		damage_display_duration.start()
		updateBar()
		if enemy.stats.HP <= displayed_MHP/2 and orb_animation != null:
			orb_animation.play("pulse_fast")
		
func updateBar():
	yellow_bar.value = float(displayed_HP)/(displayed_MHP/2)*yellow_bar.max_value
	blue_bar.value = float(displayed_HP-displayed_MHP/2)/(displayed_MHP/2)*blue_bar.max_value


func _on_damage_display_timeout() -> void:
	if blue_bar.value < blue_damage.value:
		damage_deplete_tween = get_tree().create_tween()
		damage_deplete_tween.set_ease(Tween.EaseType.EASE_OUT)
		damage_deplete_tween.tween_property(blue_damage, "value", blue_bar.value, 0.5)
		await damage_deplete_tween.finished
	if yellow_bar.value < yellow_damage.value:
		damage_deplete_tween = get_tree().create_tween()
		damage_deplete_tween.set_ease(Tween.EaseType.EASE_OUT)
		damage_deplete_tween.tween_property(yellow_damage, "value", yellow_bar.value, 0.5)
