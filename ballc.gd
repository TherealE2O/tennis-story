extends CharacterBody3D

@export var target_node: Node3D
@export var launch_button_path: NodePath
@export var launch_speed: float = 15.0  # Average/max speed for normal launch
@export var launch_angle: float = 45.0  # Degrees (45 is optimal for distance)

# Bounce properties
@export var bounce_factor: float = 0.8  # How bouncy the ball is (0-1)
@export var friction: float = 0.1  # Surface friction

# New parameters for different launch types
@export var lob_launch_speed: float = 10.0
@export var lob_launch_angle: float = 70.0
@export var power_launch_speed: float = 25.0
@export var power_launch_angle: float = 30.0

enum LaunchType { NORMAL, LOB, POWER }
@export var current_launch_type: LaunchType = LaunchType.NORMAL

# Tennis tracking variables
var last_hit_player: GameManager.Player = GameManager.Player.HUMAN  # Who hit the ball last
var bounce_count_this_side: int = 0  # Track bounces per side for double-bounce rule
var is_in_play: bool = false  # Is ball currently in a rally
var serving_player: GameManager.Player = GameManager.Player.HUMAN  # Who is serving
var current_court_side: String = "player"  # Which side of court ball is on ("player" or "opponent")
var is_serve: bool = false  # Track if this is a serve
var serve_bounced: bool = false  # Track if serve has bounced yet
var has_bounced_in_opponent_court: bool = false  # Track if ball bounced in opponent's court

var launch_button: Button

# Track if we're launched and our velocity
var is_launched: bool = false
var initial_launch_velocity: Vector3 = Vector3.ZERO
var gravity: float = 0.0

func _ready():
	# Get gravity from project settings
	gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	
	# Ensure we start at rest
	velocity = Vector3.ZERO
	
	if launch_button_path:
		launch_button = get_node(launch_button_path)
		launch_button.pressed.connect(_on_launch_button_pressed)
	
	print("Ball initialized with gravity: ", gravity)

# Improved projectile motion calculation
func calculate_launch_velocity(target_pos: Vector3, speed: float, angle_degrees: float) -> Vector3:
	var angle_rad = deg_to_rad(angle_degrees)
	
	# Calculate direction to target (ignore height difference)
	var horizontal_diff = Vector3(target_pos.x - global_position.x, 0, target_pos.z - global_position.z)
	var horizontal_distance = horizontal_diff.length()
	
	# Handle case where target is at the same position
	if horizontal_distance < 0.1:
		# Launch straight up if target is at same position
		return Vector3(0, speed * sin(angle_rad), 0)
	
	var horizontal_dir = horizontal_diff.normalized()
	
	# Calculate initial velocity components based on fixed angle
	var v0x = speed * cos(angle_rad)
	var v0y = speed * sin(angle_rad)
	
	# Calculate time of flight
	var time_of_flight = horizontal_distance / v0x
	
	# Check if the target is reachable with this angle and speed
	var predicted_y = global_position.y + v0y * time_of_flight - 0.5 * gravity * time_of_flight * time_of_flight
	var height_difference = target_pos.y - global_position.y
	
	# If not exactly reachable, adjust vertical velocity
	if abs(predicted_y - target_pos.y) > 0.1:
		# Calculate required vertical velocity to hit target
		var required_vy = (height_difference + 0.5 * gravity * time_of_flight * time_of_flight) / time_of_flight
		v0y = required_vy
	
	return Vector3(horizontal_dir.x * v0x, v0y, horizontal_dir.z * v0x)

func _physics_process(delta):
	# Always apply gravity, even when not launched
	velocity.y -= gravity * delta
	
	# Move the character
	var collision = move_and_collide(velocity * delta)
	
	# Handle collisions (bouncing)
	if collision:
		var normal = collision.get_normal()
		# Reflect velocity with bounce factor
		velocity = velocity.bounce(normal) * bounce_factor
		
		# Apply friction to horizontal movement
		var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
		horizontal_velocity = horizontal_velocity.move_toward(Vector3.ZERO, friction)
		velocity.x = horizontal_velocity.x
		velocity.z = horizontal_velocity.z
		
		# Count bounce if ball is in play and hits the ground (normal pointing up)
		if is_in_play and normal.y > 0.7:  # Ground bounce (normal pointing mostly up)
			count_bounce()
			check_if_out_of_bounds()
		# If velocity is very small, stop the ball
		if velocity.length() < 0.5:
			velocity = Vector3.ZERO
	


func _on_launch_button_pressed():
	print("Launch button pressed")
	if target_node:
		print("Target position: ", target_node.global_position)
		launch_at_target()

func launch_at_target():
	var target_pos = target_node.global_position
	var speed = launch_speed
	var angle = launch_angle
	
	# Adjust parameters based on launch type
	match current_launch_type:
		LaunchType.LOB:
			speed = lob_launch_speed
			angle = lob_launch_angle
			print("Executing lob launch")
		LaunchType.POWER:
			speed = power_launch_speed
			angle = power_launch_angle
			print("Executing power launch")
		_:
			print("Executing normal launch")
	
	# Use the fixed angle method for more predictable results
	initial_launch_velocity = calculate_launch_velocity(target_pos, speed, angle)
	
	# Apply the calculated velocity
	velocity = initial_launch_velocity
	print("Launched with velocity: ", initial_launch_velocity)
	print("Launch speed: ", initial_launch_velocity.length())

# Helper functions to change launch type
func set_launch_type(type: LaunchType):
	current_launch_type = type
	print("Launch type set to: ", LaunchType.keys()[type])

func set_normal_launch():
	set_launch_type(LaunchType.NORMAL)

func set_lob_launch():
	set_launch_type(LaunchType.LOB)

func set_power_launch():
	set_launch_type(LaunchType.POWER)

# Bounce control functions
func set_bounce_factor(new_bounce: float):
	bounce_factor = clamp(new_bounce, 0.0, 1.0)
	print("Bounce factor set to: ", bounce_factor)

func set_friction(new_friction: float):
	friction = clamp(new_friction, 0.0, 1.0)
	print("Friction set to: ", friction)

# Reset function to restart the ball
func reset_ball():
	velocity = Vector3.ZERO
	global_position = Vector3(0, 1, 0)  # Reset to a default position
	print("Ball reset")

# Tennis-specific methods
func hit_by_player(player: GameManager.Player, launch_type: LaunchType, target_pos: Vector3):
	"""Handle ball being hit by a player using existing launch system"""
	# Reset bounce tracking for this new shot
	has_bounced_in_opponent_court = false
	
	# CRITICAL FIX: Reset bounce count immediately when player hits ball
	# This ensures that every successful hit starts fresh bounce counting
	bounce_count_this_side = 0
	
	# Update tennis tracking
	last_hit_player = player
	is_in_play = true
	
	# Check if this is a serve
	if player == serving_player and not serve_bounced:
		is_serve = true
		print("Ball hit by ", "Player" if player == GameManager.Player.HUMAN else "AI", " - SERVE")
		
		# Notify GameManager that serve has been executed (transition from SERVING to PLAYING)
		var game_manager = get_node("/root/GameManager")
		if game_manager:
			game_manager.serve_ball()
	else:
		is_serve = false
		print("Ball hit by ", "Player" if player == GameManager.Player.HUMAN else "AI", " - RALLY")
	
	# Update current court side based on ball position
	current_court_side = get_court_side(global_position)
	
	# Set launch type and execute shot using existing system
	current_launch_type = launch_type
	
	# Calculate and apply launch velocity using existing system
	var speed = launch_speed
	var angle = launch_angle
	
	match launch_type:
		LaunchType.LOB:
			speed = lob_launch_speed
			angle = lob_launch_angle
		LaunchType.POWER:
			speed = power_launch_speed
			angle = power_launch_angle
		_:
			pass  # Use default normal values
	
	# Use existing launch calculation
	initial_launch_velocity = calculate_launch_velocity(target_pos, speed, angle)
	velocity = initial_launch_velocity
	
	print("Ball hit by ", "Player" if player == GameManager.Player.HUMAN else "AI", 
		  " with ", LaunchType.keys()[launch_type], " shot")

func count_bounce():
	"""Count bounces for double-bounce rule detection"""
	if not is_in_play:
		return
	
	# Update which side the ball is on when it bounces
	current_court_side = get_court_side(global_position)
	
	# Simply increment bounce count - reset is handled in hit_by_player()
	bounce_count_this_side += 1
	serve_bounced = true  # Mark that serve has bounced
	
	# Track if ball bounced in opponent's court (for out-of-bounds logic)
	var opponent_side = "ai" if last_hit_player == GameManager.Player.HUMAN else "player"
	if current_court_side == opponent_side:
		has_bounced_in_opponent_court = true
		print("Ball bounced in opponent's court (", opponent_side, ")")
	
	print("Bounce count on ", current_court_side, " side: ", bounce_count_this_side)
	
	# Check for serve landing
	if is_serve and bounce_count_this_side == 1:
		_check_serve_validity()
	
	# Check for double bounce (point ends)
	if bounce_count_this_side >= 2:
		print("Double bounce detected! Point ends.")
		_end_point_double_bounce()

func reset_for_serve(server: GameManager.Player):
	"""Reset ball for serve"""
	serving_player = server
	last_hit_player = server
	bounce_count_this_side = 0
	is_in_play = false  # Will be set to true when serve is executed
	is_serve = false
	serve_bounced = false
	has_bounced_in_opponent_court = false
	velocity = Vector3.ZERO
	
	# Position ball for serve (basic positioning)
	if server == GameManager.Player.HUMAN:
		global_position = Vector3(0, 1, 11.885)  # Player side baseline (positive Z)
		current_court_side = "player"
	else:
		global_position = Vector3(0, 1, -11.885)   # AI side baseline (negative Z)
		current_court_side = "ai"
	
	print("Ball reset for serve by ", "Player" if server == GameManager.Player.HUMAN else "AI")

func get_court_side(ball_position: Vector3) -> String:
	"""Determine which side of court the ball is on"""
	# Simple check based on Z coordinate (net is at Z=0)
	# Player side is positive Z, AI side is negative Z
	if ball_position.z > 0:
		return "player"
	else:
		return "ai"

func _check_serve_validity():
	"""Check if serve landed in correct service area"""
	if not is_serve:
		return
	
	var serving_side = "player" if serving_player == GameManager.Player.HUMAN else "ai"
	var ball_in_service_area = is_in_service_area(global_position, serving_side)
	
	print("Serve check: Ball at ", global_position, " | Serving side: ", serving_side, " | Ball side: ", current_court_side)
	
	if not ball_in_service_area:
		print("Service fault! Ball landed outside service area")
		_end_point_service_fault()
	else:
		print("Good serve! Ball landed in service area")
		is_serve = false  # Serve is now complete, continue as rally

func _end_point_service_fault():
	"""Handle point ending due to service fault"""
	is_in_play = false
	
	# Service fault - server loses the point
	var point_winner: GameManager.Player
	if serving_player == GameManager.Player.HUMAN:
		point_winner = GameManager.Player.AI
		print("Point awarded to AI - Player service fault")
	else:
		point_winner = GameManager.Player.HUMAN
		print("Point awarded to Player - AI service fault")
	
	var game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.score_point(point_winner)
	else:
		print("GameManager not found - cannot score point")

func check_if_out_of_bounds() -> bool:
	"""Check if ball is out of bounds using Court.tscn dimensions"""
	var pos = global_position
	
	# Court dimensions from Court.tscn:
	# Court mesh size: 21.94x23.77 (width x length)
	# Singles sidelines at ±8.23
	# Doubles sidelines at ±10.97
	# Baselines at ±11.885
	
	# Check doubles court boundaries (standard tennis)
	var court_half_width = 10.97   # Doubles sideline distance from center
	var court_half_length = 11.885  # Baseline distance from center
	
	# Ball is out if beyond any boundary
	if abs(pos.x) > court_half_width or abs(pos.z) > court_half_length:
		print("Ball out of bounds at position: ", pos)
		_end_point_out_of_bounds()
		return true
	
	return false

func is_in_service_area(ball_position: Vector3, serving_side: String) -> bool:
	"""Check if ball is in the correct service area"""
	var pos = ball_position
	
	# Service area dimensions from Court.tscn:
	# Service lines at ±6.4 from center
	# Singles sidelines at ±8.23
	# Center service line at x=0
	
	var service_line_distance = 6.4
	var singles_sideline = 8.23
	
	# Determine which service box the ball should be in
	var is_serving_from_player_side = (serving_side == "player")
	var target_z_min: float
	var target_z_max: float
	
	if is_serving_from_player_side:
		# Serving from player side (positive Z), ball should land in AI service area (negative Z)
		target_z_min = -service_line_distance
		target_z_max = 0.0
	else:
		# Serving from AI side (negative Z), ball should land in player service area (positive Z)
		target_z_min = 0.0
		target_z_max = service_line_distance
	
	# Check if ball is within service area bounds
	var in_service_length = pos.z >= target_z_min and pos.z <= target_z_max
	var in_service_width = abs(pos.x) <= singles_sideline
	
	return in_service_length and in_service_width

func _end_point_double_bounce():
	"""Handle point ending due to double bounce"""
	is_in_play = false
	
	# FIXED LOGIC: Award point based on which side the double bounce occurred
	# The player on the side where double bounce happened loses the point
	var point_winner: GameManager.Player
	var fault_reason: String
	
	if current_court_side == "player":
		# Double bounce on player side - player loses
		point_winner = GameManager.Player.AI
		fault_reason = "AI wins - double bounce on player side"
	else:
		# Double bounce on AI side - AI loses
		point_winner = GameManager.Player.HUMAN
		fault_reason = "Player wins - double bounce on AI side"
	
	# Get GameManager and score the point
	var game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.score_point(point_winner)
		print("Point awarded to ", "Player" if point_winner == GameManager.Player.HUMAN else "AI", " - ", fault_reason)
	else:
		print("GameManager not found - cannot score point")

func _end_point_out_of_bounds():
	"""Handle point ending due to ball going out of bounds"""
	is_in_play = false
	
	var game_manager = get_node("/root/GameManager")
	if not game_manager:
		print("GameManager not found - cannot score point")
		return
	
	var point_winner: GameManager.Player
	var fault_reason: String
	
	# Check if this is a serve that went out
	if is_serve:
		# For serves, if it goes out it's always a fault regardless of bouncing
		if serving_player == GameManager.Player.HUMAN:
			point_winner = GameManager.Player.AI
			fault_reason = "Player serve fault - out of bounds"
		else:
			point_winner = GameManager.Player.HUMAN
			fault_reason = "AI serve fault - out of bounds"
	else:
		# For regular shots during rally:
		# Check if ball bounced in the opponent's court before going out
		var _opponent_side = "ai" if last_hit_player == GameManager.Player.HUMAN else "player"
		
		if has_bounced_in_opponent_court:
			# Ball bounced in opponent's court first, then went out
			# This is a valid shot - opponent failed to return it
			point_winner = last_hit_player
			if last_hit_player == GameManager.Player.HUMAN:
				fault_reason = "Player wins - AI failed to return good shot"
			else:
				fault_reason = "AI wins - Player failed to return good shot"
		else:
			# Ball went directly out without bouncing in opponent's court
			# The hitter loses the point
			if last_hit_player == GameManager.Player.HUMAN:
				point_winner = GameManager.Player.AI
				fault_reason = "AI wins - Player hit ball out of bounds"
			else:
				point_winner = GameManager.Player.HUMAN
				fault_reason = "Player wins - AI hit ball out of bounds"
	
	game_manager.score_point(point_winner)
	print("Point awarded to ", "Player" if point_winner == GameManager.Player.HUMAN else "AI", " - ", fault_reason)
