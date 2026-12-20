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
	var bindings := launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua"
	assert(not FileAccess.file_exists(bindings))
	var packer := ZIPPacker.new()
	# Missing the main script must fail before extracting even the first file.
	var paths := ["/game/hlvr/scripts/vscripts/bindings.lua", "/game/hlvr/scripts/vscripts/version.lua", "/game/novr/pak01_dir.vpk", "/README.md", "/game/hlvr/SAVE/quick.sav"]
	launcher.mod_ready_to_play.connect(func(): launcher.finished_attempt.emit(), CONNECT_ONE_SHOT)
	for complete in [false, true]:
		if complete:
			paths.append("/game/hlvr/scripts/vscripts/novr.lua")
		assert(packer.open("user://community-novr.zip") == OK)
		for path in paths:
			packer.start_file(prefix + path)
			packer.write_file("fixture".to_utf8_buffer())
			packer.close_file()
		packer.close()
		if not complete:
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
	print("Fixture installation passed")
	launcher.free.call_deferred()
	quit()
