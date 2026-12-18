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

## Camera, menus and neighborhood conversations

Outdoor framing defaults to 1.75× and keeps existing saved zoom choices. Change it between 1× and 2.5× with the on-screen buttons, keyboard +/−, mouse wheel or right/left stick clicks. Indoors retains room framing. Menu, Esc, F10 and Start open pause during ordinary walking. Save explicitly before closing the tab. Relaxed time gives each game hour 90 real seconds. Dialogue suspends the clock and restores the preceding pause state. Fumi remembers a windowsill preference through the usual save flags. Portraits use crops from the repository sheets.

[Title](presentation/title.png) · [Street](presentation/walk.png) · [Conversation](presentation/talk.png) · [Reply](presentation/reply.png) · [Pause](presentation/pause.png)

Design references include the slow daily routines in [Japanese Rural Life Adventure](https://apps.apple.com/us/app/japanese-rural-life-adventure/id1634749545) and the choice to wander in [A Short Hike](https://www.ashorthike.com/). The street shortcut lets new players explore immediately. Reading and choosing a reply take no game time.

Run tests/presentation.tscn with Godot 4.3 and an empty isolated HOME and XDG_DATA_HOME. With a graphical display the test also writes PNGs to user://. This passed along with commerce, neighborhood_expansion, districts, life and home_cinema. Chromium WebGL reached the updated street via Explore the street. Physical controllers, iOS/Android, browser save persistence and every menu layout still need device checks.

## Sakura Heights and interface checkpoint

See [current handoff and verification](CLAUDE_HANDOFF.md) and [street asset manifest](SAKURA_HEIGHTS_MAP.md). These notes supersede earlier street dimensions, camera defaults, HUD and photo limits. The current build is a private playtest. Sprite redesign is pending.

## M1 wardrobe benchmark · 43af2ec

Godot 4.3 import and Web export completed. Run `XDG_DATA_HOME=$(mktemp -d) godot --headless res://tests/wardrobe.tscn` from the project root after import. Omit --headless for three captures. The test exercises invalid metadata, compatible outfits, reload, shared pivots and frames in four directions, and editing a saved Hana sheet. Runner passed 470 assertions including intentional malformed JSON fixtures that log parse errors. The ten prior isolated regression scenes also exited zero. Chromium touch emulation at 844 × 390 exercised Studio entry, zoom and the street comparison. Real devices and gamepads remain unverified. M1 remains open for sprite review, finer clothing masks and device testing.
