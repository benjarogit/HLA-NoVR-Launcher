extends SceneTree

func _init() -> void:
	var labels := {"de":"Interagieren", "en":"Interact", "hu":"Interakció", "ru":"Взаимодействие"}
	for lang in labels:
		TranslationServer.set_locale(lang)
		assert(TranslationServer.translate("INTERACT") == labels[lang])
	var launcher = load("res://launcher.tscn").instantiate()
	root.add_child(launcher)
	call_deferred("check", launcher)


func check(launcher) -> void:
	var dialog = launcher.file_dialog_installation
	if OS.get_name() == "Linux":
		assert(dialog.show_hidden_files and not dialog.use_native_dialog)
		assert(dialog.access == FileDialog.ACCESS_FILESYSTEM)
		assert(dialog.current_dir == OS.get_environment("HOME"))
	var box = launcher.get_node("Content/VBoxContainer2/HideVersion")
	var config := ConfigFile.new()
	var original: bool = box.button_pressed
	for state in [not original, original]:
		box.button_pressed = state
		assert(config.load(Launcher.CONFIG_PATH) == OK)
		assert(config.get_value("Launcher", "hide_version") == state)
	assert(box.get_global_rect().position.y > launcher.get_node("Content/VBoxContainer/ButtonQuit").get_global_rect().end.y)
	assert(launcher.custom_launch_options.get_global_rect().end.y <= 600)
	print("Launcher option checks passed")
	quit()
