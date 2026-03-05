#!/usr/bin/env bash
set -euo pipefail

cabal update
cabal test

status=0
for bin in golden/*.snapshot.bin; do
  base=$(basename "$bin" .snapshot.bin)
  expected=$(tr -d '\n' < "golden/${base}.hash.txt")
  actual=$(sha256sum "$bin" | awk '{print $1}')
  if [ "$actual" = "$expected" ]; then
    echo "golden/${base}.snapshot.bin: OK"
  else
    echo "golden/${base}.snapshot.bin: FAIL"
    echo "  expected: $expected"
    echo "  actual:   $actual"
    status=1
  fi
done

if [ $status -ne 0 ]; then
  exit $status
fi

echo "PASS: canonical snapshot v1 verified"
