class_name Launcher
extends Control


signal launcher_ready
signal mod_ready_to_play
signal file_dialog_installation_closed

const CONFIG_PATH = "user://config.ini"
const ANKER_CONFIG_PATH = "user://ankergames.ini"
const GAME_MENU_PATH = "res://game_menu.tscn"
const ICON_MUTE = preload("res://icons/mute.svg")
const ICON_VOLUME = preload("res://icons/volume.svg")
const GITHUB_USER = "benjarogit"
const VALID_BRANCHES = ["main", "steam_deck", "codex/develop"]
var launcher_digest := ""
var requested_branch := ""
var archive_root := ""
var install_thread := Thread.new()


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
@onready var check_box_force_mod_reinstall: CheckBox = $Content/VBoxContainer2/CheckBoxForceModReinstall
@onready var check_box_default_game_menu: CheckBox = $Content/VBoxContainer2/CheckBoxForceModReinstall/CheckBoxDefaultMenu

var game_menu
var geometry: PackedStringArray
var pid: int
var installation_path: String
var local_version_content: String
var mod_needs_install := false
var mod_use_default_game_menu := false
var launcher_helper_executable_name := "HLA-NoVR-Launcher-Helper.exe"
var os_platform_unix := false
var anker_managed := false
var anker_starter := ""
var anker_args := PackedStringArray()
var anker_session_running := false
var anker_controls = preload("res://anker_controls.gd").new()
var anker_game_language := ""
var anker_novr := true

const ANKER_LANGUAGES := [
	["", "Unverändert", "Keep current"], ["german", "Deutsch", "Deutsch"],
	["english", "English", "English"], ["french", "Français", "Français"],
	["italian", "Italiano", "Italiano"], ["spanish", "Español", "Español"],
	["latam", "Español (Latinoamérica)", "Español (Latinoamérica)"],
	["brazilian", "Português (Brasil)", "Português (Brasil)"],
	["portuguese", "Português", "Português"], ["dutch", "Nederlands", "Nederlands"],
	["danish", "Dansk", "Dansk"], ["finnish", "Suomi", "Suomi"],
	["norwegian", "Norsk", "Norsk"], ["swedish", "Svenska", "Svenska"],
	["polish", "Polski", "Polski"], ["czech", "Čeština", "Čeština"],
	["hungarian", "Magyar", "Magyar"], ["romanian", "Română", "Română"],
	["bulgarian", "Български", "Български"], ["russian", "Русский", "Русский"],
	["ukrainian", "Українська", "Українська"], ["turkish", "Türkçe", "Türkçe"],
	["greek", "Ελληνικά", "Ελληνικά"], ["japanese", "日本語", "日本語"],
	["koreana", "한국어", "한국어"], ["schinese", "简体中文", "简体中文"],
	["tchinese", "繁體中文", "繁體中文"], ["thai", "ไทย", "ไทย"],
	["vietnamese", "Tiếng Việt", "Tiếng Việt"],
]


func setup_anker_controls() -> void:
	var de := TranslationServer.get_locale().begins_with("de")
	anker_controls.setup(self, installation_path.path_join("game/hlvr/scripts/vscripts/bindings.lua"), de)
	var options := $Content/VBoxContainer2
	for child_node in options.get_children():
		child_node.hide()
	var mode := OptionButton.new()
	mode.name = "AnkerMode"
	mode.add_item("Ohne VR (NoVR)" if de else "Play without VR")
	mode.add_item("Mit VR-Headset" if de else "Play in VR")
	anker_novr = OS.get_environment("HLA_ANKER_LAST_MODE") != "vr"
	mode.select(0 if anker_novr else 1)
	options.add_child(mode)
	var game_lang_label := Label.new()
	game_lang_label.text = "Spielsprache" if de else "Game language"
	options.add_child(game_lang_label)
	var language_picker := OptionButton.new()
	language_picker.name = "AnkerGameLanguage"
	options.add_child(language_picker)
	var configured := str(config.get_value("Launcher", "anker_game_language", ""))
	for row in ANKER_LANGUAGES:
		language_picker.add_item(row[1] if de else row[2])
		if row[0] == configured:
			language_picker.select(language_picker.item_count - 1)
			anker_game_language = configured
	language_picker.item_selected.connect(func(index: int):
		anker_game_language = ANKER_LANGUAGES[index][0]
	)
	var keys_button := Button.new()
	keys_button.name = "AnkerKeys"
	keys_button.text = "Tastenbelegung" if de else "Key bindings"
	keys_button.pressed.connect(anker_controls.open)
	options.add_child(keys_button)
	keys_button.disabled = not anker_novr
	mode.item_selected.connect(func(index: int):
		anker_novr = index == 0
		keys_button.disabled = not anker_novr
	)



func config_path() -> String:
	return ANKER_CONFIG_PATH if anker_managed else CONFIG_PATH


func receive_anker_args(args: PackedStringArray) -> bool:
	if args.is_empty() or args[0] != "--ankergames":
		return true
	anker_managed = true
	if OS.get_name() != "Linux" or args.size() < 4:
		return false
	var starter := args[1]
	var executable := args[3]
	if not starter.is_absolute_path() or not executable.is_absolute_path():
		return false
	if starter.get_file() != "half-life-alyx-starter.sh" or not FileAccess.file_exists(starter):
		return false
	if args[2].is_empty() or executable.get_file().to_lower() != "hlvr.exe" or not FileAccess.file_exists(executable):
		return false
	var game := executable.get_base_dir().get_base_dir().get_base_dir()
	if game.get_file() != "game" or not FileAccess.file_exists(game.path_join(".novr-files")):
		return false
	if not FileAccess.file_exists(game.path_join("novr/pak01_dir.vpk")):
		return false
	installation_path = game.get_base_dir()
	anker_starter = starter
	anker_args = args.slice(2)
	return true


func launch_anker_managed() -> void:
	if anker_starter.is_empty() or anker_session_running:
		return
	button_play.disabled = true
	var launch_args := anker_args.duplicate()
	# Keep the already-tested in-game/native NoVR menu in managed mode until
	# external helper focus and shutdown are verified for this handoff.
	if anker_novr and "-defaultmenu" not in launch_args:
		launch_args.append("-defaultmenu")
	var environment := {
		"HLA_STARTER_MODE": "novr" if anker_novr else "vr",
		"HLA_ANKER_LAUNCHER_CHILD": "1",
		"HLA_ANKER_MANAGED_SETTINGS": "1",
		"HLA_ANKER_GAME_LANGUAGE": anker_game_language,
		"HLA_ANKER_BINDINGS_JSON": JSON.stringify(anker_controls.pending) if anker_novr else "{}",
	}
	var previous := {}
	for key in environment:
		previous[key] = OS.get_environment(key) if OS.has_environment(key) else null
		OS.set_environment(key, environment[key])
	var process := OS.create_process(anker_starter, launch_args)
	for key in previous:
		if previous[key] == null:
			OS.unset_environment(key)
		else:
			OS.set_environment(key, previous[key])
	if process <= 0:
		_install_error("Could not start the AnkerGames wrapper.")
		return
	config.set_value("Launcher", "anker_game_language", anker_game_language)
	config.save(config_path())
	background_video.stop()
	content.visible = false
	label_info.text = "AnkerGames · HLA-NoVR" if anker_novr else "AnkerGames · VR"
	label_info.visible = true
	anker_session_running = true
	get_tree().auto_accept_quit = false
	while OS.is_process_running(process):
		await get_tree().create_timer(0.25).timeout
	anker_session_running = false
	get_tree().auto_accept_quit = true
	if OS.get_process_exit_code(process) != 0:
		label_info.visible = false
		content.visible = true
		background_video.play()
		_install_error("AnkerGames did not start or exited with an error. Check the game log.")
		return
	get_tree().quit()



func _exit_tree() -> void:
	if install_thread.is_started():
		install_thread.wait_to_finish()


func _notification(what) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if anker_session_running:
			label_info.text = "AnkerGames · HLA-NoVR (close the game first)"
			return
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
		# Launch Game
		custom_launch_options.text = custom_launch_options.text.replace("-fullscreen", "")
		custom_launch_options.text = custom_launch_options.text.replace("-nowindow", "")
		var log_start := 0
		if not mod_use_default_game_menu:
			var log_file := FileAccess.open(installation_path + "/game/hlvr/console.log", FileAccess.READ)
			if log_file:
				log_start = log_file.get_length()
				log_file.close()
		var game_menu_launch_option := "+hlvr_main_menu_delay 999999 +hlvr_main_menu_delay_with_intro 999999 +hlvr_main_menu_delay_with_intro_and_saves 999999 "
		if mod_use_default_game_menu:
			game_menu_launch_option = "-defaultmenu "
		if $Content/VBoxContainer2/HideVersion.button_pressed and "-noversioninfo" not in custom_launch_options.text.split(" "):
			game_menu_launch_option += "-noversioninfo "
		OS.shell_open("steam://run/546560// -novr +vr_enable_fake_vr 1 -condebug " + game_menu_launch_option + custom_launch_options.text + " -window")
		if mod_use_default_game_menu == false:
			game_menu = load(GAME_MENU_PATH).instantiate()
			game_menu.launcher = self
			game_menu.log_position = log_start
			add_child(game_menu)
			game_menu.visible = true
			var thread = Thread.new()
			thread.start(_thread_helper)
		background_video.stop()
		content.visible = false
		label_info.text = "Please confirm the launch of the game on Steam.
		If you accidentally canceled it or encounter any problems,
		close the game and restart this launcher."
		label_info.visible = true
		if mod_use_default_game_menu:
			await get_tree().create_timer(14).timeout
			get_tree().quit()
	, CONNECT_ONE_SHOT)

	if not receive_anker_args(OS.get_cmdline_user_args()):
		button_play.disabled = true
		content.visible = true
		accept_dialog.dialog_text = "Invalid AnkerGames start. Open Half-Life: Alyx from AnkerGames."
		accept_dialog.show()
		return
	if anker_managed:
		launcher_ready.emit()
		return # AnkerGames owns install/update/profile management.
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


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if not geometry.is_empty():
		var scaling := DisplayServer.screen_get_dpi() / 96.0
		var screen_pos := DisplayServer.screen_get_position()
		game_menu.position = Vector2(geometry[0].to_int() + screen_pos.x, geometry[1].to_int() + screen_pos.y)
		game_menu.size = Vector2(geometry[2].to_int() * scaling + 1, geometry[3].to_int() * scaling + 1)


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


func _thread_helper() -> void:
	var exec := OS.execute_with_pipe(launcher_helper_executable_name, [])
	if exec.is_empty():
		accept_dialog.set_deferred(&"dialog_text", "HLA-NoVR-Launcher-Helper is missing.")
		accept_dialog.show.call_deferred()
		return
	pid = exec["pid"]
	var file: FileAccess = exec["stdio"]
	geometry.resize(4)
	var escape := 0
	while true:
		var line := file.get_line()
		if not line.is_empty():
			var command = line.split(":")
			if command[0] == "geometry":
				for i in 4:
					geometry[i] = command[i+1]
			elif command[0] == "exit":
				get_tree().quit()
			elif command[0] == "escape":
				var new_escape := int(command[1])
				if escape != new_escape:
					escape = new_escape
					if escape < 0:
						game_menu.toggle_pause_menu.call_deferred()
			else:
				print(command)


func _thread_install_mod() -> void:
	var reader := ZIPReader.new()
	var result := reader.open("user://community-novr.zip")
	if result == OK:
		if not reader.file_exists(archive_root + "/game/novr/pak01_dir.vpk") or not reader.file_exists(archive_root + "/game/hlvr/scripts/vscripts/version.lua"):
			result = ERR_FILE_CORRUPT
		else:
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
				var data := reader.read_file(path)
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
		reader.close()
	_finish_install.call_deferred(result)


func _finish_install(result: int) -> void:
	install_thread.wait_to_finish()
	if result == OK:
		mod_ready_to_play.emit()
	else:
		_install_error("NoVR installation failed: " + error_string(result))


func setup_config() -> void:
	config.load(config_path())

	# Do not read or replace the managed install path with a Steam path.
	if not anker_managed:
		installation_path = config.get_value(
			"Launcher",
			"installation_path",
			"C:/Program Files (x86)/Steam/steamapps/common/Half-Life Alyx"
		)

	if not anker_managed and os_platform_unix and not verify_installation_path(installation_path):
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
		config.save(config_path())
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
		config.save(config_path())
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
		config.save(config_path())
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
		config.save(config_path())
	)

	var hide_version: CheckBox = $Content/VBoxContainer2/HideVersion
	hide_version.button_pressed = config.get_value("Launcher", "hide_version", false)
	hide_version.toggled.connect(func(enabled: bool):
		config.set_value("Launcher", "hide_version", enabled)
		config.save(config_path())
	)

	if anker_managed:
		mod_branch.editable = false
		mod_branch.text = "AnkerGames"
		custom_launch_options.editable = false
		custom_launch_options.text = ""
		check_box_force_mod_reinstall.hide()
		hide_version.hide()
		setup_anker_controls()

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
		config.save(config_path())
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
		"KP_DIVIDE": return "KP_SLASH"
	return input


func _on_button_play_pressed() -> void:
	if anker_managed:
		launch_anker_managed()
		return
	if not verify_installation_path(installation_path):
		background_video.paused = true
		file_dialog_installation.show()
		await file_dialog_installation_closed
		background_video.paused = false
	if not verify_installation_path(installation_path):
		accept_dialog.dialog_text = "Choose a Steam installation. For AnkerGames use Start without VR."
		accept_dialog.show()
		return

	requested_branch = source_branch(mod_branch.text)
	if requested_branch.is_empty():
		accept_dialog.dialog_text = "Mod branch: main, steam_deck, codex/develop"
		accept_dialog.show()
		return
	archive_root = "HLA-NoVR-" + requested_branch.replace("/", "-")
	mod_use_default_game_menu = check_box_default_game_menu.button_pressed or mod_branch.text == "steam_deck" or not FileAccess.file_exists(launcher_helper_executable_name)

	if OS.get_cmdline_args().has("-debug") and not check_box_force_mod_reinstall.button_pressed:
		mod_ready_to_play.emit()
		return

	# Get local mod version
	var local_version := installation_path + "/game/hlvr/scripts/vscripts/version.lua"
	var file = FileAccess.open(local_version, FileAccess.READ)
	mod_needs_install = false
	local_version_content = ""
	if file == null or check_box_force_mod_reinstall.button_pressed:
		mod_needs_install = true
	else:
		local_version_content = file.get_as_text()

	# Request newest mod version
	var newest_version := "https://raw.githubusercontent.com/" + GITHUB_USER + "/HLA-NoVR/" + requested_branch + "/game/hlvr/scripts/vscripts/version.lua"
	mod_branch.editable = false
	button_play.disabled = true
	var error = http_request_mod_version.request(newest_version)
	if error != OK:
		_install_error(error_string(error))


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


func _on_http_request_launcher_version_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var metadata = JSON.parse_string(body.get_string_from_utf8())
		if metadata is Dictionary and newer_version(str(metadata.get("tag_name", "")), ProjectSettings.get_setting("application/config/version")):
			var binary := OS.get_executable_path().get_file()
			var expected := "HLA-NoVR-Launcher-Linux" if os_platform_unix else "HLA-NoVR-Launcher.exe"
			for asset in metadata.get("assets", []):
				var url := "https://github.com/" + GITHUB_USER + "/HLA-NoVR-Launcher/releases/download/" + str(metadata.get("tag_name")) + "/" + expected
				if binary != expected or asset.get("browser_download_url") != url:
					continue
				var digest := str(asset.get("digest")).trim_prefix("sha256:")
				if digest.length() == 64 and digest.is_valid_hex_number(false):
					launcher_digest = digest
					if http_request_launcher.request(url) == OK:
						timer_download_progress_launcher.start()
						return
	launcher_ready.emit()


func start_update_helper() -> int:
	return OS.create_process(launcher_helper_executable_name, ["update"])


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
	if FileAccess.get_sha256(path) != hash.finish().hex_encode():
		return false
	return start_update_helper() > 0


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
		if hash.finish().hex_encode() == launcher_digest and stage_update(OS.get_executable_path() + ".update", body):
			get_tree().quit()
			return
	accept_dialog.dialog_text = "Launcher update failed. Continuing with the current version."
	accept_dialog.show()
	launcher_ready.emit()


func _on_http_request_mod_version_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if mod_needs_install:
			_install_error("Version check failed (HTTP %s, result %s)." % [code, result])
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
	var url := "https://github.com/" + GITHUB_USER + "/HLA-NoVR/archive/refs/heads/" + requested_branch + ".zip"
	button_play.text = "Downloading..."
	timer_download_progress_mod.start()
	var error := http_request_mod.request(url)
	if error != OK:
		_install_error(error_string(error))


func _on_http_request_mod_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_install_error("Download failed (HTTP %s, result %s)." % [code, result])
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


func _on_timer_download_progress_launcher_timeout() -> void:
	var body_size := http_request_launcher.get_body_size()
	if body_size <= 0:
		return
	else:
		progress_bar_download_launcher.visible = true
	var downloaded_bytes := http_request_launcher.get_downloaded_bytes()

	var percent := int(downloaded_bytes * 100 / body_size)
	progress_bar_download_launcher.value = percent


func _on_timer_download_progress_mod_timeout() -> void:
	var body_size := http_request_mod.get_body_size()
	if body_size <= 0:
		return
	else:
		progress_bar_download_mod.visible = true
	var downloaded_bytes := http_request_mod.get_downloaded_bytes()

	var percent := int(downloaded_bytes * 100 / body_size)
	progress_bar_download_mod.value = percent


func _on_file_dialog_installation_dir_selected(dir: String) -> void:
	if anker_managed:
		return
	config.set_value(
		"Launcher",
		"installation_path",
		dir
	)
	config.save(config_path())
	installation_path = dir
