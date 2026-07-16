## object_pool.gd — Generic scene-instance object pool (Autoload)
## Pools keyed by scene path. Avoids repeated instantiation / freeing.
extends Node

# ---------------------------------------------------------------------------
# Pool storage
# ---------------------------------------------------------------------------
## Key = scene resource path (String)
## Value = Array[Node] of inactive instances waiting to be reused
var _pools: Dictionary = {}

## Pre-loaded PackedScene cache
var _scene_cache: Dictionary = {}


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Retrieve a pooled instance (or create a new one). Adds it as child of [parent].
func get_instance(scene_path: String, parent: Node) -> Node:
	var instance: Node = _pop_from_pool(scene_path)
	if instance == null:
		var packed := _get_packed_scene(scene_path)
		if packed == null:
			push_error("ObjectPool: failed to load scene '%s'" % scene_path)
			return null
		instance = packed.instantiate()

	if instance.get_parent() != null:
		instance.get_parent().remove_child(instance)

	parent.add_child(instance)
	instance.visible = true
	instance.process_mode = Node.PROCESS_MODE_INHERIT
	if instance.has_method("activate"):
		instance.activate()
	return instance


## Return an instance to the pool for future reuse.
func return_instance(node: Node) -> void:
	if node == null:
		return
	var scene_path := node.scene_file_path
	if scene_path.is_empty():
		# Cannot pool nodes that were not instantiated from a scene file.
		node.queue_free()
		return

	if node.has_method("deactivate"):
		node.deactivate()

	node.visible = false
	node.process_mode = Node.PROCESS_MODE_DISABLED

	if node.get_parent() != null:
		node.get_parent().remove_child(node)

	if not _pools.has(scene_path):
		_pools[scene_path] = [] as Array[Node]
	_pools[scene_path].append(node)


## Pre-warm the pool with [count] instances.
func preload_pool(scene_path: String, count: int) -> void:
	var packed := _get_packed_scene(scene_path)
	if packed == null:
		push_error("ObjectPool: cannot preload '%s'" % scene_path)
		return

	if not _pools.has(scene_path):
		_pools[scene_path] = [] as Array[Node]

	for i: int in range(count):
		var inst := packed.instantiate()
		inst.visible = false
		inst.process_mode = Node.PROCESS_MODE_DISABLED
		_pools[scene_path].append(inst)


## Clear a specific pool, freeing all cached instances.
func clear_pool(scene_path: String) -> void:
	if _pools.has(scene_path):
		for node: Node in _pools[scene_path]:
			if is_instance_valid(node):
				node.queue_free()
		_pools.erase(scene_path)


## Clear every pool.
func clear_all() -> void:
	for key: String in _pools.keys():
		clear_pool(key)
	_pools.clear()
	_scene_cache.clear()


# ---------------------------------------------------------------------------
# Internal
# ---------------------------------------------------------------------------
func _pop_from_pool(scene_path: String) -> Node:
	if not _pools.has(scene_path):
		return null
	var pool: Array = _pools[scene_path]
	while pool.size() > 0:
		var node: Node = pool.pop_back()
		if is_instance_valid(node):
			return node
	return null


func _get_packed_scene(scene_path: String) -> PackedScene:
	if _scene_cache.has(scene_path):
		return _scene_cache[scene_path] as PackedScene
	if not ResourceLoader.exists(scene_path):
		return null
	var packed := load(scene_path) as PackedScene
	if packed:
		_scene_cache[scene_path] = packed
	return packed
