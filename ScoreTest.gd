extends Node

# Tennis Scoring System Test
# Run this to test various scoring scenarios

func _ready():
	print("=== Tennis Scoring System Test ===")
	test_basic_scoring()
	test_deuce_scenarios()
	test_game_and_set_progression()

func test_basic_scoring():
	print("\n--- Basic Scoring Test ---")
	var game_manager = GameManager
	
	# Start a test match
	game_manager.start_match(1, true)  # Best of 1 set, player serves first
	
	# Test basic point progression: 0-0, 15-0, 30-0, 40-0, Game
	print("Initial score: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	game_manager.score_point(GameManager.Player.HUMAN)  # 15-0
	print("After 1 point: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	game_manager.score_point(GameManager.Player.HUMAN)  # 30-0
	print("After 2 points: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	game_manager.score_point(GameManager.Player.HUMAN)  # 40-0
	print("After 3 points: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	game_manager.score_point(GameManager.Player.HUMAN)  # Game won
	print("After game win: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))

func test_deuce_scenarios():
	print("\n--- Deuce Scenarios Test ---")
	var game_manager = GameManager
	
	# Reset for new test
	game_manager.reset_match()
	game_manager.start_match(1, true)
	
	# Get to deuce: 40-40
	for i in range(3):
		game_manager.score_point(GameManager.Player.HUMAN)  # 40
		game_manager.score_point(GameManager.Player.AI)    # 40
	
	print("At deuce: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	# Player gets advantage
	game_manager.score_point(GameManager.Player.HUMAN)
	print("Player advantage: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	# Back to deuce
	game_manager.score_point(GameManager.Player.AI)
	print("Back to deuce: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	# AI gets advantage and wins
	game_manager.score_point(GameManager.Player.AI)
	print("AI advantage: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	game_manager.score_point(GameManager.Player.AI)
	print("AI wins game: ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))

func test_game_and_set_progression():
	print("\n--- Game and Set Progression Test ---")
	var game_manager = GameManager
	
	# Reset for new test
	game_manager.reset_match()
	game_manager.start_match(1, true)
	
	# Simulate winning 6 games for player
	for game in range(6):
		for point in range(4):  # Win each game 4-0
			game_manager.score_point(GameManager.Player.HUMAN)
		print("After game ", game + 1, ": ", game_manager.get_display_score(GameManager.Player.HUMAN), " - ", game_manager.get_display_score(GameManager.Player.AI))
	
	print("Set completed!")

# Call this function to run tests manually
func run_tests():
	_ready()