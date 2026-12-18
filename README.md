# HLA-NoVR-Launcher · Community

[Deutsch](README.de.md) · [Upstream](https://github.com/HLANoVR/HLA-NoVR-Launcher)

**Community preview** · [Development branch](https://github.com/benjarogit/HLA-NoVR-Launcher/tree/codex/develop) · [Steam setup](https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community.md) · [AnkerGames Linux v20](https://github.com/benjarogit/ankergames-linux-wrapperfix.ofme/blob/alyx-linux-v20/docs/en/games/half-life-alyx.md)

The Godot launcher finds lowercase Proton save folders, preserves custom key bindings during updates and includes the Hungarian translation from [PR #51](https://github.com/HLANoVR/HLA-NoVR-Launcher/pull/51).

Use `main` for verified community changes. New work stays on `codex/develop` until checked. Linux v20 is a separate wrapper release. Windows testing of the combined fork is pending.

**Loading saves** — In the custom menu, browsing another slot keeps your current campaign active. Choose a save to load it from that slot, even if several slots contain a save called `quick`.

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

It also uses a custom version of [Steam Achievement Manager](https://github.com/gibbed/SteamAchievementManager), modified to give achievements from the command line.
