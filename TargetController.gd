extends Node3D

## TargetController - Controls target position using right analog stick
## Maps analog stick input to court position with proper bounds

@export var court_width: float = 21.94  # Full court width (doubles)
@export var court_length: float = 23.77  # Full court length
@export var target_area_scale: float = 1  # How much of the court the target can cover (0.6 = slightly bigger than half)
@export var movement_smoothing: float = 8.0  # How smooth the target movement is
@export var stick_deadzone: float = 0.1  # Deadzone for analog stick

# Court bounds - adjust these based on your actual court size
@export var court_center: Vector3 = Vector3.ZERO
@export var target_height: float = 0.9  # Height above ground

# Internal variables
var target_position: Vector3
var current_position: Vector3

func _ready():
	# Initialize positions
	current_position = global_position
	target_position = current_position
	
	# Set initial height
	target_position.y = target_height
	current_position.y = target_height



func get_processed_stick_input() -> Vector2:
	var stick_input = Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	
	# Apply deadzone
	if stick_input.length() < stick_deadzone:
		return Vector2.ZERO
	else:
		# Normalize the input beyond deadzone
		stick_input = (stick_input - stick_input.normalized() * stick_deadzone) / (1.0 - stick_deadzone)
		return stick_input.limit_length(1.0)

func calculate_target_position_from_input(stick_input: Vector2) -> Vector3:
	# Calculate target area bounds (slightly bigger than half court)
	var target_area_width = court_width * target_area_scale
	var target_area_length = (court_length * 0.5) * target_area_scale  # Half court length
	
	# Position target area in opponent's half (negative Z direction from center)
	var opponent_half_center_z = court_center.z - (court_length * 0.25)  # Center of opponent's half
	
	# Map stick input to opponent's half coordinates
	# X-axis: left/right on court
	# Z-axis: forward/back within opponent's half (inverted because forward is negative Z)
	var target_x = court_center.x + (stick_input.x * target_area_width * 0.5)
	var target_z = opponent_half_center_z + (stick_input.y * target_area_length * 0.5)  # Inverted Y
	
	return Vector3(target_x, target_height, target_z)

func _process(delta):
	# Get processed stick input
	var stick_input = get_processed_stick_input()
	
	# Update target position based on input
	target_position = calculate_target_position_from_input(stick_input)
	#
	## Optional: Add visual feedback for stick input
	#if stick_input.length() > 0:
		#print("Stick input: ", stick_input, " -> Target in opponent half: ", target_position)
	#
	# Smooth movement to target position
	current_position = current_position.move_toward(target_position, movement_smoothing * delta)
	global_position = current_position
# Helper functions for customization
func set_court_bounds(center: Vector3, width: float, length: float):
	court_center = center
	court_width = width
	court_length = length

func set_target_area_scale(new_scale: float):
	target_area_scale = clamp(new_scale, 0.1, 1.0)

func set_movement_smoothing(smoothing: float):
	movement_smoothing = max(smoothing, 0.1)

func set_stick_deadzone(deadzone: float):
	stick_deadzone = clamp(deadzone, 0.0, 0.5)

# Get current target info for debugging
func get_target_info() -> Dictionary:
	return {
		"current_position": current_position,
		"target_position": target_position,
		"court_center": court_center,
		"court_bounds": Vector2(court_width, court_length),
		"target_area_scale": target_area_scale
	}
