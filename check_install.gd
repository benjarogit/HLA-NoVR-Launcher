extends SceneTree

class FixtureLauncher extends Launcher:
	signal finished_attempt
	var failed := false

	func _install_error(_message: String) -> void:
		failed = true
		finished_attempt.emit()


func _init() -> void:
	if OS.get_environment("NOVR_FIXTURE") != "1":
		quit(1)
		return
	var prefix := "HLA-NoVR-codex-develop"
	var launcher := FixtureLauncher.new()
	launcher.archive_root = prefix
	launcher.installation_path = ProjectSettings.globalize_path("user://fixture-%s" % OS.get_process_id())
	# Exercise the directory picker without touching the player's configuration.
	if FileAccess.file_exists(Launcher.CONFIG_PATH):
		push_error("Use an isolated fixture profile")
		quit(1)
		return
	launcher.config = ConfigFile.new()
	var root := launcher.installation_path + "/Steam Library/steamapps/common/Half-Life Alyx"
	assert(DirAccess.make_dir_recursive_absolute(root + "/game/hlvr") == OK)
	var archive := FileAccess.open(root + "/game/hlvr/pak01_dir.vpk", FileAccess.WRITE)
	assert(archive != null)
	archive.close()
	launcher._on_file_dialog_installation_dir_selected(root)
	assert(launcher.installation_path == root)
	launcher._on_file_dialog_installation_dir_selected(root.get_base_dir())
	assert(launcher.installation_path == root, "Invalid folder replaced the Steam path")
	var marker := FileAccess.open(root + "/game/.novr-files", FileAccess.WRITE)
	assert(marker != null)
	marker.close()
	assert(not launcher.verify_installation_path(root))
	assert(DirAccess.remove_absolute(root + "/game/.novr-files") == OK)
	var saved := ConfigFile.new()
	assert(saved.load(Launcher.CONFIG_PATH) == OK)
	assert(saved.get_value("Launcher", "installation_path") == root)
	assert(DirAccess.remove_absolute(Launcher.CONFIG_PATH) == OK)
	var bindings := launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua"
	assert(not FileAccess.file_exists(bindings))
	var packer := ZIPPacker.new()
	# Reject a missing or empty required file before touching any earlier entry.
	var required := ["/game/hlvr/scripts/vscripts/version.lua", "/game/novr/pak01_dir.vpk", "/game/hlvr/scripts/vscripts/novr.lua"]
	var paths := ["/game/hlvr/scripts/vscripts/bindings.lua", "/README.md", "/game/hlvr/SAVE/quick.sav"] + required
	var launches := [0]
	launcher.mod_ready_to_play.connect(func():
		launches[0] += 1
		launcher.finished_attempt.emit()
	)
	for invalid in ["missing", required[0], required[1], required[2], ""]:
		assert(packer.open("user://community-novr.zip") == OK)
		for path in paths:
			if invalid == "missing" and path == required[2]:
				continue
			packer.start_file(prefix + path)
			if path != invalid:
				packer.write_file("fixture".to_utf8_buffer())
			packer.close_file()
		packer.close()
		if invalid != "":
			var started := launcher.install_thread.start(launcher._thread_install_mod)
			assert(started == OK)
			await launcher.finished_attempt
			assert(launcher.failed and not FileAccess.file_exists(bindings), "Incomplete package was accepted")
			launcher.failed = false
	# Install the defaults, then repeat the same update with a user's bindings.
	for expected in ["fixture", "custom"]:
		if expected == "custom":
			var file := FileAccess.open(bindings, FileAccess.WRITE)
			file.store_string("custom")
			file.close()
		var result := launcher.install_thread.start(launcher._thread_install_mod)
		assert(result == OK)
		await launcher.mod_ready_to_play
		assert(FileAccess.get_file_as_string(bindings) == expected)
		assert(FileAccess.get_file_as_string(launcher.installation_path + "/game/novr/pak01_dir.vpk") == "fixture")
		assert(not FileAccess.file_exists(launcher.installation_path + "/game/hlvr/SAVE/quick.sav"))
		assert(not FileAccess.file_exists(launcher.installation_path + "/README.md"))
	# A late corrupt entry leaves an old version beside newly written files.
	# Offline launch must stay disabled until a complete retry succeeds.
	var version: String = root + required[0]
	var script_path: String = root + required[2]
	var extra := "/game/hlvr/scripts/vscripts/test_extra.lua"
	assert(launches[0] == 2)
	launches[0] = 0
	launcher.check_box_force_mod_reinstall = CheckBox.new()
	for interrupted in [true, false]:
		assert(packer.open("user://community-novr.zip") == OK)
		for path in required + [extra]:
			packer.start_file(prefix + path)
			if not interrupted or path != extra:
				packer.write_file("updated".to_utf8_buffer())
			packer.close_file()
		packer.close()
		launcher.failed = false
		assert(launcher.install_thread.start(launcher._thread_install_mod) == OK)
		await launcher.finished_attempt
		assert(launcher.failed == interrupted)
		assert(FileAccess.get_file_as_string(script_path) == "updated")
		assert(FileAccess.get_file_as_string(version) == ("fixture" if interrupted else "updated"))
		assert(FileAccess.get_file_as_string(bindings) == "custom")
		assert(launches[0] == (0 if interrupted else 1))
		launcher.failed = false
		launcher._on_http_request_mod_version_request_completed(HTTPRequest.RESULT_TIMEOUT, 0, [], PackedByteArray())
		assert(launcher.failed == interrupted, "Offline launch accepted a partial update")
		assert(launches[0] == (0 if interrupted else 2))
	launcher.check_box_force_mod_reinstall.free()
	print("Interrupted install recovery passed")
	print("Fixture installation passed")
	launcher.free.call_deferred()
	quit()
