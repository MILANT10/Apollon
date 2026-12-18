@tool
class_name ApollonFileContextMenu
extends EditorContextMenuPlugin
const LYRE_ICON_WHITE = preload("res://Images/white_lyre_icon.svg")

# Add an item to the default context menu
func _popup_menu(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	
	add_context_menu_item("Copy Apollon link", _on_copy_link_pressed, LYRE_ICON_WHITE)

# Callback to copy the Apollon link
func _on_copy_link_pressed(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
		
	var relative_path: String = paths[0].split("//")[1] # Raw path without "res://"
			
	ApollonUrlCreator.generate_url(relative_path, "")
