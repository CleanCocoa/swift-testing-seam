#!/bin/sh
# Builds Fixtures/SeamClient with the real compiler: seams read in every
# configuration, assignable in debug, and rejected with the custom message in release.
set -u
cd "$(dirname "$0")/../Fixtures/SeamClient" || exit 1

failures=0
check() {
    printf '%-50s' "$1"
    if [ "$2" = 0 ]; then echo ok; else echo FAIL; failures=$((failures + 1)); fi
}

for config in debug release; do
    swift build -c "$config" --product SeamReader >/dev/null 2>&1
    check "$config: SeamReader builds" $?
    out=$(swift run -c "$config" SeamReader 2>/dev/null)
    [ "$out" = "3 feed" ]
    check "$config: SeamReader prints initial values" $?
done

swift build -c debug --product SeamAssigner >/dev/null 2>&1
check "debug: SeamAssigner builds" $?
[ "$(swift run -c debug SeamAssigner 2>/dev/null)" = "5" ]
check "debug: SeamAssigner assigns the seam" $?

out=$(swift build -c release --product SeamAssigner 2>&1)
echo "$out" | grep -q "setter for 'retries' is unavailable: Tests only"
check "release: SeamAssigner rejected with message" $?

exit $failures
