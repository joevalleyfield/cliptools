# cliptools

Custom oh-my-zsh plugin providing **clipboard helpers** for macOS.

## Features

- `clipfiles` — copy a bundle of file paths and their contents into the macOS clipboard (`pbcopy`) in a **ChatGPT-friendly** format.
  - Wraps each file in `BEGIN/END` markers.
  - Uses Markdown fences with language and filename metadata.
  - Skips or truncates binary/oversized files (configurable).
  - Supports absolute or project-relative paths.
- Designed for workflows where you want to share **project-local history**, **code bundles**, or reproducible snippets with an LLM assistant.

## Installation

1. Clone/copy this directory into `~/.oh-my-zsh/custom/plugins/cliptools`.
2. Add the plugin to your `.zshrc`:

```zsh
plugins=(git cliptools)
```

3. Reload your shell (`exec zsh`).

## Usage

```zsh
clipfiles path/to/file1.py path/to/file2.cpp
clipfiles --relative --max-bytes 200000 $(git ls-files ':!*.png')
```

## Notes

- Built on `pbcopy`/`pbpaste`.
- Complements other custom plugins like `zsh-history-hook`.
- Useful keywords for searching back to this context:  
  **pbcopy**, **append**, **clipfiles**, **oh-my-zsh custom plugin**, **zsh-history-hook**, **project-local history**.
