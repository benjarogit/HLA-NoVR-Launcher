extends SceneTree

func _init() -> void:
	check.call_deferred()

func check() -> void:
	var launcher := Launcher.new()
	launcher.installation_path = "user://slot-test-%s" % OS.get_process_id()
	launcher.launcher_helper_executable_name = "/bin/true"
	var base := launcher.installation_path + "/game/hlvr/"
	var script := base + "scripts/vscripts/main_menu_exec.lua"
	DirAccess.make_dir_recursive_absolute(script.get_base_dir())
	var menu: GameMenu = load("res://game_menu.tscn").instantiate()
	menu.launcher = launcher
	root.add_child(menu)
	for i in [1, 2]:
		var path := base + "SAVE/s%d/quick.sav" % i
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		FileAccess.open(path, FileAccess.WRITE).close()
		menu.vbox_game_slot_buttons.get_child(i).pressed.emit()
		await process_frame
		var changed := FileAccess.file_exists(script)
		menu.vbox_load_game_slot_buttons.get_child(0).pressed.emit()
		var actual := FileAccess.get_file_as_string(script)
		print("Slot ", i, " browse wrote script=", changed, " last command=", actual)
		assert(actual == 'SendToConsole("save_set_subdirectory s%d;vr_enable_fake_vr 0;vr_enable_fake_vr 0;load quick")' % i)
		assert(not changed)
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(script)
	menu.free()
	launcher.free()
	print("Slot checks passed")
	quit()
