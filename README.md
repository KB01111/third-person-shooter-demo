# Starfall

A third-person sci-fi expedition for Godot 4.8. Launch the project and select **Start Expedition**. Arena and Play Online retain the original shooter map.

![Lagoon market street with service robots and the city beacon](screenshots/starfall-lagoon.png)

| Ember terraces | Orchid spires |
| --- | --- |
| ![Ember from the air](screenshots/starfall-ember.png) | ![Orchid from the air](screenshots/starfall-orchid.png) |

| Outfitter | Skiff in flight |
| --- | --- |
| ![Conservatory shop](screenshots/starfall-shop.png) | ![Skiff with retracted landing gear](screenshots/starfall-flight.png) |

## Relight the star lanes

Restore one city beacon in each of Lagoon, Ember and Orchid. Each biome has its own climate and patrol. Look for the crowned Warden on Orchid. Each restored beacon increases your rifle speed and Pip's pulse damage.

- **On foot** use WASD and mouse, hold left click to fire, right click to aim, tap Space twice for a jet jump. **Q** sends out a 14 m shockwave with a five-second recharge. Destroyed sentries repair one shield segment. A depleted shield sends you back to base.
- **F** talks to nearby residents, opens market stalls and enters lit storefronts. Each profession grants one introduction cell per planet. Inside, walk up to the counter and press F to shop. Walk back to the cyan door and press F to exit.
- **1** refills shields for one cell. **2** reduces the pulse cooldown to three seconds for two cells. **3** cuts rifle cooldown by 0.04 seconds for three cells. Press F or Esc to close. Cell balances are local to each planet. Upgrades travel with you.
- **E** boards a nearby skiff. **R** recalls it to open ground. Turn with the mouse, adjust the chase view with vertical mouse movement, fly with WASD, brake with Shift and change altitude with Space and Ctrl. Base cruise is 14 m/s on the surface and 23 m/s in orbit. Landing near a glowing circle centers the skiff on the pad if there is room. Fly through rings for a boost. On foot, collect cells beneath rings to increase that planet's cruise speed.
- **Cities** appear across the landscape. Clear five sentries near base, follow the gold marker and land with E on a glowing street circle. Walk up to the star in the central plaza. Another city on the same planet works too.
- **J** enters orbit in flight. Steer toward a planet and hold W until arrival. Cyan labels mark restored biomes. J returns to your previous position. N in orbit generates the next system. N while flying on the surface skips to the next seed.
- **Esc** returns to the menu. Continue restores the current planet at base, defeated sentries, collected cells and activated beacons. New Expedition replaces that progress after confirmation. Press Enter after victory to keep exploring.

## Verification

After the editor imports the assets, run these checks from the project root.

```sh
godot --headless --fixed-fps 60 --script starfall/town_test.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/district_test.gd
godot --headless --fixed-fps 60 --script starfall/campaign_test.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/combat_test.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/smoke.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/grip_test.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/stream_test.gd -- --seed=42000
```

The district check follows 16 pedestrian routes per city across all three biomes and verifies that the population and collision layout survive streaming. The town check exercises conversations, purchases, checkpoint reload, indoor movement, biome interiors, flight speeds and rooftop clearance.

The campaign check stages close combat and advances pulse cooldowns, then drives flight, landing, walking, orbital arrival, victory, continued exploration and checkpoint loading. The shooting-range check uses the enemy AI and rifle. Run `godot --script starfall/view.gd -- --seed=42000` with a display for snapshots in the Godot user data directory.

## Original arena demo

Starfall builds on the Godot Third Person Shooter demo. The following notes refer to the upstream project and its arena controls.

Check out this demo on the asset library: https://godotengine.org/asset-library/asset/678

![Screenshot of TPS demo](screenshots/screenshot.webp)

## Godot versions

- The [`master`](https://github.com/godotengine/tps-demo) branch is compatible with the latest stable Godot version (currently 4.x).
- If you are using an older version of Godot, use the appropriate branch for your Godot version:

  - [`3.x`](https://github.com/godotengine/tps-demo/tree/3.x) branch
  for Godot 3.4.x and 3.5.x.
  - [`3.3`](https://github.com/godotengine/tps-demo/tree/3.3) branch
  for Godot 3.3.x.
  - [`3.2`](https://github.com/godotengine/tps-demo/tree/3.2) branch
  for Godot 3.2.2 or 3.2.3.
  - [`3.2.1`](https://github.com/godotengine/tps-demo/tree/3.2.1) branch
  for Godot 3.2.0 or 3.2.1.
  - [`3.1`](https://github.com/godotengine/tps-demo/tree/3.1) branch
  for Godot 3.1.x.

> **Note**
>
> The repository is big, so expect a high wait time when opening the project for
> the first time.

## Git LFS

Git LFS is no longer required for the current `master` or `3.x` branches.

You only need Git LFS if you are checking out the `3.1` or `3.2.1` branches.
Those branches have instructions for Git LFS in their README files.

## Running

You need [Godot Engine](https://godotengine.org) to run this demo project.
Download the latest stable version [from the website](https://godotengine.org/download/),
or [build it from source](https://github.com/godotengine/godot).

You can either download from the Godot Asset Library, clone this repository, or
[download a ZIP archive](https://github.com/godotengine/tps-demo/archive/master.zip).

## Controls

- Mouse or <kbd>Gamepad Right Stick</kbd>: Look around
- <kbd>W</kbd>/<kbd>A</kbd>/<kbd>S</kbd>/<kbd>D</kbd>, <kbd>Arrow keys</kbd>, <kbd>Gamepad Left Analog Stick</kbd> or <kbd>Gamepad D-Pad</kbd>: Move
- <kbd>Space</kbd>, <kbd>Gamepad A/Cross</kbd>: Jump
- <kbd>Right Mouse Button</kbd>, <kbd>Gamepad Left Trigger (L2)</kbd> (press to toggle, or hold and release): Aim
- <kbd>Left Mouse Button</kbd>, <kbd>Gamepad Right Trigger (R2)</kbd>: Shoot (only while aiming)
- <kbd>Escape</kbd>, <kbd>Gamepad Start</kbd>: Go to main menu/quit
- <kbd>F11</kbd> or <kbd>Alt + Enter</kbd>: Toggle fullscreen
- <kbd>F3</kbd>: Toggle debugging information (such as FPS counter)

## Useful links

- [Main website](https://godotengine.org)
- [Source code](https://github.com/godotengine/godot)
- [Documentation](http://docs.godotengine.org)
- [Community hub](https://godotengine.org/community)
- [Other demos](https://github.com/godotengine/godot-demo-projects)

## License

See [LICENSE.md](LICENSE.md) for details.
