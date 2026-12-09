#!/bin/sh
# Claude Touchbar hook: records what each Claude Code session is doing.
# Usage: claudebar-hook.sh start|prompt|pretool|posttool|toolfail|permission|denied|compact|compactend|substart|substop|stop|stopfail|end
# Writes ~/.claude/claudebar/sessions/<sid>:  state since workStart updated tool agents
#        ~/.claude/claudebar/meta/<sid>:      transcript_path / cwd / OTTY_PANE_ID (one per line)
# Must stay silent on stdout (UserPromptSubmit output would be added to the prompt) and always exit 0.

event="$1"
base="$HOME/.claude/claudebar"
dir="$base/sessions"; meta="$base/meta"
mkdir -p "$dir" "$meta" 2>/dev/null

input=$(cat)
field() {
  v=$(printf '%s' "$input" | plutil -extract "$1" raw -o - - 2>/dev/null) || v=""
  case "$v" in *"Could not extract"*) v="" ;; esac
  printf '%s' "$v"
}

sid=$(field session_id | tr -cd 'A-Za-z0-9_-')
[ -z "$sid" ] && sid=default
f="$dir/$sid"

if [ "$event" = "end" ]; then
  rm -f "$f" "$meta/$sid"
  exit 0
fi
# SessionStart after a compaction fires mid-turn: PostCompact already handled it.
[ "$event" = "start" ] && [ "$(field source)" = "compact" ] && exit 0

bash_kind() {
  cmd=$(field tool_input.command | tr 'A-Z' 'a-z' | tr -d '\n' | cut -c1-400)
  if   printf '%s' "$cmd" | grep -Eq 'git (commit|push)|gh (pr|release) |npm publish|docker push|(vercel|netlify|wrangler|fly|firebase|railway|heroku).* deploy|(vercel|netlify) .*--prod|kubectl apply|terraform apply'; then echo ship
  elif printf '%s' "$cmd" | grep -Eq '(^|[ ;&|])(pytest|vitest|jest|mocha|rspec|phpunit)|(npm|yarn|pnpm|bun)( run)? test|(go|cargo|swift|dotnet|mvn|gradle) test|playwright test|xcodebuild test'; then echo test
  elif printf '%s' "$cmd" | grep -Eq '(npm|yarn|pnpm|bun) (install|add|ci|i )|npm i$|pip3? install|brew install|cargo (add|install)|bundle install|poetry (add|install)|apt(-get)? install|go (get|install)|gem install'; then echo install
  elif printf '%s' "$cmd" | grep -Eq 'build|(^|[ ;&|])(make|tsc|swiftc|webpack|vite|esbuild|cargo run|xcodebuild)( |$)'; then echo build
  else   # the first real command (after any "cd …&&" / "cd …;" prefix) picks an existing animation
    first=$(printf '%s' "$cmd" | sed -E 's/^[[:space:]]*(cd[[:space:]]+[^;&|]*(&&|;)[[:space:]]*)*//' | awk '{print $1}')
    case "${first##*/}" in
      grep|rg|find) echo search ;;
      cat|head|tail|sed|awk|ls|less) echo read ;;
      curl|wget) echo web ;;
      gh) echo ship ;;
      *) echo bash ;;
    esac
  fi
}
tool_kind() {
  case "$1" in
    Read) echo read ;;
    Grep|Glob|LS) echo search ;;
    WebFetch|WebSearch) echo web ;;
    Edit|MultiEdit|Write|NotebookEdit) echo edit ;;
    TodoWrite|TaskCreate|TaskUpdate) echo plan ;;
    Task|Agent) echo agent ;;
    mcp__*) echo mcp ;;
    Bash) bash_kind ;;
    *) echo other ;;
  esac
}

now=$(date +%s)
pstate=""; psince=$now; pwork=$now; ptool="-"; pagents=0
[ -f "$f" ] && read -r pstate psince pwork _pupd ptool pagents _rest < "$f"
case "$pagents" in ''|*[!0-9]*) pagents=0 ;; esac
case "$psince$pwork" in *[!0-9]*) psince=$now; pwork=$now ;; esac

tool="-"; agents=$pagents
case "$event" in
  start)      state=idle; agents=0 ;;
  prompt)     state=thinking; agents=0 ;;
  pretool)
    name=$(field tool_name)
    if [ "$name" = "AskUserQuestion" ]; then state=waiting; tool=question
    else state=working; tool=$(tool_kind "$name"); fi ;;
  posttool)   state=thinking ;;
  toolfail)   if [ "$(field is_interrupt)" = "true" ]; then state=idle; else state=oops; fi ;;
  permission) state=waiting; tool=permission ;;
  denied)     state=denied ;;
  compact)    state=compacting ;;
  compactend) if [ "$(field trigger)" = "manual" ]; then state=idle; else state=thinking; fi ;;
  substart)   state=${pstate:-thinking}; tool=$ptool; agents=$((pagents + 1)) ;;
  substop)    state=${pstate:-thinking}; tool=$ptool; agents=$((pagents > 0 ? pagents - 1 : 0)) ;;
  stop)       state=done; agents=0 ;;
  stopfail)   state=broken; agents=0 ;;
  *)          exit 0 ;;
esac

busy() { case "$1" in thinking|working|waiting|oops|denied|compacting) return 0 ;; esac; return 1; }
since=$now; work=$now
[ "$event" != "prompt" ] && busy "$pstate" && work=$pwork
[ "$state" = "$pstate" ] && since=$psince

printf '%s %s %s %s %s %s\n' "$state" "$since" "$work" "$now" "$tool" "$agents" > "$f.$$" && mv -f "$f.$$" "$f"

# Where the transcript lives (interrupt detection) and which Otty pane to bring forward on tap.
# Written at session start / each prompt (or when missing) to keep tool events fast.
case "$event" in start|prompt) ;; *) [ -f "$meta/$sid" ] && exit 0 ;; esac
pane=$(printf '%s' "${OTTY_PANE_ID:-}" | tr -cd 'A-Za-z0-9_')
printf '%s\n%s\n%s\n' "$(field transcript_path | tr -d '\n')" "$(field cwd | tr -d '\n')" "$pane" > "$meta/$sid.$$" \
  && mv -f "$meta/$sid.$$" "$meta/$sid"
exit 0
