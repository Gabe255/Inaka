# Sakura Heights art benchmark
Playable 2560 × 1000 world extent, 32 px tile grid, orthogonal three-quarter view. Reference: current repository player_m sheet, 96 × 96 cells, pivot (48,92), approximately 85 px visible standing sprite. Doors around 100 px tall; no character asset changes.
New original indexed-color PNGs: sakura_apartment, sakura_cafe, sakura_danbini, sakura_house, their separate additive light masks and sakura_tiles atlas. Muted charcoal/wood/slate tones, individual balconies, ventilation, storefront stock, curtains, pixel lettering, textured pavement, no gradients or smooth vector art. Existing door coordinates, collision footprints and saves preserved. Garden pockets and south shopping path added. This is a first benchmark, not a claim of final art matching. Only street uses the new atlas; remaining districts retain their existing art pending visual approval. Verify screenshot at native camera zoom with Claude's final sprite sheet, plus controller and touch routes.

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

Run res://tests/street_capture.tscn graphically with a disposable XDG_DATA_HOME after import. It writes four PNGs to user:// and changes the clock and active game state. The captures use the actual Street3Q scene, default male player and live schedules.

[Day](heights/day.png) · [Sunset](heights/sunset.png) · [Night](heights/night.png) · [Rain](heights/rain.png)

Known limitations include matching shop rooflines, repeated houses, sparse road detail and a HUD that can overlap rooftop signs. Lights use a shared dusk fade. Rain and seasons still use the existing systems. No mobile or physical controller validation yet.
