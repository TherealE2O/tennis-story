extends Node

# Description:
# This script provides a function to calculate the necessary initial velocity
# and other parameters for a projectile to hit a target.
# It's designed for scenarios where you know the target's position,
# the desired launch angle, and how fast you want the projectile to travel horizontally.

# --- Constants ---
# Access the project's gravity setting.
# This makes the calculation adapt to your game's physics.
var GRAVITY: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _ready() -> void:
	# --- Example Usage ---
	# This demonstrates how to call the function and use its output.
	
	# Define the desired parameters for the projectile shot.
	var target_position := Vector2(1000, 200) # The target's coordinates (x, y).
	var launch_angle_degrees: float = 45.0   # The angle to launch the projectile at.
	var desired_horizontal_speed: float = 350.0 # How fast we want it to move horizontally.

	# Call the function to get the required launch parameters.
	var result: Dictionary = calculate_projectile_launch(target_position, launch_angle_degrees, desired_horizontal_speed)

	# Print the results to the output console to see what was calculated.
	if not result.is_empty():
		print("--- Projectile Calculation Results ---")
		print("Target Position: ", target_position)
		print("Launch Angle: %s degrees" % launch_angle_degrees)
		print("Desired Horizontal Speed: %s px/s" % desired_horizontal_speed)
		print("--------------------------------------")
		print("Required Initial Velocity (Vector): ", result.initial_velocity_vector)
		print("Required Initial Speed (Magnitude): %.2f px/s" % result.initial_speed)
		print("Time to Target: %.2f seconds" % result.time_of_flight)
		print("Calculated final height at target's x: %.2f pixels" % result.final_y)
		print("--------------------------------------")
		
		# You can use this check to see if the shot is valid
		if is_equal_approx(result.final_y, target_position.y):
			print("SUCCESS: The calculated trajectory hits the target's height.")
		else:
			print("INFO: The projectile will be at a different height than the target.")
			print("This can happen if the angle and speed don't align with the target y-position.")


# --- Calculation Function ---

# Calculates the required initial velocity to hit a target given a specific
# launch angle and horizontal speed.
#
# @param target_end_position: The Vector2 coordinates (x, y) of the target.
# @param angle_of_projection_deg: The launch angle in degrees.
# @param target_vx: The desired constant horizontal velocity (pixels/second).
# @return: A Dictionary containing the calculated parameters:
#          - initial_velocity_vector: The required initial velocity as a Vector2.
#          - initial_speed: The magnitude of the initial velocity.
#          - time_of_flight: The time in seconds it will take to reach the target's x-coordinate.
#          - final_y: The calculated vertical position of the projectile when it reaches the target's x-coordinate.
func calculate_projectile_launch(target_end_position: Vector2, angle_of_projection_deg: float, target_vx: float) -> Dictionary:
	# Ensure we don't try to divide by zero if horizontal speed is 0.
	if is_zero_approx(target_vx):
		printerr("Horizontal speed (target_vx) cannot be zero.")
		return {}

	# Convert the launch angle from degrees to radians for use in GDScript's trig functions.
	var angle_rad: float = deg_to_rad(angle_of_projection_deg)

	# 1. Decompose the initial velocity based on the desired horizontal speed and angle.
	# The horizontal component of the velocity is given directly by the parameter.
	var vx: float = target_vx
	# The vertical component can be found using the tangent of the angle,
	# since tan(angle) = vy / vx.
	var vy: float = vx * tan(angle_rad)

	# The initial velocity is a vector composed of the horizontal and vertical components.
	# Note that in Godot's 2D coordinate system, the y-axis is inverted (down is positive).
	# Therefore, we must negate the vertical velocity for an upward launch.
	var initial_velocity := Vector2(vx, -vy)

	# 2. Calculate the time of flight.
	# Since horizontal motion is not affected by gravity, we can use the simple formula:
	# distance = speed * time  =>  time = distance / speed
	var time: float = target_end_position.x / vx

	# 3. Calculate the final vertical position (y) using the projectile motion equation.
	# This equation tells us the height of the projectile at a given time.
	# y(t) = (initial_vertical_velocity * time) + (0.5 * gravity * time^2)
	# We use the initial 'vy' we calculated.
	var final_y_pos = (vy * time) - (0.5 * GRAVITY * time * time)

	# 4. Prepare the results to be returned.
	var results: Dictionary = {
		"initial_velocity_vector": initial_velocity,
		"initial_speed": initial_velocity.length(),
		"time_of_flight": time,
		"final_y": final_y_pos
	}

	return results
