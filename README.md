# London: Street Culture

![Title screen](docs/title.jpg)

An open-world BMX street game set in a compressed central London. Godot 4.7, built for a MacBook Air M2 and a
DualSense controller. A keyboard works too.

![Golden hour by the river](docs/golden.jpg)
![Rain at night](docs/night.jpg)

## Play

Open `project.godot` in Godot 4.7 or later and press Play, or run:

    godot --path .

The first start imports the assets and takes a few minutes.

## Controls

| DualSense | Keyboard | Action |
|---|---|---|
| Left stick | A D, W S | Steer and lean |
| Cross | W | Pedal |
| L3 | Ctrl | Sprint |
| Square, Circle | Space, F | Rear brake, front brake |
| Right stick down, then flick up | Down, then Up | Bunny hop |
| Right stick a little down or up | Down or Up | Manual, nose manual |
| Right stick sideways in the air | Left, Right | Barspin. With L2 held: tailwhip. With R2 held: tabletop |
| L1, R1 | Q, E | Rotate. Both with the left stick: flip |
| Triangle | T | Get off and on the bike |
| R3 | C | Camera |
| D-pad up, down | 1, R | Set a marker, return to it |
| D-pad left, right | [ ] | Previous and next challenge |
| Create | V | Replay |
| Touchpad | M | Map |
| Options | Esc | Menu: weather, workshop, clothes, photo mode, assistance, controls |

To grind, hop onto a rail or a ledge and hold the line. The right stick changes the grind.

## Assets

The Blender scripts in `tools/blender` build the models, and `assets/blend` holds the editable files.
[CREDITS.md](CREDITS.md) lists every external source and licence.

## Tests

    godot --headless --fixed-fps 60 --path . -s scripts/test_ride.gd      # riding physics
    godot --headless --fixed-fps 60 --path . -s scripts/test_crash.gd     # ragdoll
    godot --path . -- shots shots golden flow                             # every screen, with controller events
