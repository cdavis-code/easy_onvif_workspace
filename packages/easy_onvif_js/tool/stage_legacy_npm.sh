#!/usr/bin/env bash
# Stage the legacy-named npm packages (`easy-onvif-node`, `easy-onvif-web`)
# from this package's single build tree.
#
# npm tarballs cannot reference files outside the package directory, and the
# consolidated `easy-onvif` name cannot be created by the restricted CI token
# (npm only lets trusted publishing update package names that already exist on
# the registry) - so the two long-lived names are assembled here at publish
# time: same `src/` + `dist/` layout, per-runtime manifest and README.
#
# Usage: bash tool/stage_legacy_npm.sh <outdir>
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT="${1:?usage: $0 <outdir>}"
mkdir -p "$OUT"

stage() {
  local name="$1" runtime="$2" description="$3"
  local dir="$OUT/$name"
  rm -rf "$dir"
  mkdir -p "$dir/src" "$dir/dist"
  cp -R "$PKG_DIR/src/$runtime" "$dir/src/$runtime"
  cp -R "$PKG_DIR/dist/$runtime" "$dir/dist/$runtime"
  cp "$SCRIPT_DIR/legacy/$name.README.md" "$dir/README.md"
  cp "$PKG_DIR/LICENSE" "$dir/LICENSE"
  node - "$PKG_DIR/package.json" "$dir" "$name" "$runtime" "$description" <<'NODE'
const fs = require('fs');
const path = require('path');
const [src, dir, name, runtime, description] = process.argv.slice(2);
const base = JSON.parse(fs.readFileSync(src, 'utf8'));
const main = `./src/${runtime}/index.mjs`;
const types = `./src/${runtime}/index.d.ts`;
const manifest = {
  name,
  version: base.version,
  description,
  type: 'module',
  main,
  types,
  exports: { '.': { types, import: main } },
  files: [`src/${runtime}/`, `dist/${runtime}/`, 'README.md', 'LICENSE'],
  engines: base.engines,
  keywords: base.keywords,
  author: base.author,
  license: base.license,
  homepage: base.homepage,
  repository: base.repository,
  bugs: base.bugs,
};
fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify(manifest, null, 2) + '\n');
NODE
}

stage easy-onvif-node node \
  'ONVIF client for Node.js, compiled from the Dart `easy_onvif` package with dart2js. Supports WS-Discovery over UDP multicast and the Device / Media / PTZ SOAP surface.'
stage easy-onvif-web web \
  'Browser ONVIF client compiled from the Dart `easy_onvif` package with dart2wasm. Uses fetch + digest auth; WS-Discovery is unavailable because browsers cannot open UDP sockets.'

echo "==> staged $OUT/easy-onvif-node and $OUT/easy-onvif-web"
