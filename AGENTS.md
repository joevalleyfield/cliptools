# Repository Guidelines

## Project Structure & Module Organization
- `cliptools.plugin.zsh` holds all shipped functions (`clipfiles`, `cliprun`, `cliprender`, `clipclear`) plus helpers prefixed with `__clip_*`. It is sourced as an oh-my-zsh plugin but can also be `source`d directly while iterating.
- `features/` contains the behavior contract: `.feature` files describe scenarios, `runner.sh` executes them, and `steps.sh` defines Zsh step implementations. Tests rely on macOS clipboard utilities (`pbcopy`, `pbpaste`) and the session ledger at `~/.cliptools/session.jsonl`.

## Build, Test, and Development Commands
- No build step; edit `cliptools.plugin.zsh` directly.
- Reload during development: `source cliptools.plugin.zsh` in a fresh shell to pick up changes.
- Full test run: `./features/runner.sh`.
- Single feature: `./features/runner.sh features/basic.feature`.
- Quick sanity for a command: `cliprun echo hi` (ledger + clipboard), `clipfiles README.md` (bundle formatting).

## Coding Style & Naming Conventions
- Shell language: Zsh with POSIX-leaning utilities; avoid external deps beyond macOS defaults.
- Indentation is 2 spaces; prefer `[[ … ]]`, `local` variables, and `command` prefixes to bypass aliases/functions.
- Private helpers use `__clip_*`; user-facing functions remain `clip*`. Keep argument parsing minimal and explicit; favor `printf` over `echo` for predictable output.
- Preserve bundle/ledger formats exactly (BEGIN/END blocks, language fences, byte counts); changes must be reflected in tests.

## Testing Guidelines
- Extend `.feature` files for new behavior; mirror every observable change with a scenario (clipboard output, ledger entries, truncation, binary skipping, append semantics).
- Run `./features/runner.sh` before submitting. If tests depend on clipboard state, start from a clean ledger (`clipclear`).
- Use temporary fixtures under `features/` when possible; avoid writing outside `~/.cliptools`.

## Commit & Pull Request Guidelines
- Commit messages: short, imperative subjects (e.g., “Add append flag handling”), optionally followed by concise body bullets when context is non-obvious.
- PRs should include: summary of behavior change, test commands run, and any macOS-specific considerations (clipboard, file detection). Link issues when relevant and add before/after snippets for bundle output when UI/formatting changes.

## Safety & Configuration Tips
- Clipboard and ledger contents may include sensitive data; clear with `clipclear` after testing.
- When introducing new flags or output shapes, document them in `README.md` and add regression scenarios in `features/`.
