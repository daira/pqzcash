#!/usr/bin/env bash
# The table of what Hinoki's circuits compile to, by the Halo 2 region that each gate and lookup
# row belongs to (estimates/hinoki-census.tsv). Nothing is proved or timed: the tests compile
# a key for each circuit and count.
#
#   hinoki-census.sh ORCHARD_CLONE DIRECTORY > hinoki-census.tsv
#
# ORCHARD_CLONE is a clone of the prototype's branch (zcash/orchard#605) at the model's
# revision with the patches under patches/orchard applied, beside a clone of Halo 2 named
# `halo2` at the model's revision with those under patches/halo2. DIRECTORY, which must exist,
# takes the compiler's own tables, one for each circuit.
set -euo pipefail

TOOLCHAIN=+1.97.1
TESTS="circuit::hinoki_counts::count_action circuit::recovery::testing::count_join_split"

orchard=$(cd "$1" && pwd)
directory=$(cd "$2" && pwd)

cd "$orchard"
binary=$(cargo "$TOOLCHAIN" test --release --features recovery-circuit --lib --no-run \
    --message-format=json |
    python -c '
import json, sys
for line in sys.stdin:
    record = json.loads(line)
    if (
        record.get("reason") == "compiler-artifact"
        and record["target"]["name"] == "orchard"
        and record["profile"]["test"]
        and record.get("executable")
    ):
        print(record["executable"])
')
printf 'circuit\tregion\tregions\tbits\tproducts\tequations\n'
for name in $TESTS; do
    HINOKI_COUNTS_DIR="$directory" "$binary" --ignored --exact "$name" --nocapture 2>&1 |
        python -c '
import sys
circuit, binary = None, {}
for line in sys.stdin:
    line = line.rstrip("\n")
    if line.startswith("circuit "):
        circuit = line.split(" ", 1)[1]
    elif line.startswith("census\t") and not line.startswith("census\tregion\t"):
        print(circuit + "\t" + line.split("\t", 1)[1])
    elif line.startswith("binary\t"):
        # A part of the binary relation: its kind and its bits, inputs and gates together.
        _, kind, bits = line.split("\t")
        count, total = binary.get(kind, (0, 0))
        binary[kind] = (count + 1, total + int(bits))
for kind, (count, total) in binary.items():
    print(f"{circuit}\tbinary relation: {kind}\t{count}\t{total}\t0\t0")
'
done
