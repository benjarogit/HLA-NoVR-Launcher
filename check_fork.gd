extends SceneTree

func _init() -> void:
	assert(Launcher.newer_version("v4.10.1", "4.9.9"))
	assert(not Launcher.newer_version("v4.2.5", "4.2.5"))
	assert(not Launcher.newer_version("4.1.0", "4.2.5"))
	assert(not Launcher.newer_version("latest", "4.2.5"))
	assert(Launcher.source_branch("main") == "main")
	assert(Launcher.source_branch("steam_deck") == "main")
	assert(Launcher.source_branch("codex/develop") == "codex/develop")
	assert(Launcher.source_branch("../bogus").is_empty())
	var prefix := "HLA-NoVR-codex-develop"
	for rejected in ["/README.md", "/game/hlvr/SAVE/quick.sav", "/game/hlvr/scripts/vscripts/../../SAVE/x", "/game/bin/win64/hlvr.exe", "/game/novr/..\\other"]:
		assert(Launcher.mod_file(prefix + rejected, prefix).is_empty())
	assert(Launcher.mod_file(prefix + "/game/novr/pak01_dir.vpk", prefix) == "game/novr/pak01_dir.vpk")
	assert(Launcher.mod_file("different/game/hlvr/gameinfo.gi", prefix).is_empty())
	assert(load("res://game_menu.tscn") != null)
	print("Branch and archive checks passed")
	quit()
