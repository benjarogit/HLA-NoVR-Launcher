# HLA-NoVR-Launcher · Community

[Deutsch](README.de.md) · [Upstream](https://github.com/HLANoVR/HLA-NoVR-Launcher)

**Community preview** · [Development branch](https://github.com/benjarogit/HLA-NoVR-Launcher/tree/codex/develop) · [Steam setup](https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community.md) · [AnkerGames Linux v20](https://github.com/benjarogit/ankergames-linux-wrapperfix.ofme/blob/alyx-linux-v20/docs/en/games/half-life-alyx.md)

The Godot launcher finds lowercase Proton save folders, preserves custom key bindings during updates and includes the Hungarian translation from [PR #51](https://github.com/HLANoVR/HLA-NoVR-Launcher/pull/51).

Use `main` for verified community changes. New work stays on `codex/develop` until checked. Linux v20 is a separate wrapper release. Windows testing of the combined fork is pending.

**Loading saves** — In the custom menu, browsing another slot keeps your current campaign active. Choose a save to load it from that slot, even if several slots contain a save called `quick`. If you start loading while the main menu is waiting to appear, the menu stays hidden during loading.

<details>
<summary>A save is greyed out in the custom menu</summary>

The menu disables names that it cannot safely pass to the game. The original save stays on disk. Keep a backup of the entire slot and try a copy with a simple name such as `chapter_4.sav`. Use a new name so that you keep your existing quicksave and autosaves.

</details>

The custom menu reads new messages from `console.log`. If the game replaces the log, the launcher checks the beginning and the last part it read so it can pick up menu messages from the new session. Keep the log in place while playing.

If the operating system cannot open Steam, start Steam and choose **Play** again. The launcher stays open for another attempt. This message only covers an immediate failure to open the Steam link.

<details>
<summary>Steam is on another drive or the desktop shortcut is missing</summary>

1. Start the launcher and choose **Play**. If prompted, select the game folder, for example `D:\SteamLibrary\steamapps\common\Half-Life Alyx`. It must contain `game/hlvr/pak01_dir.vpk`.
2. If you selected `common` or `game` by mistake, choose **Play** again. The launcher only remembers a valid game folder.
3. To start from the Windows desktop, create a shortcut to the launcher executable. The helper does not create one automatically.

</details>

<details>
<summary>The mod update stopped before the game opened</summary>

1. Check that the selected Steam folder is writable by your account. Close the game and any second launcher before retrying.
2. Choose **Play** again. If a newer mod appeared during the download, the launcher rejects an archive whose version file differs from the one it just requested. The launcher checks this before replacing mod files.
3. If extraction was interrupted, choose **Force mod reinstall** while online. The launcher keeps existing bindings and blocks offline play until installation finishes. Leave the pending installation marker in place.
4. If repair still fails, restore the saved copy of your test installation. Changing only the launcher executable will leave the installed mod files in place.

</details>

<details>
<summary>Launcher error 5 or a failed connection</summary>

1. Check whether the error occurred during the version check or the download. If the message mentions TLS, check your system clock and internet connection, then try **Play** again.
2. If you already have NoVR, leave **Force mod reinstall** unchecked. If the mod version request times out, the launcher can use an existing installation when the mod archive, script and version file are present and nonempty. First installs and forced reinstalls need a working connection.
3. If `novr.lua`, `version.lua` or `pak01_dir.vpk` is missing or empty in the download, the launcher stops before replacing any installed file. Retry the download. If installation stops after writing files, reconnect and choose **Play** to finish the update. Offline launch stays disabled until installation succeeds.
4. If no new bytes arrive for 60 seconds, the launcher stops the download. Retry a mod download with **Play**. A stalled launcher update leaves the current launcher available.
5. If this keeps happening, include the exact message, operating system and failing step in [issue #48](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues/48). The number alone does not identify the cause.

</details>

**[Mouse speed](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues/56)** — In the custom NoVR game menu, open **Options → Mouse → Mouse Sensitivity**. Raise the slider for faster turning or lower it for finer aiming. The range is 1–200 and the default is 50. The menu saves the value in `bindings.lua`.

[Upstream issues](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues) · [Pull requests](https://github.com/HLANoVR/HLA-NoVR-Launcher/pulls) · [Workshop support and community reports](https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community.md#workshop)

The original instructions below refer to upstream.

---

# HLA-NoVR-Launcher
Launcher for Half-Life: Alyx NoVR

## Installation

### Windows
[Download the latest release.](https://github.com/HLANoVR/HLA-NoVR-Launcher/releases/latest/download/HLA-NoVR-Launcher.exe)

---

### Steam Deck/Linux

If you use a Steam Deck/Linux, see the [FAQ](https://docs.google.com/document/d/1mlDz24iE1r4Lf16y5N9I37ZIvm4V0ie2Sxg1GBlcs10) for installation instructions.

## Important Information

In case you need to select a folder after clicking "Play" in the launcher, select your "Half-Life Alyx" folder (it's located where Steam installed the game and it has the folders `game` and `content` inside of it).

Only official copies of the game bought on Steam are supported.

## Credits
The awesome background video was made by [Half Peeps](https://www.youtube.com/@HALFPEEPS).

## License
This program is licensed under the [GPL](LICENSE).

The community package does not include the modified Steam Achievement Manager. The menu works without it. For supported achievement events the launcher checks only for a matching program beside the launcher (Linux `SAM.Game`, Windows `SAM.Game.exe`). Keep the launcher in a trusted directory.

### The launcher reopens with an unfinished update

If the helper could not replace the launcher, start the existing launcher again. The same installation skips the failed download on subsequent starts so you can choose **Play**. A different update can still be installed automatically. To retry the same version manually, extract the matching launcher and helper into a fresh writable directory.

Under X11 the menu uses the game window's client area in pixels. If the menu is still misplaced, report the desktop scaling, screen layout and game resolution. Include whether you use X11 or Wayland.
