# Solo Kit for Ready or Not

Solo Kit adds an in-game menu for finding objectives, recovering evidence, managing suspects, and adjusting movement and weapon handling. It runs in **singleplayer** and in **Friends Only co-op**. [Guests](#join-a-friends-game) have access to local controls. Public lobbies, dedicated servers, PvP, and replays are excluded.

[Download v1.1.0](https://github.com/RizkyChandra/ModReadyOrNot/releases/download/v1.1.0/SoloKit-v1.1.0.zip) · [Installation](#installation) · [Join a friend's game](#join-a-friends-game) · [Controls](#controls) · [Player guide](docs/guide.md) · [Troubleshooting](#troubleshooting)

![Solo Kit menu with No Sway selected in Quick Play](docs/images/weapon-effects.png)

## Installation

**Upgrading from v1.0.0?** Follow the [update steps](#update-disable-or-remove) on the guest's PC. You can keep your existing UE4SS installation.

1. Download **SoloKit-v1.1.0.zip** from the [v1.1.0 release](https://github.com/RizkyChandra/ModReadyOrNot/releases/tag/v1.1.0) and extract it outside the game folder.
2. Open the directory containing `README.md`, `manage.py`, and `SoloKit`.
3. Close the game. Choose **one** installation method below.

### Linux with Steam and Proton Experimental

Use this installer for a clean installation in the default Steam library at `~/.local/share/Steam/steamapps`. It requires Python 3, Proton Experimental, and an internet connection. Launch the game with Proton Experimental once, then close it so Steam can finish creating the game profile.

Open a terminal in the extracted folder and run both commands as your regular user.

```sh
python3 manage.py install
python3 manage.py status
```

When you see **SoloKit enabled**, [start a mission](#first-mission). Keep the extracted folder for updates and removal.

The installer downloads [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0), verifies its SHA-256 checksum, and adds `dwmapi.dll` and the `ue4ss` folder under `ReadyOrNot/Binaries/Win64`. It sets a game-specific DLL override in Proton prefix `1144200`. It leaves existing mod loaders and Steam launch options alone.

### Windows or an existing UE4SS installation

These are manual steps. Native Windows has not been tested. If you already have a working UE4SS installation, follow steps 1, 3, and 4.

1. In Steam, open **Ready or Not → Manage → Browse local files**. Open `ReadyOrNot/Binaries/Win64`, the folder containing `ReadyOrNotSteam-Win64-Shipping.exe`. Back up any existing loader files before making changes.
2. For a clean Windows installation, download `UE4SS_v4.0.0.zip` from [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0). Extract its `dwmapi.dll` and `ue4ss` folder into `Win64`. If a loader is already present, keep it and check that it includes `ue4ss/Mods/shared/UEHelpers/UEHelpers.lua`.
3. Copy the inner `SoloKit` folder from the release into `Win64/ue4ss/Mods`. Check that the final path ends in `ue4ss/Mods/SoloKit/Scripts/main.lua`.
4. Back up `ue4ss/Mods/mods.txt`. For a fresh installation, use a single line containing `SoloKit : 1`. With an existing setup, keep the other mods and add or update the SoloKit line above the built-in keybinds section.

## First mission

Start **Singleplayer → Quick Play**. Once you control your character, look for the HP and ammo strip in the upper left. Press **Insert** to open the menu. Use **↑ / ↓** to highlight a row and **Enter** to activate it. Press **Insert** again to close the menu. The game keeps running while the menu is open.

Try **F5** to see NPCs, traps, and objectives. To check for concealed weapons, press **F10**, wait for surrender, and look for **ARMED**. Press **F11** to disarm uncuffed suspects. Use **Home** in an open area to gather dropped weapons as evidence.

## Join a friend's game

1. Install the updated scripts on your own PC and restart Ready or Not.
2. Have your friend select **Multiplayer → Host Friends Only**. Join through their invitation.
3. Wait until you control your officer. Press **Insert** and look for **GUEST** in the header. The menu stays inactive if the game cannot confirm a Friends Only co-op session.
4. To steady your aim, press **Scroll Lock** or select **No Sway** and press **Enter**. Press the same key again to restore normal idle motion.

| Available to guests | Host only |
| --- | --- |
| ESP, aim tracking, aim point, player HUD, Remove Recoil, Remove Knockback, No Flash Effect, and No Sway | Teleports, surrender, disarm, noclip, speed boost, and Rapid Fire |

Each player's menu and HUD are local. The host must run Solo Kit to use the actions marked **HOST ONLY**. The guest can see only the information their game receives. A blank weapon label cannot confirm that a suspect is unarmed. The mod leaves the game's normal joining and compatibility checks in place.

## Controls

Shortcuts work with the menu closed. If your keyboard lacks a shortcut key, select the same action in the menu.

| Key | Action |
| --- | --- |
| Insert | Open or close Solo Kit |
| ↑ / ↓ and Enter | Navigate and select |
| F1 | Toggle Remove Recoil |
| F2 | Toggle Remove Knockback for the weapon model |
| F3 | Toggle No Flash Effect |
| F4 | Toggle Rapid Fire |
| Scroll Lock | Toggle No Sway |
| F5 | Toggle ESP for NPCs, health, weapon status, objectives, reports, caches, evidence, and traps |
| F6 | Toggle aimbot. Hold the right mouse button to track a suspect and check cover |
| F7 | Cycle the aim point through Chest, Pelvis, Left knee, and Head |
| F8 | Teleport eligible civilians to you |
| F9 | Teleport uncuffed suspects to you, including downed and dead suspects |
| F10 | Order eligible civilians and suspects to surrender |
| F11 | Disarm all uncuffed suspects, including those carrying hidden weapons |
| Home | Gather loose weapons and weapon evidence, including knives |
| End | Gather supported contraband and report points |
| Page Up | Toggle the HP and ammunition display |
| Delete | Toggle noclip |
| Page Down | Cycle the speed boost through 1.5×, 2×, 3×, and off |

See the [illustrated player guide](docs/guide.md) for ESP colors, cover estimates, evidence recovery, movement controls, and weapon settings.

## Update, disable, or remove

Close the game first. Keep a backup of any scripts you customized.

- **Update either installation** by replacing only `ue4ss/Mods/SoloKit/Scripts` with the new release's `SoloKit/Scripts` folder. Keep the new release folder. For a managed installation, run `python3 manage.py status` there.
- **Manual installation** users can set `SoloKit : 0` in `mods.txt` to disable the mod. To remove it, delete just the SoloKit entry and the `ue4ss/Mods/SoloKit` folder. The shared loader stays installed.
- **Linux installer** users can run the commands below from the extracted folder. The manager stops if it detects additional mods before changing the loader.

| Command | Result |
| --- | --- |
| `python3 manage.py status` | Check the Proton override and compare installed scripts with the release |
| `python3 manage.py disable` | Disable the managed loader before public play |
| `python3 manage.py enable` | Re-enable the managed loader |
| `python3 manage.py remove` | Remove the managed loader and its Proton override. Keep a backup in the extracted folder |

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Insert does nothing | Enter Quick Play, wait until you control your character, and close any pause screens. Check the path to `main.lua` and the SoloKit entry in `mods.txt`. |
| No HP strip or menu | Look in `ReadyOrNot/Binaries/Win64/ue4ss/UE4SS.log` for `[SoloKit] Singleplayer session ready`, `[SoloKit] Private host session ready`, or `[SoloKit] Private guest session ready`. |
| The installer finds another loader | Follow the manual steps for an existing UE4SS installation. Keep the existing `mods.txt` and DLLs. |
| The installer cannot find the game | Check the default library path, install Proton Experimental, then launch the game once with it and exit. |
| The game fails to launch | Close it and disable the mod using the method above. For a fresh manual loader installation, restore your previous Win64 files from backup if needed. |

**Compatibility** was checked in Quick Play on Steam build `27084019` using Proton Experimental and UE4SS 4.0.0. Private host and guest behavior was tested with simulated sessions. Game updates can affect compatibility.
