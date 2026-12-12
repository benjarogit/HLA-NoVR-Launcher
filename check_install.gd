extends SceneTree
func _init() -> void:
	if OS.get_environment("NOVR_FIXTURE") != "1":
		quit(1)
		return
	var prefix := "HLA-NoVR-codex-develop"
	var launcher := Launcher.new()
	launcher.archive_root = prefix
	launcher.installation_path = ProjectSettings.globalize_path("user://fixture")
	var bindings := launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua"
	DirAccess.make_dir_recursive_absolute(bindings.get_base_dir())
	var file := FileAccess.open(bindings, FileAccess.WRITE)
	file.store_string("custom")
	file.close()
	var packer := ZIPPacker.new()
	assert(packer.open("user://community-novr.zip") == OK)
	for path in ["/game/hlvr/scripts/vscripts/bindings.lua", "/game/hlvr/scripts/vscripts/version.lua", "/game/novr/pak01_dir.vpk", "/README.md", "/game/hlvr/SAVE/quick.sav"]:
		packer.start_file(prefix + path)
		packer.write_file("fixture".to_utf8_buffer())
		packer.close_file()
	packer.close()
	launcher.mod_ready_to_play.connect(func():
		assert(FileAccess.get_file_as_string(bindings) == "custom")
		assert(FileAccess.get_file_as_string(launcher.installation_path + "/game/novr/pak01_dir.vpk") == "fixture")
		assert(not FileAccess.file_exists(launcher.installation_path + "/game/hlvr/SAVE/quick.sav"))
		assert(not FileAccess.file_exists(launcher.installation_path + "/README.md"))
		print("Fixture installation passed")
		launcher.free.call_deferred()
		quit()
	)
	launcher.install_thread.start(launcher._thread_install_mod)
