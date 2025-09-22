extends CharacterBody3D

# AI Tennis Player
# Implements basic AI movement toward ball position with difficulty-based behavior

const SPEED = 4.0  # Slightly slower than human player
const JUMP_VELOCITY = 4.5

# AI difficulty settings
enum AIDifficulty { EASY, MEDIUM, HARD }
@export var difficulty: AIDifficulty = AIDifficulty.MEDIUM

# Tennis-specific properties
var player_side: String = "opponent"  # AI is always on opponent side
var is_serving: bool = false
var can_hit_ball: bool = true
var ball_hit_range: float = 3.0  # Slightly larger range than human for easier AI
var movement_bounds: Dictionary = {}  # Court-side movement constraints

# AI behavior parameters (vary by difficulty)
var reaction_delay: float = 0.5
var movement_speed: float = 4.0
var shot_accuracy: float = 0.7  # How accurate AI shots are (0.0-1.0)
var decision_delay: float = 0.3  # Time to decide on shot type

# AI state tracking
var target_position: Vector3 = Vector3.ZERO
var last_ball_position: Vector3 = Vector3.ZERO
var last_decision_time: float = 0.0
var current_shot_type: int = 0  # 0=NORMAL, 1=LOB, 2=POWER
var is_moving_to_ball: bool = false
var predicted_ball_landing: Vector3 = Vector3.ZERO

# References to game objects
@onready var ball_node: CharacterBody3D = get_node("../ball")
@onready var target_node: Node3D = get_node("../target")
@onready var game_manager: Node = get_node("/root/GameManager")
@onready var human_player: CharacterBody3D = get_node("../CharacterBody3D")

func _ready():
	# Set up AI player
	player_side = "opponent"
	_setup_difficulty_parameters()
	_setup_movement_bounds()
	
	print("AI Player initialized - Difficulty: ", AIDifficulty.keys()[difficulty])
	print("AI reaction delay: ", reaction_delay, "s")
	print("AI movement speed: ", movement_speed)
	print("AI shot accuracy: ", shot_accuracy)
	
	# Ensure references are valid
	if not ball_node:
		print("Warning: AI Player could not find ball node")
	if not game_manager:
		print("Warning: AI Player could not find GameManager")
	else:
		# Connect to game state changes for immediate response
		game_manager.connect("game_state_changed", _on_game_state_changed)
	if not human_player:
		print("Warning: AI Player could not find human player")

func _setup_difficulty_parameters():
	"""Configure AI parameters based on difficulty level"""
	match difficulty:
		AIDifficulty.EASY:
			reaction_delay = 0.8
			movement_speed = 3.0
			shot_accuracy = 0.5
			decision_delay = 0.5
			ball_hit_range = 2.5
		AIDifficulty.MEDIUM:
			reaction_delay = 0.5
			movement_speed = 4.0
			shot_accuracy = 0.7
			decision_delay = 0.3
			ball_hit_range = 3.0
		AIDifficulty.HARD:
			reaction_delay = 0
			movement_speed = 5.0
			shot_accuracy = 0.9
			decision_delay = 0
			ball_hit_range = 3.5

func _setup_movement_bounds():
	"""Set up court-side movement constraints for AI (opponent side)"""
	# AI is constrained to opponent side (negative Z values)
	# Court dimensions: 21.94x23.77 (width x length)
	movement_bounds = {
		"min_x": -10.97,  # Left doubles sideline
		"max_x": 10.97,   # Right doubles sideline
		"min_z": -11.885, # AI baseline
		"max_z": -0.5     # Just before the net (opponent side)
	}

func _physics_process(delta: float) -> void:
	# Add gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# AI behavior
	_update_ai_behavior(delta)
	
	# Apply movement with bounds checking
	_apply_constrained_movement(delta)
	
	move_and_slide()

func _update_ai_behavior(_delta: float):
	"""Main AI behavior update"""
	if not ball_node or not game_manager:
		return
	
	var current_time = Time.get_time_dict_from_system()["second"] + Time.get_time_dict_from_system()["minute"] * 60.0
	var ball_pos = ball_node.global_position
	var game_state = game_manager.get_game_state()
	
	# Update AI behavior based on game state
	match game_state:
		GameManager.GameState.SERVING:
			if is_serving:
				# For serving, don't apply reaction delay - serve immediately when ready
				_handle_ai_serve()
			else:
				_prepare_for_receive()
		GameManager.GameState.PLAYING:
			# Check if it's time to react (reaction delay) only during active play
			if current_time - last_decision_time >= reaction_delay:
				_handle_rally_behavior(ball_pos)
				last_decision_time = current_time
		_:
			_idle_behavior()
	
	last_ball_position = ball_pos

func _handle_ai_serve():
	"""Handle AI serving behavior"""
	if not can_hit_ball or not ball_node or not human_player:
		return
	
	# Choose serve target (aim for service area on human player's side)
	var serve_targets = [
		Vector3(-4, 0, 4),    # Left service box (player side)
		Vector3(4, 0, 4),     # Right service box (player side)
		Vector3(-2, 0, 3),    # Center left
		Vector3(2, 0, 3)      # Center right
	]
	
	var target_pos = serve_targets[randi() % serve_targets.size()]
	
	# Add some inaccuracy based on difficulty
	var accuracy_offset = Vector3(
		randf_range(-2.0, 2.0) * (1.0 - shot_accuracy),
		0,
		randf_range(-1.0, 1.0) * (1.0 - shot_accuracy)
	)
	target_pos += accuracy_offset
	
	# Choose serve type (AI prefers NORMAL serves mostly)
	var serve_type = _choose_serve_type()
	
	# Execute serve
	ball_node.hit_by_player(GameManager.Player.AI, serve_type, target_pos)
	
	# Update AI state
	is_serving = false
	can_hit_ball = false
	
	# Brief cooldown
	await get_tree().create_timer(0.5).timeout
	can_hit_ball = true
	
	print("AI served with ", ["NORMAL", "LOB", "POWER"][serve_type], " shot to ", target_pos)

func _prepare_for_receive():
	"""Position AI to receive serve"""
	# Move to center-back position to receive serve on AI side
	target_position = Vector3(0, global_position.y, -10)
	is_moving_to_ball = false

func _handle_rally_behavior(ball_pos: Vector3):
	"""Handle AI behavior during active rally"""
	if not ball_node.is_in_play:
		return
	
	# Enhanced ball detection and response
	var ball_side = ball_node.get_court_side(ball_pos)
	var ball_velocity = ball_node.velocity
	var ball_distance = global_position.distance_to(ball_pos)
	
	# Determine if AI should react to the ball
	var should_react = false
	
	if ball_side == "opponent":
		# Ball is already on AI's side
		should_react = true
	elif ball_side == "player" and ball_velocity.z > 0:
		# Ball is coming toward AI's side
		should_react = true
	elif ball_distance < 8.0 and ball_velocity.length() > 2.0:
		# Ball is close and moving fast - emergency reaction
		should_react = true
	
	if should_react:
		# Ball is on AI's side or coming toward AI
		_move_toward_ball(ball_pos, ball_velocity)
		
		# Enhanced hit detection with timing
		if _is_near_ball() and can_hit_ball and _is_good_hit_timing(ball_pos, ball_velocity):
			_execute_ai_shot()
	else:
		# Ball is on human player's side, position for return
		_position_for_return()

func _move_toward_ball(ball_pos: Vector3, ball_velocity: Vector3):
	"""Move AI toward ball with prediction"""
	# Predict where ball will land
	predicted_ball_landing = _predict_ball_landing(ball_pos, ball_velocity)
	
	# Move toward predicted position
	target_position = predicted_ball_landing
	target_position.y = global_position.y  # Keep AI on ground
	is_moving_to_ball = true

func _predict_ball_landing(ball_pos: Vector3, ball_velocity: Vector3) -> Vector3:
	"""Advanced ball landing prediction with physics simulation"""
	if ball_velocity.length() < 0.1:
		return ball_pos
	
	# Physics-based prediction
	var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	var predicted_pos = ball_pos
	var predicted_velocity = ball_velocity
	var time_step = 0.1
	var max_time = 3.0  # Maximum prediction time
	var elapsed_time = 0.0
	
	# Simulate ball trajectory until it hits the ground on AI's side
	while elapsed_time < max_time:
		# Apply gravity
		predicted_velocity.y -= gravity * time_step
		
		# Update position
		predicted_pos += predicted_velocity * time_step
		
		# Check if ball will land on AI's side (positive Z) and is close to ground
		if predicted_pos.z > 0 and predicted_pos.y <= 1.0:
			break
		
		# Check if ball goes too far out of bounds
		if abs(predicted_pos.x) > 15 or abs(predicted_pos.z) > 15:
			break
		
		elapsed_time += time_step
	
	# Clamp to court bounds with some margin
	predicted_pos.x = clamp(predicted_pos.x, movement_bounds.min_x + 1, movement_bounds.max_x - 1)
	predicted_pos.z = clamp(predicted_pos.z, movement_bounds.min_z, movement_bounds.max_z - 1)
	predicted_pos.y = global_position.y  # Keep AI on ground level
	
	return predicted_pos

func _position_for_return():
	"""Position AI for potential return shot"""
	# Move to center court position on AI side
	target_position = Vector3(0, global_position.y, -8)
	is_moving_to_ball = false

func _execute_ai_shot():
	"""Execute AI shot when near ball"""
	if not human_player or not can_hit_ball:
		return
	
	# Choose shot type based on situation
	current_shot_type = _choose_shot_type()
	
	# Choose target position (aim toward human player's side)
	var shot_target = _choose_shot_target()
	
	# Execute shot using ball's tennis system
	ball_node.hit_by_player(GameManager.Player.AI, current_shot_type, shot_target)
	
	# Brief cooldown
	can_hit_ball = false
	await get_tree().create_timer(0.5).timeout
	can_hit_ball = true
	
	print("AI hit ball with ", ["NORMAL", "LOB", "POWER"][current_shot_type], " shot toward ", shot_target)

func _choose_serve_type() -> int:
	"""Choose serve type based on AI difficulty and strategy"""
	var rand_val = randf()
	
	match difficulty:
		AIDifficulty.EASY:
			# Easy AI mostly uses NORMAL serves
			if rand_val < 0.8:
				return 0  # NORMAL
			elif rand_val < 0.95:
				return 1  # LOB
			else:
				return 2  # POWER
		AIDifficulty.MEDIUM:
			# Medium AI mixes serves
			if rand_val < 0.6:
				return 0  # NORMAL
			elif rand_val < 0.8:
				return 1  # LOB
			else:
				return 2  # POWER
		AIDifficulty.HARD:
			# Hard AI uses strategic serves
			if rand_val < 0.4:
				return 0  # NORMAL
			elif rand_val < 0.7:
				return 2  # POWER (more aggressive)
			else:
				return 1  # LOB
	
	return 0  # Default to NORMAL

func _choose_shot_type() -> int:
	"""Choose shot type based on game situation and AI difficulty"""
	if not human_player or not ball_node:
		return 0  # Default NORMAL
	
	var player_pos = human_player.global_position
	var ball_pos = ball_node.global_position
	var ai_pos = global_position
	
	# Distance-based decision making
	var distance_to_player = ai_pos.distance_to(player_pos)
	var ball_height = ball_pos.y
	
	var rand_val = randf()
	
	# Strategic shot selection
	if distance_to_player > 15.0:
		# Player is far, use power shot
		if rand_val < 0.6:
			return 2  # POWER
		else:
			return 0  # NORMAL
	elif ball_height > 3.0:
		# High ball, good for power shot
		if rand_val < 0.5:
			return 2  # POWER
		else:
			return 0  # NORMAL
	elif distance_to_player < 8.0:
		# Player is close, use lob to get ball over them
		if rand_val < 0.4:
			return 1  # LOB
		else:
			return 0  # NORMAL
	else:
		# Default situation, mostly normal shots
		if rand_val < 0.7:
			return 0  # NORMAL
		elif rand_val < 0.85:
			return 1  # LOB
		else:
			return 2  # POWER

func _choose_shot_target() -> Vector3:
	"""Choose where to aim the shot with advanced strategy"""
	if not human_player:
		return Vector3(0, 0, -10)  # Default target
	
	var player_pos = human_player.global_position
	var _ball_pos = ball_node.global_position
	var _ai_pos = global_position
	
	# Strategic target selection based on court position and shot type
	var target_options = []
	
	# Determine shot strategy based on current situation
	if current_shot_type == 1:  # LOB shot
		# Lob targets - aim deep and away from player
		target_options = [
			Vector3(-7, 0, 11),    # Deep left (player side)
			Vector3(7, 0, 11),     # Deep right (player side)
			Vector3(0, 0, 11.5)    # Deep center (player side)
		]
	elif current_shot_type == 2:  # POWER shot
		# Power shot targets - aim for corners and sidelines
		target_options = [
			Vector3(-8, 0, 10),    # Left baseline corner (player side)
			Vector3(8, 0, 10),     # Right baseline corner (player side)
			Vector3(-6, 0, 6),     # Left service line (player side)
			Vector3(6, 0, 6)       # Right service line (player side)
		]
	else:  # NORMAL shot
		# Normal shot targets - varied placement
		target_options = [
			Vector3(-8, 0, 10),    # Left baseline (player side)
			Vector3(8, 0, 10),     # Right baseline (player side)
			Vector3(-5, 0, 8),     # Left mid-court (player side)
			Vector3(5, 0, 8),      # Right mid-court (player side)
			Vector3(0, 0, 9),      # Center court (player side)
			Vector3(-3, 0, 6),     # Left service area (player side)
			Vector3(3, 0, 6)       # Right service area (player side)
		]
	
	# Choose target based on player position and difficulty
	var best_target = target_options[0]
	var selection_strategy = randf()
	
	if difficulty == AIDifficulty.HARD and selection_strategy < 0.8:
		# Hard AI: Choose target furthest from player
		var max_distance = 0.0
		for target in target_options:
			var distance = player_pos.distance_to(target)
			if distance > max_distance:
				max_distance = distance
				best_target = target
	elif difficulty == AIDifficulty.MEDIUM and selection_strategy < 0.6:
		# Medium AI: Sometimes choose good targets
		var max_distance = 0.0
		for target in target_options:
			var distance = player_pos.distance_to(target)
			if distance > max_distance:
				max_distance = distance
				best_target = target
	else:
		# Easy AI or random selection: Pick random target
		best_target = target_options[randi() % target_options.size()]
	
	# Add difficulty-based accuracy variation
	var accuracy_multiplier = 1.0 - shot_accuracy
	var accuracy_offset = Vector3(
		randf_range(-4.0, 4.0) * accuracy_multiplier,
		0,
		randf_range(-3.0, 3.0) * accuracy_multiplier
	)
	
	var final_target = best_target + accuracy_offset
	
	# Ensure target stays within reasonable court bounds (player side)
	final_target.x = clamp(final_target.x, -10.97, 10.97)
	final_target.z = clamp(final_target.z, 4.0, 11.885)
	
	return final_target

func _apply_constrained_movement(delta: float):
	"""Apply movement toward target with court bounds"""
	if target_position == Vector3.ZERO:
		# No target, stay still
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		return
	
	# Calculate direction to target
	var direction = (target_position - global_position).normalized()
	direction.y = 0  # Keep movement horizontal
	
	# Apply movement speed
	var move_speed = movement_speed
	if direction.length() > 0:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	
	# Check bounds and stop if at boundary
	var next_pos = global_position + velocity * delta
	if next_pos.x < movement_bounds.min_x or next_pos.x > movement_bounds.max_x:
		velocity.x = 0
	if next_pos.z < movement_bounds.min_z or next_pos.z > movement_bounds.max_z:
		velocity.z = 0

func _idle_behavior():
	"""Default AI behavior when not actively playing"""
	# Move to center court position on AI side
	target_position = Vector3(0, global_position.y, -8)
	is_moving_to_ball = false

func _is_near_ball() -> bool:
	"""Check if AI is close enough to hit the ball"""
	if not ball_node:
		return false
	
	var distance = global_position.distance_to(ball_node.global_position)
	return distance <= ball_hit_range

func _is_good_hit_timing(ball_pos: Vector3, ball_velocity: Vector3) -> bool:
	"""Check if it's a good time to hit the ball based on trajectory and timing"""
	if not ball_node:
		return false
	
	# Check if ball is at reasonable height for hitting (not too high or low)
	if ball_pos.y < 0.5 or ball_pos.y > 4.0:
		return false
	
	# Check if ball is moving toward AI or is relatively stationary
	var ball_speed = ball_velocity.length()
	if ball_speed > 20.0:  # Ball too fast to hit reliably
		return false
	
	# Check if AI is positioned well relative to ball trajectory
	var ball_to_ai = global_position - ball_pos
	var ball_direction = ball_velocity.normalized()
	
	# Good timing if AI is roughly in the path of the ball or ball is slowing down
	if ball_speed < 5.0:  # Slow ball, easier to hit
		return true
	
	# Check if AI is positioned to intercept ball trajectory
	var dot_product = ball_to_ai.normalized().dot(-ball_direction)
	return dot_product > 0.3  # AI is reasonably positioned to hit ball

# Tennis game state management methods
func _on_game_state_changed(new_state: GameManager.GameState):
	"""Handle immediate response to game state changes"""
	print("AI received game state change: ", GameManager.GameState.keys()[new_state])
	
	match new_state:
		GameManager.GameState.PLAYING:
			# Game just transitioned to playing - reset decision timing for immediate response
			last_decision_time = 0.0
			print("AI ready for rally - decision timing reset")

func set_serving_state(serving: bool):
	"""Set whether this AI player is currently serving"""
	is_serving = serving
	print("AI serving state: ", serving)

func set_difficulty(new_difficulty: AIDifficulty):
	"""Change AI difficulty level"""
	difficulty = new_difficulty
	_setup_difficulty_parameters()
	print("AI difficulty changed to: ", AIDifficulty.keys()[difficulty])

func get_ai_state() -> Dictionary:
	"""Get current AI state for debugging"""
	return {
		"difficulty": AIDifficulty.keys()[difficulty],
		"is_serving": is_serving,
		"can_hit_ball": can_hit_ball,
		"is_moving_to_ball": is_moving_to_ball,
		"target_position": target_position,
		"predicted_landing": predicted_ball_landing,
		"current_shot_type": ["NORMAL", "LOB", "POWER"][current_shot_type]
	}
