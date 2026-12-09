#!/bin/sh
# Hook checks: run hooks/claudebar-hook.sh against inline JSON in a throwaway HOME.
cd "$(dirname "$0")/.."
HOOK="$PWD/hooks/claudebar-hook.sh"
pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }

fresh() { HOME=$(mktemp -d); export HOME; S="$HOME/.claude/claudebar/sessions"; M="$HOME/.claude/claudebar/meta"; }
# run <event> <json>: runs the hook, fails the case if it printed anything
run() {
  out=$(printf '%s' "$2" | sh "$HOOK" "$1"); code=$?
  [ -z "$out" ] || bad "$1 printed to stdout: $out"
  [ "$code" = 0 ] || bad "$1 exit $code"
}
field() { cut -d' ' -f"$2" "$S/$1" 2>/dev/null; }   # field <sid> <n>
j() { printf '{"session_id":"s1","transcript_path":"/tmp/t.jsonl","cwd":"/tmp/proj"%s}' "$1"; }

fresh; run prompt "$(j)"
[ "$(field s1 1) $(field s1 5) $(field s1 6)" = "thinking - 0" ] && ok || bad "prompt -> thinking - 0 (got $(cat "$S/s1"))"

fresh; run pretool "$(j ',"tool_name":"Read"')"
[ "$(field s1 1) $(field s1 5)" = "working read" ] && ok || bad "pretool_read"

fresh; run pretool "$(j ',"tool_name":"Bash","tool_input":{"command":"python -m pytest -q"}')"
[ "$(field s1 5)" = "test" ] && ok || bad "pretool_pytest (got $(field s1 5))"

fresh; run pretool "$(j ',"tool_name":"Bash","tool_input":{"command":"echo hi"}')"
[ "$(field s1 5)" = "bash" ] && ok || bad "pretool_plain_bash (got $(field s1 5))"

# Bash commands mapped to existing animations (first real command, after any cd prefix)
bashcase() {   # bashcase <name> <command> <expected kind>
  fresh; run pretool "$(j ",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"$2\"}")"
  [ "$(field s1 5)" = "$3" ] && ok || bad "$1: '$2' -> $3 (got $(field s1 5))"
}
bashcase grep "grep -rn foo ." search
bashcase rg "rg x" search
bashcase find "find . -name y" search
bashcase cat "cat a.txt" read
bashcase ls "ls -la" read
bashcase sed "sed -n 1,5p f" read
bashcase cd_prefix "cd /tmp && cat f | head" read
bashcase cd_chain "cd a; cd b && rg x" search
bashcase upper "  CAT README.md" read
bashcase curl "curl -s https://x" web
bashcase gh "gh pr create" ship
bashcase git_push "git push" ship
bashcase gh_issue "gh issue list" ship
bashcase python "python3 x.py" bash
bashcase git_status "git status" bash
bashcase pytest "pytest -q" test
bashcase npm "npm install" install

fresh; run pretool "$(j ',"tool_name":"mcp__github__get_me"')"
[ "$(field s1 5)" = "mcp" ] && ok || bad "pretool_mcp"

fresh; run pretool "$(j ',"tool_name":"AskUserQuestion"')"
[ "$(field s1 1) $(field s1 5)" = "waiting question" ] && ok || bad "ask"

fresh; run permission "$(j ',"tool_name":"Bash"')"
[ "$(field s1 1) $(field s1 5)" = "waiting permission" ] && ok || bad "permission"

fresh; run prompt "$(j)"; run toolfail "$(j ',"tool_name":"Bash","is_interrupt":true')"
[ "$(field s1 1)" = "idle" ] && ok || bad "toolfail_interrupt"

fresh; run prompt "$(j)"; run toolfail "$(j ',"tool_name":"Bash","is_interrupt":false')"
[ "$(field s1 1)" = "oops" ] && ok || bad "toolfail_oops"

fresh; run prompt "$(j)"; run start "$(j ',"source":"compact"')"
[ "$(field s1 1)" = "thinking" ] && ok || bad "start_compact keeps state"

fresh; run start "$(j ',"source":"startup"')"
[ "$(field s1 1)" = "idle" ] && ok || bad "start -> idle"

fresh; run prompt "$(j)"; run substart "$(j)"; run substart "$(j)"; run substop "$(j)"
[ "$(field s1 1) $(field s1 6)" = "thinking 1" ] && ok || bad "subagents count (got $(cat "$S/s1"))"

fresh; run prompt "$(j)"; run substop "$(j)"
[ "$(field s1 6)" = "0" ] && ok || bad "substop floors at 0"

fresh; run compact "$(j)"; [ "$(field s1 1)" = "compacting" ] && ok || bad "compact"
run compactend "$(j ',"trigger":"manual"')"; [ "$(field s1 1)" = "idle" ] && ok || bad "compactend manual"
run compactend "$(j ',"trigger":"auto"')"; [ "$(field s1 1)" = "thinking" ] && ok || bad "compactend auto"

fresh; run stop "$(j)"; [ "$(field s1 1)" = "done" ] && ok || bad "stop"
fresh; run stopfail "$(j ',"error":"rate_limit"')"; [ "$(field s1 1)" = "broken" ] && ok || bad "stopfail"
fresh; run denied "$(j)"; [ "$(field s1 1)" = "denied" ] && ok || bad "denied"

# workStart carries over within a turn
fresh; run prompt "$(j)"; w1=$(field s1 3); sleep 1; run pretool "$(j ',"tool_name":"Read"')"
[ "$(field s1 3)" = "$w1" ] && ok || bad "workStart carries over"

fresh; run prompt "$(j)"; run end "$(j)"
[ ! -e "$S/s1" ] && [ ! -e "$M/s1" ] && ok || bad "end removes files"

fresh; export OTTY_PANE_ID=abc_1; run prompt "$(j)"; unset OTTY_PANE_ID
[ "$(sed -n 3p "$M/s1")" = "abc_1" ] && [ "$(sed -n 1p "$M/s1")" = "/tmp/t.jsonl" ] && ok || bad "meta has transcript and pane id"

fresh; run prompt '{"session_id":"../../x"}'
[ -f "$S/x" ] && [ "$(ls "$S")" = "x" ] && [ ! -e "$HOME/.claude/x" ] && ok || bad "traversal"

fresh; run prompt 'not json'
[ -f "$S/default" ] && ok || bad "garbage -> default"

# Parallel hook runs (parallel tool calls) must not clash on the temp file.
fresh; run prompt "$(j)"
err=$( (for i in 1 2 3 4 5 6 7 8; do printf '%s' "$(j)" | sh "$HOOK" substart & done; wait) 2>&1 >/dev/null )
[ -z "$err" ] && [ -s "$S/s1" ] && ok || bad "parallel runs: no errors, state kept (stderr: $err)"

echo "$pass passed, $fail failed"
exit "$fail"
