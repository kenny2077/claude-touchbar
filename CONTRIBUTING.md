# Contributing

## Build and check

```bash
./build.sh                                # compile the app
tests/run.sh                              # Swift checks
sh tests/hook_test.sh                     # hook checks
sh tests/install_test.sh                  # installer checks
tools/gif.sh preview.gif clips spin,wink  # render any moods as a GIF
screencapture -b -x touchbar.png          # look at the result on the Touch Bar
```

Every change to an animation should come with a Touch Bar screenshot, a GIF from `tools/gif.sh`, or a contact sheet from `tools/render.sh` in the PR. New behaviour in the director or the hook comes with a check in `tests/`.

How the parts fit together: [docs/architecture.md](docs/architecture.md). What every animation is for: [docs/animations.md](docs/animations.md).

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

```
feat(stage): Claude walks to where an act happens
fix(hook): ignore SessionStart after compaction
refactor(renderer): split poses out of Mascot.swift
docs: describe the hide-and-seek rules
chore: bump minimum macOS version
```

Common scopes: `stage`, `director`, `renderer`, `hook`, `install`, `menu`.

## Rules

- No network access, no root, no new dependencies.
- The hook must stay silent on stdout and fast (< 50 ms).
- The installer touches only hook entries that contain `claudebar-hook`.
- Never fake user activity to keep the Touch Bar awake.
