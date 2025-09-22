extends RigidBody3D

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

var g = ProjectSettings.get_setting("physics/3d/default_gravity")
var launch_button: Button

# Projectile motion calculation with variable speed to hit target
func calculate_launch_velocity(target_pos: Vector3, speed: float, angle_degrees: float) -> Vector3:
	var angle_rad = deg_to_rad(angle_degrees)
	
	# Calculate direction to target (ignore height difference)
	var horizontal_diff = Vector3(target_pos.x - global_position.x, 0, target_pos.z - global_position.z)
	var horizontal_distance = horizontal_diff.length()
	var horizontal_dir = horizontal_diff.normalized()
	
	# Calculate initial velocity components
	var v0x = speed * cos(angle_rad)
	var v0y = speed * sin(angle_rad)
	
	# Calculate time of flight using horizontal motion
	var time_of_flight = horizontal_distance / v0x
	
	# Calculate the required vertical velocity to hit the target at this time
	# Using kinematic equation: y = y₀ + v₀y*t - (1/2)*g*t²
	# Solving for v₀y: v₀y = (Δy + (1/2)*g*t²) / t
	var height_difference = target_pos.y - global_position.y
	var required_vy = (height_difference + 0.5 * g * time_of_flight * time_of_flight) / time_of_flight
	
	return Vector3(horizontal_dir.x * v0x, required_vy, horizontal_dir.z * v0x)

# Alternative method that guarantees the angle is maintained
func calculate_launch_velocity_fixed_angle(target_pos: Vector3, speed: float, angle_degrees: float) -> Vector3:
	var angle_rad = deg_to_rad(angle_degrees)
	
	# Calculate direction to target (ignore height difference)
	var horizontal_diff = Vector3(target_pos.x - global_position.x, 0, target_pos.z - global_position.z)
	var horizontal_distance = horizontal_diff.length()
	var horizontal_dir = horizontal_diff.normalized()
	
	# Calculate required speed to hit target with this angle using proper projectile motion
	var required_speed = calculate_required_speed(target_pos, angle_degrees)
	
	# Use the calculated speed with the desired angle
	var v0x = required_speed * cos(angle_rad)
	var v0y = required_speed * sin(angle_rad)
	
	return Vector3(horizontal_dir.x * v0x, v0y, horizontal_dir.z * v0x)

# Calculate the required speed to hit the target with a fixed angle
func calculate_required_speed(target_pos: Vector3, angle_degrees: float) -> float:
	var angle_rad = deg_to_rad(angle_degrees)
	
	# Calculate horizontal distance to target
	var horizontal_diff = Vector3(target_pos.x - global_position.x, 0, target_pos.z - global_position.z)
	var horizontal_distance = horizontal_diff.length()
	
	# Calculate height difference (positive if target is higher)
	var height_difference = target_pos.y - global_position.y
	
	# Use the projectile motion formula to solve for initial speed
	# The trajectory equation is: y = x*tan(θ) - (g*x²)/(2*v₀²*cos²(θ))
	# Rearranging for v₀: v₀ = sqrt((g*x²)/(2*cos²(θ)*(x*tan(θ) - y)))
	
	var tan_theta = tan(angle_rad)
	var cos_theta = cos(angle_rad)
	
	# Avoid division by zero
	if abs(cos_theta) < 0.001:
		print("Angle too steep, using fallback speed")
		return launch_speed
	
	# Calculate the denominator: 2*cos²(θ)*(x*tan(θ) - Δy)
	var trajectory_term = horizontal_distance * tan_theta - height_difference
	var denominator = 2 * cos_theta * cos_theta * trajectory_term
	
	# Check if target is reachable with this angle
	if denominator <= 0:
		print("Target not reachable with angle ", angle_degrees, "°. Trajectory term: ", trajectory_term)
		# Try a higher angle or use fallback
		return launch_speed * 1.2  # Increase speed as fallback
	
	var required_speed = sqrt((g * horizontal_distance * horizontal_distance) / denominator)
	
	print("Calculated required speed: ", required_speed, " for distance: ", horizontal_distance, " height diff: ", height_difference)
	return required_speed

func _ready():
	# Ensure we start at rest
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	g = ProjectSettings.get_setting("physics/3d/default_gravity")
	
	# Set up physics material for bouncing
	setup_bounce_physics()
	
	if launch_button_path:
		launch_button = get_node(launch_button_path)
		launch_button.pressed.connect(_on_launch_button_pressed)

func setup_bounce_physics():
	# Create a physics material with bounce properties
	var physics_material = PhysicsMaterial.new()
	physics_material.bounce = bounce_factor
	physics_material.friction = friction
	
	# Apply the physics material to this RigidBody3D
	physics_material_override = physics_material
	
	print("Ball bounce physics setup - Bounce: ", bounce_factor, " Friction: ", friction)

func _physics_process(_delta):
	pass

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
	var launch_velocity = calculate_launch_velocity_fixed_angle(target_pos, speed, angle)
	
	# Apply the calculated velocity
	linear_velocity = launch_velocity
	print("Launched with velocity: ", launch_velocity)
	print("Launch speed: ", launch_velocity.length())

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
	setup_bounce_physics()
	print("Bounce factor set to: ", bounce_factor)

func set_friction(new_friction: float):
	friction = clamp(new_friction, 0.0, 1.0)
	setup_bounce_physics()
	print("Friction set to: ", friction)
