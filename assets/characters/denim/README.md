# INAKA · Denim

Original INAKA character artwork generated with OpenAI ImageGen from the director’s design and processed in Godot. Project use under applicable generation terms. No third-party game assets. White headphones and white backpack with a yellow clasp, navy pullover, white undershirt, jeans and white sneakers.

The transparent 1280 × 384 PNG uses 64 × 96 cells with a (32,92) foot origin. Rows face down, left, right and up. Zero-based columns are idle 0–3, walk 4–9, run 10–15, seated 16, phone 17, wave 18 and interact 19. The final four actions are static key poses. Running allows up to four pixels of foot clearance.

Assign denim.tres to AnimatedSprite2D, set centered to false, offset to (-32,-92) and texture filtering to nearest. Use the actor's foot position for sorting. No gameplay preset is changed. The back seated pose has little visible knee bend. Review seated alignment and stride contacts before replacing the active player.

Sources in art_src/denim are isolated from export. Godot 4.3 rebuild sequence from project root:

    godot --headless --script tools/denim_atlas.gd
    godot --headless --editor --import
    godot --headless --script tools/denim_frames.gd

The atlas importer measures silhouette bounds, samples nearest pixels, maps colors to 18 inks, orders the contacts and mirrors selected lower-body steps. The resource builder reloads the saved clips and checks opacity, margins, baseline bounds and counts.
