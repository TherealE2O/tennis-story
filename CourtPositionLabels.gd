@tool
extends EditorScript

# Court Position Labels Editor Tool
# This tool adds 3D text labels to show court positions and dimensions
# Run this from the Editor -> Tools menu to add position markers

func _run():
	print("Adding court position labels...")
	
	# Get the current scene
	var current_scene = EditorInterface.get_edited_scene_root()
	if not current_scene:
		print("No scene is currently open!")
		return
	
	# Find or create the court node
	var court_node = find_court_node(current_scene)
	if not court_node:
		print("No Court node found in the scene!")
		return
	
	# Remove existing labels if they exist
	remove_existing_labels(court_node)
	
	# Add position labels
	add_court_labels(court_node)
	
	print("Court position labels added successfully!")
	print("Labels show: Position coordinates, court boundaries, and key measurements")

func find_court_node(root: Node) -> Node:
	# Look for Court node or Stadium node that contains court
	if root.name == "Court":
		return root
	
	# Check if this is the stadium scene with court inside
	var stadium = root.find_child("Stadium", true, false)
	if stadium:
		var court = stadium.find_child("Court", true, false)
		if court:
			return court
	
	# Look for any node with CourtManager script
	return find_node_with_script(root, "CourtManager")

func find_node_with_script(node: Node, script_name: String) -> Node:
	if node.get_script() and node.get_script().get_path().get_file().get_basename() == script_name:
		return node
	
	for child in node.get_children():
		var result = find_node_with_script(child, script_name)
		if result:
			return result
	
	return null

func remove_existing_labels(court_node: Node):
	var labels_node = court_node.find_child("PositionLabels", false, false)
	if labels_node:
		labels_node.queue_free()

func add_court_labels(court_node: Node):
	# Create a container for all labels
	var labels_container = Node3D.new()
	labels_container.name = "PositionLabels"
	court_node.add_child(labels_container)
	labels_container.owner = EditorInterface.get_edited_scene_root()
	
	# Court dimensions from CourtManager
	var COURT_HALF_WIDTH = 11.0
	var COURT_HALF_LENGTH = 12.0
	var SINGLES_HALF_WIDTH = 8.23
	var DOUBLES_HALF_WIDTH = 10.97
	var BASELINE_Z = 11.885
	var SERVICE_LINE_Z = 6.4
	var NET_Z_POSITION = 0.0
	
	# Create labels for key positions
	var label_data = [
		# Corner positions
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, 2, -BASELINE_Z), "text": "(-10.97, 0, -11.885)\nAI Left Corner"},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, 2, -BASELINE_Z), "text": "(10.97, 0, -11.885)\nAI Right Corner"},
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, 2, BASELINE_Z), "text": "(-10.97, 0, 11.885)\nPlayer Left Corner"},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, 2, BASELINE_Z), "text": "(10.97, 0, 11.885)\nPlayer Right Corner"},
		
		# Net positions
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, 2, NET_Z_POSITION), "text": "(-10.97, 0, 0)\nNet Left"},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, 2, NET_Z_POSITION), "text": "(10.97, 0, 0)\nNet Right"},
		{"pos": Vector3(0, 2, NET_Z_POSITION), "text": "(0, 0, 0)\nNet Center"},
		
		# Service line positions
		{"pos": Vector3(-SINGLES_HALF_WIDTH, 2, -SERVICE_LINE_Z), "text": "(-8.23, 0, -6.4)\nAI Service Left"},
		{"pos": Vector3(SINGLES_HALF_WIDTH, 2, -SERVICE_LINE_Z), "text": "(8.23, 0, -6.4)\nAI Service Right"},
		{"pos": Vector3(-SINGLES_HALF_WIDTH, 2, SERVICE_LINE_Z), "text": "(-8.23, 0, 6.4)\nPlayer Service Left"},
		{"pos": Vector3(SINGLES_HALF_WIDTH, 2, SERVICE_LINE_Z), "text": "(8.23, 0, 6.4)\nPlayer Service Right"},
		
		# Center positions
		{"pos": Vector3(0, 2, -BASELINE_Z), "text": "(0, 0, -11.885)\nAI Baseline Center"},
		{"pos": Vector3(0, 2, BASELINE_Z), "text": "(0, 0, 11.885)\nPlayer Baseline Center"},
		{"pos": Vector3(0, 2, -SERVICE_LINE_Z), "text": "(0, 0, -6.4)\nAI Service Center"},
		{"pos": Vector3(0, 2, SERVICE_LINE_Z), "text": "(0, 0, 6.4)\nPlayer Service Center"},
		
		# Singles sideline positions
		{"pos": Vector3(-SINGLES_HALF_WIDTH, 2, 0), "text": "(-8.23, 0, 0)\nSingles Left Line"},
		{"pos": Vector3(SINGLES_HALF_WIDTH, 2, 0), "text": "(8.23, 0, 0)\nSingles Right Line"},
		
		# Court orientation indicators
		{"pos": Vector3(0, 3, -15), "text": "AI SIDE\n(Opponent Side)\nZ = -11.885"},
		{"pos": Vector3(0, 3, 15), "text": "PLAYER SIDE\n(Your Side)\nZ = +11.885"},
		{"pos": Vector3(-15, 3, 0), "text": "LEFT SIDE\nX = -10.97\n(Doubles)"},
		{"pos": Vector3(15, 3, 0), "text": "RIGHT SIDE\nX = +10.97\n(Doubles)"},
	]
	
	# Create each label
	for data in label_data:
		create_position_label(labels_container, data.pos, data.text)
	
	# Add dimension indicators
	add_dimension_indicators(labels_container)

func create_position_label(parent: Node3D, position: Vector3, text: String):
	# Create a 3D label using a MeshInstance3D with TextMesh
	var label_node = MeshInstance3D.new()
	label_node.position = position
	
	# Create text mesh
	var text_mesh = TextMesh.new()
	text_mesh.text = text
	text_mesh.font_size = 24
	text_mesh.depth = 0.1
	
	# Create material for the text
	var material = StandardMaterial3D.new()
	material.albedo_color = Color.YELLOW
	material.emission_enabled = true
	material.emission = Color.YELLOW * 0.3
	material.no_depth_test = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	
	text_mesh.material = material
	label_node.mesh = text_mesh
	
	parent.add_child(label_node)
	label_node.owner = EditorInterface.get_edited_scene_root()

func add_dimension_indicators(parent: Node3D):
	# Add lines to show court dimensions
	var DOUBLES_HALF_WIDTH = 10.97
	var BASELINE_Z = 11.885
	var SERVICE_LINE_Z = 6.4
	
	# Create dimension lines using CSG shapes for visibility
	var dimensions = [
		# Court width indicator
		{"start": Vector3(-DOUBLES_HALF_WIDTH, 1.5, 0), "end": Vector3(DOUBLES_HALF_WIDTH, 1.5, 0), "label": "Court Width: 21.94m"},
		# Court length indicator  
		{"start": Vector3(0, 1.5, -BASELINE_Z), "end": Vector3(0, 1.5, BASELINE_Z), "label": "Court Length: 23.77m"},
		# Service box depth
		{"start": Vector3(0, 1.5, 0), "end": Vector3(0, 1.5, SERVICE_LINE_Z), "label": "Service Box: 6.4m"},
	]
	
	for dim in dimensions:
		create_dimension_line(parent, dim.start, dim.end, dim.label)

func create_dimension_line(parent: Node3D, start: Vector3, end: Vector3, label: String):
	# Create a line using a stretched box mesh
	var line_node = MeshInstance3D.new()
	
	var direction = end - start
	var length = direction.length()
	var center = (start + end) / 2
	
	line_node.position = center
	
	# Create a thin box mesh for the line
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.1, 0.1, length) if abs(direction.z) > abs(direction.x) else Vector3(length, 0.1, 0.1)
	
	# Create material for the line
	var material = StandardMaterial3D.new()
	material.albedo_color = Color.CYAN
	material.emission_enabled = true
	material.emission = Color.CYAN * 0.5
	
	box_mesh.material = material
	line_node.mesh = box_mesh
	
	parent.add_child(line_node)
	line_node.owner = EditorInterface.get_edited_scene_root()
	
	# Add label for the dimension
	var label_pos = center + Vector3(0, 1, 0)
	create_position_label(parent, label_pos, label)
