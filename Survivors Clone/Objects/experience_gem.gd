extends Area2D


@export var experience = 1

var spr_green = preload("res://Textures/Items/Gems/Gem_green.png")
var spr_blue = preload("res://Textures/Items/Gems/Gem_blue.png")
var spr_red = preload("res://Textures/Items/Gems/Gem_red.png")

var target = null
var speed = -1

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var sound = $snd_collected

# Per-spawn init. Called by the spawner for both fresh and reused (pooled) nodes.
func pool_reset() -> void:
	target = null
	speed = -1
	sprite.visible = true
	collision.set_deferred("disabled", false)
	if experience < 5:
		sprite.texture = spr_green
	elif experience < 20:
		sprite.texture = spr_blue
	else:
		sprite.texture = spr_red

func _physics_process(delta: float) -> void:
	if target != null:
		global_position = global_position.move_toward(target.global_position, speed)
		speed += 2 * delta

func collect():
	sound.play()
	collision.call_deferred("set", "disabled", true)
	sprite.visible = false
	return experience

func _on_snd_collected_finished() -> void:
	Pool.release(self)
