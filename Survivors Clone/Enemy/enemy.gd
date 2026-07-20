extends CharacterBody2D


@export var movement_speed = 20.0
@export var hp = 10
@export var knockback_recovery = 3.5
@export var experience = 1
@export var enemy_damage = 1
var knockback = Vector2.ZERO

# Captured once from the exported value so a pooled enemy can restore full HP on reuse.
var _starting_hp = 0
# Guards against death() running twice before the deferred pool release happens.
var _dead = false

# Enemies farther than this from the player (squared px; ~800px) are off-screen and
# not an immediate threat, so they re-steer only once every FAR_UPDATE_INTERVAL frames.
const FAR_DISTANCE_SQ = 640000.0
const FAR_UPDATE_INTERVAL = 6
# How strongly an enemy steers out of a pile-up so hordes spread around the player.
const SEPARATION_WEIGHT = 0.35
var _far_frames = 0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var loot_base = get_tree().get_first_node_in_group("loot")
@onready var sprite = $Sprite2D
@onready var anim = $AnimationPlayer
@onready var snd_hit = $snd_hit
@onready var hitBox = $Hitbox
@onready var hurtBox = $HurtBox

var death_anim = preload("res://Enemy/explosion.tscn")
var exp_gem = preload("res://Objects/experience_gem.tscn")

signal remove_from_array(object)

func _ready():
	_starting_hp = hp

# Per-spawn init. Called by the spawner for both fresh and reused (pooled) nodes.
func pool_reset():
	_dead = false
	hp = _starting_hp
	knockback = Vector2.ZERO
	velocity = Vector2.ZERO
	visible = true
	anim.play("walk")
	hitBox.damage = enemy_damage
	hitBox.reset()
	hurtBox.reset()

func _physics_process(_delta):
	var to_player = player.global_position - global_position
	# Throttle far, off-screen enemies to every Nth physics frame.
	if to_player.length_squared() > FAR_DISTANCE_SQ:
		_far_frames += 1
		if _far_frames < FAR_UPDATE_INTERVAL:
			return
		_far_frames = 0

	knockback = knockback.move_toward(Vector2.ZERO, knockback_recovery)
	var direction = to_player.normalized()

	# Separation: bias away from whatever this body is currently piled against.
	# Reuses the collision data the previous move_and_slide already produced, so it
	# costs nothing extra - no neighbour queries or per-enemy detection areas.
	var separation = Vector2.ZERO
	for idx in get_slide_collision_count():
		separation += get_slide_collision(idx).get_normal()
	if separation != Vector2.ZERO:
		direction = (direction + separation.normalized() * SEPARATION_WEIGHT).normalized()

	velocity = direction * movement_speed
	velocity += knockback
	move_and_slide()

	if direction.x > 0.1:
		sprite.flip_h = true
	elif direction.x < -0.1:
		sprite.flip_h = false

func death():
	if _dead:
		return
	_dead = true
	emit_signal("remove_from_array", self)
	var enemy_death = Pool.acquire(death_anim)
	enemy_death.scale = sprite.scale
	enemy_death.global_position = global_position
	get_parent().call_deferred("add_child", enemy_death)
	enemy_death.call_deferred("pool_reset")
	var new_gem = Pool.acquire(exp_gem)
	new_gem.global_position = global_position
	new_gem.experience = experience
	loot_base.call_deferred("add_child", new_gem)
	new_gem.call_deferred("pool_reset")
	Pool.release(self)

func _on_hurt_box_hurt(damage, angle, knockback_amount):
	hp -= damage
	knockback = angle * knockback_amount
	if hp <= 0:
		death()
	else:
		snd_hit.play()
