extends Area2D


var level = 1
var hp = 1
var speed = 100
var damage = 5
var knockback_amount = 100
var attack_size = 1.0

var target = Vector2.ZERO
var angle = Vector2.ZERO

# Scene default scale the spawn tween grows from (see ice_spear.tscn).
const BASE_SCALE = Vector2(0.1, 0.1)

# Per-level stats. attack_size is derived from the player's spell_size, so it lives
# in pool_reset rather than the table.
const LEVELS = {
	1: {"hp": 1, "speed": 100, "damage": 5, "knockback_amount": 100},
	2: {"hp": 1, "speed": 100, "damage": 5, "knockback_amount": 100},
	3: {"hp": 2, "speed": 100, "damage": 8, "knockback_amount": 100},
	4: {"hp": 2, "speed": 100, "damage": 8, "knockback_amount": 100},
}

var _scale_tween: Tween

@onready var player = get_tree().get_first_node_in_group("player")
@onready var timer = $Timer
@onready var snd_play = $snd_play
signal remove_from_array(object)

# Per-spawn init. Called by the spawner for both fresh and reused (pooled) nodes.
func pool_reset():
	angle = global_position.direction_to(target)
	rotation = angle.angle() + deg_to_rad(135)
	var stats = LEVELS.get(level, LEVELS[1])
	hp = stats["hp"]
	speed = stats["speed"]
	damage = stats["damage"]
	knockback_amount = stats["knockback_amount"]
	attack_size = 1.0 * (1 + player.spell_size)

	scale = BASE_SCALE
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector2(1, 1) * attack_size, 1).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_scale_tween.play()

	snd_play.play()
	timer.start()

func _physics_process(delta):
	position += angle * speed * delta

func enemy_hit(charge = 1):
	hp -= charge
	if hp <= 0:
		emit_signal("remove_from_array", self)
		Pool.release(self)


func _on_timer_timeout():
	emit_signal("remove_from_array", self)
	Pool.release(self)
