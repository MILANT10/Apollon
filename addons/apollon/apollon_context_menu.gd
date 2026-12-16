@tool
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
	
	
	# Check editor settings
	var settings: EditorSettings = EditorInterface.get_editor_settings()
	var use_redirect: bool = settings.get_setting("apollon/use_https_redirect") if settings.has_setting("apollon/use_https_redirect") else false
	var redirect_url: String = settings.get_setting("apollon/redirect_url") if settings.has_setting("apollon/redirect_url") else ""

	# Build final URL
	var final_url := ""
	if use_redirect and not redirect_url.is_empty():
		final_url = redirect_url + relative_path.uri_encode()
	else:
		final_url = "godot:///" + relative_path.uri_encode()
		
	if not relative_path.contains("."):
		final_url +="type='folder'"
	else:
		final_url +="type='file'"
				
	print("Apollon link copied : ", final_url)

	# Copy to clipboard
	DisplayServer.clipboard_set(final_url)
