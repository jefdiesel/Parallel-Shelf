#!/usr/bin/env bash
# Scale bench: tests/run-bench.sh [2000|10000|covers]
# Builds the test plugin like run-ui.sh, then runs one bench case from
# tests/bench/tst_scale_bench.qml and prints its BENCH line. Not part of
# run-ui.sh: it is a measurement, not a pass/fail test.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/.." && pwd)"
n="${1:-2000}"

if [ -n "${QT_ROOT_DIR:-}" ]; then
  export PATH="$QT_ROOT_DIR/bin:$QT_ROOT_DIR/libexec:${PATH:-}"
  export LD_LIBRARY_PATH="$QT_ROOT_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
export PATH="${PATH:-}:/usr/lib/qt6/libexec:/usr/lib/qt6/bin"
runner="$(command -v qmltestrunner6 || command -v qmltestrunner || echo /usr/lib/qt6/bin/qmltestrunner)"
qmake_bin="$(command -v qmake6 || command -v qmake)"

(cd "$repo/tests/TestFileBytes" && "$qmake_bin" FileBytes.pro && make -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)")

work=/tmp/parallel-shelf-bench
rm -rf "$work"
if [ "$(uname)" = "Darwin" ]; then
  rm -rf "$HOME/Library/Caches/parallel-shelf-tests-bench" \
         "$HOME/Library/Application Support/parallel-shelf-tests-bench"
fi
mkdir -p "$work/config" "$work/Downloads" "$work/Desktop" "$work/Documents"
# The covers case draws covers from the Farewell proof PDF, cached by run-ui.sh.
book="${PARALLEL_SHELF_TEST_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/parallel-shelf-tests}/farewell-to-westphalia-foss-edition.pdf"
[ -f "$book" ] && cp "$book" "$work/farewell.pdf"

export QML2_IMPORT_PATH="$repo/src/qml:$repo/tests${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
export QML_IMPORT_PATH="$QML2_IMPORT_PATH" QT_QML_IMPORT_PATH="$QML2_IMPORT_PATH"
export HOME="$work" XDG_CONFIG_HOME="$work/config"
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
export QML_XHR_ALLOW_FILE_WRITE=1 QML_XHR_ALLOW_FILE_READ=1

"$runner" -import "$repo/src/qml" -import "$repo/tests" \
  -input "$here/bench/tst_scale_bench.qml" "ScaleBench::test_bench_$n" -maxwarnings 0 2>&1 \
  | tee "$work/bench-$n.log" | grep -E "^(PASS|FAIL|Totals)|BENCH N=" | grep -v "qml: BENCH" || true
