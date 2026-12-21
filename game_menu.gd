class_name GameMenu
extends Window


signal input_entered(input: String)

const GAME_MENU_THEME = preload("res://game_menu_theme.tres")
const CHAPTER_MAPS = [
	"a1_intro_world",
	"a2_quarantine_entrance",
	"a2_headcrabs_tunnel",
	"a3_station_street",
	"a3_hotel_lobby_basement",
	"a3_c17_processing_plant",
	"a3_distillery",
	"a4_c17_zoo",
	"a4_c17_tanker_yard",
	"a4_c17_water_tower",
	"a5_vault",
]

const ADDON_MAPS = [
	"01_intro", # Levitation
	"youreawake", # Extra-Ordinary Value
	"belomorskaya", # Belomorskaya Station
	"mc1_higgue", # Overcharge
	"post-human_intro", # Post-Human
	"buckshot_bugs", # Buckshot Bugs
	"re-education", # Re-Education
	"locomotive", # Loco-motive
]

const ADDON_WORKSHOP_IDS = [
	"2880785403,2883987737,2883990019,2883993586,2884416378", # Levitation
	"2938438773", # Extra-Ordinary Value
	"2110621864", # Belomorskaya Station
	"2113083464", # Overcharge
	"2951332188", # Post-Human
	"3086502947", # Buckshot Bugs
	"2944449326", # Re-Education
	"2212946578", # Loco-motive
]

@onready var content: Control = $Content
@onready var vbox_main_menu: VBoxContainer = $Content/VBoxContainerMainMenu
@onready var vbox_select_chapter: VBoxContainer = $Content/VBoxContainerSelectChapter
@onready var vbox_game_slot_buttons: VBoxContainer = $Content/VBoxContainerGames/ScrollContainer/VBoxContainerButtons
@onready var vbox_load_game_slot: VBoxContainer = $Content/VBoxContainerLoadGameSlot
@onready var vbox_games: VBoxContainer = $Content/VBoxContainerGames
@onready var label_game_slot_title: Label = $Content/VBoxContainerLoadGameSlot/ColorRectTopBar/LabelTitle
@onready var vbox_select_chapter_buttons: VBoxContainer = $Content/VBoxContainerSelectChapter/ScrollContainer/VBoxContainer/VBoxContainerButtons
@onready var vbox_start_new_game: VBoxContainer = $Content/VBoxContainerStartNewGame
@onready var button_difficulty: Button = $Content/VBoxContainerStartNewGame/ScrollContainer/VBoxContainer/ButtonDifficulty
@onready var button_dev_commentary: Button = $Content/VBoxContainerStartNewGame/ScrollContainer/VBoxContainer/ButtonDevCommentary
@onready var label_mouse_sensitivity: Label = $Content/VBoxContainerOptionsMouse/ScrollContainer/VBoxContainer/MarginContainerMouse/VBoxContainer/HBoxContainer/LabelMouseSensitivity
@onready var button_invert_x: Button = $Content/VBoxContainerOptionsMouse/ScrollContainer/VBoxContainer/ButtonInvertX
@onready var button_invert_y: Button = $Content/VBoxContainerOptionsMouse/ScrollContainer/VBoxContainer/ButtonInvertY
@onready var label_master_volume: Label = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerMasterVolume/VBoxContainer/HBoxContainer/LabelMasterVolume
@onready var label_game_volume: Label = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerGameVolume/VBoxContainer/HBoxContainer/LabelGameVolume
@onready var label_combat_music_volume: Label = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerCombatMusicVolume/VBoxContainer/HBoxContainer/LabelCombatMusicVolume
@onready var label_character_voice_volume: Label = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerCharacterVoiceVolume/VBoxContainer/HBoxContainer/LabelCharacterVoiceVolume
@onready var button_subtitles: Button = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/ButtonSubtitles
@onready var button_graphics_preset: Button = $Content/VBoxContainerOptionsVideo/ScrollContainer/VBoxContainer/ButtonGraphicsPreset
@onready var button_light_sensitivity_mode: Button = $Content/VBoxContainerOptionsVideo/ScrollContainer/VBoxContainer/ButtonLightSensitivityMode
@onready var vbox_input_mapping_buttons: VBoxContainer = $Content/VBoxContainerOptionsInputMapping/ScrollContainer/VBoxContainerButtons
@onready var label_fov: Label = $Content/VBoxContainerOptionsVideo/ScrollContainer/VBoxContainer/MarginContainerFOV/VBoxContainer/HBoxContainer/LabelFOV
@onready var slider_master_volume: HSlider = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerMasterVolume/VBoxContainer/HBoxContainer/HSliderMasterVolume
@onready var slider_game_volume: HSlider = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerGameVolume/VBoxContainer/HBoxContainer/HSliderGameVolume
@onready var slider_combat_music_volume: HSlider = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerCombatMusicVolume/VBoxContainer/HBoxContainer/HSliderCombatMusicVolume
@onready var slider_character_voice_volume: HSlider = $Content/VBoxContainerOptionsAudio/ScrollContainer/VBoxContainer/MarginContainerCharacterVoiceVolume/VBoxContainer/HBoxContainer/HSliderCharacterVoiceVolume
@onready var slider_mouse_sensitivity: HSlider = $Content/VBoxContainerOptionsMouse/ScrollContainer/VBoxContainer/MarginContainerMouse/VBoxContainer/HBoxContainer/HSliderMouseSensitivity
@onready var slider_fov: HSlider = $Content/VBoxContainerOptionsVideo/ScrollContainer/VBoxContainer/MarginContainerFOV/VBoxContainer/HBoxContainer/HSliderFOV
@onready var vbox_load_game_slot_buttons: VBoxContainer = $Content/VBoxContainerLoadGameSlot/ScrollContainer/VBoxContainerButtons
@onready var vbox_start_new_game_slot: VBoxContainer = $Content/VBoxContainerStartNewGameSlot
@onready var vbox_start_new_game_slot_buttons: VBoxContainer = $Content/VBoxContainerStartNewGameSlot/ScrollContainer/VBoxContainerButtons
@onready var vbox_options: VBoxContainer = $Content/VBoxContainerOptions
@onready var button_continue: Button = $Content/VBoxContainerMainMenu/ButtonContinue
@onready var vbox_addons_buttons: VBoxContainer = $Content/VBoxContainerAddons/ScrollContainer/VBoxContainer/VBoxContainerButtons
@onready var vbox_addons: VBoxContainer = $Content/VBoxContainerAddons

var launcher: Launcher
var remapping_input := false
var chapters_unlocked: int = 11 # TODO
var difficulty := 2
var dev_commentary := false
var invert_x := false
var invert_y := false
var subtitles := 0
var graphics_preset := 0
var light_sensitivity_mode := false
var selected_chapter: int
var selected_addon: int
var pause_menu_mode := false
var menu_generation := 0
var addon_selected := false
var log_position := 0
var log_anchor := PackedByteArray()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for button: Button in vbox_game_slot_buttons.get_children():
		button.pressed.connect(func():
			vbox_load_game_slot.show()
			vbox_games.hide()
			var slot := button.get_index()
			label_game_slot_title.text = label_game_slot_title.text.left(-1) + str(slot)
			retrieve_save_files("s%s" % slot)
		)
	for button: Button in vbox_start_new_game_slot_buttons.get_children():
		button.pressed.connect(func():
			if addon_selected == false:
				send_game_command("save_set_subdirectory s%s;addon_play %s" % [button.get_index(), CHAPTER_MAPS[selected_chapter]])
			else:
				# The helper reads one shared script. Keep the entire launch in one write.
				var ids: String = ADDON_WORKSHOP_IDS[selected_addon]
				var commands := PackedStringArray()
				if ADDON_MAPS[selected_addon] == "01_intro":
					for id in ids.split(","):
						commands.append("addon_disable %s" % id)
				commands.append("addon_enable %s" % ids)
				commands.append("save_set_subdirectory s%s" % button.get_index())
				commands.append("addon_play %s" % ADDON_MAPS[selected_addon])
				send_game_command(";".join(commands))
		)
	for button: Button in vbox_select_chapter_buttons.get_children():
		button.pressed.connect(func():
			vbox_start_new_game.show()
			vbox_select_chapter.hide()
			selected_chapter = button.get_index()
			addon_selected = false
		)
	for button: Button in vbox_addons_buttons.get_children(): # Workshop/Addons
		button.pressed.connect(func():
			vbox_start_new_game.show()
			vbox_addons.hide()
			selected_addon = button.get_index()
			addon_selected = true
		)
	var bindings := FileAccess.open(launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua", FileAccess.READ)
	if bindings:
		for entry in binding_pattern().search_all(bindings.get_as_text()):
			var binding := [entry.get_string(1), entry.get_string(2).trim_prefix('"').trim_suffix('"')]
			if binding[0] not in ["MOUSE_SENSITIVITY",  "INVERT_MOUSE_X", "INVERT_MOUSE_Y", "FOV", "PAUSE", "MAIN_MENU"]:
				var button := Button.new()
				button.add_to_group(&"InputButton")
				button.text = tr(binding[0]) + ": " + binding[1]
				vbox_input_mapping_buttons.add_child(button)
				button.pressed.connect(func():
					get_tree().set_group(&"InputButton", &"disabled", true)
					remapping_input = true
					launcher.label_info.text = "Please press any key/button..."
					always_on_top = false
					OS.create_process(launcher.launcher_helper_executable_name, ["focuslauncher"])
					input_entered.connect(func(input: String):
						hide()
						always_on_top = true
						show()
						get_tree().set_group(&"InputButton", "disabled", false)
						remapping_input = false
						if write_to_bindings_file(binding[0], input):
							button.text = tr(binding[0]) + ": " + input
						else:
							push_warning("Could not save binding for " + binding[0])
					, CONNECT_ONE_SHOT)
				)
	read_convars_file()
	read_bindings_file()
	read_save_cfg_file()
	var poll := Timer.new()
	poll.wait_time = 0.05
	poll.timeout.connect(_poll_game_output)
	add_child(poll)
	poll.start()


func _input(event: InputEvent) -> void:
	# The menu can still have focus while the launcher is waiting for a binding.
	if remapping_input:
		set_input_as_handled()
		launcher.capture_binding(event)
		return
	if event is InputEventMouseButton and event.is_pressed():
		OS.execute(launcher.launcher_helper_executable_name, ["focusgame"], [])


func _poll_game_output() -> void:
	var file := FileAccess.open(launcher.installation_path + "/game/hlvr/console.log", FileAccess.READ)
	if not file:
		return
	var end := file.get_length()
	if end < log_position or (not log_anchor.is_empty() and Launcher.console_anchor(file, log_position) != log_anchor):
		log_position = 0
		log_anchor.clear()
	var previous := log_position
	file.seek(log_position)
	# Bound work per tick and retry incomplete lines after the writer finishes.
	for i in 256:
		if log_position >= end:
			break
		var line := file.get_line()
		if file.eof_reached():
			break
		log_position = file.get_position()
		if not line.is_empty():
			var command: PackedStringArray
			if line.contains("CHostStateMgr::QueueNewRequest( Loading (") or line.contains("CHostStateMgr::QueueNewRequest( Restoring Save ("):
				command = ["", "hide"]
			else:
				command = line.split("[GameMenu] ")
			if command.size() > 1:
				command = command[1].split(" ")
				receive_menu_command.bind(command).call_deferred()
	if log_position != previous:
		log_anchor = Launcher.console_anchor(file, log_position)


func save_path(relative: String) -> String:
	# Proton can create lowercase save directories on case-sensitive filesystems.
	var root := launcher.installation_path + "/game/hlvr/"
	var lower := root + "save/" + relative
	if FileAccess.file_exists(lower) or DirAccess.dir_exists_absolute(lower):
		return lower
	return root + "SAVE/" + relative


# A save name has to survive both the Lua string and the console argument parser.
static func valid_save_name(value: String) -> bool:
	return RegEx.create_from_string(r"\A[\p{L}\p{N}_-][\p{L}\p{M}\p{N}_ .()-]*\z").search(value) != null and not value.ends_with(" ") and not value.ends_with(".")


static func valid_slot(value: String) -> bool:
	return RegEx.create_from_string(r"\As[0-9]+\z").search(value) != null


func retrieve_save_files(slot: String) -> void:
	var dir := DirAccess.open(save_path(slot)) if valid_slot(slot) else null
	for button: Button in vbox_load_game_slot_buttons.get_children():
		button.queue_free()
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir():
				if file_name.ends_with(".sav"):
					var button := Button.new()
					var save_name := file_name.trim_suffix(".sav")
					button.text = save_name.capitalize()
					vbox_load_game_slot_buttons.add_child(button)
					if valid_save_name(save_name):
						button.pressed.connect(func():
							load_saved_game(save_name, slot)
						)
					else:
						button.disabled = true
						button.tooltip_text = tr("UNSUPPORTED_SAVE_NAME")

			file_name = dir.get_next()


# Only these events are emitted by the supported Core scripts. The tool is optional.
func achievement_tool(command: PackedStringArray) -> String:
	if command.size() != 2 or command[0] != "give_achievement":
		return ""
	if command[1] not in ["SKILL_GGENEMY_GRENADE_MID_FLIGHT", "TRAINING_FIRST_PISTOL_UPGRADE"]:
		return ""
	var name_on_disk := "SAM.Game" if launcher.os_platform_unix else "SAM.Game.exe"
	var path := launcher.launcher_binary_path().get_base_dir().path_join(name_on_disk)
	var directory := DirAccess.open(path.get_base_dir())
	if directory == null or directory.is_link(name_on_disk) or not FileAccess.file_exists(path):
		return ""
	return path


func receive_menu_command(command: PackedStringArray) -> void:
	if command.is_empty():
		return
	if command[0] == "main_menu_mode":
		menu_generation += 1
		var pending := menu_generation
		pause_menu_mode = false
		await get_tree().create_timer(5.0).timeout
		# A load or another menu request supersedes this delayed display.
		if pending != menu_generation:
			return
		# TODO: Continue in main menu should load most recent save
		button_continue.visible = false
		content.visible = true
		for control: Control in content.get_children():
			control.visible = false
		vbox_main_menu.visible = true
		visible = true
	elif command[0] == "hide":
		menu_generation += 1
		# Pause Menu Mode
		pause_menu_mode = true
		button_continue.visible = true
		visible = false
	elif command[0] == "give_achievement":
		var tool := achievement_tool(command)
		if not tool.is_empty():
			OS.execute(tool, ["546560", command[1]], [])


func load_saved_game(save_name: String, slot := "") -> void:
	if not valid_save_name(save_name) or (not slot.is_empty() and not valid_slot(slot)):
		return
	if " " in save_name:
		save_name = '\\"%s\\"' % save_name
	# Match NoVR's F9 reset in one dispatch. Separate calls overwrite main_menu_exec.lua.
	# Browsing a folder must not change the active campaign. Continue keeps its current slot.
	var prefix := "" if slot.is_empty() else "save_set_subdirectory %s;" % slot
	send_game_command(prefix + "vr_enable_fake_vr 0;vr_enable_fake_vr 0;load %s" % save_name)


func send_game_command(command: String) -> void:
	send_game_script("SendToConsole(\"" + command + "\")")


func send_game_script(content: String) -> void:
	var menu_exec := FileAccess.open(launcher.installation_path + "/game/hlvr/scripts/vscripts/main_menu_exec.lua", FileAccess.WRITE)
	if menu_exec:
		menu_exec.store_string(content)
		menu_exec.close()
		OS.execute(launcher.launcher_helper_executable_name, ["exec"], [])


# Match only simple NoVR assignments. Preserve comments, whitespace and other Lua.
func binding_pattern() -> RegEx:
	return RegEx.create_from_string(r'(?m)^[ \t]*([A-Z_][A-Z_0-9]*)[ \t]*=[ \t]*("[^"\r\n]*"|true|false|-?[0-9]+(?:\.[0-9]+)?)[ \t]*(?:--[^\r\n]*)?\r?$')


func write_to_bindings_file(key: String, value: Variant) -> bool:
	var path := launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua"
	var bindings := FileAccess.open(path, FileAccess.READ_WRITE)
	if not bindings:
		return false
	var original := bindings.get_as_text()
	var content := original
	var found := false
	var matches := binding_pattern().search_all(original)
	# Replace from the end so offsets in the original text stay valid.
	matches.reverse()
	for entry in matches:
		if entry.get_string(1) == key:
			found = true
			var replacement := JSON.stringify(value) if value is String else str(value)
			content = content.left(entry.get_start(2)) + replacement + content.substr(entry.get_end(2))
	if content != original:
		bindings.seek(0)
		if not bindings.store_string(content) or bindings.resize(bindings.get_position()) != OK:
			bindings.close()
			return false
	bindings.close()
	return found and (content == original or FileAccess.get_file_as_string(path) == content)


func save_setting_pattern() -> RegEx:
	return RegEx.create_from_string(r'(?m)^[ \t]*"(setting\.(?:skill|commentary))"[ \t]+"([0-9]+)"')


func write_to_save_cfg_file(key: String, value: Variant) -> void:
	var save_cfg := FileAccess.open(save_path("personal.cfg"), FileAccess.READ_WRITE)
	if not save_cfg:
		return
	var original := save_cfg.get_as_text()
	var content := original
	var matches := save_setting_pattern().search_all(original)
	matches.reverse()
	for entry in matches:
		if entry.get_string(1) == key:
			content = content.left(entry.get_start(2)) + str(value) + content.substr(entry.get_end(2))
	if content != original:
		save_cfg.seek(0)
		save_cfg.store_string(content)
		save_cfg.resize(save_cfg.get_position())
	save_cfg.close()


func read_save_cfg_file() -> void:
	var save_cfg := FileAccess.open(save_path("personal.cfg"), FileAccess.READ)
	if not save_cfg:
		return
	for entry in save_setting_pattern().search_all(save_cfg.get_as_text()):
		var value := entry.get_string(2).to_int()
		match entry.get_string(1):
			"setting.skill":
				if value in range(4):
					difficulty = value
					update_difficulty_label()
			"setting.commentary":
				dev_commentary = value == 1
				update_commentary_label()


func read_convars_file() -> void:
	var convars := FileAccess.open(launcher.installation_path + "/game/hlvr/cfg/machine_convars.vcfg", FileAccess.READ)
	if convars:
		var regex := RegEx.new()
		regex.compile("\"(.*)\"[ \t]*\"(.*)\"")
		for result in regex.search_all(convars.get_as_text()):
			var key := result.get_string(1)
			var value := result.get_string(2)
			match key:
				"snd_gain":
					slider_master_volume.set_value_no_signal(float(value))
					label_master_volume.text = "%.2f" % slider_master_volume.value
				"snd_gamevolume":
					slider_game_volume.set_value_no_signal(float(value))
					label_game_volume.text = "%.2f" % slider_game_volume.value
				"snd_musicvolume":
					slider_combat_music_volume.set_value_no_signal(float(value))
					label_combat_music_volume.text = "%.2f" % slider_combat_music_volume.value
				"snd_gamevoicevolume":
					slider_character_voice_volume.set_value_no_signal(float(value))
					label_character_voice_volume.text = "%.2f" % slider_character_voice_volume.value
				"fov_desired":
					slider_fov.set_value_no_signal(float(value))
					label_fov.text = "%s" % slider_fov.value
				"r_light_sensitivity_mode":
					light_sensitivity_mode = value in ["true", "1"]
					update_light_sensitivity_mode_label()
				"hlvr_closed_caption_type":
					if value.is_valid_int() and value.to_int() in range(3):
						subtitles = value.to_int()
						update_subtitles_label()


func read_bindings_file() -> void:
	var bindings := FileAccess.open(launcher.installation_path + "/game/hlvr/scripts/vscripts/bindings.lua", FileAccess.READ)
	if bindings:
		for result in binding_pattern().search_all(bindings.get_as_text()):
			var value := result.get_string(2)
			match result.get_string(1):
				"MOUSE_SENSITIVITY":
					slider_mouse_sensitivity.set_value_no_signal(float(value))
					label_mouse_sensitivity.text = str(slider_mouse_sensitivity.value)
				"INVERT_MOUSE_X":
					invert_x = value == "true"
					button_invert_x.text = "Horizontal Inverted: %s" % ("ON" if invert_x else "OFF")
				"INVERT_MOUSE_Y":
					invert_y = value == "true"
					button_invert_y.text = "Vertical Inverted: %s" % ("ON" if invert_y else "OFF")


func toggle_pause_menu():
	if visible:
		send_game_command("gameui_allowescape;gameui_preventescapetoshow;gameui_hide;r_drawvgui 1;unpause")
		visible = false
		content.visible = false
	else:
		# Go back to root pause menu layer
		vbox_main_menu.show()
		for vbox: VBoxContainer in content.get_children():
			if vbox != vbox_main_menu:
				vbox.hide()

		send_game_command("gameui_preventescape;gameui_allowescapetoshow;gameui_activate;r_drawvgui 0;pause")
		visible = true
		content.visible = true


func _on_button_continue_pressed() -> void:
	if pause_menu_mode:
		toggle_pause_menu()
	else:
		# TODO: Implement proper loading system
		load_saved_game("quick")


func _on_button_start_new_game_pressed() -> void:
	if chapters_unlocked > 0:
		vbox_select_chapter.show()
		vbox_main_menu.hide()


func _on_button_quit_game_pressed() -> void:
	send_game_command("quit")


func _on_button_difficulty_pressed() -> void:
	difficulty = (difficulty + 1) % 4
	update_difficulty_label()
	write_to_save_cfg_file("setting.skill", difficulty)


func update_difficulty_label() -> void:
	button_difficulty.text = "Difficulty: %s" % ["Story", "Easy", "Normal", "Hard"][difficulty]


func _on_button_dev_commentary_pressed() -> void:
	dev_commentary = not dev_commentary
	update_commentary_label()
	write_to_save_cfg_file("setting.commentary", int(dev_commentary))


func update_commentary_label() -> void:
	button_dev_commentary.text = "Developer Commentary: %s" % ("ON" if dev_commentary else "OFF")


func _on_slider_mouse_sensitivity_value_changed(value: float) -> void:
	label_mouse_sensitivity.text = "%s" % value
	write_to_bindings_file("MOUSE_SENSITIVITY", value)
	send_game_command("mouse_pitchyaw_sensitivity %s" % value)


func _on_button_invert_x_pressed() -> void:
	invert_x = not invert_x
	button_invert_x.text = "Horizontal Inverted: %s" % ("ON" if invert_x else "OFF")
	write_to_bindings_file("INVERT_MOUSE_X", invert_x)


func _on_button_invert_y_pressed() -> void:
	invert_y = not invert_y
	button_invert_y.text = "Vertical Inverted: %s" % ("ON" if invert_y else "OFF")
	write_to_bindings_file("INVERT_MOUSE_Y", invert_y)


func update_subtitles_label() -> void:
	button_subtitles.text = "Subtitles: %s" % ["SUBTITLES OFF", "SUBTITLES ON", "CLOSED CAPTIONS"][subtitles]


func _on_button_subtitles_pressed() -> void:
	subtitles = (subtitles + 1) % 3
	update_subtitles_label()
	send_game_command("hlvr_closed_caption_type %s" % subtitles)


func _on_slider_master_volume_value_changed(value: float) -> void:
	label_master_volume.text = "%.2f" % value
	send_game_command("snd_gain %s" % value)


func _on_slider_game_volume_value_changed(value: float) -> void:
	label_game_volume.text = "%.2f" % value
	send_game_command("snd_gamevolume %s" % value)


func _on_slider_combat_music_volume_value_changed(value: float) -> void:
	label_combat_music_volume.text = "%.2f" % value
	send_game_command("snd_musicvolume %s" % value)


func _on_slider_character_voice_volume_value_changed(value: float) -> void:
	label_character_voice_volume.text = "%.2f" % value
	send_game_command("snd_gamevoicevolume %s" % value)


func _on_slider_fov_value_changed(value: float) -> void:
	label_fov.text = "%s" % value
	write_to_bindings_file("FOV", int(value))
	send_game_command("fov_desired %s" % int(value))


func _on_button_graphics_preset_pressed() -> void:
	graphics_preset = (graphics_preset + 1) % 5
	button_graphics_preset.text = "Graphics Preset: %s" % ["DEFAULT", "LOW", "MEDIUM", "HIGH", "ULTRA"][graphics_preset]
	if graphics_preset > 0:
		send_game_command("set_video_config_level %s" % (graphics_preset - 1))
	else:
		send_game_command("video_config_autoconfig_reset")


func update_light_sensitivity_mode_label() -> void:
	button_light_sensitivity_mode.text = "Reduce Light Flickering: %s" % ("ON" if light_sensitivity_mode else "OFF")


func _on_button_light_sensitivity_mode_pressed() -> void:
	light_sensitivity_mode = not light_sensitivity_mode
	update_light_sensitivity_mode_label()
	send_game_command("r_light_sensitivity_mode %s" % light_sensitivity_mode)


func _on_button_start_game_pressed() -> void:
	vbox_start_new_game_slot.show()

func _on_button_back_pressed() -> void:
	if addon_selected:
		vbox_addons.show()
	else:
		vbox_select_chapter.show()

func _on_button_workshop_pressed() -> void:
	OS.shell_open("steam://url/SteamWorkshopPage/546560")

static func workshop_guide(locale: String) -> String:
	var suffix := ".de" if TranslationServer.standardize_locale(locale).get_slice("_", 0) == "de" else ""
	return "https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community%s.md#workshop" % suffix


func _on_button_guide_pressed() -> void:
	OS.shell_open(workshop_guide(TranslationServer.get_locale()))
