extends Node

## Generic object pool (autoload singleton "Pool").
##
## Reuses short-lived nodes instead of the instantiate()/queue_free() churn that
## dominates a bullet-heaven game (projectiles, gems, explosions, enemies).
##
## Contract for pooled nodes:
##   - Implement `pool_reset()` containing all per-spawn initialization
##     (the logic that used to live in `_ready`). The spawner calls it after the
##     node is added to the tree, for BOTH freshly instantiated and reused nodes.
##   - Call `Pool.release(self)` where the node previously called `queue_free()`.
##
## Usage by a spawner:
##   var node = Pool.acquire(some_packed_scene)
##   node.position = ...      # set spawn state
##   parent.add_child(node)
##   node.pool_reset()        # (re)initialize

var _free_lists := {}  # PackedScene -> Array[Node]

func acquire(scene: PackedScene) -> Node:
	var list = _free_lists.get(scene)
	var node: Node
	if list != null and not list.is_empty():
		node = list.pop_back()
	else:
		node = scene.instantiate()
		node.set_meta("_pool_scene", scene)
	# Mark as live so a fresh release cycle is accepted.
	node.set_meta("_pool_parked", false)
	return node

func release(node: Node) -> void:
	var scene = node.get_meta("_pool_scene", null)
	if scene == null:
		# Not a pooled node (or meta lost) - fall back to normal free.
		node.queue_free()
		return
	# Guard against a node being released twice before its deferred park runs
	# (e.g. a projectile that hits two enemies in the same frame) - a double park
	# would put the same node in the free list twice.
	if node.get_meta("_pool_parked", false):
		return
	node.set_meta("_pool_parked", true)
	# Defer the detach + free-list insertion so it is safe to call from inside a
	# physics/collision callback, and so the node cannot be re-acquired before its
	# old parent has actually released it (which would trigger a double-parent error).
	_do_release.call_deferred(node, scene)

func _do_release(node: Node, scene: PackedScene) -> void:
	if not is_instance_valid(node):
		return
	var parent = node.get_parent()
	if parent != null:
		parent.remove_child(node)
	var list = _free_lists.get(scene)
	if list == null:
		list = []
		_free_lists[scene] = list
	list.append(node)

## Free every parked node and empty the pool. Call this when (re)starting a run:
## pooled nodes cache scene-specific references (e.g. the player), so carrying them
## across a scene reload would leave them pointing at freed nodes.
func clear_all() -> void:
	for scene in _free_lists:
		for node in _free_lists[scene]:
			if is_instance_valid(node):
				node.queue_free()
	_free_lists.clear()
