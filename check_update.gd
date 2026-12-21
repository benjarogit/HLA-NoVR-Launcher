extends SceneTree

class FakeLauncher extends Launcher:
	var attempts := 0
	var executable := ""
	var ready_count := 0

	func launcher_binary_path() -> String:
		return executable

	func count_ready() -> void:
		ready_count += 1

	var process_id := -1

	func start_update_helper() -> int:
		attempts += 1
		return process_id

func _init() -> void:
	var progress := Launcher.DownloadProgress.new()
	progress.reset(100)
	assert(not progress.stalled(0, 60099))
	assert(progress.stalled(0, 60100))
	# A slow transfer can last longer than one idle interval.
	progress.reset(70000)
	assert(not progress.stalled(1, 120000))
	assert(not progress.stalled(2, 170000))
	assert(not progress.stalled(2, 229999))
	assert(progress.stalled(2, 230000))
	progress.reset(230001)
	assert(not progress.stalled(0, 230002))
	var launcher := FakeLauncher.new()
	var folder := "user://update-test-%s" % OS.get_process_id()
	assert(DirAccess.make_dir_recursive_absolute(folder) == OK)
	var path := folder.path_join("HLA-NoVR-Launcher.exe.update")
	var body := PackedByteArray([0x7f, 0x45, 0x4c, 0x46])
	body.resize(256)
	launcher.os_platform_unix = true
	assert(launcher.valid_update_response(HTTPRequest.RESULT_SUCCESS, 200, body))
	assert(not launcher.valid_update_response(HTTPRequest.RESULT_SUCCESS, 503, body))
	assert(not launcher.valid_update_response(HTTPRequest.RESULT_TIMEOUT, 200, body))
	assert(not launcher.valid_update_response(HTTPRequest.RESULT_SUCCESS, 200, "<html>".repeat(50).to_utf8_buffer()))
	launcher.os_platform_unix = false
	assert(not launcher.valid_update_response(HTTPRequest.RESULT_SUCCESS, 200, body))
	body[0] = 0x4d
	body[1] = 0x5a
	assert(launcher.valid_update_response(HTTPRequest.RESULT_SUCCESS, 200, body))
	assert(not launcher.stage_update(path + "/missing/update", body))
	assert(launcher.attempts == 0)
	assert(not launcher.stage_update(path, body))
	assert(launcher.attempts == 1)
	assert(not FileAccess.file_exists(launcher.update_receipt(path)))
	assert(FileAccess.get_file_as_bytes(path) == body)
	launcher.process_id = 123
	assert(launcher.stage_update(path, body))
	assert(launcher.attempts == 2)
	var digest := FileAccess.get_sha256(path)
	var retry := FakeLauncher.new()
	assert(retry.skip_failed_update(path, digest))
	assert(not retry.skip_failed_update(path + ".other", digest))
	assert(not retry.skip_failed_update(path, "different".sha256_text()))
	retry.executable = path.trim_suffix(".update")
	retry.os_platform_unix = false
	retry.accept_dialog = AcceptDialog.new()
	retry.launcher_ready.connect(retry.count_ready)
	var url := "https://github.com/" + Launcher.GITHUB_USER + "/HLA-NoVR-Launcher/releases/download/v999.0.0/HLA-NoVR-Launcher.exe"
	var payload := JSON.stringify({"tag_name": "v999.0.0", "assets": [{"browser_download_url": url, "digest": "sha256:" + digest}]}).to_utf8_buffer()
	for locale in ["en", "de", "hu", "ru"]:
		TranslationServer.set_locale(locale)
		retry.accept_dialog.dialog_text = ""
		retry._on_http_request_launcher_version_request_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), payload)
		assert(retry.accept_dialog.dialog_text == retry.tr("UPDATE_INCOMPLETE"))
		assert(retry.accept_dialog.dialog_text != "UPDATE_INCOMPLETE")
	assert(retry.ready_count == 4 and retry.launcher_digest == "")
	assert(retry.attempts == 0)
	retry.accept_dialog.free()
	assert(DirAccess.remove_absolute(retry.update_receipt(path)) == OK)
	assert(not retry.skip_failed_update(path, digest))
	retry.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)
	launcher.free()
	print("Update handoff checks passed")
	quit()
