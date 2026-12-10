# How it works

Claude Touchbar has two parts that never talk directly: a shell hook that Claude Code runs, and a menu bar app that draws the Touch Bar. They meet in a folder of small text files.

```
Claude Code ──hooks──► hooks/claudebar-hook.sh ──writes──► ~/.claude/claudebar/sessions/<id>
                                                 └──────► ~/.claude/claudebar/meta/<id>
                                                                    │
Claude Touchbar.app ◄───────────── polls every 0.4 s ───────────────┘
   ├─ SessionStore + reduceActivity   (Sources/Activity.swift)
   ├─ Director                        (Sources/Director.swift)
   ├─ Renderer + Scenery              (Sources/Mascot.swift, Moods.swift, World.swift)
   └─ PrivateTouchBar                 (Sources/TouchBar.swift)
```

## 1. The hook

`install.sh` registers `hooks/claudebar-hook.sh` for 14 Claude Code hook events. Each call reads the event JSON on stdin, prints nothing, and finishes in about 40 ms.

| Event | State written |
|---|---|
| `SessionStart` | `idle` |
| `UserPromptSubmit`, `PostToolUse` | `thinking` |
| `PreToolUse` | `working` plus a tool kind (see below), or `waiting` for `AskUserQuestion` |
| `PermissionRequest` | `waiting` |
| `PostToolUseFailure` | `oops` (or `idle` when you interrupted) |
| `PermissionDenied` | `denied` |
| `PreCompact` / `PostCompact` | `compacting` / back to `thinking` |
| `SubagentStart` / `SubagentStop` | keeps the state, counts subagents |
| `Stop` / `StopFailure` | `done` / `broken` |
| `SessionEnd` | removes the session |

Tool kinds: `Read` → read, `Grep`/`Glob`/`LS` → search, `WebFetch`/`WebSearch` → web, `Edit`/`Write` → edit, `TodoWrite`/tasks → plan, `Task`/`Agent` → agent, `mcp__*` → mcp. For `Bash` the hook looks at the command: shipping (`git push`, `gh`, `npm publish`…), tests, installs and builds first, then the first real command after any `cd …&&`: `grep`/`rg`/`find` → search, `cat`/`head`/`sed`/`ls`… → read, `curl`/`wget` → web, anything else → bash.

A session file is one line: `state since workStart updated tool agents`. It is written to a temporary file and renamed, so the app never reads half a line. The meta file keeps the transcript path, the working folder and the Otty pane id, so a tap can jump to the right pane.

## 2. Activity

Every 0.4 s the app reads all session files and reduces them to one `Activity`, by priority:

needs you › error › tool failed / denied › working, thinking, compacting › done › idle

Stale states expire: `done` after 8 s, an error after 60 s, a working state after 20 min with no update. A session whose transcript ends in "Request interrupted by user" counts as idle.

## 3. Director

The director is a pure state machine with a seeded random generator, so every behaviour is reproducible in tests. Each frame it takes the activity and the time and returns a `Snapshot`: which animation, how far into it, where Claude stands, which way it faces, and the state of the world.

- **Work.** Each activity maps to one animation. Every work or thinking animation stays at least 1 s, so quick tool calls never flicker; only "needs you" cuts in at once.
- **Thinking.** Pondering and pacing take turns every 5 s; after 20 s of unbroken thinking Claude looks at the stars. The hook's stretch start resets that clock, even for tool calls too short for the 0.4 s poll to see.
- **Idle life.** A weighted random pick of acts. Acts at an object walk there first, hop in, stay, and hop out. After 10 quiet minutes Claude walks home to sleep.
- **Touch.** A tap on Claude plays one of ten reactions (never the same twice in a row; four quick taps spin it round). A tap on an object makes the object react. A drag makes Claude follow your finger; a flick sends the ball rolling.

## 4. Renderer

Everything is drawn every frame from rectangles with CoreGraphics, in the proportions of the original pixel mascot (an 11-unit grid, 110 units tall, scaled to the 30-pt bar). A pose is a small struct of offsets (body, arms, legs, eyes); animations are functions from time to pose, eased between key poses. The scenery is drawn in two layers, so Claude can stand in front of the tree and behind the hedge.

**Power and the OLED.** The app draws at 60 fps while Claude Code works or a finger is on the bar, at 30 fps when idle, and not at all while the displays sleep (lid closed, display sleep) or the stage is hidden. It never holds a sleep assertion. The Touch Bar is an OLED, so the whole stage drifts by one point every 3 minutes, within ±2 pt, and the calm fire's static base is drawn dim (`burnInShift` and `framesPerSecond` in `Sources/App.swift`).

## 5. The Touch Bar

`PrivateTouchBar` adds a system tray item and presents a system-modal Touch Bar with placement 1, which covers the whole 1004 × 30-pt strip with no close button and no Control Strip. This is the private API used by MTMR and Pock. When you take a screenshot with the Screenshot app the bar steps aside, so screenshots still work.

## Tests

| Command | Covers |
|---|---|
| `tests/run.sh` | Session parsing and priorities, the director (work mapping, thinking rotation, idle acts, taps, drag, ball), world hit areas, app helpers |
| `sh tests/hook_test.sh` | Every hook event, Bash command sorting, sanitising, the Otty pane id |
| `sh tests/install_test.sh` | Install, re-install and uninstall leave other tools' hooks untouched |
