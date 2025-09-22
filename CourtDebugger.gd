@tool
extends Node3D

class_name CourtDebugger

# Court Position Debugger
# Add this as a child node to your court to visualize positions and dimensions
# This will help verify court orientation and measurements

@export var show_labels: bool = true : set = set_show_labels
@export var show_dimensions: bool = true : set = set_show_dimensions
@export var label_height: float = 2.0
@export var label_size: float = 0.5



var labels_container: Node3D
var dimensions_container: Node3D

# Court dimensions (matching CourtManager.gd)
const COURT_HALF_WIDTH = 11.0
const COURT_HALF_LENGTH = 12.0
const SINGLES_HALF_WIDTH = 8.23
const DOUBLES_HALF_WIDTH = 10.97
const BASELINE_Z = 11.885
const SERVICE_LINE_Z = 6.4
const NET_Z_POSITION = 0.0
const NET_HEIGHT = 0.915

func _ready():
	create_debug_elements()

func set_show_labels(value: bool):
	show_labels = value
	if labels_container:
		labels_container.visible = show_labels

func set_show_dimensions(value: bool):
	show_dimensions = value
	if dimensions_container:
		dimensions_container.visible = show_dimensions

func create_debug_elements():
	# Clean up existing elements
	if labels_container:
		labels_container.queue_free()
	if dimensions_container:
		dimensions_container.queue_free()
	
	# Create containers
	labels_container = Node3D.new()
	labels_container.name = "PositionLabels"
	add_child(labels_container)
	
	dimensions_container = Node3D.new()
	dimensions_container.name = "DimensionLines"
	add_child(dimensions_container)
	
	create_position_labels()
	create_dimension_lines()
	
	# Set initial visibility
	labels_container.visible = show_labels
	dimensions_container.visible = show_dimensions

func create_position_labels():
	var label_data = [
		# Court corners
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, label_height, -BASELINE_Z), "text": "AI SIDE LEFT\n(-10.97, -11.885)", "color": Color.RED},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, label_height, -BASELINE_Z), "text": "AI SIDE RIGHT\n(10.97, -11.885)", "color": Color.RED},
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, label_height, BASELINE_Z), "text": "PLAYER SIDE LEFT\n(-10.97, 11.885)", "color": Color.BLUE},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, label_height, BASELINE_Z), "text": "PLAYER SIDE RIGHT\n(10.97, 11.885)", "color": Color.BLUE},
		
		# Net positions
		{"pos": Vector3(0, label_height + 1, NET_Z_POSITION), "text": "NET CENTER\n(0, 0)", "color": Color.GREEN},
		{"pos": Vector3(-DOUBLES_HALF_WIDTH, label_height, NET_Z_POSITION), "text": "NET LEFT\n(-10.97, 0)", "color": Color.GREEN},
		{"pos": Vector3(DOUBLES_HALF_WIDTH, label_height, NET_Z_POSITION), "text": "NET RIGHT\n(10.97, 0)", "color": Color.GREEN},
		
		# Service boxes
		{"pos": Vector3(-SINGLES_HALF_WIDTH/2, label_height, -SERVICE_LINE_Z/2), "text": "AI SIDE LEFT\nSERVICE BOX", "color": Color.YELLOW},
		{"pos": Vector3(SINGLES_HALF_WIDTH/2, label_height, -SERVICE_LINE_Z/2), "text": "AI SIDE RIGHT\nSERVICE BOX", "color": Color.YELLOW},
		{"pos": Vector3(-SINGLES_HALF_WIDTH/2, label_height, SERVICE_LINE_Z/2), "text": "PLAYER SIDE LEFT\nSERVICE BOX", "color": Color.YELLOW},
		{"pos": Vector3(SINGLES_HALF_WIDTH/2, label_height, SERVICE_LINE_Z/2), "text": "PLAYER SIDE RIGHT\nSERVICE BOX", "color": Color.YELLOW},
		
		# Baseline centers
		{"pos": Vector3(0, label_height, -BASELINE_Z), "text": "AI BASELINE\n(0, -11.885)", "color": Color.RED},
		{"pos": Vector3(0, label_height, BASELINE_Z), "text": "PLAYER BASELINE\n(0, 11.885)", "color": Color.BLUE},
		
		# Service line centers
		{"pos": Vector3(0, label_height, -SERVICE_LINE_Z), "text": "AI SERVICE LINE\n(0, -6.4)", "color": Color.ORANGE},
		{"pos": Vector3(0, label_height, SERVICE_LINE_Z), "text": "PLAYER SERVICE LINE\n(0, 6.4)", "color": Color.ORANGE},
		
		# Side indicators
		{"pos": Vector3(-SINGLES_HALF_WIDTH, label_height, 0), "text": "SINGLES LEFT\n(-8.23, 0)", "color": Color.PURPLE},
		{"pos": Vector3(SINGLES_HALF_WIDTH, label_height, 0), "text": "SINGLES RIGHT\n(8.23, 0)", "color": Color.PURPLE},
	]
	
	for data in label_data:
		create_3d_label(labels_container, data.pos, data.text, data.color)

func create_3d_label(parent: Node3D, pos: Vector3, text: String, color: Color):
	var label = Label3D.new()
	label.position = pos
	label.text = text
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 70
	label.outline_size = 8
	label.outline_modulate = Color.BLACK
	
	parent.add_child(label)

func create_dimension_lines():
	# Create visual lines showing court dimensions
	var lines = [
		# Court width
		{"start": Vector3(-DOUBLES_HALF_WIDTH, 1, 0), "end": Vector3(DOUBLES_HALF_WIDTH, 1, 0), "color": Color.CYAN, "label": "21.94m WIDTH"},
		# Court length
		{"start": Vector3(0, 1, -BASELINE_Z), "end": Vector3(0, 1, BASELINE_Z), "color": Color.MAGENTA, "label": "23.77m LENGTH"},
		# Service box depth
		{"start": Vector3(-SINGLES_HALF_WIDTH, 1.2, 0), "end": Vector3(-SINGLES_HALF_WIDTH, 1.2, SERVICE_LINE_Z), "color": Color.YELLOW, "label": "6.4m SERVICE"},
		{"start": Vector3(SINGLES_HALF_WIDTH, 1.2, 0), "end": Vector3(SINGLES_HALF_WIDTH, 1.2, -SERVICE_LINE_Z), "color": Color.YELLOW, "label": "6.4m SERVICE"},
		# Singles width
		{"start": Vector3(-SINGLES_HALF_WIDTH, 1.5, -BASELINE_Z), "end": Vector3(SINGLES_HALF_WIDTH, 1.5, -BASELINE_Z), "color": Color.GREEN, "label": "16.46m SINGLES"},
	]
	
	for line_data in lines:
		create_dimension_line(dimensions_container, line_data.start, line_data.end, line_data.color, line_data.label)

func create_dimension_line(parent: Node3D, start: Vector3, end: Vector3, color: Color, label_text: String):
	# Create line using MeshInstance3D with a thin box
	var line = MeshInstance3D.new()
	var direction = end - start
	var length = direction.length()
	var center = (start + end) / 2
	
	line.position = center
	
	# Create thin box mesh for the line
	var mesh = BoxMesh.new()
	if abs(direction.x) > abs(direction.z):
		mesh.size = Vector3(length, 0.05, 0.05)
	else:
		mesh.size = Vector3(0.05, 0.05, length)
	
	# Create material
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.3
	material.no_depth_test = true
	
	mesh.material = material
	line.mesh = mesh
	
	parent.add_child(line)
	
	# Add label for the dimension
	var label_pos = center + Vector3(0, 0.5, 0)
	create_3d_label(parent, label_pos, label_text, color)

# Helper function to validate positions
func validate_court_position(pos: Vector3) -> Dictionary:
	var result = {
		"in_doubles_bounds": abs(pos.x) <= DOUBLES_HALF_WIDTH and abs(pos.z) <= BASELINE_Z,
		"in_singles_bounds": abs(pos.x) <= SINGLES_HALF_WIDTH and abs(pos.z) <= BASELINE_Z,
		"court_side": "player" if pos.z > NET_Z_POSITION else "ai",
		"distance_to_net": abs(pos.z - NET_Z_POSITION),
		"distance_to_sideline": min(DOUBLES_HALF_WIDTH - abs(pos.x), 0),
		"distance_to_baseline": min(BASELINE_Z - abs(pos.z), 0)
	}
	
	# Check service area
	if abs(pos.x) <= SINGLES_HALF_WIDTH:
		if pos.z > NET_Z_POSITION and pos.z <= SERVICE_LINE_Z:
			result["in_service_area"] = "player_service"
		elif pos.z < NET_Z_POSITION and pos.z >= -SERVICE_LINE_Z:
			result["in_service_area"] = "ai_service"
		else:
			result["in_service_area"] = "none"
	else:
		result["in_service_area"] = "none"
	
	return result

# Debug function to print position info
func debug_position(pos: Vector3):
	var info = validate_court_position(pos)
	print("Position: ", pos)
	print("Court info: ", info)
