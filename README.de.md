# HLA-NoVR-Launcher · Community

[English](README.md) · [Originalprojekt](https://github.com/HLANoVR/HLA-NoVR-Launcher)

**Community-Vorschau** · [Entwicklungszweig](https://github.com/benjarogit/HLA-NoVR-Launcher/tree/codex/develop) · [Steam-Einrichtung](https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community.de.md) · [AnkerGames Linux v20](https://github.com/benjarogit/ankergames-linux-wrapperfix.ofme/blob/alyx-linux-v20/docs/de/games/half-life-alyx.md)

Der Godot-Launcher erkennt kleingeschriebene Proton-Spielstandordner, erhält eigene Tastenbelegungen bei Updates und enthält die ungarische Übersetzung aus [PR #51](https://github.com/HLANoVR/HLA-NoVR-Launcher/pull/51).

Auf `main` liegen die geprüften Community-Änderungen. Neue Änderungen bleiben bis zur Prüfung auf `codex/develop`. Linux v20 ist ein separates Wrapper-Release. Der gemeinsame Windows-Test der drei Forks steht noch aus.

**Spielstände laden** — Wenn du im eigenen NoVR-Menü einen anderen Speicherplatz ansiehst, bleibt deine aktuelle Kampagne aktiv. Erst beim Laden wechselt das Spiel zum gewählten Platz, auch wenn mehrere Spielstände `quick` heißen. Wenn der Ladevorgang vor dem Einblenden des Hauptmenüs beginnt, bleibt das Menü beim Laden ausgeblendet.

<details>
<summary>Ein Spielstand ist im NoVR-Menü ausgegraut</summary>

Das Menü deaktiviert Einträge, deren Namen es nicht sicher an das Spiel übergeben kann. Der ursprüngliche Spielstand bleibt erhalten. Sichere den gesamten Speicherplatz und versuche es mit einer Kopie unter einem einfachen Namen wie `kapitel_4.sav`. Verwende einen neuen Namen, damit dein Schnellspielstand und die automatischen Speicherstände erhalten bleiben.

</details>

Das eigene Menü liest neue Meldungen aus `console.log`. Wenn das Spiel die Datei ersetzt, erkennt der Launcher Änderungen am Anfang und am zuletzt gelesenen Abschnitt. So erfasst er auch die Menümeldungen der neuen Sitzung. Lass die Datei beim Spielen an ihrem Platz.

Falls das Betriebssystem Steam nicht öffnen kann, starte Steam und wähle erneut **Spielen**. Der Launcher bleibt für einen weiteren Versuch geöffnet. Die Meldung betrifft nur das direkte Öffnen des Steam-Links.

<details>
<summary>Steam liegt auf einem anderen Laufwerk oder die Desktop-Verknüpfung fehlt</summary>

1. Starte den Launcher und wähle **Spielen**. Falls die Ordnerauswahl erscheint, wähle den Spielordner, zum Beispiel `D:\SteamLibrary\steamapps\common\Half-Life Alyx`. Darin muss `game/hlvr/pak01_dir.vpk` liegen.
2. Falls du versehentlich `common` oder `game` gewählt hast, klicke erneut auf **Spielen**. Der Launcher merkt sich nur einen gültigen Spielordner.
3. Für den Start vom Windows-Desktop kannst du eine Verknüpfung zur ausführbaren Launcher-Datei anlegen. Der Helper erstellt sie nicht automatisch.

</details>

<details>
<summary>Das Mod-Update stoppt vor dem Spielstart</summary>

1. Prüfe, ob dein Konto im gewählten Steam-Spielordner schreiben darf. Schließe vor dem nächsten Versuch das Spiel und weitere Launcher-Fenster.
2. Wähle erneut **Spielen**. Erscheint während des Downloads eine neue Mod-Version, kann die Versionsdatei im Archiv von der zuvor abgerufenen Datei abweichen. Dann verwirft der Launcher das Archiv, bevor er Mod-Dateien ersetzt.
3. Falls das Entpacken abgebrochen wurde, wähle bei bestehender Internetverbindung **Mod neu installieren**. Der Launcher behält vorhandene Tastenbelegungen und sperrt den Offline-Start, bis die Installation abgeschlossen ist. Lass die Markierung für die unvollständige Installation bestehen.
4. Scheitert die Reparatur weiterhin, stelle die gesicherte Testinstallation wieder her. Ein Wechsel der Launcher-Datei allein lässt die installierten Mod-Dateien unverändert.

</details>

<details>
<summary>Launcher meldet Fehler 5 oder ein Verbindungsproblem</summary>

1. Achte darauf, ob der Fehler bei der Versionsprüfung oder beim Download auftritt. Steht TLS in der Meldung, prüfe die Systemzeit und die Internetverbindung. Klicke dann erneut auf **Spielen**.
2. Wenn NoVR bereits installiert ist, lass **Mod neu installieren** ausgeschaltet. Bei einer Zeitüberschreitung der Mod-Versionsprüfung kann der Launcher die vorhandene Installation verwenden, sofern Mod-Archiv, Skript und Versionsdatei vorhanden und nicht leer sind. Für die Erstinstallation und eine erzwungene Neuinstallation brauchst du eine Verbindung.
3. Wenn im Download `novr.lua`, `version.lua` oder `pak01_dir.vpk` fehlt oder leer ist, bricht der Launcher vor dem ersten Überschreiben ab. Versuche den Download erneut. Falls die Installation nach dem Schreiben von Dateien abbricht, stelle die Verbindung wieder her und wähle **Spielen**. Der Offline-Start bleibt gesperrt, bis die Installation erfolgreich abgeschlossen ist.
4. Wenn 60 Sekunden lang keine Daten mehr ankommen, stoppt der Launcher den Download. Klicke für einen erneuten Mod-Download auf **Spielen**. Bei einem blockierten Launcher-Update bleibt die bisherige Version verfügbar.
5. Falls das Problem bleibt, ergänze in [Issue #48](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues/48) den genauen Wortlaut, das Betriebssystem und den betroffenen Schritt. Die Nummer allein verrät die Ursache nicht.

</details>

**[Mausgeschwindigkeit](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues/56)** — Öffne im eigenen Spielmenü von NoVR **Optionen → Maus → Mausempfindlichkeit**. Schiebe den Regler nach rechts, um dich schneller zu drehen, oder nach links, um feiner zu zielen. Der Bereich reicht von 1 bis 200, der Standardwert ist 50. Das Menü speichert den Wert in `bindings.lua`.

[Offene Issues](https://github.com/HLANoVR/HLA-NoVR-Launcher/issues) · [Pull Requests](https://github.com/HLANoVR/HLA-NoVR-Launcher/pulls) · [Workshop und Rückmeldungen](https://github.com/benjarogit/HLA-NoVR/blob/main/docs/community.de.md#workshop)

Die Downloadlinks der englischen Originalanleitung führen zum Originalprojekt.

Das Community-Paket enthält den angepassten Steam Achievement Manager nicht. Das Menü funktioniert auch ohne ihn. Für unterstützte Erfolge sucht der Launcher das Programm ausschließlich im eigenen Ordner (Linux `SAM.Game`, Windows `SAM.Game.exe`). Verwende einen vertrauenswürdigen Ordner.

### Der Launcher meldet ein unvollständiges Update

Falls der Helper den Launcher nicht ersetzen konnte, starte den bisherigen Launcher erneut. Diese Installation überspringt denselben Download bei weiteren Starts. Du kannst **Spielen** wählen. Andere Updates bleiben möglich. Für einen manuellen Versuch mit derselben Version entpacke den passenden Launcher und Helper gemeinsam in einen neuen Ordner mit Schreibzugriff.

Unter X11 richtet sich das Menü nach der Spielfläche in Pixeln. Falls es weiterhin verschoben ist, gib bitte Skalierung, Monitoranordnung und Spielauflösung an. Erwähne auch, ob du X11 oder Wayland verwendest.
