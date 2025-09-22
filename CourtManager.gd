extends StaticBody3D

class_name CourtManager

# Court dimensions based on the Court.tscn scene
const COURT_HALF_WIDTH = 11.0  # Total court width is 22m
const COURT_HALF_LENGTH = 12.0  # Total court length is 24m
const SINGLES_HALF_WIDTH = 8.23  # Singles court half width
const DOUBLES_HALF_WIDTH = 10.97  # Doubles court half width
const BASELINE_Z = 11.885  # Distance from center to baseline
const SERVICE_LINE_Z = 6.4  # Distance from center to service line
const NET_Z_POSITION = 0.0  # Net is at center
const NET_HEIGHT = 0.915  # Net center height

# Service box dimensions
const SERVICE_BOX_HALF_WIDTH = 8.23  # Same as singles width
const SERVICE_BOX_LENGTH = 6.4  # From net to service line

# Called when the node enters the scene tree for the first time.
func _ready():
	pass

# Check if a ball position is within the court boundaries
func is_ball_in_bounds(ball_position: Vector3) -> bool:
	# Check if ball is within the doubles court boundaries
	var x_in_bounds = abs(ball_position.x) <= DOUBLES_HALF_WIDTH
	var z_in_bounds = abs(ball_position.z) <= BASELINE_Z
	
	return x_in_bounds and z_in_bounds

# Check if a ball position is within the singles court boundaries
func is_ball_in_singles_bounds(ball_position: Vector3) -> bool:
	# Check if ball is within the singles court boundaries
	var x_in_bounds = abs(ball_position.x) <= SINGLES_HALF_WIDTH
	var z_in_bounds = abs(ball_position.z) <= BASELINE_Z
	
	return x_in_bounds and z_in_bounds

# Determine which side of the court the ball is on
func get_court_side(ball_position: Vector3) -> String:
	if ball_position.z > NET_Z_POSITION:
		return "player"  # Player side at +11.885
	else:
		return "ai"  # AI side at -11.885

# Check if ball is in the correct service area for a serve
func is_ball_in_service_area(ball_position: Vector3, serving_side: String) -> bool:
	# First check if ball is in bounds
	if not is_ball_in_singles_bounds(ball_position):
		return false
	
	# Determine the correct service box based on serving side and ball position
	var ball_side = get_court_side(ball_position)
	var ball_left_side = ball_position.x < 0  # Left side of court (negative x)
	
	# Service boxes are:
	# - Between net (z=0) and service line (z=±6.4)
	# - Within singles sidelines (x=±8.23)
	# - Ball must land on opposite side from server
	
	var z_in_service_box = false
	if serving_side == "ai":
		# Serving from AI side, ball must land in player service box
		z_in_service_box = ball_position.z > NET_Z_POSITION and ball_position.z <= SERVICE_LINE_Z
	elif serving_side == "player":
		# Serving from player side, ball must land in AI service box  
		z_in_service_box = ball_position.z < NET_Z_POSITION and ball_position.z >= -SERVICE_LINE_Z
	
	# Ball must be within service box width (same as singles court)
	var x_in_service_box = abs(ball_position.x) <= SERVICE_BOX_HALF_WIDTH
	
	return z_in_service_box and x_in_service_box

# Check if ball is on the net (for net violations)
func is_ball_on_net(ball_position: Vector3) -> bool:
	# Check if ball is at net position with some tolerance
	var net_tolerance = 0.2  # Allow some tolerance for ball radius
	return abs(ball_position.z - NET_Z_POSITION) <= net_tolerance and ball_position.y <= NET_HEIGHT

# Get the distance from ball to the nearest court boundary
func get_distance_to_boundary(ball_position: Vector3) -> float:
	var x_distance = DOUBLES_HALF_WIDTH - abs(ball_position.x)
	var z_distance = BASELINE_Z - abs(ball_position.z)
	
	return min(x_distance, z_distance)

# Check if ball is near a court line (for close calls)
func is_ball_near_line(ball_position: Vector3, tolerance: float = 0.1) -> bool:
	var distance_to_boundary = get_distance_to_boundary(ball_position)
	return distance_to_boundary <= tolerance

# Get which specific line the ball is closest to (for debugging/feedback)
func get_closest_line(ball_position: Vector3) -> String:
	var x_abs = abs(ball_position.x)
	var z_abs = abs(ball_position.z)
	
	# Check distances to each type of line
	var distance_to_sideline = DOUBLES_HALF_WIDTH - x_abs
	var distance_to_baseline = BASELINE_Z - z_abs
	var distance_to_service_line = abs(z_abs - SERVICE_LINE_Z)
	var distance_to_net = abs(ball_position.z)
	
	# Find the minimum distance
	var min_distance = min(distance_to_sideline, min(distance_to_baseline, min(distance_to_service_line, distance_to_net)))
	
	if min_distance == distance_to_sideline:
		return "sideline"
	elif min_distance == distance_to_baseline:
		return "baseline"
	elif min_distance == distance_to_service_line:
		return "service_line"
	else:
		return "net"

# Validate serve landing position
func validate_serve(ball_position: Vector3, serving_side: String, is_first_serve: bool = true) -> Dictionary:
	var result = {
		"valid": false,
		"fault_reason": "",
		"in_bounds": false,
		"in_service_area": false
	}
	
	result.in_bounds = is_ball_in_bounds(ball_position)
	result.in_service_area = is_ball_in_service_area(ball_position, serving_side)
	
	if not result.in_bounds:
		result.fault_reason = "out_of_bounds"
	elif not result.in_service_area:
		result.fault_reason = "service_fault"
	else:
		result.valid = true
	
	return result
