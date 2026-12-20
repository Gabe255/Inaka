# Cast (working designs)

All characters are adults (18+). In-game art: lo-fi anime pixel art. Small sprites for walking around, bigger pixel portraits for conversations.
Reference pictures are for vibe only; the final art is our own.

## Player (chosen at start; hair can be customized)
- **Boy**: messy black hair, big over-ear headphones, plain white tee, black zip hoodie, black pants, backpack, wristwatch. Calm, a bit sleepy.
- **Girl**: chin-length dark grey bob with bangs, long light-blue scarf, oversized slate-blue coat, beige sweater, dark pleated skirt, tote bag. Quiet, cozy.

## Love interests
- **Hana**, 20: café barista and art student. Very long pink hair, brown beret, pink heart hair clip, white blouse under a black pinafore dress, always holding a canned coffee. Bubbly, winks a lot, drags you on photo walks.
- **Mika**, 20: night-shift worker at the 24-hour corner store. Short silver bob, blue eyes, black bow clips, cropped grey hoodie over a purple top, carries a white cat-plush keychain and has a stray cat friend. Quiet, deadpan, soft once you know her.
- **Ren**, 20: works late at the ramen stall and plays guitar on the rooftop. (Design TBD.)

## Side characters
- **Daichi**, 19: your best friend. Spiky white hair, yellow-tinted glasses, ear piercings, yellow hoodie under an orange jacket. Loud hype-man.
- **Grandma Fumi**: landlady, runs the bathhouse. Long wavy silver hair, round glasses, cream floral long cardigan, brown vest, green skirt, little brown satchel. Warm and teasing.

## Scarf and the Sakura Heights lineup

[Godot street capture](cast_review/lineup.png) shows Denim, the female lead, Hana, Mika, Ren, Daichi and Fumi. Run tests/cast_walk.tscn with a display and an isolated profile to capture user://lineup.png. Headless runs check clip selection only.

The female lead uses INAKA reference artwork adapted with OpenAI ImageGen in art_src/scarf/source.png. The Godot tool tools/scarf.gd prepares assets/characters/cast/player_f.png for the 64×96 layout with feet at (32,92). Right mirrors left. Idle includes held frames. Phone, wave and interact share one gesture per direction pending dedicated art. The original sheet remains in assets/characters/sheets.

### Verifying an actual build

Run the cast_walk scene on an isolated profile. Before staging the clip lineup it visits five locations through the world builder and checks the scheduled actors’ visible atlas textures. [See the five visits with Scarf](cast_review/visits.jpg). On a weekday, visit Hana in the courtyard and Daichi in Hall B at 09:00, then Mika in the library, Fumi outside Room 102 and Ren at the ramen counter at 14:00 on Monday. Story progress and weather can change these routines.

After exporting Web and zipping the contents with index.html at the root, run `python3 tools/check_cast_zip.py /path/to/build.zip`. It checks the Godot 4.3 package directory for all seven texture imports and animation remaps. This catches an older export containing only the original sheets even when source tests pass. Keep the web origin stable for existing browser saves.
