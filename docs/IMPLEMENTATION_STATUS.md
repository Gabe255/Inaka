# Foundation progress

Baseline de1c218 on main. The expanded story and production briefs govern. The older main scene still launches the side-view game. Use the title's 3/4 street benchmark for the [street](m1/street_day.png) and [Room 102](m1/room102_morning.png). These Linux Godot 4.3 captures show existing art. The neighborhood branch has separate later cast and gameplay work. Keep that branch intact.

| ID | Priority and owner | State and dependencies |
| --- | --- | --- |
| M0.audit | First, Codex | Baseline import and 470 assertions passed. Main lacks the neighborhood branch's broader regression suite. |
| M1.save | First, Codex on codex/m1-save-safety | Tested version 1 provider validation, backup staging, damaged primary retention, newer schema blocking and extension fields inside story and clock. No schema bump. Based on the backup safeguards in 25fafc8. |
| M1.resume | In progress, Codex | Title Continue, recovery confirmation, checkpoint validation and Room 102 exit tested. Claude can adapt the wording and layout for the expanded title. Codex still needs to test browser persistence. |
| M1.art | In progress, Claude and Codex | Reconcile existing cast with separate 64×96 animation imports, pivot (32,92). Claude owns artwork and motion. Codex validates imports. Director reviews in motion before expansion. |

No changes to story, art or approved scope. Coordinate a selective merge of Save.gd with the development branch. Retain its moving-day guard, appearance-only commit and additional providers. Unknown top-level sections and extra direct provider fields follow loaded state. Nested customization data still uses existing validation. No claim of full migration support or independent Sonnet review.

## Reproduction

Use disposable profiles only. Runner creates and corrupts test slots. Run from the repository root with Godot 4.3 and matching web templates.

```sh
godot --headless --import
XDG_DATA_HOME=$(mktemp -d) godot --headless tests/runner.tscn
XDG_DATA_HOME=$(mktemp -d) godot --fixed-fps 60 --audio-driver Dummy tests/street_shot.tscn
GODOT=godot bash scripts/export_web.sh
```

Linux runner 487 passed, zero failed. Street scene under Xvfb with software GL passed movement, collision, occlusion, interactions, entry and sleep. Captures go to user://street_checks/. Fixed timing is for reproducibility and does not measure FPS. Web export completed locally. Browser refresh, mobile input, power loss and real device performance remain unverified.

## M1.resume follow-up

Continue restores the last door or sleep checkpoint. Only street and room102 are supported here. Keep the expanded branch's district resolver when merging. This branch uses door anchors for invalid positions and refuses unavailable outfits or locations. Studio selections override the loaded outfit for the session and persist at the next checkpoint. Legacy story buttons remain independent.

Run both processes in the same new disposable profile with ordinary real-time playback.

```sh
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" godot --headless tests/resume.tscn
XDG_DATA_HOME="$profile" godot --headless tests/resume.tscn -- --restart
```

Godot 4.3 Linux passed 487 runner assertions and 12 resume checks across two processes. The real-time run exited cleanly. Accelerated fixed-FPS testing previously reported audio playback resources at exit. The updated build exported directly to a fresh directory with Godot Web. Custom web packaging and browser playback were not verified for this revision.
