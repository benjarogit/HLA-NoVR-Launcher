extends RefCounted

const ACTIONS := [
	["CROUCH", "Ducken", "Crouch", "CTRL"],
	["SPRINT", "Rennen", "Sprint", "SHIFT"],
	["JUMP", "Springen", "Jump", "SPACE"],
	["PRIMARY_ATTACK", "Schießen", "Shoot", "MOUSE1"],
	["SECONDARY_ATTACK", "Zielen / Sekundärangriff", "Aim / secondary attack", "MOUSE2"],
	["ZOOM", "Zoom", "Zoom", "Z"],
	["CONSOLE", "Konsole", "Console", "C"],
	["NOCLIP", "NoClip", "NoClip", "L"],
	["ANKER_GOD_MODE", "Gottmodus", "God mode", "O"],
	["ANKER_IMPULSE_101", "Impulse 101", "Impulse 101", "I"],
	["MOVE_FORWARD", "Vorwärts", "Forward", "W"],
	["MOVE_BACK", "Rückwärts", "Back", "S"],
	["MOVE_LEFT", "Nach links", "Move left", "A"],
	["MOVE_RIGHT", "Nach rechts", "Move right", "D"],
	["INTERACT", "Benutzen", "Interact", "E"],
	["FLASHLIGHT", "Taschenlampe", "Flashlight", "F"],
	["RELOAD", "Nachladen", "Reload", "R"],
	["QUICK_SWAP", "Waffe wechseln", "Quick swap", "Q"],
	["USE_HEALTHPEN", "Heilen", "Heal", "B"],
	["QUICK_SAVE", "Schnellspeichern", "Quick save", "F5"],
	["QUICK_LOAD", "Schnellladen", "Quick load", "F9"],
	["TERTIARY_ATTACK", "Drittangriff", "Tertiary attack", "MOUSE3"],
	["GRENADE", "Granate", "Grenade", "G"],
	["COVER_MOUTH", "Mund bedecken", "Cover mouth", "H"],
	["MAIN_MENU", "Hauptmenü", "Main menu", "M"],
	["PAUSE", "Pause", "Pause", "P"],
	["VIEWM_INSPECT", "Untersuchen", "Inspect", "T"],
	["DROP_ITEM", "Ablegen", "Drop item", "X"],
	["UNEQUIP_WEARABLE", "Absetzen", "Remove wearable", "U"],
	["ANKER_VOLUME_UP", "Lauter", "Volume up", "PGUP"],
	["ANKER_VOLUME_DOWN", "Leiser", "Volume down", "PGDN"],
]
const OPTIONAL_DEFAULTS := {"ANKER_VOLUME_UP": "PGUP", "ANKER_VOLUME_DOWN": "PGDN", "CONSOLE": "C", "NOCLIP": "L", "ANKER_GOD_MODE": "O", "ANKER_IMPULSE_101": "I"}
const EXTRA_KEYS := ["CTRL", "RCTRL", "SHIFT", "RSHIFT", "ALT", "RALT", "SPACE", "TAB",
	"BACKSPACE", "INS", "DEL", "HOME", "END", "PGUP", "PGDN", "UPARROW", "DOWNARROW",
	"LEFTARROW", "RIGHTARROW", "MOUSE1", "MOUSE2", "MOUSE3", "MOUSE4", "MOUSE5"]
const RESERVED := ["F7", "F8"]

const DISABLED_PREFIX := "ANKER_DISABLED_"
const CLEAR_KEYS := "ANKER_MANAGED_CLEAR_KEYS"

var launcher
var dialog: AcceptDialog
var confirm_transfer: ConfirmationDialog
var status: Label
var bindings: Dictionary = {}
var pending: Dictionary = {}
var disabled: Dictionary = {}
var transfer_action := ""
var transfer_from := ""
var transfer_key := ""
var buttons: Dictionary = {}
var capture_action := ""
var german := false


func localized(de: String, en: String) -> String:
	return de if german else en


static func read_bindings(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var rx := RegEx.create_from_string(r'(?m)^[ \t]*([A-Z_][A-Z_0-9]*)[ \t]*=[ \t]*"([^"\r\n]*)"[ \t]*(?:--[^\r\n]*)?\r?$')
	var entries: Dictionary = {}
	var source := FileAccess.get_file_as_string(path)
	for result in rx.search_all(source):
		var key := result.get_string(1)
		if entries.has(key):
			return {}
		entries[key] = result.get_string(2).to_upper()
	if entries.is_empty():
		return {}
	# Only synthesize declarations which are actually absent. A nonstandard
	# assignment stays unavailable instead of being shadowed or overwritten.
	for key in OPTIONAL_DEFAULTS:
		var declaration := RegEx.create_from_string("(?m)^[ \t]*(?:local[ \t]+)?" + key + "[ \t]*=")
		if not entries.has(key) and declaration.search(source) == null:
			entries[key] = OPTIONAL_DEFAULTS[key]
	return entries


static func supported(value: String) -> bool:
	if value in RESERVED:
		return false
	if value in EXTRA_KEYS:
		return true
	return RegEx.create_from_string(r'^(?:[A-Z0-9]|F(?:[1-69]|1[0-2]))$').search(value) != null


func setup(root, path: String, ui_german: bool) -> void:
	launcher = root
	german = ui_german
	bindings = read_bindings(path)
	for item in ACTIONS:
		var action: String = item[0]
		if bindings.get(DISABLED_PREFIX + action, "") == "1":
			disabled[action] = true
		bindings.erase(DISABLED_PREFIX + action)
	bindings.erase(CLEAR_KEYS)
	dialog = AcceptDialog.new()
	dialog.title = localized("NoVR-Tastenbelegung", "NoVR key bindings")
	dialog.get_ok_button().text = localized("Fertig", "Done")
	dialog.close_requested.connect(cancel_capture)
	dialog.confirmed.connect(cancel_capture)
	dialog.window_input.connect(capture_event)
	root.add_child(dialog)
	confirm_transfer = ConfirmationDialog.new()
	confirm_transfer.title = localized("Taste übernehmen?", "Take over key?")
	confirm_transfer.get_ok_button().text = localized("Übernehmen", "Take over")
	confirm_transfer.get_cancel_button().text = localized("Abbrechen", "Cancel")
	confirm_transfer.confirmed.connect(accept_transfer)
	confirm_transfer.canceled.connect(cancel_transfer)
	dialog.add_child(confirm_transfer)
	var contents := VBoxContainer.new()
	dialog.add_child(contents)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(620, 52)
	contents.add_child(status)
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(620, 440)
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contents.add_child(scroller)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(grid)
	for action in ACTIONS:
		var action_id: String = action[0]
		var label := Label.new()
		label.text = localized(action[1], action[2])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var button := Button.new()
		button.custom_minimum_size.x = 150
		button.disabled = not bindings.has(action_id)
		button.text = key_label(action_id) if not button.disabled else "—"
		button.pressed.connect(begin_capture.bind(action_id))
		buttons[action_id] = button
		grid.add_child(button)
		var default := Button.new()
		default.text = localized("Standard", "Default")
		default.disabled = button.disabled
		default.pressed.connect(assign.bind(action_id, action[3]))
		grid.add_child(default)
	cancel_capture()


func open() -> void:
	cancel_capture()
	dialog.popup_centered()


func cancel_capture() -> void:
	capture_action = ""
	status.text = localized(
		"Änderungen werden erst bei Spielen angewandt. Esc bricht eine Tastenauswahl ab.",
		"Changes apply only when you choose Play. Esc cancels key capture.")
	if bindings.is_empty():
		status.text = localized("Keine eindeutige NoVR-Tastendatei gefunden. Nichts wird geändert.",
			"No unambiguous NoVR bindings file found. No key changes will be made.")


func begin_capture(action: String) -> void:
	capture_action = action
	status.text = localized("Neue Taste drücken; Esc bricht ab.", "Press a new key; Esc cancels.")


func original(action: String) -> Variant:
	return null if disabled.has(action) else bindings.get(action, null)


func current(action: String) -> Variant:
	return pending.get(action, original(action))


func key_label(action: String) -> String:
	var value: Variant = current(action)
	return localized("Nicht belegt", "Unassigned") if value == null else str(value)


func action_label(action: String) -> String:
	for item in ACTIONS:
		if item[0] == action:
			return localized(item[1], item[2])
	return action


func conflicts(action: String, value: String) -> Array:
	var result := []
	for other in bindings:
		if other != action and current(other) == value:
			result.append(other)
	return result


func stage(action: String, value: Variant) -> void:
	if value == original(action):
		pending.erase(action)
	else:
		pending[action] = value
	buttons[action].text = key_label(action)


func show_staged() -> void:
	status.text = localized("Vorgemerkt. Änderungen werden erst bei Spielen angewandt.", "Staged. Changes apply only when you choose Play.")


func cancel_transfer() -> void:
	transfer_action = ""
	transfer_from = ""
	transfer_key = ""
	cancel_capture()


func accept_transfer() -> void:
	if transfer_action.is_empty():
		return
	stage(transfer_from, null)
	stage(transfer_action, transfer_key)
	cancel_transfer()
	show_staged()


func assign(action: String, value: String) -> void:
	capture_action = ""
	if not bindings.has(action):
		return
	if value == current(action):
		cancel_capture()
		return
	if not supported(value):
		status.text = localized("Diese Taste ist reserviert oder nicht unterstützt.", "This key is reserved or not supported.")
		return
	var occupied := conflicts(action, value)
	if not occupied.is_empty():
		var occupant: String = occupied[0]
		var label := action_label(occupant)
		if occupied.size() == 1 and buttons.has(occupant):
			transfer_action = action
			transfer_from = occupant
			transfer_key = value
			confirm_transfer.dialog_text = localized(
				"Taste übernehmen?\n%s ist bereits mit „%s“ belegt. Bei Übernahme bleibt „%s“ ohne Taste." % [value, label, label],
				"Take over key?\n%s is already assigned to %s. Taking the key leaves %s unassigned." % [value, label, label])
			confirm_transfer.popup_centered()
			return
		status.text = localized("Taste belegt und nicht übernehmbar: ", "Assigned and cannot be taken over: ") + label
		return
	stage(action, value)
	show_staged()


func capture_event(event: InputEvent) -> void:
	if capture_action.is_empty() or not event.is_pressed() or event.is_echo():
		return
	var input := ""
	if event is InputEventKey:
		dialog.set_input_as_handled()
		if event.keycode == KEY_ESCAPE:
			cancel_capture()
			return
		input = OS.get_keycode_string(event.keycode).replace(" ", "").to_upper()
		if event.location == KEY_LOCATION_RIGHT and input in ["CTRL", "SHIFT", "ALT"]:
			input = "R" + input
		input = launcher.translate_key_name(input)
	elif event is InputEventMouseButton:
		dialog.set_input_as_handled()
		match event.button_index:
			MOUSE_BUTTON_LEFT: input = "MOUSE1"
			MOUSE_BUTTON_RIGHT: input = "MOUSE2"
			MOUSE_BUTTON_MIDDLE: input = "MOUSE3"
			MOUSE_BUTTON_XBUTTON1: input = "MOUSE4"
			MOUSE_BUTTON_XBUTTON2: input = "MOUSE5"
	else:
		return
	assign(capture_action, input)
