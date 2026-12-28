#!/usr/bin/env bash
# Hinoki's benchmark of the IronwoodJoinSplit with its tree hashed by BLAKE3 and by BLAKE2s, at
# several budgets of word additions, on one thread: the table of
# estimates/hinoki-tree-hash.tsv.
#
#   hinoki-tree-hash.sh run DIRECTORY BINARY "THREE..." "TWO..." "PRF..."
#   hinoki-tree-hash.sh table DIRECTORY [REPEAT_DIRECTORY] > hinoki-tree-hash.tsv
#
# BINARY is the benchmark `recovery` of a clone of the prototype's branch (zcash/orchard#605)
# at the orchard revision that the model names for this table, with patches/orchard/0009-*
# applied, beside a clone of Halo 2 named `halo2` at its halo2 revision with
# patches/halo2/0009-* applied, built with `-C target-cpu=native`. The benchmark has one
# profile, the masked prover over the 64-bit field. It proves eleven times and verifies each
# proof, and the first proof is a warm-up.
#
# The orchard patch chooses the tree's hash at run time. With BLAKE2s a hash's personalization
# is "ZM", the Ironwood pool's letter, the level, and the position of the hash's leftmost leaf.
# It also takes the three budgets of word additions from the environment: of the paths'
# three-operand additions, of their two-operand ones, and of PRFexpand's three-operand ones. A
# budget is a number, or `all`. The prototype's own are 3900, 0, and 1400.
#
# `run` runs every combination of the budgets given, for blake3 and then for blake2s, so that
# the two hashes alternate. A setting's log is DIRECTORY/HASH-THREE-twoTWO-prfPRF.log, and
# DIRECTORY is made if it is not there. `table` reads the logs. With a second directory, which
# holds a repeat of the same settings, it gives each setting's time there beside the first. Run
# on an idle machine, on mains power.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)

mode=$1
case "$mode" in
run)
    directory=$2
    binary=$3
    mkdir -p "$directory"
    if command -v pmset > /dev/null && ! pmset -g batt | head -1 | grep -q 'AC Power'; then
        echo "not on mains power" >&2
        exit 3
    fi
    for three in $4; do
        for two in $5; do
            for prf in $6; do
                for hash in blake3 blake2s; do
                    log=$directory/$hash-$three-two$two-prf$prf.log
                    env RAYON_NUM_THREADS=1 HINOKI_TREE_HASH="$hash" \
                        HINOKI_WORD_BUDGET="$three" HINOKI_WORD_BUDGET_TWO="$two" \
                        HINOKI_PRF_WORD_BUDGET="$prf" \
                        caffeinate -i -s "$binary" --bench > "$log" 2>&1
                    echo "$hash $three $two $prf status $?" >&2
                done
            done
        done
    done
    ;;
table)
    shift
    python "$here/hinoki-tree-hash.py" "$@"
    ;;
*)
    echo "usage: $0 run DIRECTORY BINARY THREE TWO PRF | table DIRECTORY [REPEAT_DIRECTORY]" >&2
    exit 2
    ;;
esac
