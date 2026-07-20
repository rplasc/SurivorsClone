extends Sprite2D


# Per-spawn init. Called by the spawner for both fresh and reused (pooled) nodes.
func pool_reset() -> void:
	visible = true
	$snd_explosion.play()
	$AnimationPlayer.stop()
	$AnimationPlayer.play("explode")

func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	Pool.release(self)
