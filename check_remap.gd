extends SceneTree
var captured := []
func _init() -> void:
	var l := Launcher.new()
	var menu := GameMenu.new()
	l.launcher_helper_executable_name = "/bin/true"
	l.label_info = Label.new()
	l.game_menu = menu
	menu.launcher = l
	menu.remapping_input = true
	menu.input_entered.connect(func(key): captured.append(key))
	for index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2,MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		var click := InputEventMouseButton.new()
		click.button_index = index
		click.pressed = true
		menu._input(click)
		click.pressed = false
		l._input(click)
	for key in [KEY_KP_ADD,KEY_UP]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		l._input(event)
	assert(captured == ["MOUSE3", "MOUSE4", "MOUSE5", "KP_PLUS", "UPARROW"])
	menu.free()
	check_secondary.call_deferred(l)


# Exercise the real options button and its one-shot callbacks across both windows.
func check_secondary(launcher: Launcher) -> void:
	launcher.installation_path = "user://secondary-%s" % OS.get_process_id()
	var dir := launcher.installation_path + "/game/hlvr/scripts/vscripts"
	var error := DirAccess.make_dir_recursive_absolute(dir)
	assert(error == OK)
	var path := dir + "/bindings.lua"
	var source := 'PRIMARY_ATTACK    = "MOUSE1"\r\nSECONDARY_ATTACK  = "MOUSE2"\r\nTERTIARY_ATTACK   = "MOUSE3"\r\n'
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(source)
	file.close()
	var menu: GameMenu = load("res://game_menu.tscn").instantiate()
	launcher.game_menu = menu
	menu.launcher = launcher
	root.add_child(menu)
	var buttons := menu.vbox_input_mapping_buttons
	assert(buttons.get_child_count() == 3)
	var secondary: Button = buttons.get_child(1)
	var prefix := menu.tr("SECONDARY_ATTACK") + ": "
	assert(secondary.text == prefix + "MOUSE2")
	for index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_RIGHT]:
		secondary.pressed.emit()
		assert(menu.remapping_input and secondary.disabled)
		var click := InputEventMouseButton.new()
		click.button_index = index
		click.pressed = true
		if index == MOUSE_BUTTON_RIGHT:
			launcher._input(click)
		else:
			menu._input(click)
		var expected := "MOUSE2" if index == MOUSE_BUTTON_RIGHT else "MOUSE4"
		assert(not menu.remapping_input and not secondary.disabled)
		assert(secondary.text == prefix + expected)
		assert(FileAccess.get_file_as_string(path) == source.replace("MOUSE2", expected))
	DirAccess.remove_absolute(path)
	while dir.begins_with(launcher.installation_path):
		DirAccess.remove_absolute(dir)
		dir = dir.get_base_dir()
	menu.free()
	launcher.label_info.free()
	launcher.free()
	print("Input checks passed")
	quit()
