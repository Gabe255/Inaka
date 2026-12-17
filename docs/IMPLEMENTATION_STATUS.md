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
