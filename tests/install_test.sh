#!/bin/sh
# Installer checks: ./install.sh --hooks-only edits only our hook entries in a throwaway HOME.
cd "$(dirname "$0")/.."
pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
fresh() { HOME=$(mktemp -d); export HOME; mkdir -p "$HOME/.claude"; S="$HOME/.claude/settings.json"; }
py() { python3 -I -c "$1" "$S"; }   # py <code using sys.argv[1]> -> exit status is the check

FOREIGN='{
  "model": "opus",
  "hooks": {
    "Stop": [{"hooks": [{"type": "command", "command": "OTTY_CLI=x /Applications/Otty.app/x/otty-hook.sh idle \"$PPID\""}]}],
    "PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "rtk hook claude"}]}],
    "PostToolUse": [{"hooks": [{"type": "command", "command": "otty posttool"},
                               {"type": "command", "command": "\"$HOME/.claude/claudebar/claudebar-hook.sh\" working"}]}]
  },
  "statusLine": {"type": "command", "command": "\"$HOME/.claude/claudebar/claudebar-statusline.sh\""}
}'
# The same settings with every claudebar entry removed: what must survive.
EXPECT='{"model": "opus", "hooks": {
  "Stop": [{"hooks": [{"type": "command", "command": "OTTY_CLI=x /Applications/Otty.app/x/otty-hook.sh idle \"$PPID\""}]}],
  "PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "rtk hook claude"}]}],
  "PostToolUse": [{"hooks": [{"type": "command", "command": "otty posttool"}]}]}}'

COUNT='import json,sys; s=json.load(open(sys.argv[1]))
n=sum(1 for gs in s.get("hooks",{}).values() for g in gs for h in g["hooks"] if "claudebar-hook" in h["command"])
print(n)'
STRIP='import json,sys; s=json.load(open(sys.argv[1]))
for ev in list(s.get("hooks",{})):
    gs=[]
    for g in s["hooks"][ev]:
        g=dict(g); g["hooks"]=[h for h in g["hooks"] if "claudebar-hook" not in h["command"]]
        if g["hooks"]: gs.append(g)
    if gs: s["hooks"][ev]=gs
    else: del s["hooks"][ev]
print(json.dumps(s, sort_keys=True))'
norm() { printf '%s' "$1" | python3 -I -c 'import json,sys; print(json.dumps(json.load(sys.stdin), sort_keys=True))'; }

fresh; printf '%s' "$FOREIGN" > "$S"
sh install.sh --hooks-only >/dev/null || bad "install exit"
[ "$(py "$COUNT")" = 14 ] && ok || bad "14 claudebar hooks after install (got $(py "$COUNT"))"
[ "$(py "$STRIP")" = "$(norm "$EXPECT")" ] && ok || bad "foreign hooks and keys unchanged"
py 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit("statusLine" in s)' && ok || bad "old claudebar statusLine removed"
[ -f "$S.claudebar-backup" ] && ok || bad "backup written"
py 'import json,sys; s=json.load(open(sys.argv[1])); h=s["hooks"]
want={"SessionStart":"start","UserPromptSubmit":"prompt","PreToolUse":"pretool","PostToolUse":"posttool",
 "PostToolUseFailure":"toolfail","PermissionRequest":"permission","PermissionDenied":"denied","PreCompact":"compact",
 "PostCompact":"compactend","SubagentStart":"substart","SubagentStop":"substop","Stop":"stop","StopFailure":"stopfail","SessionEnd":"end"}
for ev,arg in want.items():
    cmds=[x["command"] for g in h[ev] for x in g["hooks"] if "claudebar-hook" in x["command"]]
    assert cmds==["\"$HOME/.claude/claudebar/claudebar-hook.sh\" "+arg], (ev,cmds)
assert "Interrupt" not in h' && ok || bad "event -> argument mapping"

sh install.sh --hooks-only >/dev/null
[ "$(py "$COUNT")" = 14 ] && ok || bad "idempotent (got $(py "$COUNT"))"

sh install.sh --uninstall --hooks-only >/dev/null || bad "uninstall exit"
[ "$(py 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])), sort_keys=True))')" = "$(norm "$EXPECT")" ] && ok || bad "uninstall leaves exactly the foreign settings"

fresh; sh install.sh --hooks-only >/dev/null
[ "$(py "$COUNT")" = 14 ] && ok || bad "missing settings.json -> created with ours"
py 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit(sorted(s)!=["hooks"])' && ok || bad "created settings has only hooks"

fresh; printf '{"statusLine": {"type": "command", "command": "my-line.sh"}}' > "$S"
sh install.sh --hooks-only >/dev/null
py 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit(s["statusLine"]["command"]!="my-line.sh")' && ok || bad "foreign statusLine kept"

echo "$pass passed, $fail failed"
exit "$fail"
