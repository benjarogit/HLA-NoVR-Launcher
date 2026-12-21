extends SceneTree

func _init() -> void:
	var labels := {"de":"Interagieren", "en":"Interact", "hu":"Interakció", "ru":"Взаимодействие"}
	var quit_labels := {"de":"Spiel beenden", "en":"Quit Game", "hu":"Kilépés", "ru":"Выйти из игры"}
	var menu := preload("res://game_menu.tscn").instantiate()
	var quit_button: Button = menu.get_node("Content/VBoxContainerMainMenu/ButtonQuitGame")
	for lang in labels:
		TranslationServer.set_locale(lang)
		assert(TranslationServer.translate("HLA-NoVR-Launcher") == "Half-Life: Alyx NoVR Launcher")
		assert(TranslationServer.translate("INTERACT") == labels[lang])
		assert(quit_button.tr(quit_button.text) == quit_labels[lang])
		for key in ["Play", "Quit", "Force mod reinstall", "Default menu", "Custom launch options:", "Select Current Folder", "Updating...", "Downloading...", "Installing...", "Continue", "Load Game", "Start New Game", "Options", "Addons", "Back", "Input Mapping", "Please press any key/button...", "Vertical Inverted: OFF", "Horizontal Inverted: ON", "Subtitles: CLOSED CAPTIONS", "Reduce Light Flickering: ON", "Graphics Preset: DEFAULT", "Developer Commentary: OFF", "Difficulty: Hard"]:
			assert((TranslationServer.translate(key) == key) == (lang == "en"))
		assert(GameMenu.workshop_guide(lang).ends_with("community.de.md#workshop" if lang == "de" else "community.md#workshop"))
	assert(GameMenu.workshop_guide("de_DE").ends_with("community.de.md#workshop"))
	menu.free()
	var launcher = load("res://launcher.tscn").instantiate()
	root.add_child(launcher)
	call_deferred("check", launcher)


func check(launcher) -> void:
	for lang in ["en", "de", "ru", "hu"]:
		TranslationServer.set_locale(lang)
		await process_frame
		await process_frame
		for control in [launcher.button_play, launcher.check_box_default_game_menu, launcher.check_box_force_mod_reinstall, launcher.accept_dialog.get_ok_button(), launcher.file_dialog_installation.get_ok_button()]:
			var font: Font = control.get_theme_font("font")
			assert(font.get_font_name() == "DINish" and font.get_font_style_name() == "Bold")
		var reinstall: Rect2 = launcher.check_box_force_mod_reinstall.get_global_rect()
		var default_menu: Rect2 = launcher.check_box_default_game_menu.get_global_rect()
		assert(reinstall.end.x <= default_menu.position.x and default_menu.end.x <= 960)
		assert(launcher.custom_launch_options.get_global_rect().end.y <= 600)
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
	# Exercise real callbacks without launching Steam or contacting GitHub.
	for connection in launcher.mod_ready_to_play.get_connections():
		launcher.mod_ready_to_play.disconnect(connection.callable)
	var launches := [0]
	launcher.mod_ready_to_play.connect(func(): launches[0] += 1)
	var empty := PackedByteArray()
	var ready := [0]
	launcher.launcher_ready.connect(func(): ready[0] += 1)
	for failure in [HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, HTTPRequest.RESULT_TIMEOUT]:
		launcher._on_http_request_launcher_version_request_completed(failure, 0, [], empty)
	assert(ready[0] == 2)
	# A stale version marker alone must not trigger an offline launch.
	launcher.installation_path = "user://offline-%s" % OS.get_process_id()
	var game: String = launcher.installation_path + "/game"
	var marker := game + "/hlvr/scripts/vscripts/version.lua"
	var archive := game + "/novr/pak01_dir.vpk"
	var script := game + "/hlvr/scripts/vscripts/novr.lua"
	for file in [marker, archive, script]:
		var status := DirAccess.make_dir_recursive_absolute(file.get_base_dir())
		assert(status == OK)
	for file in [marker, archive, script]:
		var output := FileAccess.open(file, FileAccess.WRITE)
		output.store_string("fixture")
		output.close()
		launcher._read_local_mod_version()
		launcher._on_http_request_mod_version_request_completed(HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, 0, [], empty)
		assert(launches[0] == (1 if file == script else 0), file)
		launcher.accept_dialog.hide()
	launcher.check_box_force_mod_reinstall.set_pressed_no_signal(true)
	launcher._read_local_mod_version()
	assert(launcher.mod_needs_install)
	launcher.check_box_force_mod_reinstall.set_pressed_no_signal(false)
	launcher._read_local_mod_version()
	assert(not launcher.mod_needs_install)
	# A file can disappear while the version request is pending.
	DirAccess.remove_absolute(script)
	launcher._on_http_request_mod_version_request_completed(HTTPRequest.RESULT_TIMEOUT, 0, [], empty)
	assert(launches[0] == 1, "Launched incomplete offline install")
	launcher.accept_dialog.hide()
	var restored := FileAccess.open(script, FileAccess.WRITE)
	restored.store_string("fixture")
	restored.close()
	for file in [archive, marker, script]:
		var truncated := FileAccess.open(file, FileAccess.WRITE)
		truncated.close()
		launcher._read_local_mod_version()
		assert(launcher.mod_needs_install, file)
		truncated = FileAccess.open(file, FileAccess.WRITE)
		truncated.store_string("fixture")
		truncated.close()
	for file in [marker, archive, script]:
		DirAccess.remove_absolute(file)
	for dir in [script.get_base_dir(), game + "/hlvr/scripts", game + "/hlvr", game + "/novr", game, launcher.installation_path]:
		DirAccess.remove_absolute(dir)
	for lang in ["de", "en"]:
		TranslationServer.set_locale(lang)
		launcher.button_play.disabled = true
		launcher.mod_branch.editable = false
		launcher._on_http_request_mod_version_request_completed(HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, 0, [], empty)
		assert(launches[0] == 1 and not launcher.button_play.disabled and launcher.mod_branch.editable)
		assert("TLS" in launcher.accept_dialog.dialog_text and "HTTP 0" not in launcher.accept_dialog.dialog_text)
		assert(("erneut" if lang == "de" else "retry") in launcher.accept_dialog.dialog_text)
		var version_error: String = launcher.accept_dialog.dialog_text
		launcher.accept_dialog.hide()
		launcher._on_http_request_mod_request_completed(HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, 0, [], empty)
		assert("TLS" in launcher.accept_dialog.dialog_text and version_error != launcher.accept_dialog.dialog_text)
		launcher.accept_dialog.hide()
		launcher._on_http_request_mod_version_request_completed(HTTPRequest.RESULT_TIMEOUT, 0, [], empty)
		assert(("erneut" if lang == "de" else "retry") in launcher.accept_dialog.dialog_text)
		launcher.accept_dialog.hide()
	launcher._on_http_request_mod_request_completed(HTTPRequest.RESULT_SUCCESS, 503, [], empty)
	assert("503" in launcher.accept_dialog.dialog_text and launches[0] == 1)
	launcher.accept_dialog.hide()
	launcher.button_play.disabled = true
	launcher.mod_branch.editable = false
	launcher.button_play.text = "Downloading..."
	launcher.timer_download_progress_mod.start()
	launcher._on_http_request_mod_request_completed(HTTPRequest.RESULT_SUCCESS, 200, [], empty)
	assert(launcher.accept_dialog.dialog_text == TranslationServer.translate("MOD_DOWNLOAD_EMPTY"))
	assert(launcher.timer_download_progress_mod.is_stopped() and not launcher.install_thread.is_started())
	assert(launcher.button_play.text == "Play" and not launcher.button_play.disabled and launcher.mod_branch.editable)
	assert(launches[0] == 1)
	assert(launcher.http_request_launcher_version.timeout > 0 and launcher.http_request_mod_version.timeout > 0)
	print("Launcher option checks passed")
	quit()
