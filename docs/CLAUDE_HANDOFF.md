# INAKA · Continue from Sakura Heights

Claude, work in Gabe255/inaka on `wip/neighborhood-expansion`. Fetch the current tip and inspect local changes before editing. Use Godot 4.3 with GL Compatibility. Keep main stable, builds private, and saves, story flags, character originals and all district links intact. Read `docs/MASTER_PROMPT.md`, `docs/IMPLEMENTATION_STATUS.md`, `docs/CHARACTER_STUDIO.md` and the latest screenshots.

The director wants a cozy Japanese neighborhood with deliberate, readable pixel art. Prioritize the single male benchmark and its motion in Sakura Heights. Keep reports short and show real gameplay.

## Work already in the branch

- `55cd1f3` added Sakura Heights paths and collision routing. `Heights.gd` is the authority for doors and arrivals. The district spans 3840 × 2560.
- `6375fd0` added the original seasonal street sprites, tile edges and lighting. `90f7e84` added the illustrated HUD, analog movement, pinch zoom and tile checks.
- `0e1d118` added the koi pond, balcony and café details, three plantable pots, rain growth, a bouquet for Room 102 and actor layer sorting. It also introduced Jersey 10 for display text and M PLUS Rounded 1c for reading.
- The UI pass adds the illustrated phone, conversation bubbles, pause menu, focus restoration, contextual prompts and reduced-motion-aware transitions. See scripts/ui/Pocket.gd, StreetHUD.gd, Porch.gd, Conversation.gd and FrontDoor.gd. Run tools/pocket.py, tools/heights.py and tools/lanes.py from the root to reproduce the new art. Check git diff before keeping regenerated assets.

## Current checkpoint · Golden hour

Claude, continue from 7e1bd92 or newer. Read MASTER_PROMPT and VISUAL_REFERENCES in full. The latest director board calls for yellow headphones, messy black hair, sleepy eyes, a black hoodie, white shirt, olive cargos, sneakers, backpack and watch. Inspect [day](gold/day.png), [wet night](gold/wetnight.png) and [tinted Studio comparison](gold/studio.png). Start with a fresh Take a walk or choose You · Golden hour in Studio. Preserve the original cast sheets and all appearance IDs.

Work on the opposing arm swing, wristwatch, dedicated blinking and reaching artwork before expanding the cast. Keep the 64 × 96 atlas at (32,92) and preserve both accent masks. See CHARACTER_STUDIO.md for rebuild instructions. Check hands and seated feet at the Komorebi tables. Use the director's garden, river and shrine references for path legibility and warm nighttime lighting. Retain INAKA's original street layout.

d79aba9 added individually lit windows, planted paths and a cooler. e05a756 added the café interior and hands-on drinks. Run tests/komorebi.tscn alongside the other 12 scenes. See IMPLEMENTATION_STATUS.md for the latest verification.

## Remaining gameplay work

The café job still needs interactive drink preparation with pouring, guided play and duplicate reward protection. Pika needs live framing, filters and review. Keep existing Hibi photos intact. Test real phones and physical controllers before claiming compatibility. Do not roll out this map style to other districts until reviewed.

## Verification

Run each scene with a separate empty XDG_DATA_HOME and XDG_CONFIG_HOME. Use the graphical renderer for screenshots and interface layout checks. Record new results and commit IDs here before handing work back.

### Earlier UI checkpoint

`0b3fe8c` contains the UI work, gallery pagination and screenshots. `8e835f1` defers title navigation to fix a scene-tree error observed during a touchscreen test. The Pika shortcut currently opens Hibi and its shutter button. Multiple shots in the same location now have distinct filenames, and a failed capture creates no new memory.

All ten isolated Godot 4.3 scenes exited zero with no script errors or resource-cleanup warnings in this run. They were commerce, neighborhood_expansion, districts, life, home_cinema, presentation, heights, daily, interface and street_shot. The graphical interface run additionally checked panel bounds, focus, back navigation and two distinct saved photos. Headless dummy font heights differ, so the bounds assertions run only with a display. The exported Web build entered Sakura Heights in Chromium at desktop size and opened the phone by touch at 844 × 390 in mobile emulation. After the navigation fix, presentation and the mobile test were rerun successfully. Safari, physical devices, browser refresh persistence and sustained frame rate remain unverified.

See [day](heights/day.png), [night](heights/night.png), [pond](heights/pond.png), [phone](presentation/phone.png), [pause](presentation/pause.png) and [album](presentation/album.png). Keep this file current at each development checkpoint.

### Studio update · 43af2ec

Claude, continue from this commit or newer. Read the current HD contract in [Character Studio](CHARACTER_STUDIO.md). Street and Weekend now share compatible HD clothing, and the On street button shows Fumi for scale. Applying an outfit to a saved fixed sheet uses that character’s layered identity. The old no-legs mask cropped hands when removing the hoodie. TeeMask.gdshader now clips lower for the short-sleeved pose. Review sitting and side motion before expanding wardrobes. Preserve the originals and use the director’s next sheet as an alternate. See IMPLEMENTATION_STATUS.md for tests. No cast redraw or new district work has been done in this pass.

## Latest motion pass · d593242

Claude, read [Stride](stride/README.md) and watch the 16-second Godot recording before changing the male art. Fresh starts use You · Stride. Saved appearances, Golden hour, and the earlier cast remain available. The 64-frame preview uses an ImageGen edit of the inline reference and has been checked in Sakura Heights. The raw file was unavailable. Once supplied, archive the original separately, compare both sets of poses, inspect touching silhouettes and report unusable frames. Keep the shared pivot, tint layers, contact timing and older sit and interact fallback. Check front earcup visibility, profile backpack, arm swing and foot slide. Do not claim the original has been extracted or approved. Run tests/stride.tscn and the other 13 suites in isolated profiles. Keep other characters untouched until this one passes art review.

## Moving day

Claude, check the latest branch and docs/moving_day. Focus art work on a natural profile seat for Stride, matching its compact silhouette, with legs hanging over the bench front. Keep yellow earcups, olive trousers and backpack. Compare against the 64 × 96 movement frames, preserve the foot anchor and both tint masks. The current opening uses Golden hour for sitting. Review profile walk contacts before drawing new cast members. Preserve the normal save path and the actor’s outfit. Use isolated Godot 4.3 tests, including moving_day, wardrobe, stride and heights. The director wants cohesive artwork across the playable street, HUD and train.

## Current direction · Devices in Room 102

Use the latest branch tip. The white backpack, navy hoodie and denim sheet from 781523c now appear in normal gameplay. Keep Studio selections intact. Check [the street](digital/street.png) and [the desk](digital/desk.png) before changing character scale. The next art pass needs to bring the older room furniture up to the level of the writing desk.

Read [device implementation notes](DIGITAL.md) and run tests/digital.tscn. Preserve the shared save record and offline-only navigation. Test the desk, phone, parcel, then the apartment door. Expand the three games to six distinct experiences before building out the catalog. Keep ECLIPSE optional. The director excluded Lost Signal and smart glasses. Avoid advertising any game, video or music without actual playable content.

## Playtest follow-up · Walking home

The director prefers a relaxed stride and the parcel's warm amber, cream highlights and dark plum outlines. Player walking speed is now 88 world pixels per second. Keep the 118 stride reference for distance-based animation, the 200 jog and original NPC pace. From Minami Station, head right toward Sakura Heights. Tap the amber Room 102 shortcut or open Michi and choose Walk home. Steering cancels the route. Run tests/home_route.tscn in an isolated profile. The original story is a separate legacy mode. Move in starts the current rainy opening on a fresh profile.

## Current handoff · Room 102 and offline media

Work from the latest development branch. Read ROOM_102.md and inspect its screenshots. Preserve the indoor grid, save recovery, quick exit and replay protections. Tests now include real off-map recovery, every interior door, a Daichi visit, six game wins, a review, an AYO purchase, a shared photo and a replay that restores progress. Keep future playtests isolated. The director requested holding the web upload until the full specification is ready. Do not deploy a partial build.

Next, verify real iOS and Android interactions, improve the remaining older environments with the approved parcel palette, and develop the media, animation, social and career systems in stages. Keep platform-specific UI distinct and additions functional. The full roadmap remains open.

## Indoor softlock · fixed by Claude

Cause: full-screen ColorRect backdrops in world space (Room 102 `dark`, the shop and interior `bg`, river/coast waves) kept Godot's default mouse filter (STOP). On touch and mouse, every tap hit them before `_unhandled_input`, so the Room 102 introduction could not be advanced and the joystick, tap-to-walk and A button did nothing in any interior. Keyboard and controller were unaffected, which is why earlier suites passed.

Fix: those rects use MOUSE_FILTER_IGNORE, and `build()` now calls `_world_ignores_taps()`, which sets IGNORE on every world-space Control outside a CanvasLayer, so new scenery can't bring it back.

Regression tests: `tests/opening_flow.tscn` (title-to-Room-102 opening, interact only) and `tests/interiors_flow.tscn` (enter, move, exit and re-enter all seven interiors, save and continue inside Room 102). Run both with `TOUCH=1` for touch input and without it for keyboard. The touch opening run failed before the fix and passes after. All 19 scene suites and the unit runner (759 passed) pass.

## Ambient speech bubbles · Claude

`scripts/world3q/Chatter.gd` (added in `build()`) shows short lines above nearby NPCs: per-person lines by context (morning, day, evening, night, rain), resident fallbacks, and paired exchanges when two neighbours stand together. Ranges, cooldowns (5 s global, 18–34 s per person) and repeat avoidance are constants at the top. Bubbles ignore input, fade on their own and never set `busy`. `suppressed()` hides all bubbles and blocks new ones during dialogue, cinematics, journeys, transitions, menus/phone, photo mode and activities, so ambient chatter never interrupts a conversation. Test: `tests/chatter.tscn`.

## Story director, Season 1, routines, themes, cast restyle (Claude)
- `scripts/world3q/Director.gd`: cinematic sequencer (camera pan/zoom/focus, captions, phone close-ups with `assets/sfx/notify.wav`, music cues incl. silence, light, rain, fireworks, photos, montage of the player's photos, letters, walking, emotes). Skipping still applies every save-changing step.
- `scripts/world3q/Story.gd`: Season 1, 12 episodes / 31 beats, gated by area, hour, days since the last episode, at most 2 beats a day. Fumi's passing (Ep 11) is canonical. `Story.traces()` adds places that remember (porch, window seat, river steps, letter, Ren's bench). Tests can set `Game.flags.story_off`.
- `scripts/world3q/Schedules.gd`: weekly routines for Fumi, Daichi, Hana, Mika, Ren (weekends, rain, Ren's Tuesday off). `World3Q._sync_people` spawns from it; people walk out through their door when the hour changes. Static spawns in Heights/World3Q were removed.
- `tools/compose_themes.py` → `assets/music/themes/` (Fumi "Windowsill" in 7 arrangements, Sakura Heights, Daichi). All original.
- `tools/cast_from_denim.py` → `assets/characters/cast/`: the main cast rebuilt from the protagonist's Denim sheet (same proportions, outline, all 80 frames), recoloured with their own hair and outfits. Catalog points `sheet_<id>` there; old sheets kept for reference.
- Tests: `tests/story.tscn` (routines, a message played with real input, every beat in order, after-effects).

## Cast follow-up

Keep player_f on the cast atlas. Give her separate phone, wave and interaction artwork, then check the phone pose in gameplay. Run tests/runner.tscn and tests/cast_walk.tscn in isolated profiles. Review movement in motion as the lineup only captures one instant.

## University branch

Preserve campus and lecture IDs and existing story gates. Campus.gd owns optional postcard interactions, Schedules.gd owns cast presence. The cafe reaction follows showing Hana a card. Keep both subjects and decline-by-walking-away behavior. Review seating art and provide dedicated drawing poses before treating the class as polished. Keep the expanded neighborhood routes when integrating save fixes from the separate main-based worktree.

Continue from codex/campus-arrival. Preserve the seven animated sheets and existing outfit overrides. Verify exported ZIPs with tools/check_cast_zip.py and run cast_walk and campus on isolated saves. Inspect docs/cast_review/visits.jpg, especially the library and ramen shop, which still need interior art at Hall B quality. Keep the current actor anchors and collision routes when furnishing them. Dedicated gesture art remains outstanding.
