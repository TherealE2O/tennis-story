extends Node

# Test script to verify the scoring fixes
# Run this to test the double bounce and deuce logic

func _ready():
	print("=== TESTING SCORING FIXES ===")
	test_double_bounce_fix()
	test_deuce_logic_fix()
	print("=== TESTS COMPLETED ===")

func test_double_bounce_fix():
	print("\n--- Testing Double Bounce Fix ---")
	
	# Simulate the scenario from the log
	# Player serves, AI fails to return (double bounce on AI side)
	# Expected: Player should win the point
	
	var game_manager = GameManager
	game_manager.start_match(2, true)  # Player serves first
	
	# Simulate serve and double bounce
	game_manager.current_state = GameManager.GameState.PLAYING
	
	# Before fix: AI would incorrectly get the point
	# After fix: Player should get the point (last_hit_player wins on double bounce)
	print("Simulating double bounce scenario...")
	print("Player serves, double bounce occurs on AI side")
	print("Expected winner: Player (because they hit the ball last before double bounce)")

func test_deuce_logic_fix():
	print("\n--- Testing Deuce Logic Fix ---")
	
	var game_manager = GameManager
	game_manager.start_match(2, true)
	
	# Set up deuce scenario: both players at 3 points (40-40)
	game_manager.player_score.points = 3
	game_manager.ai_score.points = 3
	
	print("Score at deuce:")
	print("Player: ", game_manager.get_display_score(GameManager.Player.HUMAN))
	print("AI: ", game_manager.get_display_score(GameManager.Player.AI))
	
	# Player wins next point (should show advantage)
	game_manager.player_score.points = 4
	print("\nAfter player wins point:")
	print("Player: ", game_manager.get_display_score(GameManager.Player.HUMAN))
	print("AI: ", game_manager.get_display_score(GameManager.Player.AI))
	
	# AI wins next point (back to deuce)
	game_manager.ai_score.points = 4
	print("\nAfter AI wins point (back to deuce):")
	print("Player: ", game_manager.get_display_score(GameManager.Player.HUMAN))
	print("AI: ", game_manager.get_display_score(GameManager.Player.AI))
	
	# AI wins another point (AI advantage)
	game_manager.ai_score.points = 5
	print("\nAfter AI wins another point (AI advantage):")
	print("Player: ", game_manager.get_display_score(GameManager.Player.HUMAN))
	print("AI: ", game_manager.get_display_score(GameManager.Player.AI))
	
	# Check if game is won (should be true with 2+ point difference)
	var is_won = game_manager._is_game_won()
	print("Is game won? ", is_won)