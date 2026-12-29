# Test Solo Kit

Run the checks from the repository root with Lua 5.4 or newer and Python 3. These tests use simulated game objects. They do not launch Ready or Not or modify your game files.

```sh
for file in SoloKit/Scripts/*.lua tests/*.lua; do luac -p "$file" || exit 1; done
for file in tests/*.lua; do lua "$file" || exit 1; done
python3 -m py_compile manage.py
```

For an in-game check, follow the [installation guide](../README.md#installation). In Quick Play, check the HUD and open the menu: it lists twenty rows in four groups, and F1 and F2 appear twice, the second time as **CTRL+F1** and **CTRL+F2**. Toggle ESP with **F5**. Check that changing weapons and leaving the mission restore the previous weapon settings. Press **F9** and check that civilians and suspects surrender and that the suspects' weapons drop, with one notification reporting both counts. Stand more than 150 m from an NPC or objective and check that nothing is drawn for it, then approach and check that its marker fades in from 20% opacity. On a map with hostages, press **F7**: the civilians cuffed from the start who still need their report come along and get the places in front of you, and a hostage you have reported stays where it is. Reach each pink **UNREPORTED** marker and check that the game offers a report prompt there. SWAT teammates and co-op officers should appear as lime **ALLY** skeletons, or **DOWN** when they need a revive. The session tests simulate private hosting, public lobbies, guests, replays, and changes of authority.

For the supply controls, start a solo mission with grenades and wedges. Press **F2**: the reserve shows **INF** and both supplies are on. Fire, switch weapons, press F2 again and confirm that the ammunition count decreases again. With F2 on, use a grenade, then place and recover a wedge. Check that the grenade is replaced and that recovering the wedge does not increase the refill target. Guests should see **HOST ONLY** on the F2 row.

For **F3**, fire a few bursts: the firing pattern must not pull your aim, the gun model must not kick and the weapon must rest without idle sway. Press F3 again and confirm that all three return. Press **F4** and check the fire interval. For **Scroll Lock**, turn it on, then throw a flashbang at your feet, stand in toxic gas and take a hit. None of the three screen effects should appear, while the flashbang stun and sound still apply; the blur of a hit may show for a single frame. Take several more hits and check that the game keeps running: v1.5.0 and earlier closed on the first hit with this option on. Turn it off and confirm each effect returns.

For the health controls, start a solo mission. Press **F1**: the row shows **HEALTH**. Let a suspect shoot you: the hit reaction and blood still play, but the HP strip and the game's health bar stay full and a leg hit does not slow you down. Repeat with a headshot, with and without a helmet, and with several hits in the same moment. Press F1 again: the row shows **GOD**, and hits leave your health unchanged and produce no injury. Press F1 a third time: the row shows **OFF**, and a hit drops your health again. Die with either option on and check that the next officer starts with **OFF**. Hold **Ctrl** and press **F1**: only the surrendered-suspect option of the aimbot may change, never the health options. As a guest, the F1 row should show **HOST ONLY**.

For the aimbot, press **F6**: it turns on at Chest and the row shows **CHEST**. Hold the right mouse button toward a suspect behind a closed door or wall: the strip may report **EST. PASS** or **NO LINE OF SIGHT**, but the aim must not lock until the suspect is in clear line of sight. Press F6 again three times: the row shows **PELVIS**, **LEFT KNEE** and **HEAD**, and the aim point moves with it. Press F6 once more: the row shows **OFF**. Press F6 again: it starts at Chest. Then let a suspect surrender: by default the lock must release and not return; hold **Ctrl** and press **F1**, and the aim may lock on the surrendered suspect again.

For **Numpad 3**, start a solo mission. Enable it, then hold **F** on a surrendered suspect and on a body. The cuffs should be applied within a fraction of a second after a short cuffing animation, and the suspect should count as restrained. Expect the game's own pause of about three and a half seconds afterwards, during which your officer cannot move, aim or act; the option cannot shorten it. Release **F** at once and check that a cancelled arrest still lets you arrest again. Hold **F** on a dropped weapon and check that only the holster plays faster and that the collection still needs its full hold. Lockpick a locked door, cut a trap wire with the multitool and report a casualty to TOC, and check that each completes at once with its normal scoring. Open a door with a tap and with a hold and confirm that both still behave normally. Turn the option off and confirm that the progress rings and the normal arrest time return. As a guest, the row should show **HOST ONLY**. The interaction tests simulate the hold clock, the tools, the handcuffs' arrest time, the faster arrest animation and the holster-only rule.

For **F11**, **F10** and **Ctrl+F2**, start a solo mission with handcuffs and some evidence on the map. Press **F9** and wait for the surrender. Press **F11**: every surrendered suspect and every downed or dead suspect should be cuffed at once, without any animation on your officer, and the notification should read `Suspects / Arrested 4 of 4` with the count of your map. Press **F10** and check the civilians the same way. Hold **Ctrl** and press **F2**: every loose item that the ESP marked as evidence should be secured and its marker should disappear, with a count in the notification, and the supplies must stay as they were. An active suspect who has not surrendered must stay uncuffed. Take a loadout without handcuffs and press F11 again: the suspects should still be cuffed, from a teammate's pair. Check the latest `[SoloKit] Auto` lines in the log for the game step each command used. If the game closes during a command, the last line of `SoloKit/auto.log` in the Mods folder names the game function that ran last. As a guest, all three rows should show **HOST ONLY**.

## Build the player ZIP

From a tagged checkout, run the following commands in the repository root. Set `tag` to the release you want to package.

```sh
tag=v1.5.0
base="SoloKit-$tag"
mkdir -p dist
git archive --format=zip --prefix="$base/" -o "dist/$base.zip" "$tag" README.md manage.py SoloKit docs
(cd dist && sha256sum "$base.zip" > SHA256SUMS)
```

The archive includes the player documentation and screenshots for offline reading. The Linux installer downloads UE4SS separately.
