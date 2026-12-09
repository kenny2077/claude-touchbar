#!/bin/sh
# Builds Claude Touchbar, installs its Claude Code hooks, and starts it.
#   ./install.sh                build + hooks + launch
#   ./install.sh --login        also start Claude Touchbar automatically when you log in
#   ./install.sh --uninstall    remove hooks, login item and files
#   --hooks-only                only edit ~/.claude/settings.json (no build, no launch)
# Only hook entries whose command contains "claudebar-hook" are ever added or removed.
set -e
cd "$(dirname "$0")"
HOOK_DIR="$HOME/.claude/claudebar"
SETTINGS="$HOME/.claude/settings.json"
AGENT="$HOME/Library/LaunchAgents/com.claudetouchbar.app.plist"
OLD_AGENT="$HOME/Library/LaunchAgents/com.touchbarclaude.app.plist"
APP="build/Claude Touchbar.app"

mode=install; login=0; hooks_only=0
for a in "$@"; do
  case "$a" in
    --uninstall) mode=uninstall ;;
    --login) login=1 ;;
    --hooks-only) hooks_only=1 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

edit_settings() {
  mkdir -p "$(dirname "$SETTINGS")"
  [ "$1" = install ] && [ -f "$SETTINGS" ] && cp "$SETTINGS" "$SETTINGS.claudebar-backup"
  python3 -I - "$SETTINGS" "$1" <<'PY'
import json, os, sys
path, mode = sys.argv[1], sys.argv[2]
s = json.load(open(path)) if os.path.exists(path) else {}
ours = lambda h: "claudebar-hook" in h.get("command", "")

# Drop our entries everywhere (a group shared with other tools keeps their entries).
hooks = s.get("hooks", {})
for ev in list(hooks):
    groups = []
    for g in hooks[ev]:
        rest = [h for h in g.get("hooks", []) if not ours(h)]
        if rest:
            groups.append({**g, "hooks": rest})
    if groups:
        hooks[ev] = groups
    else:
        del hooks[ev]
if "claudebar" in s.get("statusLine", {}).get("command", ""):
    s.pop("statusLine")   # the old status line capture is gone

if mode == "install":
    cmd = lambda arg: '"$HOME/.claude/claudebar/claudebar-hook.sh" ' + arg
    wanted = [
        ("SessionStart", None, "start"), ("UserPromptSubmit", None, "prompt"),
        ("PreToolUse", "*", "pretool"), ("PostToolUse", "*", "posttool"), ("PostToolUseFailure", "*", "toolfail"),
        ("PermissionRequest", None, "permission"), ("PermissionDenied", None, "denied"),
        ("PreCompact", None, "compact"), ("PostCompact", None, "compactend"),
        ("SubagentStart", None, "substart"), ("SubagentStop", None, "substop"),
        ("Stop", None, "stop"), ("StopFailure", None, "stopfail"), ("SessionEnd", None, "end"),
    ]
    for ev, matcher, arg in wanted:
        g = {"hooks": [{"type": "command", "command": cmd(arg), "timeout": 5}]}
        if matcher:
            g = {"matcher": matcher, **g}
        hooks.setdefault(ev, []).append(g)

if hooks:
    s["hooks"] = hooks
else:
    s.pop("hooks", None)
json.dump(s, open(path, "w"), indent=2)
print("Claude Touchbar hooks", "installed in" if mode == "install" else "removed from", path)
PY
}

if [ "$mode" = uninstall ]; then
  edit_settings uninstall
  [ "$hooks_only" = 1 ] && exit 0
  launchctl unload "$AGENT" 2>/dev/null || true
  rm -f "$AGENT"
  pkill -x ClaudeTouchbar 2>/dev/null || true
  rm -rf "$HOOK_DIR"
  echo "Claude Touchbar removed."
  exit 0
fi

if [ "$hooks_only" = 1 ]; then
  edit_settings install
  exit 0
fi

./build.sh
mkdir -p "$HOOK_DIR"
cp hooks/claudebar-hook.sh "$HOOK_DIR/claudebar-hook.sh"
chmod +x "$HOOK_DIR/claudebar-hook.sh"
rm -f "$HOOK_DIR/claudebar-statusline.sh"
edit_settings install

# Retire the upstream app (Touchbar Claude) if it is still around.
pkill -x TouchbarClaude 2>/dev/null || true
if [ -f "$OLD_AGENT" ]; then launchctl unload "$OLD_AGENT" 2>/dev/null || true; rm -f "$OLD_AGENT"; fi

if [ "$login" = 1 ]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.claudetouchbar.app</string>
  <key>ProgramArguments</key><array><string>$(pwd)/$APP/Contents/MacOS/ClaudeTouchbar</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
PLIST
  launchctl unload "$AGENT" 2>/dev/null || true
  launchctl load "$AGENT"
  echo "Claude Touchbar will start at login."
fi

pkill -x ClaudeTouchbar 2>/dev/null || true
sleep 0.5
open "$APP"
echo "Claude Touchbar is running. Look at your Touch Bar."
