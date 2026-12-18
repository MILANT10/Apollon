@tool
class_name ApollonCodeContextMenu
extends EditorContextMenuPlugin
const LYRE_ICON_WHITE = preload("res://Images/white_lyre_icon.svg")

# Add an item to the default context menu
func _popup_menu(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	
	var code_edit:CodeEdit = Engine.get_main_loop().root.get_node(paths[0]);
	
	add_context_menu_item("Copy Apollon link", _on_copy_link_pressed, LYRE_ICON_WHITE)

# Callback to copy the Apollon link
func _on_copy_link_pressed(codeEdit: CodeEdit) -> void:
	var current_line: int = codeEdit.get_caret_line()
	
	var current_path: String = get_script().resource_path.split("res://")[1]
	
	var query: String = "line='%d'" % (current_line + 1)
	
	ApollonUrlCreator.generate_url(current_path, query)
