# Neighborhood expansion (development branch)
Extends existing Street3Q rather than replacing the game. Adds café, Dan-Bini and Hoshino Park, entry/return locations, café hours, interior collision footprints, park paths and seating, cast interactions, tap-to-approach interactions and transition input locking. Existing original 32px atlas and props are reused; shop fixtures are temporary, not final art. Purchases, wallet and consumable inventory now implemented; complete NPC scheduler not added. Park reuses the street rain particle setup. Godot executable unavailable in author environment, so engine validation is pending.
Run Godot import, then open scenes/Street3Q.tscn. Verify entrance at café x1289 and Dan-Bini x1846, park entrance x2490; each return; room102 unchanged. Set clock to 10 and 22 for café hours, confirm Mika at night. Verify touch distant interaction, cancel by movement, repeated transitions, and no overlapping colliders. Updated street_shot to test Daichi outside; added tests/neighborhood_expansion.tscn for doors, café opening hours, indoor NPCs, park tiles, rain setup and invalid saved areas. Run with a dedicated test profile to avoid overwriting real slot 0; the existing transition code saves slot 0. Tests have not been executed. Do not merge until tested.

## Commerce update
Starting wallet ¥2500 (fictional), 12 item definitions, seasonal café menu and weather-season/time-based vending selections. Buy one item at a time, prices visible, reject insufficient funds/full stacks, use food/drinks from Bag (I / controller X or HUD button). Shop modal pauses clock when enabled. Uses existing save flags to preserve old schema; unknown inventory IDs remain untouched. Purchase/consumption autosaves through existing Save service. No jobs/income yet, no actual currency. Interior props are temporary. 

Tests (Linux/macOS shell; use an isolated profile, never your real saves):
```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/commerce.tscn
godot --headless --path . res://tests/neighborhood_expansion.tscn
```
Engine tests not run here. Existing save service still needs review for filesystem rename failures. Do not treat source review as runtime validation.
