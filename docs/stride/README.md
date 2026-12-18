# Stride · male motion preview

[Game recording](movement.mp4) · [Mobile](mobile.png) · [Phone](phone.png) · [Transparent atlas](atlas.png)

Choose You · Stride in Character Studio, or use Take a walk on an empty profile. Walk in any direction and hold Shift or the right shoulder button to jog. Try stopping at the café and walking behind the cherry tree. Golden hour and the earlier appearances are still selectable. Existing saves keep their appearance.

## Art provenance and review status

The director's inline board has three action rows and a second set of near-repeats. Several neighboring profile silhouettes touch at the hair, particularly the left walk and run. The white matte, grey ground shadows, dividers and headers are outside the intended character. The two sets differ in the feet and arms. The lower set should be kept as a possible source for damaged contacts.

The workspace did not receive the original image file. The available source in art_src/gold/stride_edit.png is an ImageGen transparent rearrangement of the chat artwork. It changed poses, face detail, front earcups and backpack visibility. Direct source crops, duplicate comparisons and an original-frame rejection list remain outstanding. No original frame has been certified unusable. Do not describe the edit as a pixel-exact extraction. Do not promote the animation to final until checked against the original. INAKA project use under applicable image generation terms, no third-party game art included.

## Asset manifest and rebuild

- Source by OpenAI ImageGen from the director's supplied board. The edited 1024 × 1536 PNG holds eight columns and eight rows. Each two rows are one facing. The importer consumes all 64 positions exactly once.
- From the repository root run `godot --headless --script tools/stride_atlas.gd`, `godot --headless --editor --import` then `godot --headless --script tools/stride_frames.gd` using Godot 4.3. The first script expects the edited layout. Keep a future raw board separate.
- tools/stride_atlas.gd thresholds alpha, measures the opaque bounds, fits proportionally, quantizes to the Golden hour palette, and aligns to (32,92). It reorders contacts, mirrors three opposing profile pairs and reverses the lower body in selected forward and rear steps to alternate feet. The run retains up to four pixels of clearance under airborne soles. Distinct cell hashes and a single connected silhouette are automated checks. They do not certify natural motion.
- assets/characters/stride/main.png, head.png and bottom.png are matching 1024 × 384 transparent layers. Their corresponding SpriteFrames resources use four directions in down, left, right, up order. Per row the first four cells are idle, next six walk, last six run. Idle plays at 2 fps. Nominal walk and run rates are 10 and 12 fps at 118 and 200 world pixels per second. Physics displacement advances the shared gait phase. Seat and interaction clips retain the Golden hour art outside the 64 motion cells.
- tests/stride.tscn loads the playable Street3Q world. Use an isolated XDG_DATA_HOME and a graphical renderer with `godot --fixed-fps 30 res://tests/stride.tscn` for user://reel JPEG frames. Normal headless regression needs no display. Review both profile contacts, the subtly changing backpack height, hoodie and shoes. Some poses still have short strides and uneven arm movement. The cut between directions in the reel resets the starting position for each test.
