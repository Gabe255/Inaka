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

## December 18 · Sakura Heights benchmark

- d79aba9 added six scheduled windows, cooler lighting and a planted café approach. The path tests cover the repositioned crate and all street interactions.
- e05a756 added a furnished Komorebi and an interactive shift board. Slide or tap to line up three pours, or use assistance. The paid order rotates between drip coffee, iced latte and mint tea. One shift earns ¥420 for one game hour. Practice is unpaid. Mint tea practice can use one homegrown mint for a take-home tea. See [counter](komorebi/inside.png) and [pour](komorebi/pour.png).
- 7e1bd92 added Golden hour and the compact sheet contract. See [day](gold/day.png), [sunset](gold/sunset.png), [rain at night](gold/wetnight.png) and [Studio](gold/studio.png). See CHARACTER_STUDIO.md for pose reuse and pending details.

Godot 4.3 isolated runs all exited zero for runner (569 checks), wardrobe, komorebi, interface, presentation, heights, daily, commerce, neighborhood_expansion, districts, home_cinema, life and street_shot. Two expected JSON errors came from the intentional corrupt-save test. No cleanup warnings appeared in this run after allowing the neighborhood mixer more teardown time. Graphical captures used GL Compatibility with software rendering. Web release loaded in touch-enabled Chromium at 844 × 390. Take a walk and opening the phone worked. The served package matched the exported SHA-256. Physical devices, Safari, real controllers, refresh persistence and sustained frame rate remain unverified in this batch.

## Stride motion preview · d593242

[Recording and source caveats](stride/README.md). The original attachment was only available as an inline image. This is a playable edit pending comparison with the original.

Godot 4.3 ran the previous 13 isolated scenes successfully (runner reported 660 checks). The new stride test initially wrote to the player analog property which the HUD replaces each update. The corrected test sends a virtual-stick touch through the HUD and passed on rerun in normal headless mode and graphical GL Compatibility mode. The graphical run observed 64 cells, four directional stops and camera tracking, collision, tree fade, virtual-stick release, simulated D-pad movement, gait phase retention, seating and interaction. Reviewed the recorded gameplay in frame sequences. A separate accelerated headless run reported two resources at exit. Normal speed and the final graphical capture exited without cleanup diagnostics. The graphical virtual display lacks V-Sync. Save recovery intentionally logs two invalid JSON fixtures.

Chromium at 844 × 390 entered Take a walk and opened the phone by touch in the Web release. Physical controllers, iOS and Android hardware remain untested. The served package and review assets matched their exported SHA-256 values.

## Moving day and returning players

Fresh Move in games begin on a skippable local train with a rainy first-evening forecast. Daichi meets the player at Minami Station and accompanies them to Sakura Heights via a fade. Fumi welcomes them by Room 102. The player can explore or enter the green door. Take a walk still bypasses story setup. [Train](moving_day/train.png) · [Station](moving_day/station.png) · [Welcome](moving_day/welcome.png) · [Free movement](moving_day/street.png)

The street now has an ivory clock, individual shortcut buttons, shorter camera lag, less look-ahead, faster starts and stops and more stable analog facing. The station forecourt and apartment have new planting and bicycle clusters. The opening uses the existing seated pose and a cropped, moving window. A continuous walk with Daichi and a dedicated seated animation remain future work.

Continue now renders uncolored legacy male defaults as Stride without rewriting the stored outfit. Old uncolored preset choices cannot be distinguished from old defaults. To retain one, choose it again in Studio. Use as my look patches only the saved appearance and a selection flag through the verified backup path. Save look is still a separate wardrobe preset. Manual slots remain untouched.

All 15 isolated Godot 4.3 scenes exited zero including moving_day, wardrobe and stride. The recovery test intentionally reads two broken JSON files. Graphical moving_day covers skipping, story handoffs, free movement and entering Room 102. Touch-enabled Chromium at 844 × 390 exercised the train, station, welcome and street. A separate browser run applied a headphone tint in title Studio, refreshed and resumed with the tint. Physical phones and gamepads remain unverified.

## University arrival · codex/campus-arrival

First playable campus areas on the neighborhood branch at 25fafc8. From Shopping Lane walk east into Community, then east past Hoshino Library. The south path returns to Community. The lantern arch enters Hall B.

- [Courtyard](campus/quad.png) — weekday mornings 8–10 with Hana, noon–1 with Mika. Study the bike basket or east bench, then use the window desk in Hall B. Show Hana the finished card and visit her at Komorebi for a callback.
- [Hall B](campus/hall.png) — weekday classes with Daichi from 8–15. Four seats, board, desk, weather windows and an exit. Existing INAKA environment pieces and cast clips. The postcard is a text memory, with no freehand drawing or dedicated pencil animation yet.
- Linux Godot 4.3 with disposable profiles. Run XDG_DATA_HOME=$(mktemp -d) godot tests/campus.tscn for 24 checks and two captures. Test checks routes and invokes interactions after positioning the actor. It also uses movement input to stand. Districts, chatter and home_cinema passed headless. Story completed with zero assertion failures under --fixed-fps 60 after a 40-second real-time test timeout. Two resources remained in use at accelerated shutdown. Web exported locally. Browser, mobile and physical controller play unverified.

### Hall B art pass
Nine isolated classroom props replace borrowed outdoor benches and library furniture. The importer uses the original OpenAI ImageGen source art_src/hall/studio.png under applicable generation terms. Run Godot 4.3 with --headless --script tools/hall_props.gd followed by --headless --import. Bottom-center anchors and footprints live in assets/world3q/world3q.json. StudioLight draws floor lighting in local time.

Rendered Linux campus run passed 28 checks, including four aisle routes. See [entry](campus/hall.png) and [seated](campus/seated.png). The test checks computed paths and places the actor at endpoints. Physical touchscreen testing remains open. The drawing action still uses the shared reach pose. The cast clip-switch test checks selection only.

### Campus and web cast verification

- The web archive check now distinguishes legacy character sheets from the animated cast. See CAST.md for the release check and scheduled visits. The schedule cache advances every 30 game minutes to handle Fumi’s 18:30 departure.
- Hall B has an original brick entrance, additive evening mask and two window postcards. Original INAKA assets by the project team (tools/hall_pixels.py and tools/campus_tiles.gd, project use, no external attribution). The courtyard shares the Heights surface atlas. Showing Hana either finished drawing makes that postcard visible on the next visit to Hall B, using the existing story flags.

### Code-drawn campus grounds
Run `python3 tools/quad_pixels.py` from the project root with Pillow installed. The script draws original INAKA artwork from coordinates, color swatches and pixel stamps with no external artwork or attribution requirements. It writes quad_path.png (32 columns × 22 rows, 32px tiles), quad_bike.png and quad_azalea.png. Each source pixel occupies 2×2 world pixels. The bicycle and bushes have separate collision footprints in world3q.json. Hall B, trees, lamps, benches, fences and the noticeboard retain their independent sprites. Check [the entrance](campus/garden.png) and [Hall B](campus/quad.png) after running tests/campus.tscn with a display and an isolated save profile.

### Hall B clock entrance
Run `python3 tools/hall_pixels.py` with Pillow 10.1+ for the original 560×284 brick façade and matching light mask. The 280×142 drawing uses the same two-pixel scale as the courtyard. HallClock.gd attaches the hands to the clock face and redraws when the local minute changes. The campus camera lifts near the entrance without changing player zoom. See [morning](campus/quad.png) and [evening](campus/quad_evening.png). Other districts retain their current architecture.
