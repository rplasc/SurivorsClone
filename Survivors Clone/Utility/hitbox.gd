extends Area2D

@export var damage = 1
@onready var collision = $CollisionShape2D
@onready var disableTimer = $DisableHitboxTimer

func tempdisable():
	collision.call_deferred("set", "disabled", true)
	disableTimer.start()

# Restore to a fresh state when the owner is reused from the object pool.
func reset():
	disableTimer.stop()
	collision.set_deferred("disabled", false)


func _on_disable_hitbox_timer_timeout() -> void:
	collision.call_deferred("set", "disabled", false)
