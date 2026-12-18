extends Node
class_name ApollonUrlCreator

static func generate_url(path: String, query: String):
	
	# Check editor settings
	var settings: EditorSettings = EditorInterface.get_editor_settings()
	var use_redirect: bool = settings.get_setting("apollon/use_https_redirect") if settings.has_setting("apollon/use_https_redirect") else false
	var redirect_url: String = settings.get_setting("apollon/redirect_url") if settings.has_setting("apollon/redirect_url") else ""

	# Build final URL
	var final_url := ""
	if use_redirect and not redirect_url.is_empty():
		final_url = redirect_url + path.uri_encode()
	else:
		final_url = "godot:///" + path.uri_encode()
		
	if not path.contains("."):
		final_url +="type='folder'"
	else:
		final_url +="type='file'"
		
	if query.length() > 1:
		final_url += query
				
	print("Apollon link copied : ", final_url)

	# Copy to clipboard
	DisplayServer.clipboard_set(final_url)
