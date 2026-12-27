# Solo Kit player guide

[Installation and controls](../README.md) · [Troubleshooting](../README.md#troubleshooting)

If you joined a public or Friends Only co-op lobby, check [guest controls](../README.md#join-a-co-op-game) first. Actions labeled **HOST ONLY** must be run by the host.

- [Mission controls](#mission-controls)
- [Minimap](#minimap)
- [Reading the overlay](#reading-the-overlay)
- [Objective markers](#objective-markers)
- [Trap markers](#trap-markers)
- [Cache and evidence markers](#cache-and-evidence-markers)
- [Recovering evidence](#recovering-evidence)
- [Player HUD](#player-hud)
- [Ammunition and utilities](#ammunition-and-utilities)
- [Weapon and flashbang controls](#weapon-and-flashbang-controls)
- [Aiming through cover](#aiming-through-cover)
- [Movement](#movement)

## Mission controls

For a group surrender, stand in the open and press **F10 before F9**. Active suspects can attack immediately after teleporting. Press F8 to bring civilians over. Some NPCs may stand up again after a teleport. Let their animation finish, press F10 again, and restrain them.

Press **F11** to make uncuffed suspects drop their weapons as evidence, including hidden guns and knives. It works before or after surrender and with ESP off. Civilians, officers, players and anyone already being restrained are skipped. The count shows how many armed suspects were confirmed disarmed. An **unchecked** count means some inventories could not be read.

To deal with hidden weapons after a surrender, press **F10**, wait for the surrender animation, then press **F11**. Check **F5** for **UNARMED** and use **Home** to bring loose weapons to you. F11 runs once per press. Use it again if a suspect picks up a weapon.

![Disarm All Suspects selected and UNARMED labels in Quick Play](images/disarm-suspects.png)

**F9** includes active and surrendered suspects as well as bodies that still need cuffs. It preserves their current condition and leaves anyone already cuffed or being restrained in place. Move close to a body and hold **F** when the restraint prompt appears. Bodies need extra room, so try an open area if the teleport count is low.

**F8** and **F10** still apply only to conscious, unrestrained NPCs. Try Quick Play before using commands in Commander mode because they affect the mission.

## Minimap

Press **M** or select **Minimap** under **Player HUD** in the Insert menu. It starts off and works independently of **F5**. Guests can use it too.

The white arrow stays in the center. The top of the map shows the direction you are looking. Each grid square spans **5 meters** and the map covers **40 × 40 meters**. Small mint dots trace your recent steps.

![Simulated minimap showing a room with two doorways, a dotted path, nearby NPCs and objectives](images/minimap.png)

*Simulated room using the minimap widgets.*

- **Squares** show nearby NPCs. Red marks suspects, yellow marks surrendered suspects, cyan marks civilians and mint marks the current aim target.
- **Diamonds** use the same colors as ESP. Gold marks main objectives, purple marks soft objectives, orange marks traps, pink marks reports, cyan marks caches and mint marks loose evidence.
- **Gray lines** estimate nearby obstacles from horizontal collision checks. Furniture can appear as a wall, and small openings can be missed. An empty space does not guarantee a clear path.

The map hides markers more than 2.25 meters above or below you. Stairs and uneven ground can affect which markers appear. Guests see the locations their game receives from the host.

## Reading the overlay

Press **F5** to turn ESP on or off. It starts off.

- Blue skeletons identify civilians. Red skeletons identify suspects. A surrendered suspect turns yellow. A green skeleton and **LOCK** identify the current aim target.
- The top line reports the NPC's current state. **FEAR** reflects the game's afraid expression. **FAKE SURRENDER** appears while the game flags an active fake surrender. **SURRENDER** indicates the NPC has surrendered. The overlay prioritizes surrender over facial expressions.
- For suspects in **SURRENDER** or **FAKE SURRENDER**, red **ARMED** means they still carry a weapon, including a concealed gun or knife. Mint **UNARMED** means their inventory contains no weapons. Dropped weapons do not count. If the inventory is incomplete and no weapon can be confirmed, the label stays hidden. Guests only see positive **ARMED** readings because the host may omit inventory data.
- The bottom line shows distance in meters and percentage of maximum HP. The vertical bar fills from the bottom and changes from green to amber at 55% and red at 25%. A missing health reading appears as `--`.
- Skeletons sample 18 joints on the head, spine, arms, and legs every game frame. More NPCs in view can lower the frame rate. Missing joints can leave gaps. Labels shift when NPCs stand close together. A line connects each label to its NPC.

![One unarmed and two armed suspects with their hands up in Quick Play](images/surrender-esp.png)

## Objective markers

Press **F5** to show objectives with the NPC overlay. Gold **MAIN** markers identify mission targets. Purple **SOFT** markers identify optional reports. Each diamond points to the target. The label gives the task or object name and distance in meters.

Pink **UNREPORTED** markers identify other objects and casualties you can report to TOC. These include people already down when you arrive and NPCs who collapse during the mission. A group with one shared interaction gets one marker. Reports linked to active objectives keep their **MAIN** or **SOFT** marker.

Aim at the target and press **F** when prompted. The marker disappears when the game records the report, including reports from your squad. Report status is independent of handcuffs. A reported suspect may still need to be restrained.

![An UNREPORTED marker below the interaction prompt in Thank You, Come Again](images/unreported.png)

The mod matches active tasks to reportable objects, tagged evidence, named suspects, active bombs, and linked doors. It checks task status every 0.35 seconds. Reported, collected, or completed targets disappear on the next scan. Nearby markers for the same task can share a label at a distance. Move closer to see them separately.

Only targets in the camera view with a known location receive markers. Map-wide tasks such as Bring Order to Chaos and Rescue All of the Civilians use the existing NPC skeletons. Custom mission scripts without a supported target link may have no marker.

## Trap markers

With **F5** on, orange **TRAP** markers show live door traps and standalone tripwires. At 25 meters or closer the second line identifies the mounting location and the trap type when known. Supported types include grenades, flashbangs, alarms, and toxic gas.

The diamond marks the device. An orange line connects the endpoints of its wire when the game exposes them. Each trap has its own marker, even when several overlap in the distance. Triggered and disarmed traps disappear. The overlay leaves disarming to the player.

![Orange trap markers and wires in A Lethal Obsession](images/trap-esp.png)

## Cache and evidence markers

With **F5** on, cyan **CACHE** markers show active weapon and ammo caches you can secure. The caches stay in place when you press Home. Mint **EVIDENCE** markers identify loose, collectible items even without a matching objective. A dropped weapon's pin and distance follow its physical mesh.

Each cache or pickup gets its own pin. Evidence tied to a task keeps the gold **MAIN** or purple **SOFT** prefix. Secured items disappear on the next scan.

A report and a cache can share the same location. After reporting the storage area, aim at the crate and hold **F** when the game prompts you to secure the cache.

![A CACHE marker on a weapon crate with the in-game prompt to secure it](images/cache-esp.png)

## Recovering evidence

Stand somewhere open. **Home** brings dropped weapons to the floor around you, including firearms, knives, other melee weapons, and supported weapon evidence pickups. It can recover a weapon below the map if the game still tracks it as collectible evidence. Held weapons, inventory items, and secured evidence stay in place.

**End** brings loose non-weapon items marked as evidence, supported contraband pickups, and contraband report points to you. For fixed locations such as the meth storage in Twisted Nerve, the report prompt moves while the original scenery stays in place. Face the prompt and press **F** to report it.

The notification counts items and interaction points moved. One objective can have several report points. Your squad may automatically secure nearby items. Use the normal interaction prompt for anything left over. If only some items moved, stand in a clearer area and try again. Items the game has already removed cannot be recovered.

![Teleport All Weapons and evidence markers for firearms and a test knife in Thank You, Come Again](images/recover-items.png)

## Player HUD

The upper-left strip starts on. **HP** shows your current and maximum health, rounded up to whole points. The bar turns amber at 55% and red at 25%. **AMMO** shows rounds ready to fire, including a chambered round. A tactical reload can bring a 30-round rifle to 31. **RESERVE** adds up the rounds left in the other magazines for the equipped weapon, including partial magazines.

Switching weapons updates both counts. An empty magazine shows `0`. Equipment without readable magazine data shows `--`. Press **Page Up** or select **Player HUD** in the menu to hide the strip.

![The upper-left HUD shows health and ammunition in Quick Play](images/player-hud.png)

## Ammunition and utilities

In singleplayer or as the co-op host, press **Numpad 1** and **Numpad 2** to toggle these options independently. Both start off and affect only your officer. If your keyboard lacks a number pad, press **Insert**, select the option with the arrow keys and press **Enter**. Guests see **HOST ONLY**.

- **Infinite Ammo** keeps the rounds in your equipped magazine from decreasing. It refills an empty weapon and shows **INF** under **RESERVE** on the player HUD. It also works with magazine-based shotguns, breaching shotguns, launchers and Taser cartridges. Switching weapons restores the previous weapon's setting.
- **Infinite Utilities** replaces spent grenades, C2 charges and door wedges with items of the same type. It also keeps chemlights and pepper spray from running out. Turn it on while you still have the items you want to keep. It checks your inventory about every 0.15 seconds. A charge or wedge already placed in the world stays in place.

Turning either option off resumes normal consumption. You keep the rounds and replacement items already supplied. Both options reset on death, a change of character or a map change.

## Weapon and flashbang controls

All five toggles start off. They work independently and reset on death, character replacement, map changes or leaving an eligible session. Switching weapons restores the previous weapon's original settings and applies the active options to your next supported firearm.

- **F1 · Remove Recoil** stops the firing pattern from pulling your aim upward or sideways. The weapon's spread and the game's other camera effects still apply.
- **F2 · Remove Knockback** stops the first-person gun model from kicking backward as you fire. Incoming hits still affect your character.
- **F3 · No Flash Effect** suppresses the local flashbang screen effects. The stun timer, sound and effects on other characters still apply.
- **F4 · Rapid Fire** halves the firing interval and refire delay. Actual cadence depends on frame timing and weapon mechanics. Semi-automatic weapons still need a trigger press for each shot.
- **Scroll Lock · No Sway** steadies the weapon at rest by disabling the first-person idle and hand-shake animations. Movement, aiming input, spread, recoil and weapon kick keep their own settings. On keyboards without Scroll Lock, press **Insert**, select **No Sway** and press **Enter**.

## Aiming through cover

The aimbot starts off and defaults to Chest. It tracks an eligible suspect within 18° of your aim. It releases the lock when the suspect surrenders, leaves the cone, or the shot path no longer qualifies. It excludes SWAT and other players.

Turn on **F6** and hold the right mouse button. The strip below the reticle shows your **F7** aim point, distance, wall count, and estimated shot path. It works with **F5** off. If no candidate qualifies for a lock, the strip describes the suspect closest to the reticle within the aim cone.

| Readout | Meaning | Lock |
| --- | --- | --- |
| CLEAR | No blocking surface detected | Yes |
| EST. PASS | The loaded ammunition is estimated to cross the cover | Yes |
| EST. BLOCKED | The cover exceeds the estimated penetration limit | No |
| UNKNOWN | The game did not provide a usable material or exit point | No |
| NPC IN LINE | Another character blocks the shot | No |

**WALLS** counts continuous obstructions along the path to the selected body part. Doors, glass, and props can count if they block projectiles. Touching parts count together. Complex meshes can produce an approximate count.

Solo Kit checks both directions from the weapon's bullet spawn point to estimate thickness. It uses the game's ammunition and material data, treating penetration distance as millimeters for this estimate. The game resolves the actual impact. Spread, movement, and collision geometry can change the result. Firing stays manual. The cover estimate leaves penetration and damage unchanged.

![The aim indicator shows one wall and EST. PASS through a closed door in Quick Play](images/aim-cover.png)

## Movement

**Delete** switches between walking and flying through obstacles. In noclip, **W / S** follow your view forward and backward, **A / D** move sideways, **Space** rises and **Left Ctrl** descends. These keys are fixed even if you remap the game's controls. Stay inside the mission area. The game's out-of-bounds timer still applies.

Press **Delete** again to land. Solo Kit checks for a walkable surface with enough room for your character up to 60 meters below. If the path is blocked or there is no floor, it tries your last clear landing point, then your starting position. If the game rejects the move, fly into open space and try again.

**Page Down** changes your movement speed on foot and in noclip. The game still applies equipment and stance modifiers. Both options start off and reset when you lose control of your character, change maps or leave an eligible session. You can also select **Noclip** or **Speed boost** in the **Insert** menu.

![Noclip above the gas station with a 2x speed boost](images/movement.png)
