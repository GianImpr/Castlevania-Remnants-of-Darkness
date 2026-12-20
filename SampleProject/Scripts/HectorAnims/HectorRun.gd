extends State
class_name HectorRun

const BLEND: float = -1
const ANIM_NAME: String = "run_start"
var can_perfect_guard: bool = true
static var play_landing_run_animation: bool
static var force_run_for_seconds: float
static var forced_run_direction: int
signal forced_run_finished

func enter():
	if not player.skip_run_start and not play_landing_run_animation:
		animation.play("run_start", BLEND, 1)
	elif play_landing_run_animation:
		animation.play("landing_moving")
		play_landing_run_animation = false
	else:
		animation.play("run", BLEND, 1)
		
	if force_run_for_seconds > 0:
		get_tree().create_timer(force_run_for_seconds, false).timeout.connect(endForcedRun)
		Global.player.direction = forced_run_direction

func Update(delta: float):
	if not animation.is_playing():
		animation.play("run", BLEND, 1)
		animation.seek(0)
	
func Physics_Update(delta: float):
	#Continue the run animation if not stopping
	if not animation.is_playing():
		animation.play("run", -1, 1)

	if force_run_for_seconds > 0:
		player.direction = forced_run_direction

	can_move_with_momentum(false)
	can_turn()

	if force_run_for_seconds > 0:
		return

	can_perform(Actions.JUMP, true)
	can_perform(Actions.BACKDASH, true)
	can_perform(Actions.CROUCH, false)
	can_attack()
	can_fall(true)
	check_is_hurt()
	can_guard()
	can_die()

	#If stopped moving while you just started running, go to idle state
	if not player.direction and animation.current_animation == "run_start" and force_run_for_seconds <= 0:
		Transitioned.emit(self, "idle")
	elif not player.direction and force_run_for_seconds <= 0:
		Transitioned.emit(self, "run_end")

func endForcedRun() -> void:
	Transitioned.emit(self, "run_end")
	player.velocity.x = 0
	force_run_for_seconds = 0
	forced_run_finished.emit()
