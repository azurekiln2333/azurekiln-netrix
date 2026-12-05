#!/usr/bin/env bash
# Install a framework checkout at a reviewed tag and verify its immutable commit.
set -euo pipefail

if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
  echo "usage: setup_flutter.sh <target> <version> <commit> [--ohos]" >&2
  exit 2
fi
target=$1
version=$2
commit=$3
mode=${4:-upstream}
case "$mode" in
  upstream) repository=https://github.com/flutter/flutter.git ;;
  --ohos) repository=https://gitcode.com/openharmony-tpc/flutter_flutter.git ;;
  *) echo "unsupported Flutter mode: $mode" >&2; exit 2 ;;
esac
if ! [[ "$commit" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Flutter commit must be a full 40-character SHA" >&2
  exit 2
fi
if command -v cygpath >/dev/null 2>&1; then target=$(cygpath -u "$target"); fi

if [ -x "$target/bin/flutter" ] && [ "$(git -C "$target" rev-parse HEAD 2>/dev/null || true)" = "$commit" ]; then
  echo "Using cached Flutter $version at $commit"
else
  rm -rf "$target"
  mkdir -p "$(dirname "$target")"
  cloned=0
  for attempt in 1 2 3; do
    rm -rf "$target"
    if git clone --depth 1 --branch "$version" "$repository" "$target"; then
      cloned=1
      break
    fi
    echo "Flutter clone attempt $attempt failed" >&2
    sleep $((attempt * 10))
  done
  if [ "$cloned" -ne 1 ]; then
    echo "Could not clone Flutter $version from $repository" >&2
    exit 1
  fi
fi
actual=$(git -C "$target" rev-parse HEAD)
if [ "$actual" != "$commit" ]; then
  echo "Flutter $version resolved to $actual; expected $commit" >&2
  exit 1
fi
if ! git -C "$target" describe --tags --exact-match >/dev/null 2>&1; then
  git -C "$target" fetch --depth 1 origin "refs/tags/$version:refs/tags/$version"
fi
echo "Flutter $version ($commit) ready at $target"
