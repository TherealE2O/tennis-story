extends Node3D

# Main scene controller for tennis game
# Handles initialization and coordination between players, AI, and game systems

@onready var human_player: CharacterBody3D = $CharacterBody3D
@onready var ai_player: CharacterBody3D = $AIPlayer
@onready var ball: CharacterBody3D = $ball
@onready var game_manager: Node = GameManager

func _ready():
	print("Tennis game initializing...")
	
	# Initialize players
	_setup_players()
	
	# Connect to GameManager signals
	_connect_game_signals()
	
	# Start a test match
	_start_test_match()
	
	print("Tennis game initialized successfully!")

func _setup_players():
	"""Initialize both human and AI players"""
	if human_player:
		human_player.set_player_side("player")
		print("Human player initialized on player side")
	
	if ai_player:
		ai_player.set_difficulty(ai_player.AIDifficulty.MEDIUM)
		print("AI player initialized with medium difficulty")

func _connect_game_signals():
	"""Connect to GameManager signals for game state updates"""
	if game_manager:
		game_manager.connect("game_state_changed", _on_game_state_changed)
		game_manager.connect("server_changed", _on_server_changed)
		game_manager.connect("score_changed", _on_score_changed)
		game_manager.connect("match_ended", _on_match_ended)

func _start_test_match():
	"""Start a test match for development"""
	if game_manager:
		# Start a best-of-3 sets match with human player serving first
		game_manager.start_match(2, true)
		print("Test match started - Best of 3 sets")

func _on_game_state_changed(new_state: GameManager.GameState):
	"""Handle game state changes"""
	print("Game state changed to: ", GameManager.GameState.keys()[new_state])
	
	match new_state:
		GameManager.GameState.SERVING:
			_handle_serving_state()
		GameManager.GameState.PLAYING:
			_handle_playing_state()
		GameManager.GameState.POINT_END:
			_handle_point_end_state()
		GameManager.GameState.MATCH_END:
			_handle_match_end_state()

func _handle_serving_state():
	"""Handle when game enters serving state"""
	var current_server = game_manager.get_current_server()
	
	if current_server == GameManager.Player.HUMAN:
		# Human player serves
		if human_player:
			human_player.set_serving_state(true)
		if ai_player:
			ai_player.set_serving_state(false)
		print("Human player to serve")
	else:
		# AI player serves
		if human_player:
			human_player.set_serving_state(false)
		if ai_player:
			ai_player.set_serving_state(true)
		print("AI player to serve")
	
	# Reset ball for serve
	if ball:
		ball.reset_for_serve(current_server)

func _handle_playing_state():
	"""Handle when game enters playing state (rally active)"""
	print("Rally in progress...")

func _handle_point_end_state():
	"""Handle when a point ends"""
	print("Point ended")

func _handle_match_end_state():
	"""Handle when match ends"""
	print("Match completed!")

func _on_server_changed(current_server: String):
	"""Handle server changes"""
	print("Server changed to: ", current_server)

func _on_score_changed(player_score: String, ai_score: String):
	"""Handle score updates"""
	print("Score - Player: ", player_score, " | AI: ", ai_score)

func _on_match_ended(winner: String):
	"""Handle match completion"""
	print("Match won by: ", winner)

# Debug and testing functions
func _input(event):
	"""Handle debug input for testing"""
	if event.is_action_pressed("ui_cancel"):  # ESC key
		# Toggle AI difficulty for testing
		if ai_player:
			var current_diff = ai_player.difficulty
			var new_diff = (current_diff + 1) % 3
			ai_player.set_difficulty(new_diff)
			print("AI difficulty changed to: ", ai_player.AIDifficulty.keys()[new_diff])
	
	if event.is_action_pressed("restart"):  # Enter key
		# Restart match for testing
		if game_manager:
			game_manager.reset_match()
			game_manager.start_match(2, true)
			print("Match restarted")
