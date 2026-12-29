# Solo Kit player guide

[Installation and controls](../README.md) · [Troubleshooting](../README.md#troubleshooting)

If you joined a public or Friends Only co-op lobby, check [guest controls](../README.md#join-a-co-op-game) first. Actions labeled **HOST ONLY** must be run by the host.

- [Mission controls](#mission-controls)
- [Reading the overlay](#reading-the-overlay)
- [Objective markers](#objective-markers)
- [Trap markers](#trap-markers)
- [Cache and evidence markers](#cache-and-evidence-markers)
- [Recovering evidence](#recovering-evidence)
- [Player HUD](#player-hud)
- [Ammunition and utilities](#ammunition-and-utilities)
- [Infinite Health and God Mode](#infinite-health-and-god-mode)
- [Instant interactions](#instant-interactions)
- [Auto arrest and auto secure](#auto-arrest-and-auto-secure)
- [Weapon and flashbang controls](#weapon-and-flashbang-controls)
- [Aimbot and cover](#aimbot-and-cover)
- [Movement](#movement)

## Mission controls

For a group surrender, stand in the open and press **F9 before F8**. Active suspects can attack immediately after teleporting. Press F7 to bring civilians over. Some NPCs may stand up again after a teleport. Let their animation finish, press F9 again, and cuff them with **F11** and **F10**.

Press **F9** to order every conscious, unrestrained civilian and suspect to surrender and to make every uncuffed suspect drop their weapons as evidence, including hidden guns and knives. The disarm also covers downed and dead suspects who are not cuffed, and it works before or after surrender and with ESP off. Civilians, officers, players and anyone already being restrained are skipped. The notification shows how many surrendered and how many armed suspects were confirmed disarmed. An **unchecked** count means some inventories could not be read.

To deal with hidden weapons, press **F9**, wait for the surrender animation, then check **F5** for **UNARMED** and use **Home** to bring loose weapons to you. F9 runs once per press. Use it again if a suspect picks up a weapon.

![Disarm All Suspects selected and UNARMED labels in Quick Play](images/disarm-suspects.png)

**F8** includes active and surrendered suspects as well as bodies that still need cuffs. It preserves their current condition and leaves anyone already cuffed or being restrained in place. Move close to a body and hold **F** when the restraint prompt appears. Bodies need extra room, so try an open area if the teleport count is low.

**F7** brings over the conscious civilians who can still stand, and first of all the civilians who are cuffed from the start of the mission and still need their report, such as hostages. They get the places in front of you. A hostage whose report the game has recorded stays where it is, and so does a body. The surrender half of **F9** still applies only to conscious, unrestrained NPCs. The disarm half also covers downed and dead suspects who are not cuffed. Try Quick Play before using commands in Commander mode because they affect the mission.

**F11** and **F10** cuff everyone who has surrendered at once, and **Ctrl+F2** secures every loose evidence item. See [Auto arrest and auto secure](#auto-arrest-and-auto-secure).

## Reading the overlay

Press **F5** to turn ESP on or off. It starts off.

- Blue skeletons identify civilians. Red skeletons identify suspects. A surrendered suspect turns yellow. A green skeleton and **LOCK** identify the current aim target.
- Lime skeletons identify allies: SWAT teammates and co-op officers. Their label reads **ALLY**, or **DOWN** when they need a revive. Downed allies stay on the overlay so you can find them.
- The top line reports the NPC's current state. **FEAR** reflects the game's afraid expression. **FAKE SURRENDER** appears while the game flags an active fake surrender. **SURRENDER** indicates the NPC has surrendered. The overlay prioritizes surrender over facial expressions.
- For suspects in **SURRENDER** or **FAKE SURRENDER**, red **ARMED** means they still carry a weapon, including a concealed gun or knife. Mint **UNARMED** means their inventory contains no weapons. Dropped weapons do not count. If the inventory is incomplete and no weapon can be confirmed, the label stays hidden. Guests only see positive **ARMED** readings because the host may omit inventory data.
- The bottom line shows distance in meters and percentage of maximum HP. The vertical bar fills from the bottom and changes from green to amber at 55% and red at 25%. A missing health reading appears as `--`.
- Skeletons sample 18 joints on the head, spine, arms, and legs every game frame. More NPCs in view can lower the frame rate. Missing joints can leave gaps. Labels shift when NPCs stand close together. A line connects each label to its NPC.
- Nothing is drawn beyond **150 meters**. Every marker, NPC or objective, fades with distance from full opacity to 20% at that limit and disappears beyond it.

![One unarmed and two armed suspects with their hands up in Quick Play](images/surrender-esp.png)

## Objective markers

Press **F5** to show objectives with the NPC overlay. Gold **MAIN** markers identify mission targets. Purple **SOFT** markers identify optional reports. Each diamond points to the target. The label gives the task or object name and distance in meters.

Pink **UNREPORTED** markers identify other objects and casualties you can report to TOC. These include people already down when you arrive and NPCs who collapse during the mission. A group with one shared interaction gets one marker. Reports linked to active objectives keep their **MAIN** or **SOFT** marker. A reportable gets a marker only while the game offers its report prompt, so a report that is switched off or withheld from you is not shown.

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

In singleplayer or as the co-op host, press **F2** to switch **Infinite Ammo and Utilities** on or off together. Both start off and affect only your officer. If your keyboard lacks the key, press **Insert**, select the row with the arrow keys and press **Enter**. Guests see **HOST ONLY**.

- **Infinite Ammo** keeps the rounds in your equipped magazine from decreasing. It refills an empty weapon and shows **INF** under **RESERVE** on the player HUD. It also works with magazine-based shotguns, breaching shotguns, launchers and Taser cartridges. Switching weapons restores the previous weapon's setting.
- **Infinite Utilities** replaces spent grenades, C2 charges and door wedges with items of the same type. It also keeps chemlights and pepper spray from running out. Turn it on while you still have the items you want to keep. It checks your inventory about every 0.15 seconds. A charge or wedge already placed in the world stays in place.

Turning **F2** off resumes normal consumption. You keep the rounds and replacement items already supplied. Both options reset on death, a change of character or a map change.

## Infinite Health and God Mode

In singleplayer or as the co-op host, press **F1** to step through **Infinite Health**, **God Mode** and off. The menu row shows **HEALTH**, **GOD** or **OFF**. Both start off and affect only your officer. They write to the officer that the host owns, so guests see **HOST ONLY**. You can also select the row in the **Insert** menu and press **Enter**.

- **Infinite Health** keeps your health from staying down while every hit still lands. Hit reactions, blood and injury feedback play as usual. Each frame the option refills your health and the limb pools that drive limping, aim and bleeding. It also turns on the health component's own unlimited flag so the count stops dropping in the first place. The HP strip and the game's health bar stay full.
- **God Mode** sets the game's own god mode flag on your officer. Damage is stopped before it is applied, so hits leave you uninjured.

Only one of the two is ever on. Stepping from one to the other returns the first one's setting first, and the next press switches the second one off. Turning **Infinite Health** off returns the unlimited flag to its previous setting, and health drops normally again. Turning **God Mode** off restores the flag. Both options reset on death, a change of character or a map change.

## Instant interactions

In singleplayer or as the co-op host, press **Numpad 3** to toggle **Instant Interactions**. It starts off, affects only your officer, and resets on death, a change of character or a map change. It moves timers on the officer, on the officer's items and on the object being used, so guests see **HOST ONLY**. If your keyboard lacks a number pad, press **Insert**, select the option with the arrow keys and press **Enter**.

With the option on, hold **F** only for a moment instead of waiting for each progress ring. Each frame the option moves the game's own progress clock for the action to its limit, or speeds up the animation the action waits for. The game then completes the action as usual, so scoring and objectives are unchanged.

- **Held prompts** such as reporting to TOC may use one hold clock on the officer. The option pushes it past the required time while **F** is held.
- **Lockpicking and the multitool** count up to the tool's operating time, including cutting a trap wire. The option finishes the count while the tool is in use.
- **Restraining a suspect or civilian** holds for the handcuffs' own arrest time, and then a paired cuffing animation runs on your officer and the target. The option shortens the hold, finishes the confirm time a body waits on, and plays both animations about ten times faster, so the cuffs are applied within a fraction of a second. The game then keeps your officer from moving, aiming and acting for about three and a half seconds while it closes the interaction on its own clock. That pause is not an animation, so the option cannot shorten it. Use [Auto arrest](#auto-arrest-and-auto-secure) to skip the whole exchange.
- **Securing evidence** keeps its normal time. The game counts that hold somewhere the option cannot reach, and it cancels the collection when you release **F** early. Use [Auto secure evidence](#auto-arrest-and-auto-secure) instead.

The game holsters your weapon before an interaction and draws it again afterwards. Only the holster plays faster while **F** is held. The evidence animations keep their pace, the draw keeps its normal speed, and neither blocks you.

Turning the option off puts the arrest time back. The game writes that time again when an arrest begins, and the option shortens it again. Handcuffs that stay out of your inventory for two seconds get their time back.

Doors keep their own controls. Tapping **F** opens a door and holding **F** pushes it slowly, so the option leaves the hold clock alone while a door is in front of you. Lockpicking that door still finishes at once because it runs on the tool. Other animations and actions with their own timers take their normal time.

## Auto arrest and auto secure

In singleplayer or as the co-op host, three commands finish the game's own arrest and evidence pickup for the whole map at once. Each runs the completion the game uses itself, without the held interaction and its animation, so your officer is never locked in place. They change nothing for NPCs that have not surrendered or for items that are not loose evidence, and guests see **HOST ONLY**.

- **F11** cuffs every surrendered suspect, and every unconscious or dead suspect who still needs cuffs. Any handcuffs in the level will do, including a teammate's, so your own loadout does not matter.
- **F10** cuffs every surrendered civilian.
- **Ctrl+F2** secures every loose item that the ESP marks as evidence, wherever it lies. Hold **Ctrl** when you press **F2**; **F2** alone switches the supplies.

Each command runs once per press and reports its count, for example `Suspects / Arrested 4 of 4`. A quick run is **F9** to make everyone surrender and drop their weapons, then **F11** and **F10** to cuff them and **Ctrl+F2** to secure the evidence. The log notes which game step accepted each command. Like the other commands, these change the mission, so try Quick Play before Commander mode.

## Weapon and flashbang controls

All toggles start off and reset on death, character replacement, map changes or leaving an eligible session. Switching weapons restores the previous weapon's original settings and applies the active options to your next supported firearm.

- **F3 · Remove Recoil / Knockback / Sway** switches three options together. *Remove Recoil* stops the firing pattern from pulling your aim upward or sideways; the weapon's spread and the game's other camera effects still apply. *Remove Knockback* stops the first-person gun model from kicking backward as you fire; incoming hits still affect your character. *No Sway* steadies the weapon at rest by disabling the first-person idle and hand-shake animations; movement, aiming input, spread, recoil and weapon kick keep their own settings.
- **F4 · Rapid Fire** halves the firing interval and refire delay. Actual cadence depends on frame timing and weapon mechanics. Semi-automatic weapons still need a trigger press for each shot. Rapid Fire writes to the weapon of the host's officer, so guests see **HOST ONLY**.
- **Scroll Lock · No Flash / Toxic / Hurt FX** suppresses the local flashbang, toxic gas and injury screen effects, including an effect that is already running when you turn it on. Stun timers, sound, damage and effects on other characters still apply. CS gas, Taser, pepper spray and stinger effects keep their own settings. The hit blur is switched off by stopping it again in the same frame, so it may show for a single frame when you are hit. On keyboards without Scroll Lock, press **Insert**, select the option and press **Enter**.

## Aimbot and cover

The aimbot starts off. It tracks an eligible suspect within 18° of your aim. It releases the lock when the suspect surrenders (unless **Ctrl+F1** is on), leaves the cone, or is no longer in a clear line of sight. It excludes SWAT and other players.

**Ctrl+F1 · Target surrendered suspects** starts off. Hold **Ctrl** when you press **F1**; **F1** alone steps through the health options. Turn the option on to keep surrendered suspects eligible for the lock, including suspects in a fake surrender. Arrested suspects are never targeted. Guests can use it too.

**F6** turns the aimbot on at the Chest aim point. Each further press moves the aim point on, through Pelvis, Left knee and Head, and the press after the last aim point turns the aimbot off. The next press starts again at Chest. The menu row shows the current aim point while the aimbot is on.

Hold the right mouse button with the aimbot on. The strip below the reticle shows the aim point, distance, wall count, and estimated shot path. It works with **F5** off. If no candidate qualifies for a lock, the strip describes the suspect closest to the reticle within the aim cone.

| Readout | Meaning | Lock |
| --- | --- | --- |
| CLEAR | No blocking surface between the camera, the muzzle and the aim point | Yes |
| EST. PASS | The loaded ammunition is estimated to cross the cover | No |
| NO LINE OF SIGHT | The muzzle is clear but the camera does not see the aim point, for example a barrel pushed through a thin wall | No |
| EST. BLOCKED | The cover exceeds the estimated penetration limit | No |
| UNKNOWN | The game did not provide a usable material or exit point | No |
| NPC IN LINE | Another character blocks the shot | No |

**WALLS** counts continuous obstructions along the path to the selected body part. Doors, glass, and props can count if they block projectiles. Touching parts count together. Complex meshes can produce an approximate count.

Solo Kit checks both directions from the weapon's bullet spawn point to estimate thickness. It uses the game's ammunition and material data, treating penetration distance as millimeters for this estimate. The game resolves the actual impact. Spread, movement, and collision geometry can change the result. Firing stays manual. The cover estimate leaves penetration and damage unchanged. A lock always needs a clear line of sight: the estimate is information only, and Solo Kit never aims through cover.

![The aim indicator shows one wall and EST. PASS through a closed door in Quick Play](images/aim-cover.png)

## Movement

**Delete** switches between walking and flying through obstacles. In noclip, **W / S** follow your view forward and backward, **A / D** move sideways, **Space** rises and **Left Ctrl** descends. These keys are fixed even if you remap the game's controls. Stay inside the mission area. The game's out-of-bounds timer still applies.

Press **Delete** again to land. Solo Kit checks for a walkable surface with enough room for your character up to 60 meters below. If the path is blocked or there is no floor, it tries your last clear landing point, then your starting position. If the game rejects the move, fly into open space and try again.

**Page Down** changes your movement speed on foot and in noclip. The game still applies equipment and stance modifiers. Both options start off and reset when you lose control of your character, change maps or leave an eligible session. You can also select **Noclip** or **Speed boost** in the **Insert** menu.

![Noclip above the gas station with a 2x speed boost](images/movement.png)
