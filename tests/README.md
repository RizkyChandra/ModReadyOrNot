# Test Solo Kit

Run the checks from the repository root with Lua 5.4 or newer and Python 3. These tests use simulated game objects. They do not launch Ready or Not or modify your game files.

```sh
for file in SoloKit/Scripts/*.lua tests/*.lua; do luac -p "$file" || exit 1; done
for file in tests/*.lua; do lua "$file" || exit 1; done
python3 -m py_compile manage.py
```

For an in-game check, follow the [installation guide](../README.md#installation). In Quick Play, check the HUD and open the menu. Press **M** with ESP off, turn through a doorway and check that the map rotates with your view. Toggle ESP with **F5** and confirm that the map stays visible. Check that changing weapons and leaving the mission restore the previous weapon settings. The session tests simulate private hosting, public lobbies, guests, replays, and changes of authority.

For the supply controls, start a solo mission with grenades and wedges. Enable **Numpad 1** and check that the reserve shows **INF**. Fire, switch weapons, turn the option off and confirm that the ammunition count decreases again. Enable **Numpad 2**, use a grenade, then place and recover a wedge. Check that the grenade is replaced and that recovering the wedge does not increase the refill target. Guests should see **HOST ONLY** for both options.

## Build the player ZIP

From a tagged checkout, run the following commands in the repository root. Set `tag` to the release you want to package.

```sh
tag=v1.3.0
base="SoloKit-$tag"
mkdir -p dist
git archive --format=zip --prefix="$base/" -o "dist/$base.zip" "$tag" README.md manage.py SoloKit docs
(cd dist && sha256sum "$base.zip" > SHA256SUMS)
```

The archive includes the player documentation and screenshots for offline reading. The Linux installer downloads UE4SS separately.
