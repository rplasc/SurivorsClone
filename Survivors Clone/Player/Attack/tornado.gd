extends Area2D


var level = 1
var hp = 9999
var speed = 100.0
var damage = 5
var attack_size = 1.0
var knockback_amount = 100

var last_movement = Vector2.ZERO
var angle = Vector2.ZERO
var angle_less = Vector2.ZERO
var angle_more = Vector2.ZERO

# Scene default scale the spawn tween grows from (see tornado.tscn).
const BASE_SCALE = Vector2(0.1, 0.1)

var _initial_tween: Tween
var _angle_tween: Tween

signal remove_from_array(object)

@onready var player = get_tree().get_first_node_in_group("player")
@onready var timer = $Timer
@onready var snd_attack = $snd_attack

# Per-spawn init. Called by the spawner for both fresh and reused (pooled) nodes.
func pool_reset():
	# Stats are identical across levels except knockback, which increases at level 4.
	hp = 9999
	speed = 100.0
	damage = 5
	knockback_amount = 125 if level >= 4 else 100
	attack_size = 1.0 * (1 + player.spell_size)

	scale = BASE_SCALE

	var move_to_less = Vector2.ZERO
	var move_to_more = Vector2.ZERO
	if last_movement.x != 0 and last_movement.y != 0:
		# diagonal case
		move_to_less = global_position + Vector2(last_movement.x, last_movement.y * randf_range(0,0.75)) * 500
		move_to_more = global_position + Vector2(last_movement.x * randf_range(0, 0.75), last_movement.y) * 500
	elif last_movement.y != 0:
		# up/down case
		move_to_less = global_position + Vector2(randf_range(-1,-0.25), last_movement.y) * 500
		move_to_more = global_position + Vector2(randf_range(0.25, 1), last_movement.y) * 500
	elif last_movement.x != 0:
		# left/right case
		move_to_less = global_position + Vector2(last_movement.x, randf_range(-1, -0.25)) * 500
		move_to_more = global_position + Vector2(last_movement.x, randf_range(0.25, 1)) * 500

	angle_less = global_position.direction_to(move_to_less)
	angle_more = global_position.direction_to(move_to_more)

	# Kill any tweens still running from a previous use before starting new ones.
	if _initial_tween != null and _initial_tween.is_valid():
		_initial_tween.kill()
	if _angle_tween != null and _angle_tween.is_valid():
		_angle_tween.kill()

	_initial_tween = create_tween().set_parallel(true)
	_initial_tween.tween_property(self, "scale", Vector2(1,1) * attack_size, 3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	var final_speed = speed
	speed = speed / 5.0
	_initial_tween.tween_property(self, "speed", final_speed, 6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_initial_tween.play()

	_angle_tween = create_tween()
	var set_angle = randi_range(0, 1)
	if set_angle == 1:
		angle = angle_less
		_angle_tween.tween_property(self, "angle", angle_more, 2)
		_angle_tween.tween_property(self, "angle", angle_less, 2)
		_angle_tween.set_loops()
	else:
		angle = angle_more
		_angle_tween.tween_property(self, "angle", angle_less, 2)
		_angle_tween.tween_property(self, "angle", angle_more, 2)
		_angle_tween.set_loops()
	_angle_tween.play()

	snd_attack.play()
	timer.start()

func _physics_process(delta: float) -> void:
	position += angle * speed * delta


func _on_timer_timeout() -> void:
	if _angle_tween != null and _angle_tween.is_valid():
		_angle_tween.kill()
	emit_signal("remove_from_array", self)
	Pool.release(self)
