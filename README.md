# Ragnarock - Song Description Board
**Shows the RagnaCustoms description of selected custom songs on the song start screen (Flat + VR).**

# Features
- Shows the mapper's description for custom songs on song start screen
- Descriptions are loaded from the official RagnaCustoms API and cached locally (refreshed after 14 days)
- Markdown links are reduced to their text, embedded images/GIFs and leftover HTML tags are removed
- Emojis are replaced with ASCII equivalents (the in-game font cannot display them)
- "Loading..." placeholder while the description is fetched, the board is hidden when the song starts
- **VR:** text size adapts to the description length

# How it works
A Streamer.bot action (`Fetch`) runs right after SongBridge has looked up the selected song. It loads the description from the RagnaCustoms API and stores it in `songs.json`.

- **Flat:** the mod reads the description from `songs.json` and shows it on a board on the song selection screen.
- **VR:** the description is sent to the game as a dialog (Streamer.bot WebSocket). The mod formats the dialog so the text is readable and correctly positioned.

| File | Purpose |
|---|---|
| `SongBridge.txt` | Written by SongBridge, tells which song is currently selected. |
| `hashindex.json` | Maps the in-game hash to a song entry. Created by SongBridge. |
| `songs.json` | Song database. This mod adds the fields `Description` and `LastDescriptionCheck`. |

All files live in your Ragnarock `Binaries/Win64` directory.

# Screenshots

![Screenshots](assets/screenshots.jpg)

# Prerequisites
**Both versions:**
- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest), same version as required by SongBridge (see the SongBridge README - a [backup](UE4SS/UE4SS_v3.0.1-1021-g1c1a1497.zip) of this version is kept in a sub-directory of this repository)
- [SongBridge](https://github.com/Xoanon80/Ragnarock-SongBridge) (Flat or VR, matching how you play)
- [Streamer.bot](https://streamer.bot) (tested with v1.0.7)

**VR only:** (on top)
- [Ragnarock Streamer.bot Enhanced Overlay](https://github.com/Xoanon80/Ragnarock-Streamer.bot-Enhanced-Song-Overlay) 2.0 including "InteractionCommands" (provides the WebSocket function used to show the dialog)

# Installing Mod
Choose the version matching how you play. Only install/activate one at a time.

**Flat (non-VR):**
1. Extract [SongDescriptionBoardFlat](SongDescriptionBoardFlat.zip) and place into the Mods-directory of UE4SS, for example:<br />
```C:\Program Files (x86)\Steam\steamapps\common\Ragnarock\Ragnarock\Binaries\Win64\ue4ss\Mods```
2. Add "**SongDescriptionBoardFlat: 1**" to `mods.txt` (right before the line "**; Built-in keybinds, do not move up!**")
3. Import the Streamer.bot action `Ragnarock - SongBridge - Fetch RagnaCustom Song Description`: [import file](SongDescriptionModFlat.bot)<br />
   Open the imported action once, click **Compile** in its C# sub-action and check that the Compiling Log shows no errors.
4. Open the existing action `Ragnarock - SongBridge - LookUp` and add this as its **last** sub-action:
   - Run Action → `Ragnarock - SongBridge - Fetch RagnaCustom Song Description`

**VR:**
1. Extract [SongDescriptionBoardVR](SongDescriptionBoardVR.zip) and place into the Mods-directory of UE4SS, same location as above.
```C:\Program Files (x86)\Steam\steamapps\common\Ragnarock\Ragnarock\Binaries\Win64\ue4ss\Mods```
2. Add "**SongDescriptionBoardVR: 1**" to `mods.txt` (right before the line "**; Built-in keybinds, do not move up!**")
3. Import the Streamer.bot actions `Fetch RagnaCustom Song Description`, `Show Song Details` and `Hide Song Details` (all named `Ragnarock - SongBridge - ...`): [import file](SongDescriptionModVR.bot)<br />
   Open each imported action once, click **Compile** in its C# sub-action and check that the Compiling Log shows no errors.
4. Open the existing action `Ragnarock - SongBridge - LookUp` and add this as its **last** sub-action:
   - Run Action → `Ragnarock - SongBridge - Fetch RagnaCustom Song Description`
5. Open the existing action `Ragnarock OnSongStart` (from the Overlay) and add these sub-actions:
   - Delay → 1000 ms
   - Run Action → `Ragnarock - SongBridge - Hide Song Details`

# Notes
- `Fetch` must be the **last** sub-action in `LookUp`: it needs the `hashindex.json` entry that `LookUp` creates before it.
- `Fetch` is the same action in both versions. It skips the dialog calls on its own if `Show Song Details` is not imported (Flat).
- The `Fetch` action uses the default Steam install path for `SongBridge.txt`, `songs.json` and `hashindex.json`. If Ragnarock is installed elsewhere, change **all three** path constants at the top of the action so they point to your `Binaries\Win64` folder, for example `E:\SteamLibrary\steamapps\common\Ragnarock\Ragnarock\Binaries\Win64\hashindex.json`. A typo in one of them is easy to miss (see Troubleshooting). The Flat `main.lua` has the same three paths at the top of the script.
- To force a fresh download of a description, delete the `LastDescriptionCheck` value of that song in `songs.json`.

# Troubleshooting
- **The board shows "Song not found on ragnacustoms.com." and the Streamer.bot log says `[Description] No hashindex entry for this hash yet`:**
  Check the three path constants in `Fetch` (typos!) and make sure `Fetch` is the last sub-action in `LookUp`.
- **The Streamer.bot log says `Unable to locate reference: ...mscorlib.dll` or `...System.dll`, or shows CS0518/CS0234 errors:**
  Open the affected imported action, go to the C# sub-action → **References** tab and make sure `mscorlib.dll` and `System.dll` point to existing files in your `Windows\Microsoft.NET\Framework64\v4.0.30319` folder (on the drive where Windows is installed), and `Newtonsoft.Json.dll` to your Streamer.bot folder. Then click **Compile**. This applies to `Fetch`, `Show Song Details` and `Hide Song Details`.

---
# Project Support
For issues related to this Mod:
- Discord: @xoanon
- GitHub: https://github.com/Xoanon80
