class_name Launcher
extends Control


signal launcher_ready
signal mod_ready_to_play
signal file_dialog_installation_closed

# Bound stalls, not total transfer time. Content-Length may be unknown.
class DownloadProgress:
	const IDLE_MS := 60000
	var last_bytes := 0
	var last_change := 0

	func reset(now: int) -> void:
		last_bytes = 0
		last_change = now

	func stalled(downloaded: int, now: int) -> bool:
		if downloaded != last_bytes:
			last_bytes = downloaded
			last_change = now
		return now - last_change >= IDLE_MS


var launcher_progress := DownloadProgress.new()
var mod_progress := DownloadProgress.new()

const PENDING_INSTALL = "game/.novr-install-pending"
const CONFIG_PATH = "user://config.ini"
const GAME_MENU_PATH = "res://game_menu.tscn"
const ICON_MUTE = preload("res://icons/mute.svg")
const ICON_VOLUME = preload("res://icons/volume.svg")
const GITHUB_USER = "benjarogit"
const VALID_BRANCHES = ["main", "steam_deck", "codex/develop"]
var launcher_digest := ""
var requested_branch := ""
var expected_mod_marker := PackedByteArray()
var archive_root := ""
var install_thread := Thread.new()
var open_steam: Callable = OS.shell_open
var launch_accepted := false


static func newer_version(tag: String, current: String) -> bool:
	var candidate := tag.trim_prefix("v").split(".")
	var local := current.trim_prefix("v").split(".")
	if candidate.size() != 3 or local.size() != 3:
		return false
	for part in candidate + local:
		if not part.is_valid_int() or part.to_int() < 0:
			return false
	for index in range(3):
		if candidate[index].to_int() != local[index].to_int():
			return candidate[index].to_int() > local[index].to_int()
	return false


static func source_branch(value: String) -> String:
	if value not in VALID_BRANCHES:
		return ""
	return "main" if value == "steam_deck" else value


static func mod_file(path: String, root: String) -> String:
	if not path.begins_with(root + "/game/") or path.ends_with("/"):
		return ""
	if path.contains("\\") or path.contains(":") or ".." in path.split("/"):
		return ""
	var relative := path.trim_prefix(root + "/")
	if relative == "game/hlvr/gameinfo.gi":
		return relative
	for folder in ["game/hlvr/scripts/vscripts/", "game/hlvr/cfg/", "game/hlvr_addons/novr/", "game/novr/", "game/novr_viewmodels/"]:
		if relative.begins_with(folder):
			return relative
	return ""


@onready var config = ConfigFile.new()
@onready var mod_branch: LineEdit = $Content/VBoxContainer2/LineEditModBranch
@onready var custom_launch_options: LineEdit = $Content/VBoxContainer2/LineEditCustomLaunchOptions
@onready var mute: Button = $Content/ButtonMute
@onready var background_video: VideoStreamPlayer = $Content/VideoStreamPlayerBackground
@onready var accept_dialog: AcceptDialog = $AcceptDialog
@onready var http_request_launcher_version: HTTPRequest = $HTTPRequestLauncherVersion
@onready var http_request_launcher: HTTPRequest = $HTTPRequestLauncher
@onready var http_request_mod_version: HTTPRequest = $HTTPRequestModVersion
@onready var http_request_mod: HTTPRequest = $HTTPRequestMod
@onready var timer_download_progress_launcher: Timer = $TimerDownloadProgressLauncher
@onready var timer_download_progress_mod: Timer = $TimerDownloadProgressMod
@onready var progress_bar_download_mod: ProgressBar = $Content/VBoxContainer/ProgressBarDownloadMod
@onready var progress_bar_download_launcher: ProgressBar = $ProgressBarDownloadLauncher
@onready var button_play: Button = $Content/VBoxContainer/ButtonPlay
@onready var file_dialog_installation: FileDialog = $FileDialogInstallation
@onready var label_info: Label = $LabelInfo
@onready var content: Control = $Content
@onready var label_version: Label = $Content/LabelVersion
@onready var check_box_force_mod_reinstall: CheckBox = $Content/VBoxContainer2/InstallOptions/CheckBoxForceModReinstall
@onready var check_box_default_game_menu: CheckBox = $Content/VBoxContainer2/InstallOptions/CheckBoxDefaultMenu

var game_menu
var geometry: PackedStringArray
var pid: int
var installation_path: String
var local_version_content: String
var mod_needs_install := false
var mod_use_default_game_menu := false
var launcher_helper_executable_name := "HLA-NoVR-Launcher-Helper.exe"
var os_platform_unix := false


func _exit_tree() -> void:
	if install_thread.is_started():
		install_thread.wait_to_finish()


func _notification(what) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if pid != 0:
			OS.kill(pid)
			prints("Killed", pid)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var os_name := OS.get_name()
	os_platform_unix = os_name.contains("Linux") or os_name.contains("BSD")
	if os_platform_unix:
		launcher_helper_executable_name = "./HLA-NoVR-Launcher-Helper-Linux"

	if os_name == "Linux":
		file_dialog_installation.use_native_dialog = false
		file_dialog_installation.access = FileDialog.ACCESS_FILESYSTEM
		file_dialog_installation.show_hidden_files = true
		file_dialog_installation.current_dir = OS.get_environment("HOME")

	file_dialog_installation.dir_selected.connect(file_dialog_installation_closed.emit)
	file_dialog_installation.canceled.connect(file_dialog_installation_closed.emit)

	label_version.text = "v" + ProjectSettings.get_setting("application/config/version")
	# The helper ships alongside the launcher. Never unpack executables from a moving ZIP.
	launcher_helper_executable_name = OS.get_executable_path().get_base_dir().path_join(launcher_helper_executable_name.get_file())

	launcher_ready.connect(func():
		timer_download_progress_launcher.stop()
		setup_config()
		content.visible = true
		background_video.play()
	, CONNECT_ONE_SHOT)

	mod_ready_to_play.connect(func():
		if launch_accepted:
			return
		# Launch Game
		custom_launch_options.text = custom_launch_options.text.replace("-fullscreen", "")
		custom_launch_options.text = custom_launch_options.text.replace("-nowindow", "")
		var log_start := 0
		var log_anchor := PackedByteArray()
		if not mod_use_default_game_menu:
			var log_file := FileAccess.open(installation_path + "/game/hlvr/console.log", FileAccess.READ)
			if log_file:
				log_start = log_file.get_length()
				log_anchor = console_anchor(log_file, log_start)
				log_file.close()
		var game_menu_launch_option := "+hlvr_main_menu_delay 999999 +hlvr_main_menu_delay_with_intro 999999 +hlvr_main_menu_delay_with_intro_and_saves 999999 "
		if mod_use_default_game_menu:
			game_menu_launch_option = "-defaultmenu "
		if $Content/VBoxContainer2/HideVersion.button_pressed and "-noversioninfo" not in custom_launch_options.text.split(" "):
			game_menu_launch_option += "-noversioninfo "
		var result: int = open_steam.call("steam://run/546560// -novr +vr_enable_fake_vr 1 -condebug " + game_menu_launch_option + custom_launch_options.text + " -window")
		if result != OK:
			_install_error(tr("STEAM_OPEN_FAILED") + " (" + error_string(result) + ")")
			return
		launch_accepted = true
		if mod_use_default_game_menu == false:
			game_menu = load(GAME_MENU_PATH).instantiate()
			game_menu.launcher = self
			game_menu.log_position = log_start
			game_menu.log_anchor = log_anchor
			add_child(game_menu)
			game_menu.visible = true
			var thread = Thread.new()
			thread.start(_thread_helper)
		background_video.stop()
		content.visible = false
		label_info.text = "Confirm the game launch in Steam. If it fails, close the game and restart the launcher."
		label_info.visible = true
		if mod_use_default_game_menu:
			get_tree().create_timer(14).timeout.connect(get_tree().quit)
	)

	if OS.get_cmdline_args().has("-debug") or not FileAccess.file_exists(launcher_helper_executable_name):
		launcher_ready.emit()
	else:
		# Request newest launcher version
		var newest_version := "https://api.github.com/repos/" + GITHUB_USER + "/HLA-NoVR-Launcher/releases/latest"
		var error_launcher = http_request_launcher_version.request(newest_version)
		if error_launcher != OK:
			accept_dialog.dialog_text = "An error (%s) occurred while creating the HTTP request." % error_launcher
			accept_dialog.show()
			launcher_ready.emit()


# The helper reports X11 root coordinates and client pixels. Scaling them
# again by monitor DPI moves the overlay away from the actual game window.
func _receive_geometry(fields: PackedStringArray) -> void:
	if fields.size() != 4:
		return
	for value in fields:
		if not value.is_valid_int():
			return
	if fields[2].to_int() <= 0 or fields[3].to_int() <= 0:
		return
	geometry = fields


func _process(_delta: float) -> void:
	if geometry.is_empty() or not is_instance_valid(game_menu):
		return
	var origin := Vector2i(geometry[0].to_int(), geometry[1].to_int())
	var extent := Vector2i(geometry[2].to_int(), geometry[3].to_int())
	if DisplayServer.get_name() != "X11":
		var scaling := DisplayServer.screen_get_dpi() / 96.0
		origin += DisplayServer.screen_get_position()
		extent = Vector2i(extent.x * scaling + 1, extent.y * scaling + 1)
	if game_menu.position != origin:
		game_menu.position = origin
	if game_menu.size != extent:
		game_menu.size = extent


func _input(event: InputEvent) -> void:
	if game_menu and game_menu.remapping_input:
		capture_binding(event)


func capture_binding(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var input := ""
	if event is InputEventKey:
		input = OS.get_keycode_string(event.keycode).to_upper().replace(" ", "_")
		if event.location == KEY_LOCATION_RIGHT:
			input = "R" + input
		input = translate_key_name(input)
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: input = "MOUSE1"
			MOUSE_BUTTON_RIGHT: input = "MOUSE2"
			MOUSE_BUTTON_MIDDLE: input = "MOUSE3"
			MOUSE_BUTTON_XBUTTON1: input = "MOUSE4"
			MOUSE_BUTTON_XBUTTON2: input = "MOUSE5"
	if input.is_empty():
		return
	game_menu.input_entered.emit(input)
	label_info.text = ""
	OS.create_process(launcher_helper_executable_name, ["focusgame"])


# The engine can replace console.log and reach the previous size between polls.
static func console_anchor(file: FileAccess, offset: int) -> PackedByteArray:
	if offset == 0:
		return PackedByteArray()
	# Startup and shutdown lines can repeat. Compare both ends of the consumed data.
	file.seek(0)
	var sample := file.get_buffer(mini(offset, 64))
	if offset > 64:
		var tail := mini(offset - 64, 64)
		file.seek(offset - tail)
		sample.append_array(file.get_buffer(tail))
	return sample


func _thread_helper() -> void:
	var exec := OS.execute_with_pipe(launcher_helper_executable_name, [])
	if exec.is_empty():
		accept_dialog.set_deferred(&"dialog_text", "HLA-NoVR-Launcher-Helper is missing.")
		accept_dialog.show.call_deferred()
		return
	pid = exec["pid"]
	var file: FileAccess = exec["stdio"]
	var escape := 0
	while true:
		var line := file.get_line()
		if line.is_empty():
			if not OS.is_process_running(pid):
				pid = 0
				accept_dialog.set_deferred(&"dialog_text", tr("Launcher Helper stopped unexpectedly. Close the game and retry with Default menu enabled."))
				accept_dialog.show.call_deferred()
				return
			OS.delay_msec(10)
		else:
			var command = line.split(":")
			if command[0] == "geometry" and command.size() == 5:
				_receive_geometry.call_deferred(command.slice(1))
			elif command[0] == "exit":
				pid = 0
				_helper_quit.call_deferred()
				return
			elif command[0] == "escape" and command.size() == 2:
				var new_escape := int(command[1])
				if escape != new_escape:
					escape = new_escape
					if escape < 0:
						game_menu.toggle_pause_menu.call_deferred()
			else:
				print(command)


func _helper_quit() -> void:
	get_tree().quit()


# Read the required entries before replacing any installed file. Reuse the
# buffers during extraction so the VPK is only decompressed once.
func _read_required_files(reader: ZIPReader) -> Dictionary:
	var entries := {}
	for relative in ["/game/hlvr/scripts/vscripts/novr.lua", "/game/hlvr/scripts/vscripts/version.lua", "/game/novr/pak01_dir.vpk"]:
		var path: String = archive_root + relative
		if not reader.file_exists(path):
			return {}
		var data := reader.read_file(path)
		if data.is_empty():
			return {}
		if relative.ends_with("/version.lua") and data != expected_mod_marker:
			return {}
		entries[path] = data
	return entries


func _thread_install_mod() -> void:
	var reader := ZIPReader.new()
	var result := reader.open("user://community-novr.zip")
	if result == OK:
		var required := _read_required_files(reader)
		if required.is_empty():
			result = ERR_FILE_CORRUPT
		else:
			# The old version can remain readable after a partial overwrite.
			# Keep a marker outside the archive allowlist until every write succeeds.
			var pending := installation_path.path_join(PENDING_INSTALL)
			result = DirAccess.make_dir_recursive_absolute(pending)
			if result != OK:
				reader.close()
				_finish_install.call_deferred(result)
				return
			var paths := reader.get_files()
			# Commit the version marker last so an interrupted update is retried.
			var version := archive_root + "/game/hlvr/scripts/vscripts/version.lua"
			paths.remove_at(paths.find(version))
			paths.append(version)
			for path in paths:
				var relative := mod_file(path, archive_root)
				if relative.is_empty():
					continue
				var target := installation_path.path_join(relative)
				if relative.ends_with("/bindings.lua") and FileAccess.file_exists(target):
					continue
				result = DirAccess.make_dir_recursive_absolute(target.get_base_dir())
				if result != OK:
					break
				var data: PackedByteArray = required[path] if required.has(path) else reader.read_file(path)
				required.erase(path)
				if data.is_empty():
					result = ERR_FILE_CORRUPT
					break
				var file := FileAccess.open(target, FileAccess.WRITE)
				if not file:
					result = FileAccess.get_open_error()
					break
				file.store_buffer(data)
				file.flush()
				result = file.get_error()
				file.close()
				if result != OK:
					break
			if result == OK:
				result = DirAccess.remove_absolute(pending)
		reader.close()
	_finish_install.call_deferred(result)


func _finish_install(result: int) -> void:
	install_thread.wait_to_finish()
	if result == OK:
		mod_ready_to_play.emit()
	else:
		_install_error("NoVR installation failed: " + error_string(result))


func setup_config() -> void:
	config.load(CONFIG_PATH)

	# Installation Path
	installation_path = config.get_value(
		"Launcher",
		"installation_path",
		"C:/Program Files (x86)/Steam/steamapps/common/Half-Life Alyx"
	)

	if os_platform_unix and not verify_installation_path(installation_path):
		for suffix in [".local/share/Steam", ".steam/steam", ".var/app/com.valvesoftware.Steam/data/Steam"]:
			var candidate := OS.get_environment("HOME").path_join(suffix).path_join("steamapps/common/Half-Life Alyx")
			if verify_installation_path(candidate):
				installation_path = candidate
				break

	var languages := ["", "en", "de", "ru", "hu"]
	var picker := OptionButton.new()
	picker.position = Vector2(740, 16)
	content.add_child(picker)
	for language in ["System", "English", "Deutsch", "Русский", "Magyar"]:
		picker.add_item(language)
	var saved := languages.find(config.get_value("Launcher", "ui_language", ""))
	picker.select(maxi(saved, 0))
	if saved > 0:
		TranslationServer.set_locale(languages[saved])
	picker.item_selected.connect(func(index: int):
		TranslationServer.set_locale(OS.get_locale() if index == 0 else languages[index])
		config.set_value("Launcher", "ui_language", languages[index])
		config.save(CONFIG_PATH)
	)

	# Mod Branch
	mod_branch.text = config.get_value(
		"Launcher",
		"mod_branch",
		"main"
	)
	mod_branch.text_changed.connect(func(new_text: String):
		config.set_value(
			"Launcher",
			"mod_branch",
			new_text
		)
		config.save(CONFIG_PATH)
	)

	# Custom Launch Options
	var screen_size := DisplayServer.screen_get_size()
	custom_launch_options.text = config.get_value(
		"Launcher",
		"custom_launch_options",
		"-console -vconsole -w " + str(screen_size.x) + " -h " + str(screen_size.y)
	)
	custom_launch_options.text_changed.connect(func(new_text: String):
		config.set_value(
			"Launcher",
			"custom_launch_options",
			new_text
		)
		config.save(CONFIG_PATH)
	)

	# Mute
	mute.button_pressed = config.get_value(
		"Launcher",
		"mute",
		false
	)
	mute.pressed.emit()
	mute.pressed.connect(func():
		config.set_value(
			"Launcher",
			"mute",
			mute.button_pressed
		)
		config.save(CONFIG_PATH)
	)

	var hide_version: CheckBox = $Content/VBoxContainer2/HideVersion
	hide_version.button_pressed = config.get_value("Launcher", "hide_version", false)
	hide_version.toggled.connect(func(enabled: bool):
		config.set_value("Launcher", "hide_version", enabled)
		config.save(CONFIG_PATH)
	)

	# Default menu
	check_box_default_game_menu.button_pressed = config.get_value(
		"Launcher",
		"defaultgamemenu",
		false
	)
	check_box_default_game_menu.pressed.emit()
	check_box_default_game_menu.pressed.connect(func():
		config.set_value(
			"Launcher",
			"defaultgamemenu",
			check_box_default_game_menu.button_pressed
		)
		config.save(CONFIG_PATH)
	)


func translate_key_name(input: String) -> String:
	match input:
		"UP": return "UPARROW"
		"DOWN": return "DOWNARROW"
		"LEFT": return "LEFTARROW"
		"RIGHT": return "RIGHTARROW"
		"DELETE": return "DEL"
		"INSERT": return "INS"
		"PAGEUP": return "PGUP"
		"PAGEDOWN": return "PGDN"
		"KP_ADD": return "KP_PLUS"
		"KP_SUBTRACT": return "KP_MINUS"
		"KP_PERIOD": return "KP_DEL"
	return input


func _on_button_play_pressed() -> void:
	if not verify_installation_path(installation_path):
		background_video.paused = true
		file_dialog_installation.show()
		await file_dialog_installation_closed
		background_video.paused = false
	if not verify_installation_path(installation_path):
		accept_dialog.dialog_text = "Choose a Steam installation. For AnkerGames use Start without VR."
		accept_dialog.show()
		return

	expected_mod_marker.clear()
	requested_branch = source_branch(mod_branch.text)
	if requested_branch.is_empty():
		accept_dialog.dialog_text = "Mod branch: main, steam_deck, codex/develop"
		accept_dialog.show()
		return
	archive_root = "HLA-NoVR-" + requested_branch.replace("/", "-")
	mod_use_default_game_menu = check_box_default_game_menu.button_pressed or mod_branch.text == "steam_deck" or not FileAccess.file_exists(launcher_helper_executable_name)

	if OS.get_cmdline_args().has("-debug") and not check_box_force_mod_reinstall.button_pressed and not _install_pending():
		mod_ready_to_play.emit()
		return

	# Request newest mod version
	var newest_version := "https://raw.githubusercontent.com/" + GITHUB_USER + "/HLA-NoVR/" + requested_branch + "/game/hlvr/scripts/vscripts/version.lua"
	mod_branch.editable = false
	button_play.disabled = true
	var error = http_request_mod_version.request(newest_version)
	if error != OK:
		_install_error(error_string(error))


func _install_pending() -> bool:
	return DirAccess.dir_exists_absolute(installation_path.path_join(PENDING_INSTALL))


func _read_local_mod_version() -> void:
	# A version file can survive a partial install or manual removal.
	mod_needs_install = true
	local_version_content = ""
	if check_box_force_mod_reinstall.button_pressed or _install_pending():
		return
	var game := installation_path.path_join("game")
	for path in ["novr/pak01_dir.vpk", "hlvr/scripts/vscripts/novr.lua"]:
		var required := FileAccess.open(game.path_join(path), FileAccess.READ)
		if not required or required.get_length() == 0:
			return
	var version := FileAccess.open(game.path_join("hlvr/scripts/vscripts/version.lua"), FileAccess.READ)
	if version:
		local_version_content = version.get_as_text()
		mod_needs_install = local_version_content.strip_edges().is_empty()


func _install_error(message: String) -> void:
	timer_download_progress_mod.stop()
	progress_bar_download_mod.visible = false
	mod_branch.editable = true
	button_play.disabled = false
	button_play.text = "Play"
	accept_dialog.dialog_text = message
	accept_dialog.show()


func verify_installation_path(dir: String) -> bool:
	if FileAccess.file_exists(dir + "/game/.novr-files"):
		return false
	if FileAccess.file_exists(dir + "/game/hlvr/pak01_dir.vpk"):
		return true
	return false


func _on_button_quit_pressed() -> void:
	get_tree().quit()


func _on_button_mute_pressed() -> void:
	mute.icon = ICON_MUTE if mute.button_pressed else ICON_VOLUME
	background_video.volume = 0 if mute.button_pressed else 1


func launcher_binary_path() -> String:
	return OS.get_executable_path()


func _on_http_request_launcher_version_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var metadata = JSON.parse_string(body.get_string_from_utf8())
		if metadata is Dictionary and newer_version(str(metadata.get("tag_name", "")), ProjectSettings.get_setting("application/config/version")):
			var binary := launcher_binary_path().get_file()
			var expected := "HLA-NoVR-Launcher-Linux" if os_platform_unix else "HLA-NoVR-Launcher.exe"
			for asset in metadata.get("assets", []):
				var url := "https://github.com/" + GITHUB_USER + "/HLA-NoVR-Launcher/releases/download/" + str(metadata.get("tag_name")) + "/" + expected
				if binary != expected or asset.get("browser_download_url") != url:
					continue
				var digest := str(asset.get("digest")).trim_prefix("sha256:")
				if digest.length() == 64 and digest.is_valid_hex_number(false):
					if skip_failed_update(launcher_binary_path() + ".update", digest):
						launcher_ready.emit()
						accept_dialog.dialog_text = tr("UPDATE_INCOMPLETE")
						accept_dialog.show()
						return
					launcher_digest = digest
					if http_request_launcher.request(url) == OK:
						launcher_progress.reset(Time.get_ticks_msec())
						timer_download_progress_launcher.start()
						return
	launcher_ready.emit()


func start_update_helper() -> int:
	return OS.create_process(launcher_helper_executable_name, ["update"])


# The helper must wait for this launcher to exit. If this same version runs
# again, leave Play available instead of handing off the same binary forever.
func update_receipt(path: String) -> String:
	var version := str(ProjectSettings.get_setting("application/config/version"))
	return "user://launcher-attempt-" + (path + "|" + version).sha256_text()


func skip_failed_update(path: String, digest: String) -> bool:
	var receipt := update_receipt(path)
	return FileAccess.file_exists(receipt) and FileAccess.get_file_as_string(receipt) == digest


func stage_update(path: String, body: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_buffer(body)
	file.flush()
	var write_ok := file.get_error() == OK and file.get_length() == body.size()
	file.close()
	if not write_ok:
		return false
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(body)
	var digest := hash.finish().hex_encode()
	if FileAccess.get_sha256(path) != digest:
		return false
	var receipt := update_receipt(path)
	var record := FileAccess.open(receipt, FileAccess.WRITE)
	if not record:
		return false
	record.store_string(digest)
	record.close()
	if not skip_failed_update(path, digest):
		return false
	if start_update_helper() > 0:
		return true
	DirAccess.remove_absolute(receipt)
	return false


func valid_update_response(result: int, code: int, body: PackedByteArray) -> bool:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or body.size() < 100:
		return false
	# Reject HTML responses even if a proxy returned HTTP 200.
	if os_platform_unix:
		return body.slice(0, 4) == PackedByteArray([0x7f, 0x45, 0x4c, 0x46])
	return body.slice(0, 2) == PackedByteArray([0x4d, 0x5a])


func _on_http_request_launcher_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	timer_download_progress_launcher.stop()
	progress_bar_download_launcher.hide()
	if valid_update_response(result, response_code, body):
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(body)
		if hash.finish().hex_encode() == launcher_digest and stage_update(launcher_binary_path() + ".update", body):
			get_tree().quit()
			return
	accept_dialog.dialog_text = "Launcher update failed. Continuing with the current version."
	accept_dialog.show()
	launcher_ready.emit()


func mod_request_error(result: int, code: int, downloading: bool) -> String:
	if result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return tr("MOD_DOWNLOAD_TLS" if downloading else "MOD_VERSION_TLS")
	if result == HTTPRequest.RESULT_TIMEOUT:
		return tr("MOD_REQUEST_TIMEOUT")
	var stage := "Download" if downloading else "Version check"
	if code > 0:
		return "%s failed (HTTP %s, result %s)." % [stage, code, result]
	return "%s failed (network result %s)." % [stage, result]


func _on_http_request_mod_version_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	# Check the files at the decision point, after the network wait.
	_read_local_mod_version()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if mod_needs_install:
			_install_error(mod_request_error(result, code, false))
		else:
			mod_ready_to_play.emit()
		return
	var version := body.get_string_from_utf8()
	if not version.contains("NoVR Version:") and not version.contains("NoVR Community:"):
		_install_error("Unexpected NoVR version file.")
		return
	if local_version_content == version and not mod_needs_install:
		mod_ready_to_play.emit()
		return
	# The branch can change between the metadata request and the ZIP download.
	expected_mod_marker = body.duplicate()
	var url := "https://github.com/" + GITHUB_USER + "/HLA-NoVR/archive/refs/heads/" + requested_branch + ".zip"
	button_play.text = "Downloading..."
	mod_progress.reset(Time.get_ticks_msec())
	timer_download_progress_mod.start()
	var error := http_request_mod.request(url)
	if error != OK:
		_install_error(error_string(error))


func _on_http_request_mod_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_install_error(mod_request_error(result, code, true))
		return
	if body.is_empty():
		_install_error(tr("MOD_DOWNLOAD_EMPTY"))
		return
	progress_bar_download_mod.visible = false
	timer_download_progress_mod.stop()
	button_play.text = "Installing..."
	var file := FileAccess.open("user://community-novr.zip", FileAccess.WRITE)
	if not file:
		_install_error(error_string(FileAccess.get_open_error()))
		return
	file.store_buffer(body)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = install_thread.start(_thread_install_mod)
	if error != OK:
		_install_error(error_string(error))


func _download_stalled(request: HTTPRequest, progress: DownloadProgress, bar: ProgressBar) -> bool:
	var downloaded := request.get_downloaded_bytes()
	if progress.stalled(downloaded, Time.get_ticks_msec()):
		request.cancel_request()
		return true
	var size := request.get_body_size()
	if size > 0:
		bar.visible = true
		bar.value = int(downloaded * 100 / size)
	return false


func _on_timer_download_progress_launcher_timeout() -> void:
	if _download_stalled(http_request_launcher, launcher_progress, progress_bar_download_launcher):
		_on_http_request_launcher_request_completed(HTTPRequest.RESULT_TIMEOUT, 0, [], PackedByteArray())


func _on_timer_download_progress_mod_timeout() -> void:
	if _download_stalled(http_request_mod, mod_progress, progress_bar_download_mod):
		_on_http_request_mod_request_completed(HTTPRequest.RESULT_TIMEOUT, 0, [], PackedByteArray())


func _on_file_dialog_installation_dir_selected(dir: String) -> void:
	if not verify_installation_path(dir):
		return
	config.set_value(
		"Launcher",
		"installation_path",
		dir
	)
	config.save(CONFIG_PATH)
	installation_path = dir
