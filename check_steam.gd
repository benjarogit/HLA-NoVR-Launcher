extends SceneTree

var attempts: Array[String] = []
var response := ERR_CANT_OPEN


func capture(url: String) -> int:
	attempts.append(url)
	return response


func _init() -> void:
	if not OS.get_cmdline_args().has("-debug"):
		quit(1)
		return
	check_restart.call_deferred()


func check_restart() -> void:
	var scene: PackedScene = load("res://launcher.tscn")
	var first: Launcher = scene.instantiate()
	first.open_steam = capture
	root.add_child(first)
	assert(first.is_node_ready())
	var box: CheckBox = first.get_node("Content/VBoxContainer2/HideVersion")
	var original := box.button_pressed
	box.button_pressed = not original
	first.free()
	var launcher: Launcher = scene.instantiate()
	launcher.open_steam = capture
	root.add_child(launcher)
	assert(launcher.is_node_ready())
	var restored: CheckBox = launcher.get_node("Content/VBoxContainer2/HideVersion")
	assert(restored.button_pressed != original, "Hide version preference lost on restart")
	restored.button_pressed = original
	check.call_deferred(launcher)


func check(launcher: Launcher) -> void:
	launcher.installation_path = ProjectSettings.globalize_path("user://steam-test")
	for lang in ["en", "de", "ru", "hu"]:
		TranslationServer.set_locale(lang)
		# Exercise default mode first so the baseline never starts the helper.
		launcher.mod_use_default_game_menu = lang == "en"
		var hide: bool = lang == "de" or lang == "ru"
		var manual: bool = lang == "ru" or lang == "hu"
		var box: CheckBox = launcher.get_node("Content/VBoxContainer2/HideVersion")
		box.set_pressed_no_signal(hide)
		launcher.custom_launch_options.text = "-noversioninfo -nosound" if manual else "-nosound"
		launcher.button_play.disabled = true
		launcher.mod_branch.editable = false
		launcher.mod_ready_to_play.emit()
		assert(launcher.content.visible, "Steam rejection hid the launcher")
		assert(not launcher.button_play.disabled and launcher.mod_branch.editable)
		assert(launcher.game_menu == null and launcher.pid == 0)
		var message := launcher.tr("STEAM_OPEN_FAILED")
		assert(message != "STEAM_OPEN_FAILED" and launcher.accept_dialog.dialog_text.begins_with(message))
		assert(launcher.accept_dialog.visible)
		launcher.accept_dialog.hide()
		assert(attempts.back().split(" ").count("-noversioninfo") == (1 if hide or manual else 0))
		assert(attempts.back().split(" ").count("-nosound") == 1)
		assert(attempts.back().begins_with("steam://run/546560// -novr "))
		assert(attempts.back().contains("-defaultmenu") == launcher.mod_use_default_game_menu)
	assert(attempts.size() == 4)
	response = OK
	launcher.mod_use_default_game_menu = true
	launcher.mod_ready_to_play.emit()
	assert(not launcher.content.visible and launcher.label_info.visible)
	launcher.mod_ready_to_play.emit()
	assert(attempts.size() == 5)
	print("Steam handoff checks passed")
	quit()
