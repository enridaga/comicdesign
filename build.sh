#!/usr/bin/env bash
# Build the comicdesign examples and manuals.
#
# Usage:
#   ./build.sh            compile examples and manuals with pdflatex
#   ./build.sh lualatex   compile with lualatex
#   ./build.sh clean      remove auxiliary and generated files
#   ./build.sh ctan       compile, then create dist/comicdesign-<version>.zip
#   ./build.sh version    print the version declared in comicdesign.cls
#
# Every document is compiled twice (page references of the compendium).
# The manuals include pages of the example PDFs, so examples come first.

set -u
cd "$(dirname "$0")"

ENGINE="${1:-pdflatex}"
ROOT="$(pwd)"
# version from \ProvidesClass{comicdesign}[yyyy/mm/dd vX.Y ...]
VERSION="$(sed -n 's/.*\\ProvidesClass{comicdesign}\[[0-9/]* v\([^ ]*\).*/\1/p' comicdesign.cls)"

if [ "$ENGINE" = "version" ]; then
  echo "$VERSION"
  exit 0
fi

MAKE_CTAN=0
if [ "$ENGINE" = "ctan" ]; then
  MAKE_CTAN=1
  ENGINE=pdflatex
fi
AUX_EXT="aux log out toc fls fdb_latexmk synctex.gz"

clean() {
  for dir in examples doc; do
    for ext in $AUX_EXT pdf; do
      rm -f "$dir"/*."$ext"
    done
  done
  echo "Cleaned."
}

if [ "$ENGINE" = "clean" ]; then
  clean
  exit 0
fi

if ! command -v "$ENGINE" >/dev/null 2>&1; then
  echo "Error: '$ENGINE' not found." >&2
  exit 1
fi

FAILED=0

# compile <directory> <file.tex>
compile() {
  local dir="$1" file="$2" name="${2%.tex}"
  printf '%-40s' "$dir/$file"
  (
    cd "$dir" || exit 1
    for run in 1 2; do
      TEXINPUTS="$ROOT:" "$ENGINE" -interaction=nonstopmode -halt-on-error \
        "$file" >/dev/null 2>&1 || exit 1
    done
  )
  if [ $? -eq 0 ]; then
    local warnings
    warnings=$(grep -c "comicdesign Warning" "$dir/$name.log" 2>/dev/null)
    echo "ok (${warnings:-0} comicdesign warnings)"
  else
    echo "FAILED, see $dir/$name.log"
    grep -m 5 -A 3 "^!" "$dir/$name.log" | sed 's/^/    /'
    FAILED=1
  fi
}

echo "Engine: $ENGINE"
echo "--- examples"
for f in examples/*.tex; do
  compile examples "$(basename "$f")"
done
echo "--- documentation"
for f in doc/*.tex; do
  compile doc "$(basename "$f")"
done

# remove auxiliary files, keep PDFs and logs
for dir in examples doc; do
  for ext in aux out toc fls fdb_latexmk synctex.gz; do
    rm -f "$dir"/*."$ext"
  done
done

if [ $FAILED -ne 0 ]; then
  exit 1
fi

# CTAN archive: comicdesign/ with class, README, documentation, examples
if [ $MAKE_CTAN -eq 1 ]; then
  if ! command -v zip >/dev/null 2>&1; then
    echo "Error: 'zip' not found." >&2
    exit 1
  fi
  STAGE="dist/stage/comicdesign"
  rm -rf dist
  mkdir -p "$STAGE/doc" "$STAGE/examples"
  cp README.md comicdesign.cls "$STAGE/"
  cp doc/*.tex doc/*.pdf "$STAGE/doc/"
  cp examples/*.tex examples/*.pdf "$STAGE/examples/"
  find "$STAGE" -type f -exec chmod 644 {} +
  find "$STAGE" -type d -exec chmod 755 {} +
  ( cd dist/stage && zip -qr "../comicdesign-$VERSION.zip" comicdesign )
  rm -rf dist/stage
  echo "--- CTAN archive: dist/comicdesign-$VERSION.zip"
fi

exit 0