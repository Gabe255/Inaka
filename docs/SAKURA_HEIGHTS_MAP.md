# Sakura Heights art benchmark
The current street spans 3840 × 2560 world pixels from (−640, −960) on a 32 px grid. Heights.gd contains the doors, arrival points, paths and prop placement. Footpaths.gd builds routing from the same walls used by the physics engine. Check the [overview](heights/overview.png), [pond](heights/pond.png) and [garden walk](heights/morning.png).

The earlier 2560 × 1000 layout and sakura_* artwork are historical references. Keep the other districts intact pending review.

## Street benchmark after 5ff90a6

The active street now uses the heights sprites. Prior PNGs remain available. No separate final reference was available. In assets/characters/sheets/player_m.png the first 96×96 cell has nontransparent bounds [31,65) × [6,92). At pivot (48,92) the standing figure is 86 px tall. Door panels are 130 px (1.51×). The architecture uses two world pixels per drawn pixel and the actor retains native detail. Compare again with the final sheet before extending this direction.

### Asset manifest

All entries below are original INAKA project art by Codex drawn from scratch in tools/heights.py. No third-party art or attribution requirements. Project rights apply. Lettering uses Pillow's bundled default font. Regenerate from the root with Python and Pillow 10.1+ using `python tools/heights.py`. PNGs under assets/world3q use nearest integer enlargement. world3q.json records bottom-center origins through sizes, relative collision footprints and entry offsets. The street uses the existing sakura_tiles atlas.

| Files | Placement |
| --- | --- |
| heights_flats.png, heights_flats_lit.png | Balcony laundry and Room 102, door x 583 |
| heights_tea.png, heights_tea_lit.png | Café tables and hanging lights, x 1289 |
| heights_mart.png, heights_mart_lit.png | Dan-Bini shelves, x 1846 |
| heights_mori.png, heights_mori_lit.png | Residential bookends, mirrored east |
| heights_garden.png | Rear walls and foliage behind the street collision boundary |
| heights_cherry.png | Southern walk, trunk collision and canopy fade |

### Godot 4.3 captures

Run res://tests/street_capture.tscn graphically with a disposable XDG_DATA_HOME after import. It writes seven PNGs to user:// and changes the clock and active game state. The captures use the actual Street3Q scene, default male player and live schedules.

[Day](heights/day.png) · [Sunset](heights/sunset.png) · [Night](heights/night.png) · [Rain](heights/rain.png)

Known limitations include matching shop rooflines, repeated houses, sparse road detail and a HUD that can overlap rooftop signs. Lights use a shared dusk fade. Rain and seasons still use the existing systems. No mobile or physical controller validation yet.

## New asset sources

| Files | Creator and license | Reproduction and attribution |
| --- | --- | --- |
| assets/world3q/lane_*.png and heights_*.png | Original INAKA project art | tools/lanes.py and tools/heights.py, no third-party attribution |
| assets/ui/pocket_*.png | Original INAKA project art | tools/pocket.py, no third-party attribution |
| assets/fonts/jersey10-Jersey10-Regular.ttf | The Soft Type Project Authors, SIL OFL 1.1 | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/jersey10), unmodified, distribute jersey10-OFL.txt |
| assets/fonts/mplusrounded1c-MPLUSRounded1c-Medium.ttf | The Rounded M+ Project Authors, SIL OFL 1.1 | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/mplusrounded1c), unmodified, distribute mplusrounded1c-OFL.txt |

The lane atlas uses eight columns and ten rows. The first six rows cover grass, two paving colors, asphalt, gravel and flowering grass. The final four encode sixteen grass-edge masks for each path family. Footprints and light masks are recorded in assets/world3q/world3q.json.
