#!/usr/bin/env bash
# Run this package's tests against the DSH packages of the runtime archive
# pinned in magda/dsh-runtime.env, in place of upstream's development
# dependencies. Run from the repository root after `pnpm install`.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
source "$here/dsh-runtime.env"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/dsh-runtime.tar.gz" \
  "https://github.com/magda-io/dsh-fork/releases/download/${DSH_RELEASE_TAG}/dsh-runtime-linux-amd64.tar.gz"
echo "${DSH_RUNTIME_SHA256_AMD64}  $work/dsh-runtime.tar.gz" | sha256sum -c -
tar -xzf "$work/dsh-runtime.tar.gz" -C "$work"
# Every @deepseek-ai package the tests import, except the test-only UI stub.
for package in node_modules/@deepseek-ai/*; do
  name="$(basename "$package")"
  [[ "$name" == dsh-client-ui-primitives ]] && continue
  test -d "$work/node_modules/@deepseek-ai/$name"
  rm -rf "$package"
  ln -s "$work/node_modules/@deepseek-ai/$name" "$package"
  echo "using runtime @deepseek-ai/$name $(node -p "require('$work/node_modules/@deepseek-ai/$name/package.json').version")"
done
node --test "test/**/*.test.js"
