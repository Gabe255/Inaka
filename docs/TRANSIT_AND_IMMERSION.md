# Neighborhood, transit and immersion update
Development branch: wip/neighborhood-expansion. Existing main stays untouched.
## Implemented source
- Eleven areas total: Sakura Heights, Room 102, café, Dan-Bini, Hoshino Park, Minami Station, Ramen Street, Neon District, River Walk, Seaside Town and countryside. Six new districts use original existing tiles and temporary reused props. Walk links, two-way rail/bus routes, return spawns, district list and visit tracking.
- Fictional yen ticket fares; courtesy return from remote towns when funds run out. Optional five-second scrolling carriage preview, current outfit seated, rain-on-window decoration, skip immediately, reduced-motion bypass. Time advances only once on arrival. This is not background asset streaming: destination builds synchronously during short fade. No scheduled departures or bicycle mechanics yet.
- Three optional time-based shifts with hours and once-per-day rewards. Ramen food inventory. Jobs are menu actions, not playable minigames yet.
- Memory Lane, sunset/rain memories, old letter, project-reference arcade display, ticket souvenirs. No playable arcade yet.
- Short destination-name fade, door/bell SFX, existing generated music and attenuated indoor rain, seasonal particles, fading wet shoe marks, contextual room-window dialogue. Reduced-motion and reduced-weather options honored for the new cosmetic effects. Sleep can advance time without mandatory bedtime.
## Runtime validation
Godot is not available in the author environment. No claim of a working web build or passing engine tests. Use a clean isolated test profile (scene tests autosave):
```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --editor --import --quit
godot --headless --path . res://tests/commerce.tscn
godot --headless --path . res://tests/neighborhood_expansion.tscn
godot --headless --path . res://tests/districts.tscn
```
Also inspect screenshots and manually test door collision, transitions, touch/controller input, shop scrolling, rain audio and sprite occlusion. Existing art reused; final distinct architecture, room assets and carriage art are not completed. No paid dependencies or tracking.
