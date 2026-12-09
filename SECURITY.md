# Security

Claude Touchbar runs on your Mac next to Claude Code, so it is built to touch as little as possible.

## What it does

| Part | Access |
|---|---|
| `hooks/claudebar-hook.sh` | Reads Claude Code's hook JSON on stdin. Writes small state files under `~/.claude/claudebar/`. Prints nothing, runs no commands from the input, makes no network calls. |
| `install.sh` | Builds the app with `swiftc`, copies the hook to `~/.claude/claudebar/`, and adds hook entries to `~/.claude/settings.json` after backing it up to `settings.json.claudebar-backup`. It adds and removes only entries whose command contains `claudebar-hook`; other tools' hooks are never changed. `--login` adds a LaunchAgent for your user. |
| `Claude Touchbar.app` | Reads the state files and the tail of the session transcript (to spot an interrupted turn). Draws the Touch Bar. Opens `otty://` links when you tap to jump to a pane. |

It never asks for root, opens no network connections, has no dependencies, and is built from source on your machine. It does not fake keyboard or mouse input, so it never stops your Mac from dimming or locking.

The app uses a private macOS Touch Bar API (the same one MTMR and Pock use). A future macOS update could break it; it cannot be used to read other apps' input.

## Reporting a problem

Please do not open a public issue for a security problem. Use GitHub's **Report a vulnerability** button on the Security tab of this repository, with steps to reproduce. You will get an answer within a week.
