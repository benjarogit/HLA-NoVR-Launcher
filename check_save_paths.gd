extends SceneTree

class MenuProbe extends GameMenu:
	var commands: Array[String] = []

	func send_game_command(command: String) -> void:
		commands.append(command)


func _init() -> void:
	var launcher := Launcher.new()
	var menu := MenuProbe.new()
	menu.launcher = launcher
	menu.button_difficulty = Button.new()
	menu.button_dev_commentary = Button.new()
	var fixture := "user://save-check-%s" % OS.get_process_id()
	for folder: String in ["save", "SAVE"]:
		launcher.installation_path = fixture + "/" + folder
		var root := launcher.installation_path + "/game/hlvr/" + folder
		DirAccess.make_dir_recursive_absolute(root + "/s1")
		var file := FileAccess.open(root + "/s1/autosave01.sav", FileAccess.WRITE)
		file.close()
		var path := root + "/personal.cfg"
		var cfg := "\t\"setting.skill\"\t\"3\"\r\n\r\n// \"setting.skill\" \"2\"\r\n\t\"setting.commentary\" \"1\""
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(cfg)
		file.close()
		menu.vbox_load_game_slot_buttons = VBoxContainer.new()
		menu.retrieve_save_files("s1")
		assert(menu.vbox_load_game_slot_buttons.get_child_count() == 1)
		menu.commands.clear()
		menu.vbox_load_game_slot_buttons.get_child(0).pressed.emit()
		menu._on_button_continue_pressed()
		var reset := "vr_enable_fake_vr 0;vr_enable_fake_vr 0;load "
		assert(menu.commands == ["save_set_subdirectory s1;" + reset + "autosave01", reset + "quick"], str(menu.commands))
		menu.read_save_cfg_file()
		menu.read_save_cfg_file()
		assert(menu.difficulty == 3 and menu.dev_commentary)
		assert(FileAccess.get_file_as_string(path) == cfg)
		menu._on_button_dev_commentary_pressed()
		assert(FileAccess.get_file_as_string(path) == cfg.replace('"1"', '"0"'))
		menu._on_button_difficulty_pressed()
		assert(FileAccess.get_file_as_string(path) == cfg.replace('"1"', '"0"').replace('"3"', '"0"'))
		menu.commands.clear()
		for value in ["", " ", "line\nbreak", "a;b", "sub/file", "a\\b", "a\"b", "..", "x\t"]:
			menu.load_saved_game(value, "s1")
		menu.load_saved_game("quick", "s1a")
		assert(menu.commands.is_empty(), "Invalid save command dispatched")
		menu.load_saved_game("Überblick_1-2", "s0")
		menu.load_saved_game("Chapter 01 (copy)", "s2")
		assert(menu.commands == ["save_set_subdirectory s0;" + reset + "Überblick_1-2",
			"save_set_subdirectory s2;" + reset + '\\"Chapter 01 (copy)\\"'])
		menu.commands.clear()
		var invalid_path := root + "/s1/a;b.sav"
		FileAccess.open(invalid_path, FileAccess.WRITE).close()
		DirAccess.remove_absolute(root + "/s1/autosave01.sav")
		menu.vbox_load_game_slot_buttons.free()
		menu.vbox_load_game_slot_buttons = VBoxContainer.new()
		menu.retrieve_save_files("s1")
		assert(menu.vbox_load_game_slot_buttons.get_child_count() == 1)
		var invalid: Button = menu.vbox_load_game_slot_buttons.get_child(0)
		assert(invalid.disabled and invalid.tooltip_text != "UNSUPPORTED_SAVE_NAME" and not invalid.tooltip_text.is_empty())
		invalid.pressed.emit()
		assert(menu.commands.is_empty() and FileAccess.file_exists(invalid_path))
		DirAccess.remove_absolute(invalid_path)
		menu.vbox_load_game_slot_buttons.free()
		DirAccess.remove_absolute(path)
	check_settings(menu)
	menu.button_difficulty.free()
	menu.button_dev_commentary.free()
	menu.free()
	launcher.free()
	print("Save path checks passed")
	quit()


func check_settings(menu: MenuProbe) -> void:
	var dir := menu.launcher.installation_path + "/game/hlvr/cfg"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/machine_convars.vcfg"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_line('"hlvr_closed_caption_type" "2"')
	file.store_line('"r_light_sensitivity_mode" "true"')
	file.store_line('"fov_desired" "85"')
	file.store_line('"snd_gain" "0.75"')
	file.close()
	menu.commands.clear()
	menu.button_subtitles = Button.new()
	menu.button_light_sensitivity_mode = Button.new()
	menu.slider_fov = HSlider.new()
	menu.slider_master_volume = HSlider.new()
	menu.slider_master_volume.step = 0.01
	menu.label_fov = Label.new()
	menu.label_master_volume = Label.new()
	menu.slider_fov.value_changed.connect(func(_value): assert(false))
	menu.slider_master_volume.value_changed.connect(func(_value): assert(false))
	for i in 2:
		menu.read_convars_file()
		assert(menu.commands.is_empty())
		assert(menu.subtitles == 2 and menu.light_sensitivity_mode)
		assert(menu.label_master_volume.text == "0.75" and menu.slider_fov.value == 85)
	menu._on_button_subtitles_pressed()
	menu._on_button_light_sensitivity_mode_pressed()
	assert(menu.commands == ["hlvr_closed_caption_type 0", "r_light_sensitivity_mode false"])
	menu.button_subtitles.free()
	menu.button_light_sensitivity_mode.free()
	menu.slider_fov.free()
	menu.slider_master_volume.free()
	menu.label_master_volume.free()
	menu.label_fov.free()
	DirAccess.remove_absolute(path)
