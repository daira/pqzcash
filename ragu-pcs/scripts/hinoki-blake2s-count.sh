#!/usr/bin/env bash
# What the prototype's binary circuit takes for a tree of BLAKE3 and for a tree of BLAKE2s
# (estimates/hinoki-blake2s-counts.tsv). Nothing is proved or timed: a test builds the circuits
# and counts.
#
#   hinoki-blake2s-count.sh HALO2_CLONE > hinoki-blake2s-counts.tsv
#
# HALO2_CLONE is a clone of zcash/halo2 at the halo2 revision that the model names for this
# table, with patches/halo2/0009-* applied. That patch adds a BLAKE2s gadget on the gadgets'
# own mixing function, a test that checks it against digests from Python's hashlib, and the
# tests that count.
#
# A row is two paths, as a statement has two inputs, or one compression whose message is
# inputs, or one cap. The first paths are an IronwoodJoinSplit's, of 32 levels. The others are
# a recovery statement's, in a closed pool's tree of 27 levels, with all of the levels hashed
# or with some of them: the rest are a cap, which is counted by itself for each depth. A cap's
# index bits and the node below it are among its inputs.
#
# A row's columns are its slots, the inputs among them, its gates, the gates among those that
# have a product, and its word additions. `folded` says whether the builder folds constants.
# `word additions` is how many of the three-operand additions the builder may check as words,
# which is the prototype's budget: a number, or `all`.
set -euo pipefail

halo2=$(cd "$1" && pwd)

cd "$halo2"
printf 'circuit\tfolded\tword additions\tslots\tinputs\tgates\tproducts\tadditions\n'
cargo test --release -p halo2_gadgets --features unstable-hinoki --lib \
    utilities::blake2s::tests::counts \
    -- --nocapture --test-threads=1 |
    python -c '
import sys
for line in sys.stdin:
    # A test prints its first row on the line that names it.
    if "count\t" in line:
        row = line.rstrip("\n").split("count\t", 1)[1]
        if not row.startswith("circuit\t"):
            print(row)
'
