# Solo Kit for Ready or Not

Solo Kit adds an in-game menu for finding objectives, recovering evidence, managing suspects, and adjusting movement and weapon handling. This build supports **singleplayer**, **Friends Only co-op**, and **public co-op**. [Guests](#join-a-co-op-game) have access to local controls. PvP, dedicated servers, and replays are excluded.

[Download v1.5.0](https://github.com/RizkyChandra/ModReadyOrNot/releases/download/v1.5.0/SoloKit-v1.5.0.zip) · [Installation](#installation) · [Join a co-op game](#join-a-co-op-game) · [Controls](#controls) · [Player guide](docs/guide.md) · [Troubleshooting](#troubleshooting)

**New in v1.5.0** — Every control has a new key. **F1** steps through Infinite Health, God Mode and off. **F2** switches Infinite Ammo and Utilities together, and **F3** removes recoil, knockback and sway. **F6** turns the aimbot on and walks through its aim points. **F11** and **F10** cuff every surrendered suspect or civilian at once, and **Ctrl+F2** secures all evidence. The minimap is gone. See the [controls](#controls).

![Solo Kit menu in Quick Play](docs/images/weapon-effects.png)

## Installation

**Upgrading from v1.4.0 or earlier?** Follow the [update steps](#update-disable-or-remove) to replace the entire Scripts folder. Every key has changed, `interactions.lua` is required, and `minimap.lua` is no longer used. Keep your existing UE4SS installation.

1. Download **SoloKit-v1.5.0.zip** from the [v1.5.0 release](https://github.com/RizkyChandra/ModReadyOrNot/releases/tag/v1.5.0) and extract it outside the game folder.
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

Try **F5** to see NPCs, traps, and objectives. Press **F9** to order everyone to surrender and take the suspects' weapons. Wait for the surrender animation and look for **ARMED** to check for concealed weapons. Use **Home** in an open area to gather dropped weapons as evidence.

## Join a co-op game

1. Install the updated scripts on your own PC and restart Ready or Not.
2. Join a friend's invitation or a public co-op lobby. Check that the host and squad are happy to play with mods.
3. Once you can move your officer at the station or in a mission, press **Insert** and look for **GUEST** in the header. The same guest controls apply even when the game hasn't reported lobby visibility.
4. To steady your aim, press **F3** or select **Remove Recoil / Knockback / Sway** and press **Enter**. Press the same key again to restore normal idle motion.

| Available to guests | Host only |
| --- | --- |
| ESP, aim tracking and aim point (F6), targeting surrendered suspects (Ctrl+F1), player HUD, Remove Recoil / Knockback / Sway (F3), No Flash / Toxic / Hurt FX | Teleports, surrender and disarm, auto arrest (F10, F11), auto secure (Ctrl+F2), noclip, speed boost, Rapid Fire (F4), Infinite Ammo and Utilities (F2), Infinite Health and God Mode (F1), and Instant Interactions (Numpad 3) |

Each player's menu and HUD are local. The host must run Solo Kit to use the actions marked **HOST ONLY**. The guest can see only the information their game receives. A blank weapon label cannot confirm that a suspect is unarmed. The mod leaves the game's normal joining and compatibility checks in place.

## Controls

Shortcuts work with the menu closed. If your keyboard lacks a shortcut key, select the same action in the menu.

| Key | Action |
| --- | --- |
| Insert | Open or close Solo Kit, or check why the menu is unavailable |
| ↑ / ↓ and Enter | Navigate and select |
| F1 | Step through [Infinite Health, God Mode, and off](docs/guide.md#infinite-health-and-god-mode) |
| F2 | Switch [Infinite Ammo and Utilities](docs/guide.md#ammunition-and-utilities) on or off together |
| F3 | Switch [Remove Recoil, Remove Knockback, and No Sway](docs/guide.md#weapon-and-flashbang-controls) on or off together |
| F4 | Toggle Rapid Fire |
| F5 | Toggle ESP for NPCs, allies, health, weapon status, objectives, reports, caches, evidence, and traps within 150 m |
| F6 | Turn the [aimbot](docs/guide.md#aimbot-and-cover) on at Chest. Each further press moves the aim point on, and the press after Head turns it off. Hold the right mouse button to track a suspect in clear line of sight |
| F7 | Teleport eligible civilians to you, and first of all the civilians cuffed from the start who still need their report, such as hostages |
| F8 | Teleport uncuffed suspects to you, including downed and dead suspects |
| F9 | [Order eligible civilians and suspects to surrender](docs/guide.md#mission-controls) and make every uncuffed suspect drop their weapons |
| F10 | [Cuff every surrendered civilian](docs/guide.md#auto-arrest-and-auto-secure) |
| F11 | [Cuff every surrendered suspect](docs/guide.md#auto-arrest-and-auto-secure), including downed and dead suspects |
| Ctrl + F1 | Toggle [targeting surrendered suspects](docs/guide.md#aimbot-and-cover) for the aimbot. F1 alone steps through the health options |
| Ctrl + F2 | [Secure every loose evidence item](docs/guide.md#auto-arrest-and-auto-secure) at once. F2 alone switches the supplies |
| Home | Gather loose weapons and weapon evidence, including knives |
| End | Gather supported contraband and report points |
| Page Up | Toggle the HP and ammunition display |
| Delete | Toggle noclip |
| Page Down | Cycle the speed boost through 1.5×, 2×, 3×, and off |
| Scroll Lock | Toggle [No Flash / Toxic / Hurt FX](docs/guide.md#weapon-and-flashbang-controls) to suppress the flashbang, toxic gas, and injury screen effects |
| Numpad 3 | Toggle [Instant Interactions](docs/guide.md#instant-interactions) to finish held actions such as lockpicking, cutting a wire and reporting at once, and to apply the cuffs early |

See the [illustrated player guide](docs/guide.md) for ESP colors, cover estimates, evidence recovery, movement controls, and weapon settings.

## Update, disable, or remove

Close the game first. Keep a backup of any scripts you customized.

- **Update either installation** by replacing only `ue4ss/Mods/SoloKit/Scripts` with the new release's `SoloKit/Scripts` folder. Keep the new release folder. For a managed installation, run `python3 manage.py status` there.
- **Manual installation** users can set `SoloKit : 0` in `mods.txt` to disable the mod. To remove it, delete just the SoloKit entry and the `ue4ss/Mods/SoloKit` folder. The shared loader stays installed.
- **Linux installer** users can run the commands below from the extracted folder. The manager stops if it detects additional mods before changing the loader.

| Command | Result |
| --- | --- |
| `python3 manage.py status` | Check the Proton override and compare installed scripts with the release |
| `python3 manage.py disable` | Disable the managed loader for unmodded play |
| `python3 manage.py enable` | Re-enable the managed loader |
| `python3 manage.py remove` | Remove the managed loader and its Proton override. Keep a backup in the extracted folder |

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Insert does nothing | Fully exit and restart the game after updating the scripts. Wait until you can move, then press Insert once. If nothing appears, check the path to `main.lua`, the SoloKit entry in `mods.txt`, and the log below. |
| F1, F2, F4, F7 to F11 or Ctrl+F2 reports "Only the host can use this action", or a row shows HOST ONLY | These controls affect the mission or the local officer in singleplayer or on the co-op host. Guests cannot activate them. |
| Ctrl+F1 or Ctrl+F2 runs the plain F1 or F2 action instead | Hold **Ctrl** until the frame after the press. Solo Kit reads **Ctrl** when it handles the key, a frame later. |
| The game closes the moment your officer is hit while No Flash / Toxic / Hurt FX is on | Fixed after v1.5.0: the option switched off an injury layer that the game looks up on every hit without a check. Update the scripts. Until then, keep Scroll Lock off. |
| An auto command cuffs or secures nothing, or the game closes after one | Open `ue4ss/Mods/SoloKit/auto.log`. Its last line names the game function that ran last, and the `[SoloKit] Auto` lines in the log below show the counts. |
| The guest menu stays closed at the station | Check the message in the upper left or the latest `[SoloKit] Insert` line in the log. If you still see **Friends Only unconfirmed**, the game is running older scripts. Update the guest's PC and restart the game. |
| No HP strip or menu | Look in `ReadyOrNot/Binaries/Win64/ue4ss/UE4SS.log` for `[SoloKit] Co-op guest session ready`. Hosts should see `Public host session ready` or `Private host session ready`. Solo players should see `Singleplayer session ready`. |
| The installer finds another loader | Follow the manual steps for an existing UE4SS installation. Keep the existing `mods.txt` and DLLs. |
| The installer cannot find the game | Check the default library path, install Proton Experimental, then launch the game once with it and exit. |
| The game fails to launch | Close it and disable the mod using the method above. For a fresh manual loader installation, restore your previous Win64 files from backup if needed. |

**Compatibility** was checked in Quick Play on Steam build `27084019` using Proton Experimental and UE4SS 4.0.0. The guest menu also opened in a live co-op session. Automated tests cover the overlay, the menu and simulated public and private lobbies. Auto arrest and auto secure were confirmed in Quick Play. Instant Interactions was tried for manual arrests only, and the new keys of v1.5.0 still need a live check. Game updates can affect compatibility.
