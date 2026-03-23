@tool
extends EditorPlugin

var gizmo_plugin: TrafficWaypointGizmo

func _enter_tree() -> void:
	gizmo_plugin = TrafficWaypointGizmo.new()
	add_node_3d_gizmo_plugin(gizmo_plugin)

func _exit_tree() -> void:
	remove_node_3d_gizmo_plugin(gizmo_plugin)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return
	if event.keycode != KEY_I:
		return
	var selected := _get_selected_waypoint()
	if selected == null:
		return
	_spawn_connected_waypoint(selected)
	get_viewport().set_input_as_handled()

func _get_selected_waypoint() -> TrafficWaypoint:
	var selection := get_editor_interface().get_selection()
	var nodes := selection.get_selected_nodes()
	if nodes.size() == 1 and nodes[0] is TrafficWaypoint:
		return nodes[0]
	return null

func _spawn_connected_waypoint(from: TrafficWaypoint) -> void:
	var new_wp := TrafficWaypoint.new()
	new_wp.name = _unique_name(from.get_parent())

	var undo := get_undo_redo()
	undo.create_action("Add Connected Waypoint")
	undo.add_do_method(self, "_do_add_waypoint", from, new_wp)
	undo.add_undo_method(self, "_undo_add_waypoint", from, new_wp)
	undo.commit_action()

func _do_add_waypoint(from: TrafficWaypoint, new_wp: TrafficWaypoint) -> void:
	from.get_parent().add_child(new_wp)
	new_wp.owner = get_editor_interface().get_edited_scene_root()
	new_wp.global_position = from.global_position

	# new_wp is a next waypoint of from, from is a prev waypoint of new_wp
	from.next_waypoints.append(new_wp)
	new_wp.prev_waypoints.append(from)

	from.update_gizmos()
	new_wp.update_gizmos()

	var selection := get_editor_interface().get_selection()
	selection.clear()
	selection.add_node(new_wp)

func _undo_add_waypoint(from: TrafficWaypoint, new_wp: TrafficWaypoint) -> void:
	from.next_waypoints.erase(new_wp)
	new_wp.prev_waypoints.erase(from)
	new_wp.queue_free()
	from.update_gizmos()

func _unique_name(parent: Node) -> String:
	var index := 0
	while parent.has_node("TrafficWaypoint_%d" % index):
		index += 1
	return "TrafficWaypoint_%d" % index
