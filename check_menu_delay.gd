extends SceneTree

func _init() -> void:
	check.call_deferred()

func check() -> void:
	var launcher := Launcher.new()
	launcher.installation_path = "user://delay-test-%s" % OS.get_process_id()
	var menu: GameMenu = load("res://game_menu.tscn").instantiate()
	menu.launcher = launcher
	root.add_child(menu)
	Engine.time_scale = 20.0
	menu.receive_menu_command(["main_menu_mode"])
	await create_timer(0.5).timeout
	menu.receive_menu_command(["hide"])
	await create_timer(5.1).timeout
	print("After loading, visible=", menu.visible, " continue=", menu.button_continue.visible)
	assert(menu.pause_menu_mode and not menu.visible and menu.button_continue.visible, "Delayed menu overrode load")
	menu.receive_menu_command(["main_menu_mode"])
	await create_timer(2.5).timeout
	menu.receive_menu_command(["hide"])
	menu.receive_menu_command(["main_menu_mode"])
	await create_timer(3.0).timeout
	assert(not menu.visible, "Old delay revealed a newer menu early")
	await create_timer(2.5).timeout
	assert(menu.visible and menu.vbox_main_menu.visible and not menu.button_continue.visible)
	Engine.time_scale = 1.0
	menu.free()
	launcher.free()
	print("Menu delay checks passed")
	quit()
