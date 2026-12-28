# Test Solo Kit

Run the checks from the repository root with Lua 5.4 or newer and Python 3. These tests use simulated game objects. They do not launch Ready or Not or modify your game files.

```sh
for file in SoloKit/Scripts/*.lua tests/*.lua; do luac -p "$file" || exit 1; done
for file in tests/*.lua; do lua "$file" || exit 1; done
python3 -m py_compile manage.py
```

For an in-game check, follow the [installation guide](../README.md#installation). In Quick Play, check the HUD and open the menu. Press **M** with ESP off, turn through a doorway and check that the map rotates with your view. Toggle ESP with **F5** and confirm that the map stays visible. Check that changing weapons and leaving the mission restore the previous weapon settings. Press **F10** and check that civilians and suspects surrender and that the suspects' weapons drop, with one notification reporting both counts. Stand more than 150 m from an NPC or objective and check that nothing is drawn for it, then approach and check that its marker fades in from 20% opacity. Reach each pink **UNREPORTED** marker and check that the game offers a report prompt there. SWAT teammates and co-op officers should appear as lime **ALLY** skeletons, or **DOWN** when they need a revive. The session tests simulate private hosting, public lobbies, guests, replays, and changes of authority.

For the supply controls, start a solo mission with grenades and wedges. Enable **Numpad 1** and check that the reserve shows **INF**. Fire, switch weapons, turn the option off and confirm that the ammunition count decreases again. Enable **Numpad 2**, use a grenade, then place and recover a wedge. Check that the grenade is replaced and that recovering the wedge does not increase the refill target. Guests should see **HOST ONLY** for both options.

For **F3**, turn it on, then throw a flashbang at your feet, stand in toxic gas and take a hit. None of the three screen effects should appear, while the flashbang stun and sound still apply. Turn F3 off and confirm each effect returns.

For the health controls, start a solo mission. Enable **Numpad 7** and let a suspect shoot you: the hit reaction and blood still play, but the HP strip and the game's health bar stay full and a leg hit does not slow you down. Repeat with a headshot, with and without a helmet, and with several hits in the same moment. Turn the option off and confirm that health drops again. Enable **Numpad 0** and confirm that hits leave your health unchanged and produce no injury. Turn it off and take a normal hit. Die with either option on and check that the next officer starts without it. As a guest, both rows should show **HOST ONLY**.

For the aimbot, enable **F6** and hold the right mouse button toward a suspect behind a closed door or wall: the strip may report **EST. PASS** or **NO LINE OF SIGHT**, but the aim must not lock until the suspect is in clear line of sight. Then let a suspect surrender: by default the lock must release and not return; press **F11** and the aim may lock on the surrendered suspect again.

For **Numpad 3**, start a solo mission. Enable it, then hold **F** on a surrendered suspect and on a body. The cuffs should be applied within a fraction of a second after a short cuffing animation, and the suspect should count as restrained. Expect the game's own pause of about three and a half seconds afterwards, during which your officer cannot move, aim or act; the option cannot shorten it. Release **F** at once and check that a cancelled arrest still lets you arrest again. Hold **F** on a dropped weapon and check that only the holster plays faster and that the collection still needs its full hold. Lockpick a locked door, cut a trap wire with the multitool and report a casualty to TOC, and check that each completes at once with its normal scoring. Open a door with a tap and with a hold and confirm that both still behave normally. Turn the option off and confirm that the progress rings and the normal arrest time return. As a guest, the row should show **HOST ONLY**. The interaction tests simulate the hold clock, the tools, the handcuffs' arrest time, the faster arrest animation and the holster-only rule.

For **Numpad 4**, **Numpad 5** and **Numpad 6**, start a solo mission with handcuffs and some evidence on the map. Press **F10** and wait for the surrender. Press **Numpad 4**: every surrendered suspect and every downed or dead suspect should be cuffed at once, without any animation on your officer, and the notification should read `Suspects / Arrested 4 of 4` with the count of your map. Press **Numpad 5** and check the civilians the same way. Press **Numpad 6**: every loose item that the ESP marked as evidence should be secured and its marker should disappear, with a count in the notification. An active suspect who has not surrendered must stay uncuffed. Drop your handcuffs and press **Numpad 4**: the notification should report that there are no handcuffs. Check the latest `[SoloKit] Auto` lines in the log for the game step each command used. As a guest, all three rows should show **HOST ONLY**.

## Build the player ZIP

From a tagged checkout, run the following commands in the repository root. Set `tag` to the release you want to package.

```sh
tag=v1.4.0
base="SoloKit-$tag"
mkdir -p dist
git archive --format=zip --prefix="$base/" -o "dist/$base.zip" "$tag" README.md manage.py SoloKit docs
(cd dist && sha256sum "$base.zip" > SHA256SUMS)
```

The archive includes the player documentation and screenshots for offline reading. The Linux installer downloads UE4SS separately.
