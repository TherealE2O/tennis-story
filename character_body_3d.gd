extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

# Tennis-specific properties
var player_side: String = "player"  # "player" or "opponent"
var is_serving: bool = false
var can_hit_ball: bool = true
var selected_shot_type: int = 0  # 0=NORMAL, 1=LOB, 2=POWER
var ball_hit_range: float = 2.5  # Distance within which player can hit ball

# Input tracking to prevent continuous triggering
var last_button_states = {
	"key_2": false,
	"key_3": false,
	"key_space": false,
	"key_s": false
}

# References to game objects
@onready var ball_node: CharacterBody3D = get_node("../ball")
@onready var target_node: Node3D = get_node("../target")
@onready var game_manager: Node = get_node("/root/GameManager")
@onready var ai_player: CharacterBody3D = get_node("../AIPlayer")

func _ready():
	# Set up player side constraints
	player_side = "player"  # Human player is on the "player" side
	print("Player initialized on ", player_side, " side")
	
	# Print available controls
	print_controls()

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Handle tennis input
	_handle_tennis_input()
	
	# Get the input direction and handle the movement/deceleration.
	# Support both keyboard (WASD/Arrow keys) and gamepad (left stick)
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	#Add gamepad left stick support with deadzone
	var gamepad_input := Vector2.ZERO
	if Input.get_connected_joypads().size() > 0:
		gamepad_input.x = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		gamepad_input.y = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		
		# Apply deadzone to prevent drift
		var deadzone = 0.2
		if abs(gamepad_input.x) < deadzone:
			gamepad_input.x = 0.0
		if abs(gamepad_input.y) < deadzone:
			gamepad_input.y = 0.0
		
		# Use gamepad input if it's stronger than keyboard input
		if gamepad_input.length() > input_dir.length():
			input_dir = gamepad_input
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func _handle_tennis_input():
	"""Handle tennis-specific input for shot types and ball hitting"""
	var has_gamepad = Input.get_connected_joypads().size() > 0
	
	# Check current button states
	var current_x = has_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	var current_y = has_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	var current_b = has_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	var current_a = has_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var current_rs = has_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	var current_key2 = Input.is_physical_key_pressed(KEY_2)
	var current_key3 = Input.is_physical_key_pressed(KEY_3)
	var current_space = Input.is_physical_key_pressed(KEY_SPACE)
	var current_s = Input.is_physical_key_pressed(KEY_S)
	
	# Shot type selection - trigger on button press (not held)
	if (current_x and not last_button_states["x_button"]) or Input.is_action_just_pressed("ui_accept"):
		selected_shot_type = 0  # NORMAL
		print("Selected NORMAL shot")
	elif (current_y and not last_button_states["y_button"]) or (current_key2 and not last_button_states["key_2"]):
		selected_shot_type = 1  # LOB
		print("Selected LOB shot")
	elif (current_b and not last_button_states["b_button"]) or (current_key3 and not last_button_states["key_3"]):
		selected_shot_type = 2  # POWER
		print("Selected POWER shot")
	
	# Ball hitting - A button or Space key (trigger on press)
	if ((current_a and not last_button_states["a_button"]) or (current_space and not last_button_states["key_space"])) and is_on_floor():
		if is_near_ball() and can_hit_ball:
			hit_ball()
		else:
			# Regular jump if not near ball
			velocity.y = JUMP_VELOCITY
	
	# Serve ball - Right Shoulder or S key (trigger on press)
	if ((current_rs and not last_button_states["right_shoulder"]) or (current_s and not last_button_states["key_s"])) and is_serving:
		serve_ball()
	
	# Update button states for next frame
	last_button_states["x_button"] = current_x
	last_button_states["y_button"] = current_y
	last_button_states["b_button"] = current_b
	last_button_states["a_button"] = current_a
	last_button_states["right_shoulder"] = current_rs
	last_button_states["key_2"] = current_key2
	last_button_states["key_3"] = current_key3
	last_button_states["key_space"] = current_space
	last_button_states["key_s"] = current_s



func hit_ball():
	"""Hit the ball with the selected shot type"""
	if not ball_node or not target_node or not can_hit_ball:
		print("Cannot hit ball - missing references or not allowed")
		return
	
	if not is_near_ball():
		print("Cannot hit ball - too far away")
		return
	
	# Get target position (use existing target system)
	var target_pos = target_node.global_position
	
	# Convert selected shot type to ball's LaunchType enum
	var launch_type = selected_shot_type  # 0=NORMAL, 1=LOB, 2=POWER matches ball's enum
	
	# Hit the ball using the ball's tennis system
	ball_node.hit_by_player(GameManager.Player.HUMAN, launch_type, target_pos)
	
	# Brief cooldown to prevent rapid hitting
	can_hit_ball = false
	await get_tree().create_timer(0.5).timeout
	can_hit_ball = true
	
	print("Player hit ball with ", ["NORMAL", "LOB", "POWER"][selected_shot_type], " shot")

func serve_ball():
	"""Serve the ball (only when it's player's turn to serve)"""
	if not is_serving or not ball_node or not target_node:
		print("Cannot serve - not serving turn or missing references")
		return
	
	# Position ball for serve if needed
	ball_node.reset_for_serve(GameManager.Player.HUMAN)
	
	# Use selected shot type for serve
	var target_pos = target_node.global_position
	var launch_type = selected_shot_type
	
	# Execute serve using ball's tennis system (this will notify GameManager)
	ball_node.hit_by_player(GameManager.Player.HUMAN, launch_type, target_pos)
	
	# Update serving state
	is_serving = false
	
	print("Player served with ", ["NORMAL", "LOB", "POWER"][selected_shot_type], " shot")

func is_near_ball() -> bool:
	"""Check if player is close enough to hit the ball"""
	if not ball_node:
		return false
	
	var distance = global_position.distance_to(ball_node.global_position)
	return distance <= ball_hit_range

# Tennis game state management
func set_serving_state(serving: bool):
	"""Set whether this player is currently serving"""
	is_serving = serving
	print("Player serving state: ", serving)

func set_player_side(side: String):
	"""Set which side of the court this player is on"""
	player_side = side
	print("Player side set to: ", side)

func get_shot_type_name() -> String:
	"""Get the name of the currently selected shot type"""
	return ["NORMAL", "LOB", "POWER"][selected_shot_type]

func print_controls():
	"""Print available controls for both keyboard and gamepad"""
	print("=== TENNIS CONTROLS ===")
	print("MOVEMENT:")
	print("  Keyboard: WASD or Arrow Keys")
	print("  Gamepad: Left Stick (with deadzone)")
	print("")
	print("SHOT TYPES:")
	print("  NORMAL: Enter/Return key or X button")
	print("  LOB: 2 key or Y button") 
	print("  POWER: 3 key or B button")
	print("")
	print("ACTIONS:")
	print("  Hit Ball: Space or A button")
	print("  Serve: S key or Right Shoulder")
	print("  Jump: Space or A button (when not near ball)")
	print("")
	print("MOVEMENT:")
	print("  No movement restrictions - free movement anywhere")
	print("=======================")
