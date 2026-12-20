# Napkin Runbook

## Curation Rules
- Re-prioritize on every read; keep recurring, high-value notes only.
- Max 10 items per category; each item has a date and a "Do instead".
- Never record credentials, tokens, emails, names or other personal information.

## Execution & Validation (Highest Priority)
1. **[2026-12-20] Never claim untested work passed**
   Do instead: run the unit runner (`res://tests/runner.tscn`, look for "RESULT n passed") and the affected scene tests under xvfb; scene test exit code = failure count.
2. **[2026-12-20] Story beats fire on their own during scene tests**
   Do instead: set `Game.flags.story_off = true` in any test that isn't about the story.
3. **[2026-12-20] Overlay state is checked one frame too early**
   Do instead: `await get_tree().process_frame` twice before asserting HUD or overlay state.
4. **[2026-12-20] street_shot "eases to a stop" fails on the base branch too**
   Do instead: compare against the base commit (`git stash`) before blaming new changes.

## Shell & Command Reliability
1. **[2026-12-20] New art isn't picked up**
   Do instead: run `godot --headless --path . --import` before tests or screenshots.
2. **[2026-12-20] Plain `git fetch` misses remote branches here**
   Do instead: `git fetch -q origin '+refs/heads/X:refs/remotes/origin/X'`.

## GDScript Guardrails
1. **[2026-12-20] `var r := weakref(x)` is a parse error (inferred Variant)**
   Do instead: `var r: WeakRef = weakref(x)`.
2. **[2026-12-20] One-line `func(): if ...` lambdas and one-line `if ...: var` break parsing**
   Do instead: write them on multiple lines.
3. **[2026-12-20] A variable named `log` shadows a builtin**
   Do instead: use another name.

## Art Direction
1. **[2026-12-20] Code-drawn map art and code-drawn scenes get rejected as off-style**
   Do instead: match `docs/VISUAL_REFERENCES.md` and the paintings in `assets/scenes/`; show a small sample before a large redraw.
2. **[2026-12-20] Recolours of one sprite for the whole cast get rejected**
   Do instead: give each character a unique design (CAST.md), in the 64x96 Denim sheet layout.

## User Directives
1. **[2026-12-20] Keep replies short; no extras**
   Do instead: do the task, report the result in a few lines.
2. **[2026-12-20] Work on a `claude/*` branch; Codex shares `wip/neighborhood-expansion`**
   Do instead: push your branch, then fast-forward the shared branch only if it's an ancestor; never force-push.
3. **[2026-12-20] Godot 4.3, GL Compatibility, web export must keep working; original art only**
   Do instead: test changes in that renderer and don't add paid or online-only dependencies.
