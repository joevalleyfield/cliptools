# Copy files to clipboard in a ChatGPT-friendly bundle.
# Usage:
#   clipfiles [--relative] [--max-bytes N] [--no-skip-binary] FILE...
# Examples:
#   clipfiles src/app.py README.md
#   clipfiles --relative --max-bytes 200000 $(git ls-files ':!*.png')

__clipfiles_help() {
  cat <<'EOF'
Usage: clipfiles [--relative] [--max-bytes N] [--no-skip-binary] FILE...

Copies a bundle of files to the macOS clipboard (pbcopy) in an LLM-friendly format:
- BEGIN/END section per file
- Markdown code fences with language + filename
- Skips binary-like files unless --no-skip-binary
- --relative shows paths relative to git root (or CWD)
- --max-bytes N truncates large files to N bytes (prints note)

Examples:
  clipfiles README.md src/app.py
  clipfiles --relative --max-bytes 200000 $(git ls-files ':!*.png')
EOF
}

clipfiles() {
  local REL=0 MAX_BYTES=0 SKIP_BIN=1

  # Parse flags
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help) __clipfiles_help; return 0 ;;
      --relative) REL=1; shift ;;
      --max-bytes) MAX_BYTES="$2"; shift 2 ;;
      --no-skip-binary) SKIP_BIN=0; shift ;;
      --) shift; break ;;
      -*) echo "clipfiles: unknown option: $1" >&2; return 2 ;;
      *) break ;;
    esac
  done
  if [[ $# -lt 1 ]]; then
    echo "Usage: clipfiles [--relative] [--max-bytes N] [--no-skip-binary] FILE..." >&2
    return 2
  fi


  __clip_lang() {
    local f="$1" ext base
    base="${f##*/}"
    ext="${f##*.}"
    ext="$(printf '%s' "$ext" | command tr 'A-Z' 'a-z')"
    case "$ext" in
      c) echo c ;;
      cc|cxx|cpp|hpp|hh|hxx) echo cpp ;;
      h) echo c ;;
      py) echo python ;;
      ipynb) echo json ;;
      js|mjs|cjs) echo javascript ;;
      ts) echo typescript ;;
      jsx) echo jsx ;;
      tsx) echo tsx ;;
      json) echo json ;;
      yml|yaml) echo yaml ;;
      toml) echo toml ;;
      ini|cfg|conf) echo ini ;;
      md|markdown) echo markdown ;;
      sh|bash|zsh) echo bash ;;
      fish) echo fish ;;
      html|htm) echo html ;;
      css|scss|sass|less) echo css ;;
      sql) echo sql ;;
      go) echo go ;;
      rs) echo rust ;;
      java) echo java ;;
      kt) echo kotlin ;;
      php) echo php ;;
      rb) echo ruby ;;
      mk) echo make ;;
      cmake) echo cmake ;;
      txt) echo text ;;
      *)
        case "$base" in
          .env*) echo ini ;;
          Dockerfile) echo dockerfile ;;
          Makefile) echo make ;;
          CMakeLists.txt) echo cmake ;;
          *) echo "" ;;
        esac
      ;;
    esac
  }

  __clip_abspath() {
    local f="$1" dir base
    dir="$(cd "$(command dirname "$f")" 2>/dev/null && pwd -P)" || return 1
    base="$(command basename "$f")"
    printf "%s/%s" "$dir" "$base"
  }

  __clip_relpath() {
    local abs="$1" root
    if command -v git >/dev/null 2>&1 && git rev-parse --show-toplevel >/dev/null 2>&1; then
      root="$(git rev-parse --show-toplevel)"
    else
      root="$PWD"
    fi
    case "$abs" in
      "$root"/*) printf "%s" "${abs#$root/}" ;;
      *) printf "%s" "$abs" ;;
    esac
  }

  __clip_is_binary() {
    local f="$1" mime
    if command -v file >/dev/null 2>&1; then
      mime="$(command file -b --mime-type "$f" 2>/dev/null)"
      [[ "$mime" == text/* || "$mime" == application/json || "$mime" == application/xml ]] && return 1
      [[ "$mime" == application/*yaml* ]] && return 1
      return 0
    fi
    LC_ALL=C command grep -q $'\000' "$f" 2>/dev/null
  }

  local out tmp had_warn=0
  tmp="$(command mktemp -t clipfiles.XXXXXX)" || { echo "mktemp failed" >&2; return 1; }
  # echo "[debug] tmp=$tmp" >&2

  {
    printf "##### FILE BUNDLE (%s files) #####\n\n" "$#"
    local f abs showpath lang size bytes
    for f in "$@"; do
      if [[ ! -e "$f" ]]; then
        printf "##### BEGIN FILE: %s (NOT FOUND)\n##### END FILE\n\n" "$f"
        had_warn=1
        continue
      fi
      abs="$(__clip_abspath "$f")" || abs="$f"
      showpath="$abs"
      [[ $REL -eq 1 ]] && showpath="$(__clip_relpath "$abs")"

      if [[ -d "$f" ]]; then
        printf "##### BEGIN FILE: %s (DIRECTORY)\n" "$showpath"
        printf "This is a directory; skipping contents. Consider archiving or selecting specific files.\n"
        printf "##### END FILE\n\n"
        continue
      fi

      if [[ $SKIP_BIN -eq 1 ]] && __clip_is_binary "$f"; then
        size=$(command stat -f%z "$f" 2>/dev/null || command wc -c <"$f")
        printf "##### BEGIN FILE: %s (BINARY, %s bytes)\n" "$showpath" "$size"
        printf "Binary-like file skipped. Provide a text representation if needed.\n"
        printf "##### END FILE\n\n"
        continue
      fi

      lang="$(__clip_lang "$f")"
      bytes=$(command wc -c <"$f" 2>/dev/null || echo 0)
      # bytes is space-padded on BSD wc; strip all whitespace to get a clean integer
      bytes="${bytes//[[:space:]]/}"
      printf "##### BEGIN FILE: %s (%s bytes)\n" "$showpath" "$bytes"
      if [[ -n "$lang" ]]; then
        printf '```%s filename="%s"\n' "$lang" "$showpath"
      else
        printf '``` filename="%s"\n' "$showpath"
      fi

      if [[ $MAX_BYTES -gt 0 && $bytes -gt $MAX_BYTES ]]; then
        # printf "[debug] emitting %s bytes from %s\n" "$bytes" "$showpath" "into $f with head">&2
        command head -c "$MAX_BYTES" "$f"
        printf '\n```\n'
        printf "_[Truncated to %s bytes out of %s]_\n" "$MAX_BYTES" "$bytes"
      else
        # printf "[debug] emitting %s (all the) bytes from %s\n" "$bytes" "$showpath" "into $f with cat">&2
        command cat "$f"
        printf '\n```\n'
      fi

      printf "##### END FILE\n\n"
    done
  } >"$tmp"

  # clipboard + cleanup
  command pbcopy < "$tmp"
  #command rm -f "$tmp"

  if [[ $had_warn -ne 0 ]]; then
    echo "clipfiles: completed with warnings (see NOT FOUND/BINARY markers). Bundle is in clipboard." >&2
  else
    echo "clipfiles: bundle copied to clipboard." >&2
  fi
}
