# Environment art pass
Original pixel-grid SVG source rasterized at native integer sizes by Godot, nearest sampling. No gradients, copied brands, stock backgrounds or character edits. Distinct facades for station, ramen, arcade, furniture, library, shrine; separate additive light masks. Purpose-built arcade cabinet, ramen counter, library table, shelf and torii. Feet-line collision metadata is shared with the existing PNG props; SVG artwork is still a first art pass and must be compared against Claude's final sprites in-game. The base gen_3q.py generator only recreates its original PNG manifest: do not rerun it over the expanded manifest without preserving the added entries. No actual screenshot or runtime verification yet.

## Asset manifest additions · Sakura Heights and Golden hour

| Runtime files | Source and creator | Processing | Rights and attribution |
| --- | --- | --- | --- |
| assets/world3q/lane_{island,menu,pane0,pane1,cooler}*.png and accompanying lane art in d79aba9 | INAKA project, Codex, tools/lanes.py and tools/heights.py | Separate props and lit overlays | Original project assets, no third-party credit |
| assets/world3q/komorebi_*.png and assets/ui/brew_*.png | INAKA project, Codex, tools/coffee.py | Separate counter, cups, tables and wall | Original project assets, no third-party credit |
| assets/characters/sheets/player_gold*.png | Director design reference, OpenAI ImageGen pose artwork in art_src/gold/poses.png | Godot atlas import, palette reduction, mirrored profile and accent separation | Project use under applicable generation terms, no third-party assets added |

The game screenshots supplied for layout and lighting reference are not distributed in the game.

## Minami local

assets/world3q/minami_local.png is original OpenAI ImageGen carriage art created for INAKA, used under applicable generation terms with no external attribution required. MinamiLocal.gd clips the window, pans the scenery, adds animated droplets and seats the current character separately. The opening is a cinematic view. The station and courtyard remain playable tilemaps with individual props.
