#!/usr/bin/env bash
# Test suite for string-entropy

set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")" && pwd)/entropy.sh"
PASS=0
FAIL=0

assert_range() {
    local desc="$1" input="$2" min="$3" max="$4"
    local result
    result=$(echo "$input" | bash "$SCRIPT" 2>&1)
    local ok
    ok=$(echo "$result >= $min && $result <= $max" | bc -l)
    if [[ "$ok" == "1" ]]; then
        echo "  PASS: $desc ($result)"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc — got $result, expected $min-$max"
        FAIL=$((FAIL + 1))
    fi
}

assert_file_range() {
    local desc="$1" file="$2" min="$3" max="$4"
    local result
    result=$(bash "$SCRIPT" -f "$file" 2>&1 | awk -F': ' '{print $NF}')
    local ok
    ok=$(echo "$result >= $min && $result <= $max" | bc -l)
    if [[ "$ok" == "1" ]]; then
        echo "  PASS: $desc ($result)"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc — got $result, expected $min-$max"
        FAIL=$((FAIL + 1))
    fi
}

echo "=== string-entropy test suite ==="
echo ""

echo "--- String entropy ---"
assert_range "Single char"          "a"        0.0 0.001
assert_range "Repeated chars"       "aaaa"     0.0 0.001
assert_range "English word"         "hello"    1.5 3.0
assert_range "English sentence"     "the quick brown fox" 3.0 5.0
assert_range "Mixed case + digits"  "Hello123!@#" 2.5 4.0
assert_range "Random-ish string"    "x7kL9mQ2&n" 3.0 4.5

echo ""
echo "--- File entropy ---"
assert_file_range "This script (structured)" "$SCRIPT" 4.0 6.0

# Create test files
TMP=$(mktemp)
printf 'aaaaaaaaaa' > "$TMP"
assert_file_range "Low entropy file" "$TMP" 0.0 0.001
rm "$TMP"

TMP=$(mktemp)
head -c 1000 /dev/urandom > "$TMP" 2>/dev/null || dd if=/dev/urandom bs=1000 count=1 2>/dev/null > "$TMP"
assert_file_range "Random bytes" "$TMP" 7.5 8.0
rm "$TMP"

echo ""
echo "--- Options ---"
RESULT=$(bash "$SCRIPT" -b "hello world" 2>&1)
if echo "$RESULT" | grep -q "bits"; then
    echo "  PASS: --bits flag works"
    PASS=$((PASS + 1))
else
    echo "  FAIL: --bits flag — got: $RESULT"
    FAIL=$((FAIL + 1))
fi

RESULT=$(bash "$SCRIPT" -n "test" 2>&1)
if echo "$RESULT" | grep -q "/100"; then
    echo "  PASS: --normalize flag works"
    PASS=$((PASS + 1))
else
    echo "  FAIL: --normalize flag — got: $RESULT"
    FAIL=$((FAIL + 1))
fi

RESULT=$(bash "$SCRIPT" --version 2>&1)
if echo "$RESULT" | grep -q "1.0.0"; then
    echo "  PASS: --version"
    PASS=$((PASS + 1))
else
    echo "  FAIL: --version — got: $RESULT"
    FAIL=$((FAIL + 1))
fi

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[[ $FAIL -eq 0 ]]