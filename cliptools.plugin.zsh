# Cliptools: ledger-driven clipboard bundles for macOS + Zsh

# -------------------------
# Shared helpers
# -------------------------

__clip_ledger_path() {
  local path="${CLIPTOOLS_LEDGER:-$HOME/.cliptools/session.jsonl}"
  printf "%s" "$path"
}

__clip_ensure_dir() {
  local path="$1"
  /bin/mkdir -p "$path"
}

__clip_reset_ledger() {
  local ledger="$(__clip_ledger_path)" dir
  dir="$(command dirname "$ledger")"
  __clip_ensure_dir "$dir"
  : > "$ledger"
}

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
  dir="$(cd "$(command dirname "$f")" 2>/dev/null && pwd -P || echo "$PWD")"
  base="$(command basename "$f")"
  dir="$(printf '%s' "$dir" | tr '\\' '/')"
  printf "%s/%s" "$dir" "$base"
}

__clip_relpath() {
  local abs="$1" root root_real pwd_real
  if command -v git >/dev/null 2>&1 && git rev-parse --show-toplevel >/dev/null 2>&1; then
    root="$(git rev-parse --show-toplevel)"
  else
    root="$PWD"
  fi
  root_real="$(cd "$root" 2>/dev/null && pwd -P || echo "$root")"
  pwd_real="$(pwd -P || echo "$PWD")"
  root_real="$(printf '%s' "$root_real" | tr '\\' '/')"
  pwd_real="$(printf '%s' "$pwd_real" | tr '\\' '/')"
  abs="$(printf '%s' "$abs" | tr '\\' '/')"
  case "$abs" in
    "$root_real"/*) printf "%s" "${abs#$root_real/}" ;;
    "$pwd_real"/*) printf "%s" "${abs#$pwd_real/}" ;;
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

__clip_pbcopy() {
  if [[ -n "${CLIPTOOLS_FAKE_CLIPBOARD:-}" ]]; then
    cat > "${CLIPTOOLS_FAKE_CLIPBOARD}"
    return 0
  fi
  if command -v pbcopy >/dev/null 2>&1; then
    command pbcopy
    return 0
  fi
  if command -v clip.exe >/dev/null 2>&1; then
    clip.exe
    return 0
  fi
  if command -v powershell.exe >/dev/null 2>&1; then
    powershell.exe -Command "Get-Clipboard" > /dev/null 2>&1 && {
      cat | powershell.exe -Command "Set-Clipboard -InputObject (Get-Content -Raw -Encoding UTF8)"
      return 0
    }
  fi
  echo "cliptools: clipboard not found (pbcopy or clip.exe required)" >&2
  return 1
}

__clip_json_array() {
  # Prints a JSON array from provided arguments
  python3 - "$@" <<'PY'
import json, sys
print(json.dumps(sys.argv[1:]))
PY
}

__clip_shell_name() {
  local shell="${ZSH_NAME:-${SHELL##*/}}"
  [[ -n "$shell" ]] || shell="sh"
  printf "%s" "$shell"
}

__clip_append_entry() {
  local type="$1"; shift || true
  local ledger="$(__clip_ledger_path)" ts
  local -a envs
  ts="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  envs=( "LEDGER_PATH=$ledger" "ENTRY_TYPE=$type" "ENTRY_TS=$ts" )
  envs+=( "$@" )
  env "${envs[@]}" python3 - <<'PY'
import json, os, pathlib

ledger = os.environ["LEDGER_PATH"]
obj = {"ts": os.environ["ENTRY_TS"], "type": os.environ["ENTRY_TYPE"]}

def opt(name):
    v = os.environ.get(name)
    return v

def opt_int(name):
    v = os.environ.get(name)
    if v is None or v == "":
        return None
    try:
        return int(v)
    except ValueError:
        return None

def opt_bool(name):
    v = os.environ.get(name)
    if v is None:
        return None
    return v == "1"

for env_name, field in [
    ("ENTRY_PATH", "path"),
    ("ENTRY_LANG", "lang"),
    ("ENTRY_BLOB", "blob"),
    ("ENTRY_TEXT", "text"),
    ("ENTRY_TRANSCRIPT", "transcript"),
    ("ENTRY_EXIT", "exit"),
    ("ENTRY_SHELL", "shell"),
    ("ENTRY_SKIP", "skip_reason"),
]:
    val = opt(env_name)
    if val is not None:
        obj[field] = val

for env_name, field in [
    ("ENTRY_BYTES", "bytes"),
    ("ENTRY_CAPTURED", "captured_bytes"),
    ("ENTRY_EXIT", "exit"),
]:
    ival = opt_int(env_name)
    if ival is not None:
        obj[field] = ival

b = opt_bool("ENTRY_TRUNCATED")
if b is not None:
    obj["truncated"] = b

cmd_json = opt("ENTRY_CMD")
if cmd_json:
    try:
        obj["cmd"] = json.loads(cmd_json)
    except json.JSONDecodeError:
        obj["cmd"] = cmd_json

pathlib.Path(ledger).parent.mkdir(parents=True, exist_ok=True)
with open(ledger, "a", encoding="utf-8") as f:
    f.write(json.dumps(obj, ensure_ascii=False))
    f.write("\n")
PY
}

__clip_render_to_file() {
  local out="$1" ledger="$(__clip_ledger_path)"
  env LEDGER_PATH="$ledger" python3 - <<'PY' >"$out"
import json, os, sys, pathlib

ledger = os.environ["LEDGER_PATH"]
entries = []
p = pathlib.Path(ledger)
if p.exists():
    for line in p.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        try:
            entries.append(json.loads(line))
        except json.JSONDecodeError:
            continue

out = []
out.append(f"##### FILE BUNDLE ({len(entries)} entries) #####\n\n")

for ent in entries:
    t = ent.get("type", "")
    if t == "file":
        path = ent.get("path", "")
        skip = ent.get("skip_reason")
        if skip == "missing":
            out.append(f"##### BEGIN FILE: {path} (NOT FOUND)\n##### END FILE\n\n")
            continue
        if skip == "directory":
            out.append(f"##### BEGIN FILE: {path} (DIRECTORY)\n")
            out.append("This is a directory; skipping contents. Consider archiving or selecting specific files.\n")
            out.append("##### END FILE\n\n")
            continue
        if skip == "binary":
            size = ent.get("bytes", "?")
            out.append(f"##### BEGIN FILE: {path} (BINARY, {size} bytes)\n")
            out.append("Binary-like file skipped. Provide a text representation if needed.\n")
            out.append("##### END FILE\n\n")
            continue

        bytes_val = ent.get("bytes", "?")
        lang = ent.get("lang", "")
        blob = ent.get("blob", "")
        fence = f"```{lang} filename=\"{path}\"" if lang else f"``` filename=\"{path}\""
        out.append(f"##### BEGIN FILE: {path} ({bytes_val} bytes)\n")
        out.append(fence + "\n")
        out.append(blob)
        if not blob.endswith("\n"):
            out.append("\n")
        out.append("```\n")
        if ent.get("truncated"):
            cap = ent.get("captured_bytes")
            if cap is None:
                cap = len(blob.encode())
            out.append(f"_[Truncated to {cap} bytes out of {bytes_val}]_\n")
        out.append("##### END FILE\n\n")

    elif t == "cmd":
        cmd = ent.get("cmd", [])
        import shlex
        shell = ent.get("shell") or "sh"
        cmd_display = " ".join(shlex.quote(x) for x in cmd) if cmd else shell
        transcript = ent.get("transcript", "")
        out.append(f"##### BEGIN CMD ({cmd_display})\n")
        out.append(f"```{shell}\n")
        out.append(transcript)
        if not transcript.endswith("\n"):
            out.append("\n")
        out.append("```\n")
        out.append("##### END CMD\n\n")

    elif t in ("stdout", "stderr"):
        label = "STDOUT" if t == "stdout" else "STDERR"
        text = ent.get("text", "")
        size = len(text.encode())
        out.append(f"##### BEGIN {label} ({size} bytes)\n")
        out.append("```text\n")
        out.append(text)
        if not text.endswith("\n"):
            out.append("\n")
        out.append("```\n")
        out.append(f"##### END {label}\n\n")

sys.stdout.write("".join(out))
PY
}

__clip_render_and_copy() {
  local tmp
  tmp="$(command mktemp -t cliprender.XXXXXX)" || { echo "cliprender: mktemp failed" >&2; return 1; }
  __clip_render_to_file "$tmp" || { command rm -f "$tmp"; return 1; }
  __clip_pbcopy < "$tmp"
  command rm -f "$tmp"
}

__clip_capture_file_entry() {
  local f="$1" rel="$2" max_bytes="$3" skip_bin="$4"
  local abs showpath lang bytes captured truncated=0 blob skip_reason size

  if [[ ! -e "$f" ]]; then
    __clip_append_entry file "ENTRY_PATH=$f" "ENTRY_SKIP=missing"
    return 1
  fi

  abs="$(__clip_abspath "$f")" || abs="$f"
  showpath="$abs"
  [[ $rel -eq 1 ]] && showpath="$(__clip_relpath "$abs")"

  if [[ -d "$f" ]]; then
    __clip_append_entry file "ENTRY_PATH=$showpath" "ENTRY_SKIP=directory"
    return 0
  fi

  if [[ $skip_bin -eq 1 ]] && __clip_is_binary "$f"; then
    size=$(command wc -c <"$f" 2>/dev/null || echo 0)
    size="${size//[[:space:]]/}"
    __clip_append_entry file "ENTRY_PATH=$showpath" "ENTRY_SKIP=binary" "ENTRY_BYTES=$size"
    return 0
  fi

  lang="$(__clip_lang "$f")"
  bytes=$(command wc -c <"$f" 2>/dev/null || echo 0)
  bytes="${bytes//[[:space:]]/}"

  if [[ $max_bytes -gt 0 && $bytes -gt $max_bytes ]]; then
    blob="$(command head -c "$max_bytes" "$f")"
    captured="$max_bytes"
    truncated=1
  else
    blob="$(command cat "$f")"
    captured="$bytes"
  fi

  __clip_append_entry file \
    "ENTRY_PATH=$showpath" \
    "ENTRY_LANG=$lang" \
    "ENTRY_BLOB=$blob" \
    "ENTRY_BYTES=$bytes" \
    "ENTRY_CAPTURED=$captured" \
    "ENTRY_TRUNCATED=$truncated"
}

# -------------------------
# Commands
# -------------------------

clipfiles() {
  local REL=0 MAX_BYTES=0 SKIP_BIN=1 APPEND=0

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        cat <<'EOF'
Usage: clipfiles [--relative] [--max-bytes N] [--no-skip-binary] [--fresh|--append] FILE...

Copies a bundle of files to the macOS clipboard (pbcopy) using a ledger-backed session.
Flags:
  --relative         show paths relative to git root (or CWD)
  --max-bytes N      truncate files to N bytes (note is added)
  --no-skip-binary   include binary-like files verbatim
  --fresh            reset the ledger before adding entries (default)
  --append           keep existing ledger
EOF
        return 0
        ;;
      --relative) REL=1; shift ;;
      --max-bytes) MAX_BYTES="$2"; shift 2 ;;
      --no-skip-binary) SKIP_BIN=0; shift ;;
      --fresh) APPEND=0; shift ;;
      --append) APPEND=1; shift ;;
      --) shift; break ;;
      -*) echo "clipfiles: unknown option: $1" >&2; return 2 ;;
      *) break ;;
    esac
  done

  if [[ $# -lt 1 ]]; then
    echo "Usage: clipfiles [--relative] [--max-bytes N] [--no-skip-binary] [--fresh|--append] FILE..." >&2
    return 2
  fi

  [[ $APPEND -eq 0 ]] && __clip_reset_ledger

  local f had_warn=0
  for f in "$@"; do
    __clip_capture_file_entry "$f" "$REL" "$MAX_BYTES" "$SKIP_BIN" || had_warn=1
  done

  __clip_render_and_copy || return 1

  if [[ $had_warn -ne 0 ]]; then
    echo "clipfiles: completed with warnings (see NOT FOUND/BINARY markers). Bundle is in clipboard." >&2
  else
    echo "clipfiles: bundle copied to clipboard." >&2
  fi
}

cliprun() {
  local APPEND=0

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        cat <<'EOF'
Usage: cliprun [--fresh|--append] CMD [ARG...]

Runs CMD, records a single transcript entry (cmd + interleaved stdout/stderr), and renders the full session to the clipboard.
Flags:
  --fresh    reset the ledger before running (default)
  --append   keep existing ledger
EOF
        return 0
        ;;
      --fresh) APPEND=0; shift ;;
      --append) APPEND=1; shift ;;
      --) shift; break ;;
      -*) echo "cliprun: unknown option: $1" >&2; return 2 ;;
      *) break ;;
    esac
  done

  if [[ $# -lt 1 ]]; then
    echo "Usage: cliprun [--fresh|--append] CMD [ARG...]" >&2
    return 2
  fi

  [[ $APPEND -eq 0 ]] && __clip_reset_ledger

  local -a cmd=( "$@" )
  local cmd_json transcript rc shell_name exit_code

  cmd_json="$(__clip_json_array "${cmd[@]}")"
  shell_name="$(__clip_shell_name)"

  # Capture exit code from Python via temp file
  local exit_code_file
  exit_code_file="$(mktemp)"

  transcript="$(ENTRY_CMD="$cmd_json" CLIPTOOLS_FAKE_CLIPBOARD="${CLIPTOOLS_FAKE_CLIPBOARD:-}" EXIT_CODE_FILE="$exit_code_file" python3 - <<'PY'
import os, json, sys, selectors, subprocess

exit_code_file = os.environ.get("EXIT_CODE_FILE", "")

try:
    mirror = open("/dev/tty", "w", buffering=1)
except OSError:
    mirror = sys.stderr

cmd = json.loads(os.environ["ENTRY_CMD"])

proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1)
sel = selectors.DefaultSelector()
sel.register(proc.stdout, selectors.EVENT_READ, data="out")
sel.register(proc.stderr, selectors.EVENT_READ, data="err")

events = []

def emit(line):
    try:
        mirror.write(line)
        mirror.flush()
    except Exception:
        sys.stderr.write(line)
        sys.stderr.flush()

def handle_stream(fobj, label):
    line = fobj.readline()
    if line == "":
        sel.unregister(fobj)
        return
    if label == "err":
        prefix = "2> "
    else:
        prefix = ""
    emit(line)
    events.append(prefix + line)

while sel.get_map():
    for key, _ in sel.select():
        handle_stream(key.fileobj, key.data)

rc = proc.wait()

# Write exit code to file
if exit_code_file:
    with open(exit_code_file, "w") as f:
        f.write(str(rc))

transcript = "$ " + " ".join(cmd) + "\n" + "".join(events) + f"[exit {rc}]\n"
print(transcript, end="")
if mirror not in (sys.stderr, sys.stdout):
    mirror.close()
PY
)"
  rm -f "$exit_code_file"

  # Read exit code from file
  if [[ -f "${exit_code_file:-}" ]]; then
    exit_code="$(cat "$exit_code_file")"
  else
    exit_code=0
  fi

  __clip_append_entry cmd \
    "ENTRY_CMD=$cmd_json" \
    "ENTRY_TRANSCRIPT=$transcript" \
    "ENTRY_EXIT=$exit_code" \
    "ENTRY_SHELL=$shell_name"

  __clip_render_and_copy || return 1

  return "$exit_code"
}

cliprender() {
  __clip_render_and_copy
}

clipclear() {
  __clip_reset_ledger
  : | __clip_pbcopy
  echo "clipclear: ledger cleared and clipboard emptied."
}
