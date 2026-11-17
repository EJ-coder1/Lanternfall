#!/bin/sh
# Headless tests. Usage: GODOT=/path/to/godot sh tests/run_tests.sh
# Runs every suite with --fixed-fps 60 (frames run as fast as possible with a normal 1/60s physics step).
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import > /dev/null 2>&1
RESULT=0
for scene in res://tests/compile_check.tscn res://tests/test_systems.tscn res://tests/test_gameplay.tscn res://tests/test_flow.tscn; do
    echo "=== $scene"
    OUT=$("$GODOT" --headless --fixed-fps 60 --path . "$scene" 2>&1)
    STATUS=$?
    echo "$OUT" | grep -v "^PASS"
    echo "$OUT" | grep -c "^PASS" | sed 's/^/PASS lines: /'
    # Ignore harmless shutdown leak notices; any other printed engine/script error fails the run.
    if echo "$OUT" | grep -v -E "still in use at exit|leaked|ObjectDB|_free_rids|cleanup \(|clear \(" | grep -qE "SCRIPT ERROR|Parse Error|ERROR:"; then
        echo "Engine or script errors were printed above."
        RESULT=1
    fi
    if [ "$STATUS" -ne 0 ]; then RESULT=1; fi
done
if [ "$RESULT" -eq 0 ]; then echo "ALL SUITES PASSED"; else echo "SOME SUITES FAILED"; fi
exit $RESULT
