extends Node

# GameManager singleton for tennis game state management
# Handles match state, scoring, and game flow

signal score_changed(player_score: String, ai_score: String)
signal game_state_changed(new_state: GameState)
signal match_ended(winner: String)
signal server_changed(current_server: String)

enum GameState {
	MENU,
	SERVING,
	PLAYING,
	POINT_END,
	GAME_END,
	SET_END,
	MATCH_END,
	PAUSED
}

enum Player {
	HUMAN,
	AI
}

# Match configuration
var sets_to_win: int = 2  # Best of 3 sets by default
var current_server: Player = Player.HUMAN
var current_receiver: Player = Player.AI

# Game state
var current_state: GameState = GameState.MENU
var points_played: int = 0
var games_played: int = 0

# Tennis scoring system
class TennisScore:
	var points: int = 0  # 0, 1, 2, 3 (displayed as 0, 15, 30, 40)
	var games: int = 0
	var sets: Array[int] = []
	
	func get_point_display() -> String:
		match points:
			0: return "0"
			1: return "15"
			2: return "30"
			3: return "40"
			_: return "40"
	
	func add_point():
		points += 1
	
	func reset_points():
		points = 0
	
	func add_game():
		games += 1
		reset_points()
	
	func add_set():
		sets.append(games)
		games = 0
	
	func get_sets_won() -> int:
		return sets.size()  # Each completed set is added to the array

var player_score: TennisScore = TennisScore.new()
var ai_score: TennisScore = TennisScore.new()

func _ready():
	# Initialize the game manager
	print("GameManager initialized")

# Match management methods
func start_match(match_sets: int = 2, player_serves_first: bool = true):
	"""Start a new tennis match"""
	sets_to_win = match_sets
	current_server = Player.HUMAN if player_serves_first else Player.AI
	current_receiver = Player.AI if player_serves_first else Player.HUMAN
	
	# Reset all scores
	player_score = TennisScore.new()
	ai_score = TennisScore.new()
	points_played = 0
	games_played = 0
	
	# Set initial state
	current_state = GameState.SERVING
	
	# Emit signals
	emit_signal("game_state_changed", current_state)
	emit_signal("server_changed", "Player" if current_server == Player.HUMAN else "AI")
	emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
	
	print("Match started - Best of ", sets_to_win * 2 - 1, " sets")

func serve_ball():
	"""Initiate serve sequence"""
	if current_state != GameState.SERVING:
		return
	
	current_state = GameState.PLAYING
	emit_signal("game_state_changed", current_state)
	print("Serve initiated by ", "Player" if current_server == Player.HUMAN else "AI")

func score_point(scoring_player: Player):
	"""Award a point to the specified player and handle game progression"""
	if current_state != GameState.PLAYING:
		return
	
	points_played += 1
	
	# Add point to scoring player
	if scoring_player == Player.HUMAN:
		player_score.add_point()
	else:
		ai_score.add_point()
	
	# Check for game win
	if _is_game_won():
		_handle_game_win(scoring_player)
	else:
		# Regular point, continue game
		current_state = GameState.POINT_END
		emit_signal("game_state_changed", current_state)
		emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
		
		# Prepare for next point
		_prepare_next_point()

func _is_game_won() -> bool:
	"""Check if current game is won according to tennis rules"""
	var player_points = player_score.points
	var ai_points = ai_score.points
	
	# Standard game win (4 points with 2+ point lead)
	if (player_points >= 4 or ai_points >= 4):
		if abs(player_points - ai_points) >= 2:
			return true
	
	return false





func _handle_game_win(winning_player: Player):
	"""Handle when a game is won"""
	games_played += 1
	
	# Add game to winner and reset both players' points
	if winning_player == Player.HUMAN:
		player_score.add_game()
		ai_score.reset_points()  # Reset loser's points
	else:
		ai_score.add_game()
		player_score.reset_points()  # Reset loser's points
	
	# Check for set win
	if _is_set_won():
		_handle_set_win(winning_player)
	else:
		# Continue with next game
		current_state = GameState.GAME_END
		emit_signal("game_state_changed", current_state)
		emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
		
		# Switch server for next game
		_switch_server()
		_prepare_next_game()

func _is_set_won() -> bool:
	"""Check if current set is won according to tennis rules"""
	var player_games = player_score.games
	var ai_games = ai_score.games
	
	# Standard set win (6 games with 2+ game lead)
	if (player_games >= 6 or ai_games >= 6):
		if abs(player_games - ai_games) >= 2:
			return true
		# Tiebreak at 6-6 (simplified - winner at 7)
		elif player_games == 7 or ai_games == 7:
			return true
	
	return false

func _handle_set_win(winning_player: Player):
	"""Handle when a set is won"""
	# Add set to winner
	if winning_player == Player.HUMAN:
		player_score.add_set()
	else:
		ai_score.add_set()
	
	# Check for match win
	if _is_match_won():
		_handle_match_win(winning_player)
	else:
		# Continue with next set
		current_state = GameState.SET_END
		emit_signal("game_state_changed", current_state)
		emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
		_prepare_next_set()

func _is_match_won() -> bool:
	"""Check if match is won"""
	return player_score.get_sets_won() >= sets_to_win or ai_score.get_sets_won() >= sets_to_win

func _handle_match_win(winning_player: Player):
	"""Handle match completion"""
	current_state = GameState.MATCH_END
	var winner_name = "Player" if winning_player == Player.HUMAN else "AI"
	
	emit_signal("game_state_changed", current_state)
	emit_signal("match_ended", winner_name)
	emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
	
	print("Match won by ", winner_name)

func _switch_server():
	"""Switch server for next game"""
	if current_server == Player.HUMAN:
		current_server = Player.AI
		current_receiver = Player.HUMAN
	else:
		current_server = Player.HUMAN
		current_receiver = Player.AI
	
	emit_signal("server_changed", "Player" if current_server == Player.HUMAN else "AI")

func _prepare_next_point():
	"""Prepare for the next point"""
	# Brief delay then return to serving state
	await get_tree().create_timer(1.0).timeout
	current_state = GameState.SERVING
	emit_signal("game_state_changed", current_state)

func _prepare_next_game():
	"""Prepare for the next game"""
	# Brief delay then return to serving state
	await get_tree().create_timer(2.0).timeout
	current_state = GameState.SERVING
	emit_signal("game_state_changed", current_state)

func _prepare_next_set():
	"""Prepare for the next set"""
	# Brief delay then return to serving state
	await get_tree().create_timer(3.0).timeout
	current_state = GameState.SERVING
	emit_signal("game_state_changed", current_state)

# Utility methods
func get_display_score(player: Player) -> String:
	"""Get formatted score display for a player"""
	var score: TennisScore = player_score if player == Player.HUMAN else ai_score
	var opponent_score: TennisScore = ai_score if player == Player.HUMAN else player_score
	
	# Handle deuce and advantage situations
	var player_points = player_score.points
	var ai_points = ai_score.points
	
	if player_points >= 3 and ai_points >= 3:
		# We're in deuce territory
		if player_points == ai_points:
			return "Deuce"
		elif player == Player.HUMAN:
			# Display for human player
			if player_points > ai_points:
				return "Ad"  # Human has advantage
			else:
				return "40"  # AI has advantage, show 40 for human
		else:
			# Display for AI player
			if ai_points > player_points:
				return "Ad"  # AI has advantage
			else:
				return "40"  # Human has advantage, show 40 for AI
	
	# Regular point display
	var point_display = score.get_point_display()
	var game_display = str(score.games)
	var set_displays = []
	
	for set_score in score.sets:
		set_displays.append(str(set_score))
	
	# Format: "Points (Games) [Set1 Set2...]"
	var result = point_display
	if score.games > 0 or opponent_score.games > 0:
		result += " (" + game_display + ")"
	if score.sets.size() > 0:
		result += " [" + " ".join(set_displays) + "]"
	
	return result

func get_current_server() -> Player:
	"""Get the current serving player"""
	return current_server

func get_game_state() -> GameState:
	"""Get the current game state"""
	return current_state

func pause_game():
	"""Pause the current game"""
	if current_state != GameState.PAUSED:
		current_state = GameState.PAUSED
		emit_signal("game_state_changed", current_state)

func resume_game():
	"""Resume the paused game"""
	if current_state == GameState.PAUSED:
		current_state = GameState.SERVING  # Resume to serving state
		emit_signal("game_state_changed", current_state)

func reset_match():
	"""Reset the match to initial state"""
	player_score = TennisScore.new()
	ai_score = TennisScore.new()
	points_played = 0
	games_played = 0
	current_state = GameState.MENU
	emit_signal("game_state_changed", current_state)
	emit_signal("score_changed", get_display_score(Player.HUMAN), get_display_score(Player.AI))
