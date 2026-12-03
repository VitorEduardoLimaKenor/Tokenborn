#!/usr/bin/env bash
# Exports the Web build and publishes it on GitHub Pages (branch gh-pages).
# Usage (repository root):  tools/deploy_web.sh
# Needs: godot (4.7.2) with Web export templates (python3 tools/fetch_web_templates.py).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build/web"
rm -rf "$BUILD" && mkdir -p "$BUILD"
godot --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
godot --headless --path "$ROOT/game" --export-release "Web" "$BUILD/index.html" >/dev/null
test -f "$BUILD/index.pck"
touch "$BUILD/.nojekyll"

WORK="$(mktemp -d)"
cd "$ROOT"
if git ls-remote --exit-code --heads origin gh-pages >/dev/null 2>&1; then
  git fetch -q origin gh-pages
  git worktree add -q "$WORK" origin/gh-pages --detach
else
  git worktree add -q --detach "$WORK"
  (cd "$WORK" && git checkout -q --orphan gh-pages && git rm -rfq . && git clean -fdxq)
fi
cd "$WORK"
find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -r "$BUILD/." .
git add -A -f .
git commit -qm "Versão Web: $(cd "$ROOT" && git log -1 --format=%h)" || echo "nada mudou"
git push -q origin HEAD:gh-pages
cd "$ROOT" && git worktree remove --force "$WORK"
echo "Publicado no branch gh-pages."
