@tool
extends EditorPlugin

func _enter_tree():
	# Add the court position labels tool to the editor menu
	add_tool_menu_item("Add Court Position Labels", add_court_labels)

func _exit_tree():
	# Remove the tool from the editor menu
	remove_tool_menu_item("Add Court Position Labels")

func add_court_labels():
	# Load and run the court position labels script
	var script = load("res://CourtPositionLabels.gd")
	var instance = script.new()
	instance._run()