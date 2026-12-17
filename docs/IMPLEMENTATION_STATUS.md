# Implementation status — December 16, 2026
Branch wip/neighborhood-expansion; main intentionally unchanged.
## Source implemented, awaiting Godot verification
11 locations, 3Q movement/occlusion and reused pixel props, train/bus fares and skippable carriage, safe return fare, jobs and simple matching activities, commerce, local inventory, phone hub with scripted message/feed variations, forecast, map/list, journal, location photo memories and local screenshot capture, music toggle, live Mika/Ren schedule boundaries, hidden memories, wet prints, petals, rain audio, title routing into 3Q, wardrobe return, checked save replacement.
## Not complete
Final bespoke maps and interiors, large multi-street district design, final modular sprites/portraits, seamless streamed loads, complete daily schedules and relationship events, original opening cinematic, physical animations/props and pets, apartment decorating, career/business progression, true arcade/rhythm/fishing/job minigames (currently 3-choice rounds), more phone apps, group adventures, actual detailed transit interiors, bicycles, full settings/accessibility and a signed-off web export. These are not claimed done.
## Test commands
Use isolated test data; Godot 4.3 executable needed.
```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --editor --import --quit
for test in commerce neighborhood_expansion districts life; do
  godot --headless --path . "res://tests/$test.tscn" || exit 1
done
```
Visually test photos, studio return, audio, weather and mobile/controller interactions separately. No engine test has run in the author environment.

## Environment and story pass
18 area IDs now have code layouts, including Shopping Lane, Community District, Hilltop Shrine and ramen/arcade/furniture/library interiors. Six unique pixel-grid building facades and five prop assets with manifest integration; final art matching and visual polish are not verified. Home decor is fixed-slot, six options (not a complete furniture editor). Four authored in-world cinematic sequences with camera framing, dialogue, skip, and saved completion. Claude owns character sprites/animations; this branch does not modify those assets. The opening begins on the station platform, not a complete cinematic train intro. Full NPC arcs and remaining long-term systems are still open. New home_cinema regression suite is included. See ENVIRONMENT_ART.md for asset handling.

## Sakura Heights benchmark validation after 5ff90a6

Godot 4.3 stable, GL Compatibility, disposable HOME. All five headless scenes passed (commerce, neighborhood_expansion, districts, life, home_cinema). Three previously leaked audio resources on teardown. Releasing the world and allowing mixer shutdown removed those warnings on rerun. Added focus and physics tests at all three street entrances plus Room 102 entry. See [street captures](SAKURA_HEIGHTS_MAP.md). Editor sandbox socket listener errors occurred during import/export. Web release exported with JSON manifests and loaded into the street via Continue neighborhood in isolated Chromium WebGL 2. Browser refresh persistence, mobile input, controller focus, device performance and full story flow remain unverified.
