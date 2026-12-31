# Third Person Shooter Demo

Third person shooter demo made using [Godot Engine](https://godotengine.org).

## Starfall expeditions

Select **Starfall / Explore** for a solo expedition. Clear five sentries on foot
and fly the skiff across continuously generated terrain. **Arena** and **Play Online**
use the original map.

- Press **E** near the skiff to board. Fly with **WASD**, steer with the mouse,
  and use **Space** and **Ctrl** to climb and descend.
- Fly through the illuminated rings for a 2.5-second boost. Press **E** over
  a flat clearing to land. Collect the cell beneath each ring on foot.
  Each of the first eight cells adds 5% of the original cruise speed.
- Terrain streams around the pilot. Collected cells stay collected when you
  return to a location during the same expedition. Press **N** in flight to
  generate the next world. Leaving resets the encounter and upgrades.
- Use **Esc** to return to the menu. To revisit terrain from a particular
  seed, launch with `godot -- --seed=42000` and select Starfall.

After importing the project, run the gameplay, grip and streaming checks.

```sh
godot --headless --fixed-fps 60 --script starfall/smoke.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/grip_test.gd -- --seed=42000
godot --headless --fixed-fps 60 --script starfall/stream_test.gd -- --seed=42000
```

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
