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
	var launcher: Launcher = load("res://launcher.tscn").instantiate()
	launcher.open_steam = capture
	root.add_child(launcher)
	check.call_deferred(launcher)


func check(launcher: Launcher) -> void:
	launcher.installation_path = ProjectSettings.globalize_path("user://steam-test")
	for lang in ["en", "de", "ru", "hu"]:
		TranslationServer.set_locale(lang)
		# Exercise default mode first so the baseline never starts the helper.
		launcher.mod_use_default_game_menu = lang == "en"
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
