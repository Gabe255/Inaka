# Foundation progress

Baseline de1c218 on main. The expanded story and production briefs govern. The older main scene still launches the side-view game. Use the title's 3/4 street benchmark for the [street](m1/street_day.png) and [Room 102](m1/room102_morning.png). These Linux Godot 4.3 captures show existing art. The neighborhood branch has separate later cast and gameplay work. Keep that branch intact.

| ID | Priority and owner | State and dependencies |
| --- | --- | --- |
| M0.audit | First, Codex | Baseline import and 470 assertions passed. Main lacks the neighborhood branch's broader regression suite. |
| M1.save | First, Codex on codex/m1-save-safety | Tested version 1 provider validation, backup staging, damaged primary retention, newer schema blocking and extension fields inside story and clock. No schema bump. Based on the backup safeguards in 25fafc8. |
| M1.resume | Next, Codex and Claude | Main's street benchmark saves on doors and sleep but has no Continue flow. Integrate the development branch's title flow before using existing profiles. Claude owns UI and recovery consent. Codex owns load validation, location checks and browser persistence tests. |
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
