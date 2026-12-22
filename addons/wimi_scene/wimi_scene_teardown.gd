class_name WimiSceneTeardown
extends Node
## Frees a scene that was taken out of the tree a piece at a time, so a huge
## world going away never holds the game in one long frame.
##
##   get_tree().root.remove_child(world)
##   teardown.begin(world)          # freed over the next frames
##
## Nodes go from the leaves up (a parent once its children are gone), until a
## frame's `budget_usec` is spent. Before that, every connection made from
## outside the scene (the SceneTree, root window, autoloads, the rest of the
## game, multiplayer API, Input, servers, resources) to one of its nodes is cut,
## so nothing calls into it while it waits. That costs as much as the scene is
## big: a stage leaving a running world doesn't pay for the whole world.
## Timers from get_tree().create_timer(), pending awaits and lambdas held
## elsewhere can still reach its nodes until they are freed: such handlers
## should check is_inside_tree() first.
##
## A node whose own data is costly to free can define `release_step() -> bool`:
## it is called before the node is freed, once per turn, until it returns
## false. Whatever is left when this node exits the tree is freed at once.

## Microseconds of freeing per frame.
@export var budget_usec := 8000

var _stack: Array = []
var _total := 1
var _freed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(not _stack.is_empty())


func _exit_tree() -> void:
	finish_now()


## Takes `scene` (already out of the tree) to free over the coming frames.
## `node_count` (for fraction()) is counted when not given. A scene still
## being freed is finished at once first.
func begin(scene: Node, node_count: int = 0) -> void:
	finish_now()
	if scene == null:
		return
	if scene.is_inside_tree():
		scene.get_parent().remove_child(scene)
	_cut_off(scene)
	_stack = [scene]
	_total = maxi(node_count if node_count > 0 else _count(scene), 1)
	_freed = 0
	set_process(true)


## Whether a scene is still being freed.
func is_busy() -> bool:
	return not _stack.is_empty()


## How much of it is freed, 0..1.
func fraction() -> float:
	return 1.0 if _stack.is_empty() else clampf(float(_freed) / _total, 0.0, 1.0)


## Frees whatever is left at once.
func finish_now() -> void:
	if _stack.is_empty():
		return
	var scene: Variant = _stack[0]
	_stack.clear()
	set_process(false)
	if is_instance_valid(scene):
		(scene as Node).free()


func _process(_delta: float) -> void:
	free_some(budget_usec)


## Frees nodes for up to `budget` microseconds, leaves first.
func free_some(budget: int) -> void:
	var until := Time.get_ticks_usec() + budget
	while not _stack.is_empty() and Time.get_ticks_usec() < until:
		var last := _stack.size() - 1
		var entry: Variant = _stack[last]
		if not is_instance_valid(entry):
			_stack.resize(last)
			continue
		var node := entry as Node
		# Children are taken all at once: asking for them one at a time after
		# each removal rebuilds the child list, which is slow for wide nodes.
		var children := node.get_children()
		if not children.is_empty():
			_stack.append_array(children)
			continue
		if node.has_method(&"release_step") and bool(node.call(&"release_step")):
			continue
		_stack.resize(last)
		_freed += 1 + node.get_child_count(true)
		node.free()
	if _stack.is_empty():
		set_process(false)


## Disconnects every connection made from outside `scene` (the tree, autoloads, the rest of the
## game, servers, resources) to one of its nodes. It asks each of the scene's nodes for the
## connections made to it, so it costs as much as the scene is big, not the whole game.
func _cut_off(scene: Node) -> void:
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children(true))
		for connection: Dictionary in node.get_incoming_connections():
			var sig: Signal = connection["signal"]
			var source: Object = sig.get_object()
			if source == null:
				continue
			if source is Node and (source == scene or scene.is_ancestor_of(source as Node)):
				continue
			var callable: Callable = connection["callable"]
			if source.is_connected(sig.get_name(), callable):
				source.disconnect(sig.get_name(), callable)


func _count(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count(child)
	return total
