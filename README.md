<p align="center">
  <img src="assets/story.gif" alt="Claude on the Touch Bar: walking its world, then thinking, searching, typing and testing while Claude Code works, then waving an orange flag in sunglasses" width="100%">
</p>

# Claude Touchbar ✻

<p align="center">
  <a href="https://kenny2077.github.io/claude-touchbar/">Website</a> · <a href="#quick-install">Install</a> · <a href="docs/animations.md">Animations</a> · <a href="docs/architecture.md">How it works</a> · <a href="SECURITY.md">Security</a> · <a href="CONTRIBUTING.md">Contributing</a>
</p>
<p align="center">
  <img src="https://img.shields.io/badge/macOS-Touch%20Bar-D97757?style=for-the-badge&logo=apple&logoColor=white" alt="macOS Touch Bar">
  <img src="https://img.shields.io/badge/Swift-AppKit-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift">
  <img src="https://img.shields.io/badge/Claude%20Code-hooks-141413?style=for-the-badge" alt="Claude Code hooks">
  <img src="https://img.shields.io/badge/Dependencies-none-788C5D?style=for-the-badge" alt="No dependencies">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" alt="License: MIT"></a>
</p>

**A pixel Claude that lives on your MacBook Touch Bar.** It works when Claude Code works: it searches with a magnifier, types at a laptop, launches a rocket when you push. It waves at you when a session needs you. And when nothing is going on, it lives its own little life in a little riverside world: a hedge, a patch of grass for football, a cottage with an apple tree, a river with a plank bridge, and a camp with a tent and a campfire. No buttons and no text: the whole 1004-pt strip is its stage.

<table>
<tr><td><b>Shows what Claude Code is doing</b></td><td>Every tool call has its own animation: searching and reading files, typing, testing, installing, shipping, browsing, planning, delegating to subagents, compacting. Shell commands are sorted too: <code>grep</code> gets the magnifier, <code>curl</code> the spinning globe, <code>git push</code> the rocket.</td></tr>
<tr><td><b>Thinks out loud</b></td><td>While Claude is thinking it ponders and paces, and after 20 seconds of deep thought it looks up at the stars.</td></tr>
<tr><td><b>Needs you? You'll know</b></td><td>A permission prompt or a question makes Claude turn to you. Tap it to jump straight to that pane in <a href="https://otty.sh">Otty</a>.</td></tr>
<tr><td><b>A life of its own</b></td><td>No work? Claude visits its cottage, climbs the tree, fishes from the bridge, warms up at the campfire, naps in the tent now and then, roasts marshmallows and plays keepy-uppy. The seasons turn four times a day, a bird visits the tree and a cat naps by the fire. While subagents run, small Claudes pitch in. Every day it moves to another world: a moon outpost, the sea floor, a pirate island, a tea village, a dino jungle, a neon city, a block world, a dungeon, desert ruins, a factory floor, an alpine summit, an extraction zone or a mythic mountain. Holidays get their own touches (a Christmas tree, New Year fireworks, Spring Festival lanterns, a Halloween ghost), and now and then a balloon, a paper plane, a shooting star or, very rarely, a UFO drifts by. After ten quiet minutes it goes to bed. Sometimes it hides: find it.</td></tr>
<tr><td><b>Loves to be poked</b></td><td>Tap Claude for one of ten little reactions: a hop, a spin, a wink, a peekaboo. Tap four times fast for a full turn. Tap the world too: knock on the cottage, shake an apple off the tree, stoke the fire, flick the ball.</td></tr>
<tr><td><b>Plays nice</b></td><td>Adds only its own Claude Code hooks and never touches yours. No network access, no root, no dependencies. Built from source on your Mac.</td></tr>
</table>

---

## Quick Install

You need a MacBook Pro with a Touch Bar, the Xcode Command Line Tools (`xcode-select --install`) and [Claude Code](https://code.claude.com), in any terminal or in the Claude desktop app.

**Let Claude Code do it.** Paste this into a Claude Code session. It reviews the code with you before anything runs:

```text
Install Claude Touchbar for me from https://github.com/kenny2077/claude-touchbar.
1. Clone it to ~/claude-touchbar.
2. Before running anything, read install.sh and hooks/claudebar-hook.sh. Check that they make no network calls, need no root, and only add hook entries containing "claudebar-hook" to ~/.claude/settings.json. Tell me what you found.
3. If it checks out, ask me, then run ./install.sh.
```

**Or by hand:**

```bash
git clone https://github.com/kenny2077/claude-touchbar.git
cd claude-touchbar
./install.sh            # build, add the hooks, start
./install.sh --login    # the same, and start at every login
```

Look at your Touch Bar. Claude is there. Start a Claude Code session and watch it get to work.

| | |
|---|---|
| Update | `git pull && ./install.sh` |
| Uninstall | `./install.sh --uninstall` (removes the hooks, the login item and its files) |
| Hooks only | `./install.sh --hooks-only` (edits `~/.claude/settings.json`, nothing else) |

## What you'll see

<table>
<tr>
<td width="50%"><img src="assets/work.gif" alt="Searching, typing, testing, surfing, shipping, subagents, thinking and pacing" width="100%"></td>
<td width="50%"><img src="assets/touch.gif" alt="Tap reactions: giggle, hop, cheer, look around, drop in, jump and turn, spin, march, wink, peekaboo" width="100%"></td>
</tr>
<tr>
<td align="center"><b>While Claude Code works</b></td>
<td align="center"><b>When you tap Claude</b></td>
</tr>
</table>

<p align="center"><img src="assets/worlds.png" alt="The fourteen worlds, top to bottom: riverside home, moon outpost, under the sea, pirate island, tea village, dino jungle, neon city, block world, dungeon, desert ruins, factory floor, alpine summit, extraction zone, mythic mountain" width="100%"></p>
<p align="center"><b>Fourteen worlds, a new one every day (or pick one from the menu bar)</b></p>

Every animation, and what triggers it, is listed in **[docs/animations.md](docs/animations.md)**.

## Everyday use

| Action | How |
|---|---|
| Show or hide Claude | Menu bar icon → Show on Touch Bar / Hide from Touch Bar |
| Preview any animation | Menu bar icon → Preview ▸ Working, Thinking, Status, Idle, World, Touch |
| Jump to the session that needs you | Tap Claude while it is waving at you |
| Make Claude walk somewhere | Drag your finger along the bar while it is idle |
| Quit | Menu bar icon → Quit |

When several Claude Code sessions run at once, Claude shows the one that matters most: a session that needs you, then one that failed, then one that is working.

## How it works

```
Claude Code ──hooks──► hooks/claudebar-hook.sh ──writes──► ~/.claude/claudebar/sessions/<id>
                                                                    │
Claude Touchbar.app (menu bar, no Dock icon) ◄──── polls 2.5×/s ────┘
   ├─ Activity: merges all sessions into one state
   ├─ Director: picks what Claude does next (work, idle acts, taps)
   └─ Renderer: draws the stage from rectangles, 60 fps at work, 30 fps idle, none while the screen sleeps
```

The app takes over the full Touch Bar with the same private API that MTMR and Pock use. On 2020+ 13" models Esc and Touch ID are physical keys, so nothing you need is hidden. More in **[docs/architecture.md](docs/architecture.md)**.

## Troubleshooting

- **The Touch Bar goes dark after a minute.** That is macOS dimming it when no keyboard or mouse input arrives. Claude Touchbar leaves this alone on purpose: keeping the bar awake would also stop your Mac from locking.
- **Claude never starts working.** Run `./install.sh --hooks-only`, then start a new Claude Code session.
- **The bar is black or shows the system strip.** Quit from the menu bar icon and run `open "build/Claude Touchbar.app"`.
- **Claude keeps waving after I approved a permission.** Claude Code sends no event when you approve a prompt, so the wave lasts until the tool finishes.

## Development

```bash
./build.sh                                  # builds build/Claude Touchbar.app
tests/run.sh                                # Swift checks: activity, director, world, app helpers
sh tests/hook_test.sh                       # hook states, Bash command sorting, Otty pane id
sh tests/install_test.sh                    # the installer never touches other tools' hooks
tools/render.sh sheet.png 0.5,2             # offline contact sheet of every animation
tools/gif.sh story.gif story                # the README hero GIF
tools/gif.sh touch.gif clips spin,wink      # any moods as a GIF
screencapture -b -x touchbar.png            # screenshot the real Touch Bar
```

Commits follow [Conventional Commits](https://www.conventionalcommits.org/). See [CONTRIBUTING.md](CONTRIBUTING.md).

Not affiliated with Anthropic. Claude is a trademark of Anthropic.

## License

MIT. See [LICENSE](LICENSE).
