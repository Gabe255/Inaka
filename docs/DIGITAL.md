# Electronics in Room 102
See [Room 102 and moving day](ROOM_102.md) for the latest changes. The sections below describe the first device milestone.

Start at [the green door](digital/street.png). Use the [desk](digital/desk.png) at the upper right to open [DoorOS](digital/desktop.png), or choose Browser on the phone. Type amazen.inaka or pick [Amazen](digital/amazen.png). Order a Samora Leaf, put the phone away and let ten game minutes pass. Unpack the [parcel](digital/delivery.png) left of the front door. Devices lets you switch between [PearOS](digital/pear.png) and [Samora](digital/droid.png). The two phones currently differ in launcher layout and clock or weather display.

The browser resolves a local registry of 16 pages. No network requests or external accounts are involved. The pages vary in scope. For example, TravelHub lists routes and fares, InstaPic reads the local camera roll and CareerHub lists hours and pay. Messenger can save Daichi's welcome sign after meeting him. These are early versions of the services.

GameVault installs three free games. [Garden Squad](digital/garden.png) toggles neighboring plants. Block Rush is a sliding puzzle. Pocket Creatures uses animal names for memory pairs. Leaving a board pauses it. Every move updates the shared local autosave. New round replaces the current board and preserves records. ECLIPSE adds favorites if installed. Shift and Pocket have early library layouts accessible from Devices after delivery. Full console systems, AYO, Caterpillar, media production, creator careers, and a six-game launch lineup are still pending.

## Implementation

- scripts/digital/Devices.gd owns Game.flags.devices. Existing Save and Clock provide serialization and delivery time. Purchases use the same wallet as shops.
- scripts/ui/Laptop.gd contains the offline page registry and desktop. Pocket.gd renders both phone launchers. Boards.gd has the serializable game rules.
- Use a disposable XDG_DATA_HOME and XDG_CONFIG_HOME when running tests/digital.tscn. The test writes slot 0. Graphical runs also capture PNGs under user data.
- Original project artwork in art_src/heights was generated with OpenAI image generation for INAKA. The residence and writing desk adapt existing project art. The parcel is new. No third-party attribution is required for the generated output. Run tools/heights_props.gd with Godot 4.3 to crop, quantize and export residence.png, writing_desk.png and parcel.png under assets/world3q. The residence_lit.png mask reuses the project's heights_flats_lit.png.

## Verification for this pass

All 16 Godot 4.3 scenes listed in neighborhood-validation.yml passed locally using isolated profiles. Runner deliberately loads malformed JSON to test recovery. The graphical digital scene also passed, including a saved puzzle reload, single debit and pickup, phone swap and apartment exit. The web export was checked in Chromium touch emulation at 844 × 390 through opening Browser. Hardware controllers, real iOS and Android devices, browser refresh persistence and every page action still need separate testing.

## Two phone operating systems · Claude

`scripts/ui/Pocket.gd` now renders two genuinely different launchers on the same device record (`Devices.data()`):
- **PearOS Mobile (PearPhone):** big clock wallpaper, weather and calendar widgets, a 4-wide grid, a frosted dock (Pika, Browser, Oto), and a Control Centre with Wi-Fi, Focus/Do Not Disturb, Dark mode, Low power and radio.
- **DroidOS (Samora):** a status bar, a glanceable weather card, a search bar that opens Browser, five favourites, an alphabetical app drawer with search, a quick-settings shade (tiles, radio, brightness) and a back / home / recents navigation bar.

Launcher toggles live in `devices.prefs` (`wifi`, `dnd`, `dark`, `saver`, `brightness`) and recent launches in `devices.recents`, both in the shared save. Apps still open through `World3Q._open_shop`, so every app works from either phone. Test: `tests/phones.tscn` (set `SHOTS=<dir>` for screenshots).
