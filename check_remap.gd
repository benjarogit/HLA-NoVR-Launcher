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
	print("Input checks passed")
	l.label_info.free()
	menu.free()
	l.free()
	quit()
