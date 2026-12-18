# INAKA Character Studio — implementation milestone
Build into the existing Godot 4.3 GL Compatibility project. Preserve existing world, dialogue, clock, weather and saves. Do not replace the game with a demo.

## Visual contract
Three-quarter perspective, original HD pixel art, initial 64×96 frame benchmark (validate on device before locking). Nearest-neighbor sprite sampling, consistent feet pivot, integer frame coordinates. Eight-direction movement; four directional art sets may be used temporarily with documented mapping. No copied assets, paid dependencies, mandatory API keys or tracking.

## Architecture
Create reusable CharacterAppearance resource (body preset, skin palette, eyes, hair style/color, top, bottom, outerwear, shoes, accessories), Outfit resource and asset catalog. Stable IDs rather than file paths in saves. Layered renderer uses one shared animation clock and direction/frame index; back accessories, body, clothing, hair and front accessories use direction-specific ordering. Support occlusion masks and palette variants. Missing assets use clearly marked development placeholders, not silent errors. Keep gameplay collision independent of sprite size.

## Studio
Build a reusable character creation scene and developer preview mode: rotate through directions, preview idle/walk/sit/interact, select layers and palettes, randomize compatible outfits, reset, save/load presets, import developer sprite sheets with frame dimensions and pivot validation. Touch, keyboard and controller navigation; responsive phone layout; preview zoom. Provide default male/female protagonists and NPC presets for Hana, Mika, Ren, Daichi and Fumi; all adults. Preserve their established original visual identities in CAST.md and approved reference images when available. NPC wardrobes support season, rain, work and casual contexts. Player outfits persist and can later be changed at home or shops.

## Asset pipeline
Define manifest schema with ID, slot, texture, frame grid, animation ranges, direction mapping, pivot, compatibility, palette and license metadata. Separate base, hair, clothes and accessories. Start with one complete original benchmark character and two compatible outfits. Do not mass-produce artwork until alignment is validated. Portraits and chibi reactions are separate optional assets. Never claim placeholders are finished art. Existing reference images must be supplied separately; do not invent paths.

## Persistence and integration
Version appearance data; validate IDs and fall back safely. Preserve old saves and unrelated fields. Use atomic writes and backup recovery where supported. Integrate the same renderer with player and NPCs without changing dialogue or schedule behavior. Avoid per-frame texture loading and unnecessary allocations.

## Acceptance
Godot project opens without parse errors; studio accessible from a development entry point; all preview layers stay aligned through movement and direction changes; outfit changes and reload persist; missing assets handled; existing world remains playable; touch/controller/keyboard tested; browser export tested on phone. Record measured performance, screenshots, known limitations and exact test results. Aim for 60 fps with a 30 fps fallback, not an unverified guarantee.

## Execution
Inspect current repository first. Implement in small reviewable commits. Build and test the benchmark before expanding assets. Report changed files, test commands, results and blockers. Do not delete user data. No unrelated feature expansion in this milestone.

## Current HD benchmark and replacement art

The live HD renderer uses 96 × 96 cells, not the older proposed 64 × 96. Keep the procedural set on its own grid. For the next art review, deliver one new transparent PNG under a separate filename. Leave the supplied originals and modular layers in place.

| Property | Current contract |
| --- | --- |
| Full sheet | 864 × 384, nine columns, four rows, no gutters or baked shadows |
| Rows from top | Front, left, right, back |
| Columns from left | Idle, blink, four walking poses, sit, two interaction poses |
| Foot pivot in each cell | (48,92) from top left, soles ending on row 91 when standing |
| Scale | About 86 visible pixels standing, 130 px door panel |

Compare the black hoodie, white headphones and dark trousers against the warm apartment wall and in indigo night lighting. Start with one front idle and a side stride at actual size. Keep the supporting foot planted. A full-body sheet is a fixed outfit. Matching editable clothing needs separate synchronized layers.

From the title open Character Studio. Pick Street or Weekend from Outfit, then On street. The fitting view composites existing street textures and Fumi at 2× for scale. It does not advance a world or overwrite the active save. Check assets validates HD metadata and texture dimensions. It cannot judge pose quality or alpha edges.

[Street](wardrobe/street.png) · [Weekend](wardrobe/weekend.png) · [Close-up](wardrobe/studio.png)

Both outfits reuse the director-supplied HD layers in assets/characters/hd with new tint choices and a short-sleeve clipping shader. No external reference pixels or new character sheets were imported.
