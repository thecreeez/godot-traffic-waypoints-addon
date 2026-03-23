@tool
extends EditorNode3DGizmoPlugin
class_name TrafficWaypointGizmo

var mat_line: StandardMaterial3D
var mat_sphere_default: StandardMaterial3D
var mat_sphere_spawning: StandardMaterial3D
var mat_cone: StandardMaterial3D

func _init() -> void:
	mat_line           = _make_material(Color(0.3, 1.0, 0.4, 1.0), 5.0)
	mat_sphere_default = _make_material(Color(1.0, 0.85, 0.0, 1.0), 4.0)
	mat_sphere_spawning= _make_material(Color(0.0, 1.0, 0.3, 1.0), 4.0)
	mat_cone           = _make_material(Color(0.3, 1.0, 0.4, 1.0), 5.0)

func _make_material(color: Color, emission_energy: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission_energy
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _has_gizmo(node: Node3D) -> bool:
	return node is TrafficWaypoint

func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var wp := gizmo.get_node_3d() as TrafficWaypoint
	if wp == null or not wp.is_inside_tree():
		return

	var sphere_mat := mat_sphere_spawning if wp.is_spawning else mat_sphere_default
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	gizmo.add_mesh(sphere, sphere_mat)

	var lines := PackedVector3Array()
	for waypoint in wp.next_waypoints:
		if not is_instance_valid(waypoint) or not waypoint.is_inside_tree():
			continue
		var target := wp.to_local(waypoint.global_position)
		var dir := target.normalized()

		var line_start := dir * 0.35
		var line_end   := target - dir * 0.35
		lines.append(line_start)
		lines.append(line_end)

		_add_cone(gizmo, target * 0.6, dir)

	if lines.size() > 0:
		gizmo.add_lines(lines, mat_line)

func _add_cone(gizmo: EditorNode3DGizmo, origin: Vector3, dir: Vector3,
		cone_height: float = 0.4, cone_radius: float = 0.13, segments: int = 10) -> void:
	var up := Vector3.UP if abs(dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var right := dir.cross(up).normalized()
	var forward := right.cross(dir).normalized()

	var tip := origin + dir * cone_height

	# Filled cone using ArrayMesh with PRIMITIVE_TRIANGLES
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var base_points: Array[Vector3] = []
	for i in range(segments):
		var angle := (float(i) / float(segments)) * TAU
		base_points.append(origin + (right * cos(angle) + forward * sin(angle)) * cone_radius)

	# Side faces
	for i in range(segments):
		var a := base_points[i]
		var b := base_points[(i + 1) % segments]
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(tip)

	# Base cap
	var center := origin
	for i in range(segments):
		var a := base_points[i]
		var b := base_points[(i + 1) % segments]
		st.add_vertex(center)
		st.add_vertex(b)
		st.add_vertex(a)

	var mesh := st.commit()
	gizmo.add_mesh(mesh, mat_cone)
