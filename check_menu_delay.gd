extends SceneTree

class FixtureLauncher extends Launcher:
	func launcher_binary_path() -> String:
		return installation_path.path_join("test-launcher")

func _init() -> void:
	check.call_deferred()

func check() -> void:
	var launcher := FixtureLauncher.new()
	launcher.installation_path = "user://delay-test-%s" % OS.get_process_id()
	var menu: GameMenu = load("res://game_menu.tscn").instantiate()
	menu.launcher = launcher
	root.add_child(menu)
	# Only resolve the inert fixture. Never launch an achievement tool during QA.
	var dir := launcher.installation_path
	assert(DirAccess.make_dir_recursive_absolute(dir) == OK)
	menu.receive_menu_command([])
	menu.receive_menu_command(["give_achievement"])
	for unix in [true, false]:
		launcher.os_platform_unix = unix
		var path := dir.path_join("SAM.Game" if unix else "SAM.Game.exe")
		var valid := PackedStringArray(["give_achievement", "TRAINING_FIRST_PISTOL_UPGRADE"])
		assert(menu.achievement_tool(valid).is_empty())
		var stub := FileAccess.open(path, FileAccess.WRITE)
		assert(stub != null)
		stub.close()
		assert(menu.achievement_tool(valid) == path)
		assert(menu.achievement_tool(["give_achievement", "SKILL_GGENEMY_GRENADE_MID_FLIGHT"]) == path)
		assert(menu.achievement_tool(["give_achievement", "UNKNOWN"]).is_empty())
		assert(menu.achievement_tool(["give_achievement", valid[1], "extra"]).is_empty())
		assert(DirAccess.remove_absolute(path) == OK)
	assert(DirAccess.remove_absolute(dir) == OK)
	print("Optional tool checks passed")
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
