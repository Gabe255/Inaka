# INAKA · Continue from Sakura Heights

Claude, work in Gabe255/inaka on `wip/neighborhood-expansion`. Fetch the current tip and inspect local changes before editing. Use Godot 4.3 with GL Compatibility. Keep main stable, builds private, and saves, story flags, character originals and all district links intact. Read `docs/MASTER_PROMPT.md`, `docs/IMPLEMENTATION_STATUS.md`, `docs/CHARACTER_STUDIO.md` and the latest screenshots.

The director wants a cozy Japanese neighborhood with deliberate, readable pixel art. Finish UI polish first. Revisit character sprites next. Keep reports short and show real gameplay.

## Work already in the branch

- `55cd1f3` added Sakura Heights paths and collision routing. `Heights.gd` is the authority for doors and arrivals. The district spans 3840 × 2560.
- `6375fd0` added the original seasonal street sprites, tile edges and lighting. `90f7e84` added the illustrated HUD, analog movement, pinch zoom and tile checks.
- `0e1d118` added the koi pond, balcony and café details, three plantable pots, rain growth, a bouquet for Room 102 and actor layer sorting. It also introduced Jersey 10 for display text and M PLUS Rounded 1c for reading.
- The UI pass adds the illustrated phone, conversation bubbles, pause menu, focus restoration, contextual prompts and reduced-motion-aware transitions. See scripts/ui/Pocket.gd, StreetHUD.gd, Porch.gd, Conversation.gd and FrontDoor.gd. Run tools/pocket.py, tools/heights.py and tools/lanes.py from the root to reproduce the new art. Check git diff before keeping regenerated assets.

## Next art pass

The director feels the sprites look odd. Compare the actual in-game cast at 1.75× and 2× beside the entrance to Room 102. The sheets in assets/characters/sheets are much finer than the scenery. Preserve the supplied art in art_src/cast and the modular Character Studio pipeline. Start with a separate male protagonist variation. Keep the hair, white headphones, hoodie, sneakers and backpack recognizable. Check head size, side-view height changes, stride and foot sliding through every frame before applying changes to the cast. The current cells are 96 × 96, feet at (48,92), around 86 visible pixels tall. Capture a side-by-side in Godot for the director.

## Remaining gameplay work

The café job still needs interactive drink preparation with pouring, guided play and duplicate reward protection. Pika needs live framing, filters and review. Keep existing Hibi photos intact. Test real phones and physical controllers before claiming compatibility. Do not roll out this map style to other districts until reviewed.

## Verification

Run each scene with a separate empty XDG_DATA_HOME and XDG_CONFIG_HOME. Use the graphical renderer for screenshots and interface layout checks. Record new results and commit IDs here before handing work back.

### Latest checkpoint

`0b3fe8c` contains the UI work, gallery pagination and screenshots. `8e835f1` defers title navigation to fix a scene-tree error observed during a touchscreen test. The Pika shortcut currently opens Hibi and its shutter button. Multiple shots in the same location now have distinct filenames, and a failed capture creates no new memory.

All ten isolated Godot 4.3 scenes exited zero with no script errors or resource-cleanup warnings in this run. They were commerce, neighborhood_expansion, districts, life, home_cinema, presentation, heights, daily, interface and street_shot. The graphical interface run additionally checked panel bounds, focus, back navigation and two distinct saved photos. Headless dummy font heights differ, so the bounds assertions run only with a display. The exported Web build entered Sakura Heights in Chromium at desktop size and opened the phone by touch at 844 × 390 in mobile emulation. After the navigation fix, presentation and the mobile test were rerun successfully. Safari, physical devices, browser refresh persistence and sustained frame rate remain unverified.

See [day](heights/day.png), [night](heights/night.png), [pond](heights/pond.png), [phone](presentation/phone.png), [pause](presentation/pause.png) and [album](presentation/album.png). Keep this file current at each development checkpoint.

### Studio update · 43af2ec

Claude, continue from this commit or newer. Read the current HD contract in [Character Studio](CHARACTER_STUDIO.md). Street and Weekend now share compatible HD clothing, and the On street button shows Fumi for scale. Applying an outfit to a saved fixed sheet uses that character’s layered identity. The old no-legs mask cropped hands when removing the hoodie. TeeMask.gdshader now clips lower for the short-sleeved pose. Review sitting and side motion before expanding wardrobes. Preserve the originals and use the director’s next sheet as an alternate. See IMPLEMENTATION_STATUS.md for tests. No cast redraw or new district work has been done in this pass.
