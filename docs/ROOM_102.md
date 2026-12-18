# Room 102 and moving day

Start a fresh profile with **Move in · Story intro**. A profile with an autosave can choose **Replay moving day**. Replay uses temporary clock and story state. It skips the free-roam gap between the welcome and apartment scenes and returns to the saved district. Slot writes are blocked during replay.

[Morning](room102/morning.png) · [Evening](room102/evening.png) · [Daichi visits](room102/visit.png) · [Notebook](room102/notebook.png)

## Walking indoors

The old threshold gap let a player walk past the interaction and off the floor. Direct taps could also point through a table. Every indoor area now builds a Footpaths grid using the existing collision bodies. The Room 102 threshold is closed with a separate door interaction. Loading an unreachable position recovers to a connected tile. Use **Go outside** under the clock or **Michi → Walk outside** for a routed exit. **Pause → Step outside** uses the current room's exit directly, including if the player is wedged against a prop. Furniture can still occlude actors, and the grid doesn't predict other characters' movement.

## Things to try

- Open Mochi from Room 102. Invite Daichi, then approach him or use Mochi to play. He looks for winning moves and can block a line. The paper game survives leaving the apartment. Leaving or sleeping ends the visit. The first completed round is remembered and rematches don't repeatedly award friendship.
- Pour plum juice in the kitchen, then talk to Fumi outside. Rain, time and reduced motion affect the new window. The printed wall clock is decorative.
- Watch the [Retro Pocket review](room102/retro.png) at viewtube.inaka. Open ayo.inaka, order the Thor from Amazen and allow ten in-game minutes to pass with menus closed. Unpack beside the door. Open Devices, then [Caterpillar](room102/caterpillar.png) on the Thor. GameVault includes [Midnight Delivery](room102/courier.png), Word Daily, Star Squadron, Garden Squad, Block Rush and Pocket Creatures. These are small, turn-based games with a shared resume board per title. Word Daily offers a new clue on a new round each day.
- Take a Pika photo, open InstaPic on the laptop, then share it with fictional friends. Messenger links to [the picture and reply](room102/shared.png). There are no uploads.
- BeatCloud and TuneID use the same existing local music player as the stereo. Only the current original instrumental is available.

## Artwork and validation

OpenAI ImageGen produced original project artwork for art_src/heights/apartment.png, window.png and review.png. No third-party assets or additional attribution are required for these images. Run Godot 4.3 with --headless --script tools/room_props.gd and then --headless --editor --import to rebuild the nine furniture textures and masked wall in assets/world3q/flat_*.png and assets/ui/retro_pocket.png. Original room assets remain available.

The workflow includes apartment, media_day and replay tests. Use separate temporary XDG_DATA_HOME directories. Graphical runs capture screenshots and exercise actual camera files. The six games are early versions. One scripted, subtitled video and a small library do not cover the full media and technology roadmap. The Thor interface does not yet simulate two independent screens. The rest of the city still uses a mix of old and new artwork.

## Local test results

All 20 Godot 4.3 regression scenes returned zero with isolated save profiles. The runner's corruption recovery case intentionally generates two JSON parsing errors. Chromium touch emulation at 844 × 390 loaded a fresh profile, entered the apartment, refreshed, [continued inside](room102/continue.png) and [walked outside](room102/outside.png). The browser reported audio autoplay warnings before user input. Physical phones and Safari remain unverified. The web build was tested locally only.
