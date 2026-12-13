@tool
extends EditorContextMenuPlugin
const LYRE_ICON_WHITE = preload("res://Images/16.svg")

# Fonction permettant d'ajouter un lien dans le context menu de base
func _popup_menu(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	
	add_context_menu_item("Copier le lien Apollon", _on_copy_link_pressed, LYRE_ICON_WHITE)

# Callback permettant de copier le lien Apollon
func _on_copy_link_pressed(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return

	var relative_path: String = paths[0].split("//")[1] # Chemin brut sans "res://"
	
	# Check des settings éditeurs
	var settings: EditorSettings = EditorInterface.get_editor_settings()
	var use_redirect: bool = settings.get_setting("apollon/use_https_redirect") if settings.has_setting("apollon/use_https_redirect") else false
	var redirect_url: String = settings.get_setting("apollon/redirect_url") if settings.has_setting("apollon/redirect_url") else ""

	# Construction de l'URL final
	var final_url := ""
	if use_redirect and not redirect_url.is_empty():
		final_url = redirect_url + relative_path.uri_encode()
	else:
		final_url = "godot:///" + relative_path.uri_encode()
		
	print(final_url)

	# Copie dans le presse papier
	DisplayServer.clipboard_set(final_url)
