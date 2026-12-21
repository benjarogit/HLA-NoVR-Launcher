extends SceneTree

class TestMenu extends GameMenu:
	var events := []
	func receive_menu_command(command: PackedStringArray) -> void:
		events.append(" ".join(command))

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var launcher := Launcher.new()
	launcher.installation_path = "user://log-test-%s" % OS.get_process_id()
	var dir := launcher.installation_path + "/game/hlvr"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/console.log"
	var menu := TestMenu.new()
	menu.launcher = launcher
	menu._poll_game_output()
	assert(not FileAccess.file_exists(path))
	var file := FileAccess.open(path, FileAccess.WRITE)
	var old := "[GameMenu] stale\n"
	file.store_string(old)
	menu.log_position = file.get_position()
	file.store_string("noise\r\n[GameMenu] main_menu_")
	file.flush()
	menu._poll_game_output()
	file.store_string("mode\r\nCHostStateMgr::QueueNewRequest( Restoring Save (\n")
	file.close()
	menu._poll_game_output()
	menu._poll_game_output()
	await process_frame
	assert(menu.events == ["main_menu_mode", "hide"])
	assert(FileAccess.get_file_as_string(path).begins_with(old))
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[GameMenu] fresh\n")
	file.close()
	menu._poll_game_output()
	await process_frame
	assert(menu.events == ["main_menu_mode", "hide", "fresh"])
	file = FileAccess.open(path, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("noise\n".repeat(256) + "[GameMenu] tail\n")
	file.close()
	menu._poll_game_output()
	await process_frame
	assert(menu.events.size() == 3)
	menu._poll_game_output()
	await process_frame
	assert(menu.events.size() == 4 and menu.events.back() == "tail")
	# Replace and regrow the log between polls. The menu event precedes the old cursor.
	for extra in [0, 100, 0]:
		var expected := "main_menu_mode" if extra == 0 else "hide"
		var next := "[GameMenu] " + expected + "\n"
		var content := next + "x".repeat(menu.log_position + extra - next.length() - 1) + "\n"
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(content)
		file.close()
		var count := menu.events.size()
		menu._poll_game_output()
		menu._poll_game_output()
		await process_frame
		assert(menu.events.size() == count + 1, "Missed menu event after log replacement")
		assert(menu.events.back() == expected)
		assert(FileAccess.get_file_as_string(path) == content)
	# Before the first poll, the previous session must stay ignored until replaced.
	var fresh := TestMenu.new()
	fresh.launcher = launcher
	file = FileAccess.open(path, FileAccess.READ)
	fresh.log_position = file.get_length()
	fresh.log_anchor = Launcher.console_anchor(file, fresh.log_position)
	file.close()
	fresh._poll_game_output()
	await process_frame
	assert(fresh.events.is_empty())
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[GameMenu] hide\n" + "x".repeat(fresh.log_position) + "\n")
	file.close()
	fresh._poll_game_output()
	await process_frame
	assert(fresh.events == ["hide"])
	fresh.free()
	DirAccess.remove_absolute(path)
	menu.free()
	launcher.free()
	print("Log reader checks passed")
	quit()
