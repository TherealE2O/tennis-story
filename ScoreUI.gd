extends Control

class_name ScoreUI

# Tennis Score Display UI
# Shows current match score, game state, and server information

@onready var player_score_label: Label = $VBoxContainer/ScoreContainer/PlayerScore
@onready var ai_score_label: Label = $VBoxContainer/ScoreContainer/AIScore
@onready var game_state_label: Label = $VBoxContainer/GameStateLabel
@onready var server_label: Label = $VBoxContainer/ServerLabel
@onready var match_info_label: Label = $VBoxContainer/MatchInfoLabel

var game_manager: Node

func _ready():
	# Connect to GameManager
	game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.connect("score_changed", _on_score_changed)
		game_manager.connect("game_state_changed", _on_game_state_changed)
		game_manager.connect("server_changed", _on_server_changed)
		game_manager.connect("match_ended", _on_match_ended)
		
		# Initialize display
		_update_score_display()
		_update_game_state_display()
	else:
		print("Warning: GameManager not found for ScoreUI")

func _on_score_changed(player_score: String, ai_score: String):
	"""Update score display when scores change"""
	if player_score_label:
		player_score_label.text = "Player: " + player_score
	if ai_score_label:
		ai_score_label.text = "AI: " + ai_score

func _on_game_state_changed(new_state: GameManager.GameState):
	"""Update game state display"""
	_update_game_state_display()

func _on_server_changed(current_server: String):
	"""Update server display"""
	if server_label:
		server_label.text = "Server: " + current_server

func _on_match_ended(winner: String):
	"""Display match winner"""
	if game_state_label:
		game_state_label.text = "MATCH WON BY " + winner.to_upper() + "!"
		game_state_label.modulate = Color.GOLD

func _update_score_display():
	"""Manually update score display"""
	if game_manager:
		var player_score = game_manager.get_display_score(GameManager.Player.HUMAN)
		var ai_score = game_manager.get_display_score(GameManager.Player.AI)
		_on_score_changed(player_score, ai_score)

func _update_game_state_display():
	"""Update game state label"""
	if not game_manager or not game_state_label:
		return
	
	var state = game_manager.get_game_state()
	var state_text = ""
	var color = Color.WHITE
	
	match state:
		GameManager.GameState.MENU:
			state_text = "Ready to Start"
			color = Color.CYAN
		GameManager.GameState.SERVING:
			state_text = "Serving..."
			color = Color.YELLOW
		GameManager.GameState.PLAYING:
			state_text = "Rally in Progress"
			color = Color.GREEN
		GameManager.GameState.POINT_END:
			state_text = "Point Complete"
			color = Color.ORANGE
		GameManager.GameState.GAME_END:
			state_text = "Game Complete"
			color = Color.LIGHT_BLUE
		GameManager.GameState.SET_END:
			state_text = "Set Complete"
			color = Color.MAGENTA
		GameManager.GameState.MATCH_END:
			state_text = "Match Complete"
			color = Color.GOLD
		GameManager.GameState.PAUSED:
			state_text = "Paused"
			color = Color.GRAY
	
	game_state_label.text = state_text
	game_state_label.modulate = color

func _update_match_info():
	"""Update match information display"""
	if not game_manager or not match_info_label:
		return
	
	var sets_to_win = game_manager.sets_to_win
	var match_format = "Best of " + str(sets_to_win * 2 - 1) + " Sets"
	match_info_label.text = match_format