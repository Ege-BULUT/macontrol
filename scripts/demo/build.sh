#!/bin/bash
# Compiles the phone's map code (android/, packages map and cosmos) to site/demo/engine.js, for the demo on the site.
# Run it after a change to that code, and commit the result: the site has no build step.
# Needs Android Studio, which brings the Kotlin compiler and its JavaScript library.
set -euo pipefail
cd "$(dirname "$0")/../.."
STUDIO="${STUDIO:-/Applications/Android Studio.app/Contents}"
export JAVA_HOME="${JAVA_HOME:-$STUDIO/jbr/Contents/Home}"
LIB="$STUDIO/plugins/Kotlin/kotlinc/lib"
CODE=android/app/src/main/java/dev/macontrol
OUT="$(mktemp -d)"
trap '/bin/rm -rf "$OUT"' EXIT
js() { "$JAVA_HOME/bin/java" -Xmx1g -cp "$LIB/kotlin-compiler.jar" org.jetbrains.kotlin.cli.js.K2JSCompiler -libraries "$LIB/kotlin-stdlib-js.klib" "$@"; }
js -ir-output-dir "$OUT/library" -Xir-produce-klib-file -ir-output-name engine -opt-in=kotlin.js.ExperimentalJsExport \
    scripts/demo/*.kt "$CODE"/core/{ScanTree,Area}.kt "$CODE"/map/*.kt "$CODE"/cosmos/*.kt
js -ir-output-dir "$OUT/js" -Xir-produce-js -Xir-dce -Xir-minimized-member-names -Xinclude="$OUT/library/engine.klib" -ir-output-name engine -module-kind es
cp "$OUT/js/engine.mjs" site/demo/engine.js
ls -l site/demo/engine.js
