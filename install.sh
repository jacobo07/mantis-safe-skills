#!/usr/bin/env bash
# mantis-safe-skills installer for macOS, Linux and WSL.
# Installs 8 of Google's open-source Mantis skills (Apache-2.0) at a pinned commit,
# plus the community skill mantis-safe-summary, into your Claude Code skills folder.
# It never installs the Mantis skills that run exploit or patch code.
#
# Usage:
#   bash install.sh                 install
#   bash install.sh --uninstall     remove only what this installer put there, unchanged
# Options:
#   --target DIR       where skills go (default: $HOME/.claude/skills)
#   --source-zip ZIP   use a local copy of the pinned Mantis zip instead of downloading
# Needs: curl, unzip, python3 (only to read the JSON manifest), and sha256sum or shasum.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${HOME}/.claude/skills"
SOURCE_ZIP=""
UNINSTALL=0
OWN_SKILL="mantis-safe-summary"
RECORD_NAME=".mantis-safe-skills.json"

while [ $# -gt 0 ]; do
  case "$1" in
    --uninstall) UNINSTALL=1 ;;
    --target) TARGET="$2"; shift ;;
    --source-zip) SOURCE_ZIP="$2"; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

say() { echo "[mantis-safe-skills] $*"; }
for tool in curl unzip python3; do
  command -v "$tool" >/dev/null 2>&1 || { say "Missing required tool: $tool"; exit 1; }
done
if command -v sha256sum >/dev/null 2>&1; then
  sha() { sha256sum "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null 2>&1; then
  sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
else
  say "Missing sha256sum or shasum"; exit 1
fi

RECORD="${TARGET}/${RECORD_NAME}"

# ---------------- uninstall ----------------
if [ "$UNINSTALL" -eq 1 ]; then
  if [ ! -f "$RECORD" ]; then say "Nothing to uninstall: no install record at $RECORD"; exit 0; fi
  # The record lists, per skill, every file and its hash. A skill folder is removed only
  # if it still holds exactly those files with those hashes.
  python3 - "$RECORD" "$TARGET" <<'PY'
import hashlib, json, os, shutil, sys
record_path, target = sys.argv[1], sys.argv[2]
rec = json.load(open(record_path))
kept = []
for s in rec["skills"]:
    d = os.path.join(target, s["name"])
    if not os.path.isdir(d):
        continue
    expected = {f["path"]: f["sha256"] for f in s["files"]}
    actual = {}
    for root, _, files in os.walk(d):
        for n in files:
            p = os.path.join(root, n)
            rel = os.path.relpath(p, d).replace(os.sep, "/")
            actual[rel] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    if actual == expected:
        shutil.rmtree(d)
        print(f"[mantis-safe-skills] Removed {s['name']}")
    else:
        print(f"[mantis-safe-skills] Kept {s['name']}: it was changed after install, so it is yours now.")
        kept.append(s)
if kept:
    json.dump({"commit": rec["commit"], "skills": kept}, open(record_path, "w"), indent=2)
else:
    os.remove(record_path)
PY
  say "Uninstall finished."
  exit 0
fi

# ---------------- install ----------------
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
COMMIT="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["commit"])' "$HERE/manifest.json")"

if [ -n "$SOURCE_ZIP" ]; then
  cp "$SOURCE_ZIP" "$WORK/mantis.zip"; say "Using local zip $SOURCE_ZIP"
else
  say "Downloading Mantis at commit ${COMMIT:0:12} from github.com/google/mantis"
  curl -fsSL "https://codeload.github.com/google/mantis/zip/${COMMIT}" -o "$WORK/mantis.zip"
fi
unzip -q "$WORK/mantis.zip" -d "$WORK/x"
ROOT="$(find "$WORK/x" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
[ -n "$ROOT" ] || { say "The download is empty or not a Mantis archive."; exit 1; }

# 1. Verify EVERY file before copying ANY.
BAD=0
while IFS=' ' read -r path want; do
  if [ ! -f "$ROOT/$path" ]; then say "INTEGRITY FAIL missing: $path"; BAD=1; continue; fi
  got="$(sha "$ROOT/$path")"
  if [ "$got" != "$want" ]; then say "INTEGRITY FAIL changed: $path"; BAD=1; fi
done < <(python3 -c 'import json,sys
for f in json.load(open(sys.argv[1]))["files"]: print(f["path"], f["sha256"])' "$HERE/manifest.json")
if [ "$BAD" -ne 0 ]; then say "Files do not match the pinned versions. Nothing was installed."; exit 1; fi
say "All files match the pinned SHA-256 hashes."

# 2. Place the 8 upstream skills plus ours. Never overwrite an existing folder.
mkdir -p "$TARGET"
python3 - "$HERE" "$ROOT" "$TARGET" "$RECORD" "$OWN_SKILL" <<'PY'
import hashlib, json, os, shutil, sys
here, root, target, record_path, own = sys.argv[1:6]
man = json.load(open(os.path.join(here, "manifest.json")))
rec = json.load(open(record_path)) if os.path.exists(record_path) else {"commit": man["commit"], "skills": []}
mine = {s["name"] for s in rec["skills"]}
def h(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
plan = []
for name in man["skills"]:
    pre = f"skills/{name}/"
    files = [(f["path"][len(pre):], os.path.join(root, f["path"]), f["sha256"]) for f in man["files"] if f["path"].startswith(pre)]
    plan.append((name, files))
own_dir = os.path.join(here, "skills", own)
own_files = []
for r, _, fs in os.walk(own_dir):
    for n in fs:
        p = os.path.join(r, n)
        own_files.append((os.path.relpath(p, own_dir).replace(os.sep, "/"), p, h(p)))
plan.append((own, own_files))
for name, files in plan:
    d = os.path.join(target, name)
    if os.path.exists(d):
        msg = "already installed, left as it is." if name in mine else "SKIPPED: a folder with that name already exists and is not ours."
        print(f"[mantis-safe-skills] {name} {msg}")
        continue
    for rel, src, _ in files:
        dst = os.path.join(d, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(src, dst)
    rec["skills"].append({"name": name, "files": [{"path": rel, "sha256": s} for rel, _, s in files]})
    print(f"[mantis-safe-skills] Installed {name}")
json.dump(rec, open(record_path, "w"), indent=2)
PY
say "Done. Skills are in $TARGET. Open a new Claude Code session to load them."
say "Before you approve any command Claude proposes while using them, read it."
