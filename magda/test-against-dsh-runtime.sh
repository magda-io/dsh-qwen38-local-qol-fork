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
# The DSH packages the plugin imports: its @deepseek-ai peer dependencies.
# They then resolve their own dependencies inside the runtime tree. Test-only
# development dependencies (e.g. the UI primitives stub) stay as installed.
for name in $(node -p 'Object.keys(require("./package.json").peerDependencies).filter((n) => n.startsWith("@deepseek-ai/")).join(" ")'); do
  if [[ ! -d "$work/node_modules/$name" ]]; then
    echo "MAGDA's DSH runtime has no $name" >&2
    exit 1
  fi
  rm -rf "node_modules/$name"
  ln -s "$work/node_modules/$name" "node_modules/$name"
  echo "using runtime $name $(node -p "require('$work/node_modules/$name/package.json').version")"
done
node --test "test/**/*.test.js"
