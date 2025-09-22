class_name CameraController
extends Camera3D

## CameraController script for tennis gameplay camera system
## Supports requirement 5.4 - Visual feedback for controls

@export var target_player: Node3D
@export var follow_speed: float = 5.0
@export var camera_height: float = 8.0
@export var camera_distance: float = 12.0
@export var look_ahead_factor: float = 2.0
@export var field_of_view_degrees: float = 75.0

# Camera bounds to keep view within reasonable limits
@export var min_x: float = -15.0
@export var max_x: float = 15.0
@export var min_z: float = -18.0
@export var max_z: float = 18.0
@export var min_height: float = 6.0
@export var max_height: float = 15.0

# Smooth following variables
var target_position: Vector3
var current_velocity: Vector3
var smoothing_enabled: bool = true

func _ready():
	# Configure field of view for tennis gameplay
	fov = field_of_view_degrees
	
	# Find player if not assigned - wait a frame for scene to be fully loaded
	if not target_player:
		await get_tree().process_frame
		target_player = get_tree().get_first_node_in_group("player")
		if not target_player:
			# Try alternative search methods
			var players = get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				target_player = players[0]
			else:
				# Search for CharacterBody3D nodes as fallback
				target_player = _find_player_node()
	
	# Set initial camera position
	if target_player:
		_calculate_initial_position()
	else:
		print("Warning: CameraController could not find player target")

## Find player node using various search methods
func _find_player_node() -> Node3D:
	# Search for nodes with "Player" in the name
	var all_nodes = get_tree().get_nodes_in_group("player")
	if all_nodes.size() > 0:
		return all_nodes[0]
	
	# Search by node name
	var player_node = get_tree().get_first_node_in_group("player")
	if player_node:
		return player_node
	
	# Search for CharacterBody3D nodes
	var root = get_tree().current_scene
	if root:
		for child in root.get_children():
			if child is CharacterBody3D:
				return child
	
	return null

func _process(delta):
	if target_player:
		_update_camera_position(delta)
		_update_camera_rotation()

## Calculate initial camera position for tennis gameplay
func _calculate_initial_position():
	var player_pos = target_player.global_position
	
	# Position camera behind and above the player for tennis view
	var initial_offset = Vector3(0, camera_height, camera_distance)
	target_position = player_pos + initial_offset
	
	# Apply bounds immediately
	target_position = _apply_camera_bounds(target_position)
	global_position = target_position
	
	# Look at the player initially
	look_at(player_pos + Vector3(0, 1, 0), Vector3.UP)

## Update camera position with smooth following
func _update_camera_position(delta: float):
	var player_pos = target_player.global_position
	var player_velocity = Vector3.ZERO
	
	# Get player velocity for look-ahead
	if target_player.has_method("get_velocity"):
		player_velocity = target_player.get_velocity()
	elif target_player.has_property("velocity"):
		player_velocity = target_player.velocity
	
	# Calculate look-ahead position based on player movement
	var look_ahead = player_velocity * look_ahead_factor
	var desired_follow_pos = player_pos + look_ahead
	
	# Calculate desired camera position
	var desired_camera_pos = desired_follow_pos + Vector3(0, camera_height, camera_distance)
	
	# Apply camera bounds
	desired_camera_pos = _apply_camera_bounds(desired_camera_pos)
	
	# Smooth camera following
	if smoothing_enabled:
		target_position = target_position.move_toward(desired_camera_pos, follow_speed * delta)
		global_position = global_position.move_toward(target_position, follow_speed * delta)
	else:
		target_position = desired_camera_pos
		global_position = desired_camera_pos

## Update camera rotation to maintain good view of the court
func _update_camera_rotation():
	if not target_player:
		return
	
	var player_pos = target_player.global_position
	
	# Look at a point slightly ahead of the player
	var look_target = player_pos + Vector3(0, 1, -2)  # Look slightly forward
	
	# Use smooth rotation with proper quaternion handling
	var current_basis = global_transform.basis
	var target_basis = global_transform.looking_at(look_target, Vector3.UP).basis
	
	# Normalize quaternions to avoid slerp errors
	var current_quat = current_basis.get_rotation_quaternion().normalized()
	var target_quat = target_basis.get_rotation_quaternion().normalized()
	
	# Smooth rotation using slerp
	var smooth_quat = current_quat.slerp(target_quat, 0.1)
	
	# Apply the smooth rotation while keeping position
	var new_transform = Transform3D(Basis(smooth_quat), global_position)
	global_transform = new_transform

## Apply camera bounds to keep view within reasonable limits
func _apply_camera_bounds(pos: Vector3) -> Vector3:
	var bounded_pos = pos
	
	# Clamp X position
	bounded_pos.x = clamp(bounded_pos.x, min_x, max_x)
	
	# Clamp Z position
	bounded_pos.z = clamp(bounded_pos.z, min_z, max_z)
	
	# Clamp height
	bounded_pos.y = clamp(bounded_pos.y, min_height, max_height)
	
	return bounded_pos

## Set the player target for camera following
func set_target_player(player: Node3D):
	target_player = player
	if target_player:
		_calculate_initial_position()

## Configure camera for different tennis gameplay modes
func set_camera_mode(mode: String):
	match mode:
		"close":
			camera_distance = 8.0
			camera_height = 6.0
			follow_speed = 7.0
			fov = 80.0
		"medium":
			camera_distance = 12.0
			camera_height = 8.0
			follow_speed = 5.0
			fov = 75.0
		"far":
			camera_distance = 16.0
			camera_height = 10.0
			follow_speed = 3.0
			fov = 70.0
		_:
			# Default medium mode
			camera_distance = 12.0
			camera_height = 8.0
			follow_speed = 5.0
			fov = 75.0

## Enable or disable smooth camera following
func set_smoothing_enabled(enabled: bool):
	smoothing_enabled = enabled

## Get current camera mode settings
func get_camera_settings() -> Dictionary:
	return {
		"distance": camera_distance,
		"height": camera_height,
		"follow_speed": follow_speed,
		"fov": fov,
		"smoothing": smoothing_enabled
	}

## Adjust field of view for better court visibility
func set_field_of_view(degrees: float):
	field_of_view_degrees = clamp(degrees, 60.0, 90.0)
	fov = field_of_view_degrees

## Set camera bounds for court limits
func set_camera_bounds(bounds: Dictionary):
	if bounds.has("min_x"):
		min_x = bounds.min_x
	if bounds.has("max_x"):
		max_x = bounds.max_x
	if bounds.has("min_z"):
		min_z = bounds.min_z
	if bounds.has("max_z"):
		max_z = bounds.max_z
	if bounds.has("min_height"):
		min_height = bounds.min_height
	if bounds.has("max_height"):
		max_height = bounds.max_height

## Get current target position for debugging
func get_target_position() -> Vector3:
	return target_position

## Reset camera to default position
func reset_camera_position():
	if target_player:
		_calculate_initial_position()

## Handle input for camera mode switching (for testing/debugging)
func _input(event):
	# Allow camera mode switching with number keys for testing
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				set_camera_mode("close")
				print("Camera mode: Close")
			KEY_2:
				set_camera_mode("medium")
				print("Camera mode: Medium")
			KEY_3:
				set_camera_mode("far")
				print("Camera mode: Far")
			KEY_R:
				reset_camera_position()
				print("Camera position reset")

## Update camera bounds based on court dimensions
func update_camera_bounds_from_court():
	var court = get_tree().get_first_node_in_group("court")
	if court and court.has_method("get_court_bounds"):
		var court_bounds = court.get_court_bounds()
		# Expand camera bounds beyond court bounds
		min_x = court_bounds.min_x - 5.0
		max_x = court_bounds.max_x + 5.0
		min_z = court_bounds.min_z - 8.0
		max_z = court_bounds.max_z + 8.0
