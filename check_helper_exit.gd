extends SceneTree

class Probe extends Launcher:
	var clean_exit := false
	func _helper_quit() -> void:
		clean_exit = true

func _init() -> void:
	check.call_deferred()

func run_reader(launcher: Launcher) -> void:
	var worker := Thread.new()
	var result := worker.start(launcher._thread_helper)
	assert(result == OK)
	worker.wait_to_finish()

func check() -> void:
	TranslationServer.set_locale("de")
	var launcher := Probe.new()
	launcher.launcher_helper_executable_name = "/bin/true"
	launcher.accept_dialog = AcceptDialog.new()
	launcher.add_child(launcher.accept_dialog)
	# This helper exits without sending the normal "exit" record.
	run_reader(launcher)
	await process_frame
	assert(launcher.pid == 0)
	assert(launcher.accept_dialog.dialog_text.contains("Standardmenü"))
	assert(not launcher.clean_exit)
	launcher.accept_dialog.dialog_text = ""
	launcher.launcher_helper_executable_name = OS.get_environment("NOVR_HELPER_FIXTURE")
	assert(not launcher.launcher_helper_executable_name.is_empty())
	run_reader(launcher)
	await process_frame
	assert(launcher.pid == 0 and launcher.clean_exit)
	assert(Array(launcher.geometry) == ["10","20","800","600"])
	assert(launcher.accept_dialog.dialog_text.is_empty())
	launcher.free()
	print("Helper exit checks passed")
	quit()
