# INAKA pixel editing

Open a studio/*.ase file in LibreSprite 1.3 using the subfolders below. These editable projects preserve the shipped artwork and provenance from the campus branch. Each frame has one flattened layer. The originals include generated material. Conversion alone does not redraw or approve any art.

- characters/denim contains the male lead.
- characters/cast contains the female lead and five residents.
- world3q contains nine art room objects at their runtime dimensions.

Character frames are 64 × 96 with a foot pivot of (32,92). In the one-based timeline down starts at 1, left at 21, right at 41 and up at 61. Within each block edit idle 1–4, walk 5–10, run 11–16, sit 17, phone 18, wave 19 and reach 20. Some source poses are shared. Keep timing in Godot SpriteFrames. Dedicated new animations should use separate sheets under the master contract.

## Preview safely

Use LibreSprite 1.3, Bash, Node and ImageMagick 6. Set LIBRESPRITE to the absolute executable path if it is outside PATH. Run from the project root.

    tools/libresprite.sh export art_src/libresprite/studio /tmp/inaka-preview

The destination must be new. Export verifies actor cell counts, positions and output sizes. Inspect in Godot before promoting individual changed PNGs to their matching assets paths. This script never installs preview files into the runtime. For a new editable copy of the runtime files use an unused folder.

    tools/libresprite.sh import assets /tmp/inaka-edit

The original setup round-tripped all 16 PNGs with zero differing pixels under ImageMagick compare -metric AE. No executable or account is required by the game.
