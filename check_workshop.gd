extends SceneTree

func _init() -> void:
	check.call_deferred()

func check() -> void:
	var launcher := Launcher.new()
	launcher.installation_path = "user://workshop-%s" % OS.get_process_id()
	launcher.launcher_helper_executable_name = "/bin/true"
	var dir := launcher.installation_path + "/game/hlvr/scripts/vscripts"
	assert(DirAccess.make_dir_recursive_absolute(dir) == OK)
	var script := dir + "/main_menu_exec.lua"
	var menu: GameMenu = load("res://game_menu.tscn").instantiate()
	menu.launcher = launcher
	root.add_child(menu)
	var slot := menu.vbox_start_new_game_slot_buttons.get_child(1)
	assert(menu.vbox_addons_buttons.get_child_count() == GameMenu.ADDON_MAPS.size())
	for i in GameMenu.ADDON_MAPS.size():
		menu.vbox_addons_buttons.get_child(i).pressed.emit()
		slot.pressed.emit()
		# A slow helper may read only the last file written by the launcher.
		var actual := FileAccess.get_file_as_string(script)
		var sequence := ""
		var ids: String = GameMenu.ADDON_WORKSHOP_IDS[i]
		if i == 0:
			for id in ids.split(","):
				sequence += "addon_disable %s;" % id
		sequence += "addon_enable %s;save_set_subdirectory s1;addon_play %s" % [ids, GameMenu.ADDON_MAPS[i]]
		assert(actual == 'SendToConsole("' + sequence + '")', actual)
	menu.vbox_select_chapter_buttons.get_child(0).pressed.emit()
	slot.pressed.emit()
	assert(FileAccess.get_file_as_string(script) == 'SendToConsole("save_set_subdirectory s1;addon_play a1_intro_world")')
	DirAccess.remove_absolute(script)
	while dir.begins_with(launcher.installation_path):
		DirAccess.remove_absolute(dir)
		dir = dir.get_base_dir()
	menu.free()
	launcher.free()
	print("Workshop command checks passed")
	quit()
